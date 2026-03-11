# 媒体存储系统 (Media Storage System)

完整的媒体文件存储管理系统，包含前后端。

## 📁 项目结构

```
media-storage/
├── frontend/          # 前端 - React + TypeScript + Vite
│   ├── src/
│   ├── package.json
│   └── Dockerfile
├── backend/           # 后端 - Go + Gin
│   ├── cmd/
│   ├── internal/
│   ├── go.mod
│   └── Dockerfile
├── docker-compose.yml
└── README.md
```

## 🚀 快速部署

### 使用 Docker Compose

```bash
# 启动所有服务
docker compose up -d

# 查看日志
docker compose logs -f

# 停止服务
docker compose down
```

### 访问地址

- **前端**: http://localhost:3000
- **后端 API**: http://localhost:8080
- **API 文档**: http://localhost:8080/swagger/index.html

## 📝 配置说明

1. 复制 `.env.example` 为 `.env`
2. 修改数据库连接、JWT 密钥等配置
3. 启动服务

## 🛠️ 本地开发

### 前端开发

```bash
cd frontend
npm install
npm run dev
```

### 后端开发

```bash
cd backend
go mod download
go run cmd/main.go
```

## 📚 详细文档

- [前端部署指南](frontend/DEPLOYMENT.md)
- [后端部署指南](backend/DEPLOY.md)
- [测试文档](frontend/INTEGRATION_TESTS.md)

## 📄 License

MIT
