package models

import (
	"time"
)

type User struct {
	ID           int       `gorm:"primaryKey" json:"id"`
	Username     string    `gorm:"size:50;uniqueIndex;not null" json:"username"`
	PasswordHash string    `gorm:"size:255;not null" json:"-"`
	Email        string    `gorm:"size:100" json:"email"`
	CreatedAt    time.Time `json:"created_at"`
	UpdatedAt    time.Time `json:"updated_at"`
}

type File struct {
	ID            int       `gorm:"primaryKey" json:"id"`
	UserID        int       `gorm:"not null;index" json:"user_id"`
	Filename      string    `gorm:"size:255;not null;index" json:"filename"`
	StoredName    string    `gorm:"size:255;not null" json:"stored_name"`
	FilePath      string    `gorm:"size:500;not null" json:"file_path"`
	FileType      string    `gorm:"type:enum('image','video','audio','document','other');not null;index" json:"file_type"`
	FileSize      int64     `gorm:"not null" json:"file_size"`
	MimeType      string    `gorm:"size:100;not null" json:"mime_type"`
	Width         *int      `json:"width,omitempty"`
	Height        *int      `json:"height,omitempty"`
	Duration      *int      `json:"duration,omitempty"`
	ThumbnailPath string    `gorm:"size:500" json:"thumbnail_path,omitempty"`
	ChunkCount    *int      `json:"chunk_count,omitempty"`
	UploadStatus  string    `gorm:"type:enum('pending','uploading','completed','failed');default:'completed';index" json:"upload_status"`
	IsPublic      bool      `gorm:"default:false" json:"is_public"`
	DownloadCount int       `gorm:"default:0" json:"download_count"`
	CreatedAt     time.Time `gorm:"index" json:"created_at"`
	UpdatedAt     time.Time `json:"updated_at"`
	DeletedAt     *time.Time `gorm:"index" json:"deleted_at,omitempty"`
}

type UploadChunk struct {
	ID         int       `gorm:"primaryKey" json:"id"`
	UploadID   string    `gorm:"size:64;not null;index" json:"upload_id"`
	UserID     int       `gorm:"not null;index" json:"user_id"`
	ChunkIndex int       `gorm:"not null" json:"chunk_index"`
	ChunkPath  string    `gorm:"size:500;not null" json:"chunk_path"`
	ChunkSize  int64     `gorm:"not null" json:"chunk_size"`
	ChunkHash  string    `gorm:"size:64" json:"chunk_hash,omitempty"`
	CreatedAt  time.Time `json:"created_at"`
}

func (File) TableName() string {
	return "files"
}

func (UploadChunk) TableName() string {
	return "upload_chunks"
}
