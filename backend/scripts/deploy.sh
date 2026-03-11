#!/bin/bash
# 一键部署脚本

set -e

echo "🚀 开始部署媒体存储系统..."

# 1. 拉取最新代码
echo "📥 拉取最新代码..."
git pull origin main 2>/dev/null || true

# 2. 运行部署前检查
echo "📋 运行部署前检查..."
./scripts/pre-deploy-check.sh

# 3. 检查配置文件
if [ ! -f config.toml ]; then
    echo "❌ 配置文件不存在，请创建 config.toml"
    echo "   可以复制 config.toml.example 并修改"
    exit 1
fi

# 4. 创建存储目录
STORAGE_PATH=$(grep "base_path" config.toml | cut -d'"' -f2)
if [ -z "$STORAGE_PATH" ]; then
    STORAGE_PATH="/data/media-storage"
fi

echo "📁 存储目录：$STORAGE_PATH"
mkdir -p "$STORAGE_PATH/uploads" "$STORAGE_PATH/chunks"

# 5. 构建 Docker 镜像
echo "🐳 构建 Docker 镜像..."
docker-compose build

# 6. 启动服务
echo "▶️  启动服务..."
docker-compose up -d

# 7. 等待服务就绪
echo "⏳ 等待服务启动..."
sleep 10

# 8. 健康检查
echo "🏥 健康检查..."
if curl -f http://localhost:8080/health > /dev/null 2>&1; then
    echo "✅ 后端服务正常"
else
    echo "❌ 后端服务异常"
    docker-compose logs backend
    exit 1
fi

# 9. 检查存储状态
echo "📊 检查存储状态..."
STORAGE_STATUS=$(curl -s http://localhost:8080/api/storage/status 2>/dev/null || echo "无法获取")
echo "存储状态：$STORAGE_STATUS"

echo ""
echo "✅ 部署完成！"
echo "━━━━━━━━━━━━━━━━━━━━━━━━"
echo "后端：http://localhost:8080"
echo "存储目录：$STORAGE_PATH"
echo "━━━━━━━━━━━━━━━━━━━━━━━━"
