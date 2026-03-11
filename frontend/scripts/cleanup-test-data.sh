#!/bin/bash

set -e

echo "🧹 测试数据清理和验证"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 配置
DB_HOST="${DB_HOST:-localhost}"
DB_USER="${DB_USER:-media_user}"
DB_PASSWORD="${DB_PASSWORD:-}"
DB_NAME="${DB_NAME:-media_storage}"
STORAGE_PATH="${STORAGE_PATH:-/data/media-storage}"
TEST_USER_PREFIX="test_"
TEST_FILE_PREFIX="test_"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 清理计数
CLEANED_FILES=0
CLEANED_RECORDS=0
CLEANED_CHUNKS=0

print_result() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✓${NC} $2"
    else
        echo -e "${RED}✗${NC} $2"
    fi
}

echo ""
echo "📋 清理配置:"
echo "  数据库主机：$DB_HOST"
echo "  数据库名称：$DB_NAME"
echo "  存储路径：$STORAGE_PATH"
echo ""

# ============================================
# 步骤 1: 清理本地测试文件
# ============================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📁 步骤 1: 清理本地测试文件"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 清理脚本目录的测试文件
for file in test-*.txt test-*.bin test-large-*.bin; do
    if [ -f "$file" ]; then
        rm -f "$file"
        ((CLEANED_FILES++))
    fi
done

# 清理临时文件
rm -f /tmp/test_*.bin /tmp/upload_*.txt /tmp/chunk_*.bin /tmp/preview_*.bin /tmp/download_*.bin 2>/dev/null || true

print_result 0 "本地测试文件已清理 ($CLEANED_FILES 个)"

# ============================================
# 步骤 2: 清理存储目录测试文件
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📁 步骤 2: 清理存储目录测试文件"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -d "$STORAGE_PATH" ]; then
    # 清理 uploads 目录的测试文件
    if [ -d "$STORAGE_PATH/uploads" ]; then
        UPLOAD_COUNT=$(find "$STORAGE_PATH/uploads" -name "${TEST_FILE_PREFIX}*" -type f 2>/dev/null | wc -l)
        if [ $UPLOAD_COUNT -gt 0 ]; then
            find "$STORAGE_PATH/uploads" -name "${TEST_FILE_PREFIX}*" -type f -delete 2>/dev/null || true
            print_result 0 "清理 uploads 目录测试文件 ($UPLOAD_COUNT 个)"
        else
            print_result 0 "uploads 目录无测试文件"
        fi
    fi
    
    # 清理 chunks 目录
    if [ -d "$STORAGE_PATH/chunks" ]; then
        CHUNK_COUNT=$(find "$STORAGE_PATH/chunks" -type f 2>/dev/null | wc -l)
        if [ $CHUNK_COUNT -gt 0 ]; then
            find "$STORAGE_PATH/chunks" -type f -delete 2>/dev/null || true
            CLEANED_CHUNKS=$CHUNK_COUNT
            print_result 0 "清理 chunks 目录临时分片 ($CHUNK_COUNT 个)"
        else
            print_result 0 "chunks 目录已清空"
        fi
    fi
    
    # 检查磁盘空间
    DISK_USAGE=$(df -h "$STORAGE_PATH" | awk 'NR==2 {print $5}')
    echo "  存储目录磁盘使用率：$DISK_USAGE"
else
    print_result 1 "存储目录不存在：$STORAGE_PATH"
fi

# ============================================
# 步骤 3: 清理数据库测试记录
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🗄️ 步骤 3: 清理数据库测试记录"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 检查 MySQL 连接
if command -v mysql &> /dev/null; then
    MYSQL_CMD="mysql -u $DB_USER"
    if [ -n "$DB_PASSWORD" ]; then
        MYSQL_CMD="$MYSQL_CMD -p$DB_PASSWORD"
    fi
    MYSQL_CMD="$MYSQL_CMD -h $DB_HOST $DB_NAME"
    
    # 测试连接
    if $MYSQL_CMD -e "SELECT 1" > /dev/null 2>&1; then
        print_result 0 "数据库连接成功"
        
        # 清理测试用户
        TEST_USER_COUNT=$($MYSQL_CMD -N -e "SELECT COUNT(*) FROM users WHERE username LIKE '${TEST_USER_PREFIX}%'" 2>/dev/null || echo "0")
        if [ "$TEST_USER_COUNT" != "0" ] && [ -n "$TEST_USER_COUNT" ]; then
            $MYSQL_CMD -e "DELETE FROM users WHERE username LIKE '${TEST_USER_PREFIX}%'" 2>/dev/null || true
            print_result 0 "清理测试用户 ($TEST_USER_COUNT 个)"
        else
            print_result 0 "无测试用户需要清理"
        fi
        
        # 清理测试文件记录
        TEST_FILE_COUNT=$($MYSQL_CMD -N -e "SELECT COUNT(*) FROM files WHERE filename LIKE '${TEST_FILE_PREFIX}%'" 2>/dev/null || echo "0")
        if [ "$TEST_FILE_COUNT" != "0" ] && [ -n "$TEST_FILE_COUNT" ]; then
            $MYSQL_CMD -e "DELETE FROM files WHERE filename LIKE '${TEST_FILE_PREFIX}%'" 2>/dev/null || true
            CLEANED_RECORDS=$TEST_FILE_COUNT
            print_result 0 "清理测试文件记录 ($TEST_FILE_COUNT 个)"
        else
            print_result 0 "无测试文件记录需要清理"
        fi
        
        # 清理测试分片记录
        TEST_CHUNK_COUNT=$($MYSQL_CMD -N -e "SELECT COUNT(*) FROM upload_chunks WHERE upload_id LIKE '${TEST_FILE_PREFIX}%'" 2>/dev/null || echo "0")
        if [ "$TEST_CHUNK_COUNT" != "0" ] && [ -n "$TEST_CHUNK_COUNT" ]; then
            $MYSQL_CMD -e "DELETE FROM upload_chunks WHERE upload_id LIKE '${TEST_FILE_PREFIX}%'" 2>/dev/null || true
            print_result 0 "清理测试分片记录 ($TEST_CHUNK_COUNT 个)"
        else
            print_result 0 "无测试分片记录需要清理"
        fi
        
        # 优化数据库表
        $MYSQL_CMD -e "OPTIMIZE TABLE users, files, upload_chunks" 2>/dev/null || true
        print_result 0 "数据库表优化完成"
        
    else
        print_result 1 "数据库连接失败"
        echo "  请检查数据库配置和连接"
    fi
