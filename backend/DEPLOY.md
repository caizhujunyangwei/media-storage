# 部署指南

## 本地运行

```bash
# 1. 配置数据库
mysql -u root -p < sql/init.sql

# 2. 复制配置文件
cp config.toml.example config.toml
# 编辑 config.toml 配置数据库和存储路径

# 3. 运行服务
go run cmd/main.go
```

## Docker 部署

```bash
# 1. 准备配置文件
cp config.toml.example config.toml

# 2. 创建存储目录
sudo mkdir -p /data/media-storage/uploads
sudo mkdir -p /data/media-storage/chunks
sudo chown -R $USER:$USER /data/media-storage

# 3. 启动服务
docker-compose up -d

# 4. 查看日志
docker-compose logs -f backend
```

## 推送到 GitHub

```bash
# 在 GitHub 创建新仓库后，执行：
git remote add origin git@github.com:YOUR_USERNAME/media-storage-backend.git
git push -u origin main
```

## API 测试

### 登录
```bash
curl -X POST http://localhost:8080/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"admin123"}'
```

### 获取存储状态
```bash
curl http://localhost:8080/api/storage/status
```

### 健康检查
```bash
curl http://localhost:8080/health
```

## 测试

```bash
# 单元测试
go test ./... -v

# 集成测试
go test ./tests/integration -v

# 性能测试
go test ./tests/performance -v

# 清理测试数据
./scripts/cleanup-test-data.sh
```
