#!/bin/bash
# 完整清理和验证脚本
# 清理所有测试数据并验证清理结果

set -e

echo "🧹 完整清理和验证"
echo "=================="
echo ""

# 配置
STORAGE_PATH="${STORAGE_PATH:-/data/media-storage}"
DB_USER="${DB_USER:-media_user}"
DB_HOST="${DB_HOST:-localhost}"
DB_NAME="${DB_NAME:-media_storage}"
TEST_PREFIX="test_"

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 统计
CLEANUP_ERRORS=0

# 1. Docker 资源清理
echo "1️⃣  Docker 资源清理"
echo "--------------------"

# 停止并删除测试容器
if docker ps -a --format '{{.Names}}' | grep -q "media-"; then
    echo "停止容器..."
    docker-compose down 2>/dev/null || true
    echo -e "${GREEN}✓ 容器已清理${NC}"
else
    echo "跳过：无媒体存储容器"
fi

# 清理 dangling 镜像
echo "清理 dangling 镜像..."
DANGLING_COUNT=$(docker images -f "dangling=true" -q 2>/dev/null | wc -l)
if [ "$DANGLING_COUNT" -gt 0 ]; then
    docker rmi $(docker images -f "dangling=true" -q) 2>/dev/null || true
    echo -e "${GREEN}✓ 已清理 $DANGLING_COUNT 个 dangling 镜像${NC}"
else
    echo "跳过：无 dangling 镜像"
fi

# 清理未使用的卷
echo "清理未使用的卷..."
docker volume prune -f > /dev/null 2>&1 || true
echo -e "${GREEN}✓ 卷已清理${NC}"
echo ""

# 2. 存储目录清理
echo "2️⃣  存储目录清理"
echo "----------------"

