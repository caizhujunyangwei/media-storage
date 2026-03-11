# 媒体存储系统 - 后端服务

基于 Go + Gin 的高性能媒体文件存储后端服务，支持大文件分片上传、断点续传、流式预览和高并发处理。

## 🚀 特性

- **大文件支持**：分片上传，支持 TB 级文件，无硬性大小限制
- **断点续传**：上传中断后可从断点继续
- **流式预览**：支持 HTTP Range 请求，视频在线播放不占用大量内存
- **高并发**：支持 100+ 并发上传，5000+ 连接数
- **JWT 认证**：安全的用户认证机制
- **磁盘监控**：实时存储状态查询
- **Docker 部署**：一键容器化部署

## 📋 技术栈

- Go 1.21+
- Gin Framework
- MySQL 8.0
- GORM
- Docker & Docker Compose

## 🏗️ 项目结构

```
backend/
├── cmd/
│   └── main.go              # 应用入口
├── internal/
│   ├── config/              # 配置管理
│   ├── database/            # 数据库连接
│   ├── handlers/            # HTTP 处理器
│   ├── middleware/          # 中间件
│   ├── models/              # 数据模型
│   └── utils/               # 工具函数
├── sql/
│   └── init.sql             # 数据库初始化脚本
├── tests/
│   ├── integration/         # 集成测试
│   └── performance/         # 性能测试
├── scripts/
│   ├── deploy.sh            # 部署脚本
│   ├── pre-deploy-check.sh  # 部署前检查
│   └── cleanup-test-data.sh # 测试数据清理
├── config.toml.example      # 配置模板
├── Dockerfile
├── go.mod
└── README.md
```

## ⚙️ 快速开始

### 1. 数据库初始化

```bash
mysql -u root -p < sql/init.sql
```

### 2. 配置文件

```bash
cp config.toml.example config.toml
# 编辑 config.toml，配置数据库连接和存储路径
```

### 3. 本地运行

```bash
go mod download
go run cmd/main.go
```

### 4. Docker 部署

```bash
./scripts/deploy.sh
```

或手动部署：

```bash
docker-compose build
docker-compose up -d
```

## 🔌 API 接口

### 认证

- `POST /api/auth/login` - 用户登录

### 文件上传

- `POST /api/files/upload` - 普通文件上传
- `POST /api/files/upload/init` - 初始化分片上传
- `POST /api/files/upload/chunk` - 上传分片
- `POST /api/files/upload/merge` - 合并分片
- `GET /api/files/upload/status` - 查询上传进度

### 文件管理

- `GET /api/files` - 获取文件列表
- `GET /api/files/:id` - 获取文件详情
- `GET /api/files/:id/preview` - 预览文件（流式）
- `GET /api/files/:id/download` - 下载文件（流式）
- `DELETE /api/files/:id` - 删除文件
- `POST /api/files/batch-delete` - 批量删除

### 存储

- `GET /api/storage/status` - 获取存储状态
- `GET /health` - 健康检查

## 🧪 测试

### 单元测试

```bash
go test ./... -v
```

### 集成测试

```bash
go test ./tests/integration -v
```

### 性能测试

```bash
go test ./tests/performance -v
```

### 清理测试数据

```bash
./scripts/cleanup-test-data.sh
```

## 📊 性能指标

- **最大并发上传**：100+
- **最大连接数**：5000
- **单文件最大支持**：无限制（TB 级）
- **推荐分片大小**：10MB
- **流式缓冲**：2MB

## 🔧 配置说明

### config.toml

```toml
[server]
port = 8080                    # 服务端口
mode = "release"               # 运行模式
max_connections = 5000         # 最大连接数
read_timeout = 600             # 读超时（秒）
write_timeout = 600            # 写超时（秒）

[database]
host = "localhost"             # MySQL 主机
port = 3306                    # MySQL 端口
user = "media_user"            # 数据库用户
password = "your_password"     # 数据库密码
dbname = "media_storage"       # 数据库名
max_open_conns = 200           # 最大连接数
max_idle_conns = 50            # 最大空闲连接

[storage]
base_path = "/data/media-storage"    # 存储根目录
uploads_path = "/data/media-storage/uploads"  # 上传文件目录
chunks_path = "/data/media-storage/chunks"    # 分片临时目录
enable_quota = true            # 启用配额
max_disk_usage_percent = 90    # 磁盘使用告警阈值
reserved_disk_gb = 10          # 保留磁盘空间

[upload]
max_size = 0                   # 单文件最大（0=无限制）
chunk_size = 10485760          # 分片大小（10MB）
max_concurrent_uploads = 100   # 最大并发上传数
max_concurrent_chunks = 5      # 单文件并发分片数

[stream]
buffer_size = 2097152          # 流式缓冲大小（2MB）
enable_range_requests = true   # 启用 Range 请求
video_transcode = false        # 视频转码（暂未实现）

[jwt]
secret = "your-secret-key"     # JWT 密钥
expire_hours = 168             # Token 有效期（小时）
```

## 🛡️ 安全

- JWT Token 认证
- 密码 bcrypt 加密
- CORS 跨域控制
- 请求限流
- 文件类型校验

## 📝 错误码

| 错误码 | 说明 |
|--------|------|
| AUTH_FAILED | 认证失败 |
| TOKEN_INVALID | Token 无效或过期 |
| FILE_NOT_FOUND | 文件不存在 |
| FILE_TOO_LARGE | 文件超过大小限制 |
| UPLOAD_FAILED | 上传失败 |
| MERGE_FAILED | 分片合并失败 |
| DISK_FULL | 磁盘空间不足 |

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 📄 许可证

MIT License
