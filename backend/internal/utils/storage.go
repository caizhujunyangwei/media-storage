package utils

import (
	"crypto/md5"
	"encoding/hex"
	"io"
	"mime"
	"os"
	"path/filepath"
	"strings"
	"time"

	"media-storage-backend/internal/config"
)

func GetFileType(mimeType string) string {
	if strings.HasPrefix(mimeType, "image/") {
		return "image"
	}
	if strings.HasPrefix(mimeType, "video/") {
		return "video"
	}
	if strings.HasPrefix(mimeType, "audio/") {
		return "audio"
	}
	if strings.HasPrefix(mimeType, "text/") || strings.HasPrefix(mimeType, "application/pdf") {
		return "document"
	}
	return "other"
}

func GetMimeType(filename string) string {
	ext := filepath.Ext(filename)
	return mime.TypeByExtension(ext)
}

func GenerateStoredName(filename string) string {
	ext := filepath.Ext(filename)
	hash := md5.Sum([]byte(filename + time.Now().String()))
	return hex.EncodeToString(hash[:]) + ext
}

func TimeNow() time.Time {
	return time.Now()
}

func GetUploadPath(cfg *config.StorageConfig) string {
	return cfg.UploadsPath
}

func GetChunksPath(cfg *config.StorageConfig) string {
	return cfg.ChunksPath
}

func EnsureDir(path string) error {
	return os.MkdirAll(path, 0755)
}

func GetFileHash(path string) (string, error) {
	file, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer file.Close()

	hash := md5.New()
	if _, err := io.Copy(hash, file); err != nil {
		return "", err
	}

	return hex.EncodeToString(hash.Sum(nil)), nil
}

func GetDiskUsage(path string) (total, used, available uint64, err error) {
	// 简化实现，实际生产环境需要使用 syscall.Statfs
	stat, err := os.Stat(path)
	if err != nil {
		return 0, 0, 0, err
	}

	// 这里返回一个模拟值，实际应该使用 syscall
	_ = stat
	return 1000000000000, 450000000000, 550000000000, nil
}

func CleanOldChunks(chunksPath string, maxAgeHours int) error {
	now := TimeNow()
	return filepath.Walk(chunksPath, func(path string, info os.FileInfo, err error) error {
		if err != nil {
			return err
		}
		if !info.IsDir() && now.Sub(info.ModTime()).Hours() > float64(maxAgeHours) {
			return os.Remove(path)
		}
		return nil
	})
}
