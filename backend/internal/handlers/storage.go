package handlers

import (
	"fmt"
	"net/http"
	"os"
	"syscall"

	"media-storage-backend/internal/config"
	"media-storage-backend/internal/database"
	"media-storage-backend/internal/models"

	"github.com/gin-gonic/gin"
)

type StorageHandler struct {
	cfg *config.Config
}

func NewStorageHandler(cfg *config.Config) *StorageHandler {
	return &StorageHandler{cfg: cfg}
}

func (h *StorageHandler) GetStatus(c *gin.Context) {
	basePath := h.cfg.Storage.BasePath

	var stat syscall.Statfs_t
	if err := syscall.Statfs(basePath, &stat); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"success": false,
			"message": "获取磁盘信息失败",
		})
		return
	}

	total := stat.Blocks * uint64(stat.Bsize)
	available := stat.Bavail * uint64(stat.Bsize)
	used := total - (stat.Bfree * uint64(stat.Bsize))

	totalGB := total / 1024 / 1024 / 1024
	usedGB := used / 1024 / 1024 / 1024
	availableGB := available / 1024 / 1024 / 1024

	usagePercent := float64(used) * 100.0 / float64(total)

	db := database.GetDB()
	var fileCount int64
	db.Model(&models.File{}).Where("deleted_at IS NULL").Count(&fileCount)

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"data": gin.H{
			"total_space_gb":     totalGB,
			"used_space_gb":      usedGB,
			"available_space_gb": availableGB,
			"usage_percent":      fmt.Sprintf("%.1f", usagePercent),
			"file_count":         fileCount,
			"storage_path":       basePath,
		},
		"message": "查询成功",
	})
}

func (h *StorageHandler) Health(c *gin.Context) {
	basePath := h.cfg.Storage.BasePath

	if _, err := os.Stat(basePath); os.IsNotExist(err) {
		c.JSON(http.StatusInternalServerError, gin.H{
			"status": "unhealthy",
			"message": "存储目录不存在",
		})
		return
	}

	db := database.GetDB()
	if err := db.Exec("SELECT 1").Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"status": "unhealthy",
			"message": "数据库连接失败",
		})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"status": "healthy",
	})
}
