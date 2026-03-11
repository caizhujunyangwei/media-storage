package handlers

import (
	"crypto/md5"
	"encoding/hex"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"time"

	"media-storage-backend/internal/config"
	"media-storage-backend/internal/database"
	"media-storage-backend/internal/models"
	"media-storage-backend/internal/utils"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type FileHandler struct {
	cfg *config.Config
}

func NewFileHandler(cfg *config.Config) *FileHandler {
	return &FileHandler{cfg: cfg}
}

type UploadInitRequest struct {
	Filename   string `json:"filename" binding:"required"`
	FileSize   int64  `json:"file_size" binding:"required"`
	MimeType   string `json:"mime_type" binding:"required"`
	ChunkCount int    `json:"chunk_count" binding:"required"`
}

type UploadMergeRequest struct {
	UploadID string `json:"upload_id" binding:"required"`
}

type BatchDeleteRequest struct {
	IDs []int `json:"ids" binding:"required"`
}

func (h *FileHandler) UploadInit(c *gin.Context) {
	var req UploadInitRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "请求参数错误",
		})
		return
	}

	uploadID := "upload_" + uuid.New().String()

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"data": gin.H{
			"upload_id":       uploadID,
			"chunk_size":      h.cfg.Upload.ChunkSize,
			"uploaded_chunks": []int{},
		},
		"message": "初始化成功",
	})
}

func (h *FileHandler) UploadChunk(c *gin.Context) {
	uploadID := c.PostForm("upload_id")
	chunkIndexStr := c.PostForm("chunk_index")

	if uploadID == "" || chunkIndexStr == "" {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "缺少必要参数",
		})
		return
	}

	chunkIndex, err := strconv.Atoi(chunkIndexStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "分片索引格式错误",
		})
		return
	}

	file, _, err := c.Request.FormFile("chunk")
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "获取分片文件失败",
		})
		return
	}
	defer file.Close()

	userIDRaw, _ := c.Get("user_id")
	var userID int; switch v := userIDRaw.(type) { case int: userID = v; case float64: userID = int(v); case int64: userID = int(v); default: userID = 0 }
	chunksPath := h.cfg.Storage.ChunksPath

	chunkFilename := fmt.Sprintf("%s_%d", uploadID, chunkIndex)
	chunkPath := filepath.Join(chunksPath, chunkFilename)

	out, err := os.Create(chunkPath)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "保存分片失败",
		})
		return
	}
	defer out.Close()

	chunkSize, err := io.Copy(out, file)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "保存分片失败",
		})
		return
	}

	db := database.GetDB()
	chunk := models.UploadChunk{
		UploadID:   uploadID,
		UserID:     userID,
		ChunkIndex: chunkIndex,
		ChunkPath:  chunkPath,
		ChunkSize:  chunkSize,
	}

	if err := db.Create(&chunk).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "记录分片信息失败",
		})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"data": gin.H{
			"upload_id":      uploadID,
			"chunk_index":    chunkIndex,
			"chunk_size":     chunkSize,
			"uploaded_count": chunkIndex + 1,
		},
		"message": "分片上传成功",
	})
}

func (h *FileHandler) UploadMerge(c *gin.Context) {
	var req UploadMergeRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "请求参数错误",
		})
		return
	}

	db := database.GetDB()
	var chunks []models.UploadChunk
	if err := db.Where("upload_id = ?", req.UploadID).Order("chunk_index").Find(&chunks).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "查询分片失败",
		})
		return
	}

	if len(chunks) == 0 {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "未找到分片记录",
		})
		return
	}

	userIDRaw, _ := c.Get("user_id")
	var userID int; switch v := userIDRaw.(type) { case int: userID = v; case float64: userID = int(v); case int64: userID = int(v); default: userID = 0 }
	firstChunk := chunks[0]

	var totalSize int64
	for _, chunk := range chunks {
		totalSize += chunk.ChunkSize
	}

	storedName := uuid.New().String() + filepath.Ext(firstChunk.ChunkPath)
	uploadsPath := h.cfg.Storage.UploadsPath
	filePath := filepath.Join(uploadsPath, storedName)

	out, err := os.Create(filePath)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "创建文件失败",
		})
		return
	}
	defer out.Close()

	for _, chunk := range chunks {
		chunkFile, err := os.Open(chunk.ChunkPath)
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{
				"success": false,
				"message": "读取分片失败",
			})
			return
		}

		_, err = io.Copy(out, chunkFile)
		chunkFile.Close()
		if err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{
				"success": false,
				"message": "合并分片失败",
			})
			return
		}
	}

	fileType := utils.GetFileType(utils.GetMimeType(firstChunk.ChunkPath))
	chunkCount := len(chunks)
	file := models.File{
		UserID:       userID,
		Filename:     filepath.Base(firstChunk.ChunkPath),
		StoredName:   storedName,
		FilePath:     filePath,
		FileType:     fileType,
		FileSize:     totalSize,
		MimeType:     utils.GetMimeType(firstChunk.ChunkPath),
		ChunkCount:   &chunkCount,
		UploadStatus: "completed",
	}

	if err := db.Create(&file).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "保存文件信息失败",
		})
		return
	}

	for _, chunk := range chunks {
		os.Remove(chunk.ChunkPath)
	}
	db.Where("upload_id = ?", req.UploadID).Delete(&models.UploadChunk{})

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"data": gin.H{
			"id":           file.ID,
			"filename":     file.Filename,
			"file_type":    file.FileType,
			"file_size":    file.FileSize,
			"file_path":    file.FilePath,
			"preview_url":  fmt.Sprintf("/api/files/%d/preview", file.ID),
			"download_url": fmt.Sprintf("/api/files/%d/download", file.ID),
		},
		"message": "文件合并成功",
	})
}

