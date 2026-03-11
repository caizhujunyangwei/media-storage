package main

import (
	"fmt"
	"log"
	"net/http"
	"time"

	"media-storage-backend/internal/config"
	"media-storage-backend/internal/database"
	"media-storage-backend/internal/handlers"
	"media-storage-backend/internal/middleware"
	"media-storage-backend/internal/utils"

	"github.com/gin-gonic/gin"
)

func main() {
	cfg, err := config.LoadConfig("config.toml")
	if err != nil {
		log.Fatalf("Failed to load config: %v", err)
	}

	if err := database.InitDB(&cfg.Database); err != nil {
		log.Fatalf("Failed to initialize database: %v", err)
	}

	utils.InitJWT(cfg.JWT.Secret)

	if err := utils.EnsureDir(cfg.Storage.UploadsPath); err != nil {
		log.Fatalf("Failed to create uploads directory: %v", err)
	}
	if err := utils.EnsureDir(cfg.Storage.ChunksPath); err != nil {
		log.Fatalf("Failed to create chunks directory: %v", err)
	}

	gin.SetMode(cfg.Server.Mode)

	r := gin.New()
	r.Use(gin.Recovery())
	r.Use(middleware.CORSMiddleware())

	authHandler := handlers.NewAuthHandler()
	fileHandler := handlers.NewFileHandler(cfg)
	storageHandler := handlers.NewStorageHandler(cfg)

	r.GET("/health", storageHandler.Health)

	api := r.Group("/api")
	{
		api.POST("/auth/login", authHandler.Login)

		protected := api.Group("")
		protected.Use(middleware.JWTAuth())
		{
			protected.POST("/files/upload/init", fileHandler.UploadInit)
			protected.POST("/files/upload/chunk", fileHandler.UploadChunk)
			protected.POST("/files/upload/merge", fileHandler.UploadMerge)
			protected.GET("/files/upload/status", fileHandler.UploadStatus)
			protected.POST("/files/upload", fileHandler.Upload)
			protected.GET("/files", fileHandler.List)
			protected.GET("/files/:id", fileHandler.Get)
			protected.GET("/files/:id/preview", fileHandler.Preview)
			protected.GET("/files/:id/download", fileHandler.Download)
			protected.DELETE("/files/:id", fileHandler.Delete)
			protected.POST("/files/batch-delete", fileHandler.BatchDelete)
			protected.GET("/storage/status", storageHandler.GetStatus)
		}
	}

	addr := fmt.Sprintf(":%d", cfg.Server.Port)
	log.Printf("Starting server on %s", addr)

	s := &http.Server{
		Addr:         addr,
		Handler:      r,
		ReadTimeout:  time.Duration(cfg.Server.ReadTimeout) * time.Second,
		WriteTimeout: time.Duration(cfg.Server.WriteTimeout) * time.Second,
	}

	if err := s.ListenAndServe(); err != nil {
		log.Fatalf("Server failed: %v", err)
	}
}
