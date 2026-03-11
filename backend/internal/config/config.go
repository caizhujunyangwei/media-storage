package config

import (
	"fmt"
	"os"

	"github.com/pelletier/go-toml/v2"
)

type Config struct {
	Server   ServerConfig   `toml:"server"`
	Database DatabaseConfig `toml:"database"`
	Storage  StorageConfig  `toml:"storage"`
	Upload   UploadConfig   `toml:"upload"`
	Stream   StreamConfig   `toml:"stream"`
	JWT      JWTConfig      `toml:"jwt"`
}

type ServerConfig struct {
	Port           int    `toml:"port"`
	Mode           string `toml:"mode"`
	MaxConnections int    `toml:"max_connections"`
	ReadTimeout    int    `toml:"read_timeout"`
	WriteTimeout   int    `toml:"write_timeout"`
}

type DatabaseConfig struct {
	Host            string `toml:"host"`
	Port            int    `toml:"port"`
	User            string `toml:"user"`
	Password        string `toml:"password"`
	DBName          string `toml:"dbname"`
	MaxOpenConns    int    `toml:"max_open_conns"`
	MaxIdleConns    int    `toml:"max_idle_conns"`
	ConnMaxLifetime int    `toml:"conn_max_lifetime"`
}

type StorageConfig struct {
	BasePath            string `toml:"base_path"`
	UploadsPath         string `toml:"uploads_path"`
	ChunksPath          string `toml:"chunks_path"`
	EnableQuota         bool   `toml:"enable_quota"`
	MaxDiskUsagePercent int    `toml:"max_disk_usage_percent"`
	ReservedDiskGB      int    `toml:"reserved_disk_gb"`
}

type UploadConfig struct {
	MaxSize              int64 `toml:"max_size"`
	ChunkSize            int64 `toml:"chunk_size"`
	MaxConcurrentUploads int   `toml:"max_concurrent_uploads"`
	MaxConcurrentChunks  int   `toml:"max_concurrent_chunks"`
}

type StreamConfig struct {
	BufferSize          int  `toml:"buffer_size"`
	EnableRangeRequests bool `toml:"enable_range_requests"`
	VideoTranscode      bool `toml:"video_transcode"`
}

type JWTConfig struct {
	Secret      string `toml:"secret"`
	ExpireHours int    `toml:"expire_hours"`
}

var GlobalConfig *Config

func LoadConfig(path string) (*Config, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("failed to read config file: %w", err)
	}

	var config Config
	if err := toml.Unmarshal(data, &config); err != nil {
		return nil, fmt.Errorf("failed to parse config file: %w", err)
	}

	GlobalConfig = &config
	return &config, nil
}

func GetConfig() *Config {
	return GlobalConfig
}