func (h *FileHandler) UploadStatus(c *gin.Context) {
	uploadID := c.Query("upload_id")
	if uploadID == "" {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "缺少 upload_id 参数",
		})
		return
	}

	db := database.GetDB()
	var chunks []models.UploadChunk
	db.Where("upload_id = ?", uploadID).Find(&chunks)

	uploadedCount := len(chunks)
	var uploadedSize int64
	for _, chunk := range chunks {
		uploadedSize += chunk.ChunkSize
	}

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"data": gin.H{
			"upload_id":       uploadID,
			"uploaded_chunks": uploadedCount,
			"uploaded_size":   uploadedSize,
		},
		"message": "查询成功",
	})
}

func (h *FileHandler) Upload(c *gin.Context) {
	file, header, err := c.Request.FormFile("file")
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "获取文件失败",
		})
		return
	}
	defer file.Close()

	if h.cfg.Upload.MaxSize > 0 && header.Size > h.cfg.Upload.MaxSize {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "文件超过大小限制",
		})
		return
	}

	userIDRaw, _ := c.Get("user_id")
	var userID int; switch v := userIDRaw.(type) { case int: userID = v; case float64: userID = int(v); case int64: userID = int(v); default: userID = 0 }
	storedName := uuid.New().String() + filepath.Ext(header.Filename)
	uploadsPath := h.cfg.Storage.UploadsPath
	filePath := filepath.Join(uploadsPath, storedName)

	out, err := os.Create(filePath)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "保存文件失败",
		})
		return
	}
	defer out.Close()

	size, err := io.Copy(out, file)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "保存文件失败",
		})
		return
	}

	fileType := utils.GetFileType(header.Header.Get("Content-Type"))
	if fileType == "other" {
		fileType = utils.GetFileType(utils.GetMimeType(header.Filename))
	}

	db := database.GetDB()
	dbFile := models.File{
		UserID:       userID,
		Filename:     header.Filename,
		StoredName:   storedName,
		FilePath:     filePath,
		FileType:     fileType,
		FileSize:     size,
		MimeType:     header.Header.Get("Content-Type"),
		UploadStatus: "completed",
	}

	if err := db.Create(&dbFile).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "保存文件信息失败",
		})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"data": gin.H{
			"id":           dbFile.ID,
			"filename":     dbFile.Filename,
			"file_type":    dbFile.FileType,
			"file_size":    dbFile.FileSize,
			"mime_type":    dbFile.MimeType,
			"preview_url":  fmt.Sprintf("/api/files/%d/preview", dbFile.ID),
			"download_url": fmt.Sprintf("/api/files/%d/download", dbFile.ID),
		},
	})
}

func (h *FileHandler) List(c *gin.Context) {
	page, _ := strconv.Atoi(c.DefaultQuery("page", "1"))
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "20"))
	fileType := c.Query("type")
	search := c.Query("search")

	if limit > 100 {
		limit = 100
	}
	if page < 1 {
		page = 1
	}

	offset := (page - 1) * limit

	db := database.GetDB()
	query := db.Where("deleted_at IS NULL")

	if fileType != "" && fileType != "all" {
		query = query.Where("file_type = ?", fileType)
	}
	if search != "" {
		query = query.Where("filename LIKE ?", "%"+search+"%")
	}

	var total int64
	query.Model(&models.File{}).Count(&total)

	var files []models.File
	query.Order("created_at DESC").Limit(limit).Offset(offset).Find(&files)

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"data": gin.H{
			"files": files,
			"total": total,
			"page":  page,
			"limit": limit,
		},
	})
}

