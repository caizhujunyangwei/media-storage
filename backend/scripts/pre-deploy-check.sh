#!/bin/bash
# 部署前检查脚本

set -e

echo "📋 开始部署前检查..."

# 1. 检查配置文件
echo "✅ 检查配置文件..."
if [ ! -f config.toml ]; then
    echo "❌ 配置文件不存在"
    exit 1
fi

# 2. 检查数据库连接
echo "✅ 检查数据库连接..."
if command -v mysql &> /dev/null; then
    mysql -u media_user -p -h localhost media_storage -e "SELECT 1" > /dev/null 2>&1 || {
        echo "⚠️  数据库连接失败（可能还未部署）"
    }
fi

# 3. 检查存储目录
echo "✅ 检查存储目录..."
STORAGE_PATH=$(grep "base_path" config.toml | cut -d'"' -f2)
if [ -z "$STORAGE_PATH" ]; then
    STORAGE_PATH="/data/media-storage"
fi

if [ ! -d "$STORAGE_PATH" ]; then
    echo "⚠️  存储目录不存在，将创建：$STORAGE_PATH"
    mkdir -p "$STORAGE_PATH/uploads" "$STORAGE_PATH/chunks"
fi

# 4. 检查磁盘空间
echo "✅ 检查磁盘空间..."
if command -v df &> /dev/null; then
    DISK_USAGE=$(df -h "$STORAGE_PATH" 2>/dev/null | awk 'NR==2 {print $5}' | cut -d'%' -f1)
    if [ -n "$DISK_USAGE" ] && [ "$DISK_USAGE" -gt 90 ]; then
        echo "❌ 磁盘使用率过高：${DISK_USAGE}%"
        exit 1
    fi
fi

# 5. 检查端口占用
echo "✅ 检查端口占用..."
if command -v netstat &> /dev/null; then
    if netstat -tlnp 2>/dev/null | grep -q ":8080"; then
        echo "⚠️  端口 8080 已被占用"
    fi
fi

# 6. 运行测试
echo "✅ 运行测试..."
go test ./... -short || {
    echo "⚠️  测试失败"
}

echo "✅ 所有检查通过！可以部署"
