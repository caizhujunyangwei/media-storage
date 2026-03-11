-- 创建数据库（如果不存在）
CREATE DATABASE IF NOT EXISTS media_storage 
CHARACTER SET utf8mb4 
COLLATE utf8mb4_unicode_ci;

USE media_storage;

-- 用户表
CREATE TABLE IF NOT EXISTS users (
  id INT PRIMARY KEY AUTO_INCREMENT COMMENT '用户 ID',
  username VARCHAR(50) NOT NULL UNIQUE COMMENT '用户名',
  password_hash VARCHAR(255) NOT NULL COMMENT '密码哈希',
  email VARCHAR(100) DEFAULT NULL COMMENT '邮箱',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  INDEX idx_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户表';

-- 文件表
CREATE TABLE IF NOT EXISTS files (
  id INT PRIMARY KEY AUTO_INCREMENT COMMENT '文件 ID',
  user_id INT NOT NULL COMMENT '上传用户 ID',
  filename VARCHAR(255) NOT NULL COMMENT '原始文件名',
  stored_name VARCHAR(255) NOT NULL COMMENT '存储文件名（UUID）',
  file_path VARCHAR(500) NOT NULL COMMENT '文件存储路径',
  file_type ENUM('image', 'video', 'audio', 'document', 'other') NOT NULL COMMENT '文件类型',
  file_size BIGINT NOT NULL COMMENT '文件大小（字节）',
  mime_type VARCHAR(100) NOT NULL COMMENT 'MIME 类型',
  width INT DEFAULT NULL COMMENT '图片/视频宽度',
  height INT DEFAULT NULL COMMENT '图片/视频高度',
  duration INT DEFAULT NULL COMMENT '视频/音频时长（秒）',
  thumbnail_path VARCHAR(500) DEFAULT NULL COMMENT '缩略图路径',
  chunk_count INT DEFAULT NULL COMMENT '分片数量（大文件）',
  upload_status ENUM('pending', 'uploading', 'completed', 'failed') DEFAULT 'completed' COMMENT '上传状态',
  is_public BOOLEAN DEFAULT FALSE COMMENT '是否公开',
  download_count INT DEFAULT 0 COMMENT '下载次数',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '上传时间',
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  deleted_at TIMESTAMP DEFAULT NULL COMMENT '删除时间（软删除）',
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_user_id (user_id),
  INDEX idx_file_type (file_type),
  INDEX idx_created_at (created_at),
  INDEX idx_filename (filename),
  INDEX idx_upload_status (upload_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='文件表';

-- 分片上传记录表（可选，用于断点续传）
CREATE TABLE IF NOT EXISTS upload_chunks (
  id INT PRIMARY KEY AUTO_INCREMENT COMMENT '记录 ID',
  upload_id VARCHAR(64) NOT NULL COMMENT '上传会话 ID',
  user_id INT NOT NULL COMMENT '用户 ID',
  chunk_index INT NOT NULL COMMENT '分片索引',
  chunk_path VARCHAR(500) NOT NULL COMMENT '分片文件路径',
  chunk_size BIGINT NOT NULL COMMENT '分片大小',
  chunk_hash VARCHAR(64) DEFAULT NULL COMMENT '分片 MD5 哈希',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  UNIQUE KEY uk_upload_chunk (upload_id, chunk_index),
  INDEX idx_upload_id (upload_id),
  INDEX idx_user_id (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='分片上传记录表';

-- 插入默认管理员账户（密码：admin123）
-- 实际使用时请生成 bcrypt 哈希替换下面的占位符
-- bcrypt hash for 'admin123': $2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy
INSERT INTO users (username, password_hash, email) 
VALUES ('admin', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', 'admin@example.com')
ON DUPLICATE KEY UPDATE username=username;