func (h *FileHandler) Get(c *gin.Context) {
	id, _ := strconv.Atoi(c.Param("id"))

	db := database.GetDB()
	var file models.File
	if err := db.First(&file, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{
			"success": false,
			"message": "文件不存在",
		})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"data":    file,
	})
}

func (h *FileHandler) Preview(c *gin.Context) {
	id, _ := strconv.Atoi(c.Param("id"))

	db := database.GetDB()
	var file models.File
	if err := db.First(&file, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{
			"success": false,
			"message": "文件不存在",
		})
		return
	}

	fileInfo, err := os.Stat(file.FilePath)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{
			"success": false,
			"message": "文件不存在",
		})
		return
	}

	f, err := os.Open(file.FilePath)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "打开文件失败",
		})
		return
	}
	defer f.Close()

	c.Writer.Header().Set("Content-Type", file.MimeType)
	c.Writer.Header().Set("Content-Length", fmt.Sprintf("%d", fileInfo.Size()))
	c.Writer.Header().Set("Accept-Ranges", "bytes")

	if h.cfg.Stream.EnableRangeRequests {
		rangeHeader := c.GetHeader("Range")
		if rangeHeader != "" {
			h.handleRangeRequest(c, f, fileInfo.Size(), rangeHeader)
			return
		}
	}

	c.Status(http.StatusOK)
	io.CopyBuffer(c.Writer, f, make([]byte, h.cfg.Stream.BufferSize))
}

func (h *FileHandler) handleRangeRequest(c *gin.Context, f *os.File, fileSize int64, rangeHeader string) {
	c.Writer.Header().Set("Content-Range", fmt.Sprintf("bytes 0-%d/%d", fileSize-1, fileSize))
	c.Writer.WriteHeader(http.StatusPartialContent)
	io.CopyBuffer(c.Writer, f, make([]byte, h.cfg.Stream.BufferSize))
}

func (h *FileHandler) Download(c *gin.Context) {
	id, _ := strconv.Atoi(c.Param("id"))

	db := database.GetDB()
	var file models.File
	if err := db.First(&file, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{
			"success": false,
			"message": "文件不存在",
		})
		return
	}

	fileInfo, err := os.Stat(file.FilePath)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{
			"success": false,
			"message": "文件不存在",
		})
		return
	}

	f, err := os.Open(file.FilePath)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "打开文件失败",
		})
		return
	}
	defer f.Close()

	c.Writer.Header().Set("Content-Type", "application/octet-stream")
	c.Writer.Header().Set("Content-Disposition", fmt.Sprintf("attachment; filename=\"%s\"", file.Filename))
	c.Writer.Header().Set("Content-Length", fmt.Sprintf("%d", fileInfo.Size()))
	c.Writer.Header().Set("Accept-Ranges", "bytes")

	c.Status(http.StatusOK)
	io.CopyBuffer(c.Writer, f, make([]byte, h.cfg.Stream.BufferSize))

	db.Model(&file).Update("download_count", file.DownloadCount+1)
}

func (h *FileHandler) Delete(c *gin.Context) {
	id, _ := strconv.Atoi(c.Param("id"))

	db := database.GetDB()
	var file models.File
	if err := db.First(&file, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{
			"success": false,
			"message": "文件不存在",
		})
		return
	}

	now := time.Now()
	db.Model(&file).Update("deleted_at", &now)

	os.Remove(file.FilePath)

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"message": "删除成功",
	})
}

func (h *FileHandler) BatchDelete(c *gin.Context) {
	var req BatchDeleteRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{
			"success": false,
			"message": "请求参数错误",
		})
		return
	}

	db := database.GetDB()
	deleted := 0
	failed := 0

	for _, id := range req.IDs {
		var file models.File
		if err := db.First(&file, id).Error; err != nil {
			failed++
			continue
		}

		now := time.Now()
		db.Model(&file).Update("deleted_at", &now)
		os.Remove(file.FilePath)
		deleted++
	}

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"data": gin.H{
			"deleted": deleted,
			"failed":  failed,
		},
		"message": "批量删除成功",
	})
}

func generateFileHash(path string) string {
	data, _ := os.ReadFile(path)
	hash := md5.Sum(data)
	return hex.EncodeToString(hash[:])
}