else
    print_result 1 "MySQL 客户端未安装，跳过数据库清理"
fi

# ============================================
# 步骤 4: 清理 Docker 资源
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🐳 步骤 4: 清理 Docker 资源"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if command -v docker &> /dev/null; then
    # 清理停止的容器
    STOPPED_CONTAINERS=$(docker ps -a -q -f status=exited -f status=dead 2>/dev/null | wc -l)
    if [ $STOPPED_CONTAINERS -gt 0 ]; then
        docker rm $(docker ps -a -q -f status=exited -f status=dead) 2>/dev/null || true
        print_result 0 "清理停止的容器 ($STOPPED_CONTAINERS 个)"
    else
        print_result 0 "无停止的容器需要清理"
    fi
    
    # 清理 dangling 镜像
    DANGLING_IMAGES=$(docker images -f "dangling=true" -q 2>/dev/null | wc -l)
    if [ $DANGLING_IMAGES -gt 0 ]; then
        docker rmi $(docker images -f "dangling=true" -q) 2>/dev/null || true
        print_result 0 "清理 dangling 镜像 ($DANGLING_IMAGES 个)"
    else
        print_result 0 "无 dangling 镜像需要清理"
    fi
    
    # 清理未使用的卷（谨慎操作）
    UNUSED_VOLUMES=$(docker volume ls -f "dangling=true" -q 2>/dev/null | wc -l)
    if [ $UNUSED_VOLUMES -gt 0 ]; then
        echo "  发现 $UNUSED_VOLUMES 个未使用的卷（未自动清理，避免误删）"
    else
        print_result 0 "无未使用的卷"
    fi
    
    # 显示 Docker 资源使用情况
    echo ""
    echo "Docker 资源使用情况:"
    echo "  运行中的容器：$(docker ps -q | wc -l)"
    echo "  镜像总数：$(docker images -q | wc -l)"
    echo "  卷总数：$(docker volume ls -q | wc -l)"
else
    print_result 1 "Docker 未安装，跳过 Docker 资源清理"
fi

# ============================================
# 步骤 5: 验证清理结果
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ 步骤 5: 验证清理结果"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 验证存储目录
if [ -d "$STORAGE_PATH/uploads" ]; then
    REMAINING_FILES=$(find "$STORAGE_PATH/uploads" -name "${TEST_FILE_PREFIX}*" -type f 2>/dev/null | wc -l)
    if [ $REMAINING_FILES -eq 0 ]; then
        print_result 0 "✓ 存储目录无测试文件残留"
    else
        print_result 1 "✗ 存储目录仍有 $REMAINING_FILES 个测试文件"
    fi
fi

# 验证 chunks 目录
if [ -d "$STORAGE_PATH/chunks" ]; then
    REMAINING_CHUNKS=$(find "$STORAGE_PATH/chunks" -type f 2>/dev/null | wc -l)
    if [ $REMAINING_CHUNKS -eq 0 ]; then
        print_result 0 "✓ Chunks 目录已清空"
    else
        print_result 1 "✗ Chunks 目录仍有 $REMAINING_CHUNKS 个文件"
    fi
fi

# 验证数据库（如果已连接）
if command -v mysql &> /dev/null && $MYSQL_CMD -e "SELECT 1" > /dev/null 2>&1; then
    REMAINING_USERS=$($MYSQL_CMD -N -e "SELECT COUNT(*) FROM users WHERE username LIKE '${TEST_USER_PREFIX}%'" 2>/dev/null || echo "0")
    if [ "$REMAINING_USERS" = "0" ]; then
        print_result 0 "✓ 数据库无测试用户残留"
    else
        print_result 1 "✗ 数据库仍有 $REMAINING_USERS 个测试用户"
    fi
    
    REMAINING_FILES=$($MYSQL_CMD -N -e "SELECT COUNT(*) FROM files WHERE filename LIKE '${TEST_FILE_PREFIX}%'" 2>/dev/null || echo "0")
    if [ "$REMAINING_FILES" = "0" ]; then
        print_result 0 "✓ 数据库无测试文件记录残留"
    else
        print_result 1 "✗ 数据库仍有 $REMAINING_FILES 个测试文件记录"
    fi
fi

# ============================================
# 清理报告
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 清理报告"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "清理统计:"
echo "  本地测试文件：$CLEANED_FILES 个"
echo "  存储目录文件：已清理"
echo "  临时分片：$CLEANED_CHUNKS 个"
echo "  数据库记录：$CLEANED_RECORDS 个"
echo ""
echo "Docker 资源:"
if command -v docker &> /dev/null; then
    echo "  运行中的容器：$(docker ps -q | wc -l)"
    echo "  镜像总数：$(docker images -q | wc -l)"
    echo "  磁盘空间：$(docker system df -v 2>/dev/null | head -1 || echo 'N/A')"
fi
echo ""
echo -e "${GREEN}✅ 清理验证完成！${NC}"