if [ -d "$STORAGE_PATH" ]; then
    # 清理测试文件
    echo "清理测试文件..."
    if [ -d "$STORAGE_PATH/uploads" ]; then
        TEST_FILES=$(find "$STORAGE_PATH/uploads" -name "${TEST_PREFIX}*" 2>/dev/null | wc -l)
        rm -rf "$STORAGE_PATH/uploads/${TEST_PREFIX}"* 2>/dev/null || true
        echo -e "${GREEN}✓ 已清理 $TEST_FILES 个测试文件${NC}"
    fi
    
    # 清理临时分片
    echo "清理临时分片..."
    if [ -d "$STORAGE_PATH/chunks" ]; then
        CHUNK_FILES=$(find "$STORAGE_PATH/chunks" -type f 2>/dev/null | wc -l)
        rm -rf "$STORAGE_PATH/chunks"/* 2>/dev/null || true
        echo -e "${GREEN}✓ 已清理 $CHUNK_FILES 个分片文件${NC}"
    fi
    
    # 验证存储目录
    REMAINING_FILES=$(find "$STORAGE_PATH" -name "${TEST_PREFIX}*" 2>/dev/null | wc -l)
    if [ "$REMAINING_FILES" -eq 0 ]; then
        echo -e "${GREEN}✓ 存储目录验证通过${NC}"
    else
        echo -e "${RED}✗ 存储目录仍有 $REMAINING_FILES 个测试文件${NC}"
        ((CLEANUP_ERRORS++))
    fi
else
    echo "跳过：存储目录不存在 ($STORAGE_PATH)"
fi
echo ""

# 3. 数据库清理
echo "3️⃣  数据库清理"
echo "--------------"

if command -v mysql &> /dev/null; then
    # 清理测试文件记录
    echo "清理测试文件记录..."
    mysql -u "$DB_USER" -p -h "$DB_HOST" "$DB_NAME" -e "
        DELETE FROM files WHERE filename LIKE '${TEST_PREFIX}%';
    " 2>/dev/null && echo -e "${GREEN}✓ 文件记录已清理${NC}" || ((CLEANUP_ERRORS++))
    
    # 清理分片记录
    echo "清理分片上传记录..."
    mysql -u "$DB_USER" -p -h "$DB_HOST" "$DB_NAME" -e "
        DELETE FROM upload_chunks WHERE upload_id LIKE '${TEST_PREFIX}%';
    " 2>/dev/null && echo -e "${GREEN}✓ 分片记录已清理${NC}" || ((CLEANUP_ERRORS++))
    
    # 清理测试用户
    echo "清理测试用户..."
    mysql -u "$DB_USER" -p -h "$DB_HOST" "$DB_NAME" -e "
        DELETE FROM users WHERE username LIKE '${TEST_PREFIX}%';
    " 2>/dev/null && echo -e "${GREEN}✓ 测试用户已清理${NC}" || ((CLEANUP_ERRORS++))
    
    # 验证数据库
    echo "验证数据库清理结果..."
    FILE_COUNT=$(mysql -u "$DB_USER" -p -h "$DB_HOST" "$DB_NAME" -N -e "
        SELECT COUNT(*) FROM files WHERE filename LIKE '${TEST_PREFIX}%';
    " 2>/dev/null || echo "0")
    
    CHUNK_COUNT=$(mysql -u "$DB_USER" -p -h "$DB_HOST" "$DB_NAME" -N -e "
        SELECT COUNT(*) FROM upload_chunks WHERE upload_id LIKE '${TEST_PREFIX}%';
    " 2>/dev/null || echo "0")
    
    USER_COUNT=$(mysql -u "$DB_USER" -p -h "$DB_HOST" "$DB_NAME" -N -e "
        SELECT COUNT(*) FROM users WHERE username LIKE '${TEST_PREFIX}%';
    " 2>/dev/null || echo "0")
    
    if [ "$FILE_COUNT" -eq 0 ] && [ "$CHUNK_COUNT" -eq 0 ] && [ "$USER_COUNT" -eq 0 ]; then
        echo -e "${GREEN}✓ 数据库验证通过${NC}"
    else
        echo -e "${RED}✗ 数据库仍有测试数据：文件=$FILE_COUNT, 分片=$CHUNK_COUNT, 用户=$USER_COUNT${NC}"
        ((CLEANUP_ERRORS++))
    fi
    
    # 优化数据库
    echo "优化数据库表..."
    mysql -u "$DB_USER" -p -h "$DB_HOST" "$DB_NAME" -e "
        OPTIMIZE TABLE files;
        OPTIMIZE TABLE upload_chunks;
        OPTIMIZE TABLE users;
    " 2>/dev/null || true
    echo -e "${GREEN}✓ 数据库已优化${NC}"
else
    echo "跳过：MySQL 客户端未安装"
fi
echo ""

# 4. 临时文件清理
echo "4️⃣  临时文件清理"
echo "----------------"

# 清理 /tmp 中的测试文件
TEMP_TEST_FILES=$(find /tmp -name "test_*" -mmin +60 2>/dev/null | wc -l)
rm -f /tmp/test_* 2>/dev/null || true
rm -f /tmp/chunk_* 2>/dev/null || true
rm -rf /tmp/concurrent_test_* 2>/dev/null || true
echo -e "${GREEN}✓ 已清理 $TEMP_TEST_FILES 个临时文件${NC}"
echo ""

# 5. Docker 资源验证
echo "5️⃣  Docker 资源验证"
echo "--------------------"

# 检查容器
RUNNING_CONTAINERS=$(docker ps --filter "name=media-" --format '{{.Names}}' 2>/dev/null | wc -l)
if [ "$RUNNING_CONTAINERS" -eq 0 ]; then
    echo -e "${GREEN}✓ 无残留容器${NC}"
else
    echo -e "${YELLOW}⚠ 仍有 $RUNNING_CONTAINERS 个容器运行${NC}"
fi

# 检查镜像
MEDIA_IMAGES=$(docker images --format '{{.Repository}}' 2>/dev/null | grep -c "media" || echo "0")
echo "媒体存储镜像：$MEDIA_IMAGES"

# 检查卷
MEDIA_VOLUMES=$(docker volume ls --format '{{.Name}}' 2>/dev/null | grep -c "media" || echo "0")
echo "媒体存储卷：$MEDIA_VOLUMES"
echo ""

# 6. 磁盘空间验证
echo "6️⃣  磁盘空间验证"
echo "----------------"

if [ -d "$STORAGE_PATH" ]; then
    DISK_USAGE=$(df -h "$STORAGE_PATH" | awk 'NR==2 {print $5}' | cut -d'%' -f1)
    echo "存储目录使用率：${DISK_USAGE}%"
    
    if [ "$DISK_USAGE" -lt 50 ]; then
        echo -e "${GREEN}✓ 磁盘空间充足${NC}"
    elif [ "$DISK_USAGE" -lt 80 ]; then
        echo -e "${YELLOW}⚠ 磁盘使用率较高${NC}"
    else
        echo -e "${RED}✗ 磁盘使用率过高${NC}"
        ((CLEANUP_ERRORS++))
    fi
else
    echo "跳过：存储目录不存在"
fi
echo ""

# 清理结果汇总
echo "=================="
echo "📊 清理结果汇总"
echo "=================="

if [ $CLEANUP_ERRORS -eq 0 ]; then
    echo -e "${GREEN}✅ 清理完成！无错误${NC}"
    echo ""
    echo "已清理："
    echo "  ✓ Docker 容器和镜像"
    echo "  ✓ 存储目录测试文件"
    echo "  ✓ 临时分片文件"
    echo "  ✓ 数据库测试记录"
    echo "  ✓ 临时文件"
    exit 0
else
    echo -e "${RED}❌ 清理完成，但有 $CLEANUP_ERRORS 个错误${NC}"
    echo ""
    echo "请检查上述错误信息"
    exit 1
fi
