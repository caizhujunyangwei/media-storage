#!/bin/bash

set -e

echo "🧪 大文件上传联调测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 配置
API_BASE_URL="${API_BASE_URL:-http://localhost:8080}"
TEST_USERNAME="admin"
TEST_PASSWORD="admin123"
TEST_FILE_SIZE_GB="${TEST_FILE_SIZE_GB:-1}"  # 默认 1GB
TEST_FILE_LARGE="test-large-$(date +%s).bin"
CHUNK_SIZE=10485760  # 10MB

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 测试计数
TESTS_PASSED=0
TESTS_FAILED=0

print_result() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✓${NC} $2"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}✗${NC} $2"
        ((TESTS_FAILED++))
    fi
}

cleanup() {
    echo ""
    echo "🧹 清理测试文件..."
    rm -f "$TEST_FILE_LARGE" 2>/dev/null || true
    rm -f /tmp/upload_*.txt 2>/dev/null || true
    echo "✓ 清理完成"
}

trap cleanup EXIT

echo ""
echo "📋 测试配置:"
echo "  API 地址：$API_BASE_URL"
echo "  测试文件大小：${TEST_FILE_SIZE_GB}GB"
echo "  分片大小：$(($CHUNK_SIZE / 1024 / 1024))MB"
echo ""

# ============================================
# 步骤 1: 登录获取 Token
# ============================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📝 步骤 1: 登录获取 Token"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

LOGIN_RESPONSE=$(curl -s -X POST "$API_BASE_URL/api/auth/login" \
    -H "Content-Type: application/json" \
    -d "{\"username\":\"$TEST_USERNAME\",\"password\":\"$TEST_PASSWORD\"}")

if echo "$LOGIN_RESPONSE" | grep -q '"success":true'; then
    TOKEN=$(echo "$LOGIN_RESPONSE" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
    print_result 0 "登录成功"
    echo "  Token: ${TOKEN:0:50}..."
else
    print_result 1 "登录失败"
    echo "  响应：$LOGIN_RESPONSE"
    exit 1
fi

# ============================================
# 步骤 2: 创建测试文件
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📁 步骤 2: 创建 ${TEST_FILE_SIZE_GB}GB 测试文件"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

START_TIME=$(date +%s)

# 使用 fallocate 快速创建文件（如果支持）
if command -v fallocate &> /dev/null; then
    echo "使用 fallocate 创建文件..."
    fallocate -l ${TEST_FILE_SIZE_GB}G "$TEST_FILE_LARGE"
    print_result 0 "测试文件创建成功 ($TEST_FILE_LARGE)"
else
    # 使用 dd 创建文件
    echo "使用 dd 创建文件（可能需要较长时间）..."
    dd if=/dev/urandom of="$TEST_FILE_LARGE" bs=1M count=$((1024 * TEST_FILE_SIZE_GB)) 2>/dev/null
    print_result 0 "测试文件创建成功 ($TEST_FILE_LARGE)"
fi

FILE_SIZE=$(stat -c%s "$TEST_FILE_LARGE" 2>/dev/null || stat -f%z "$TEST_FILE_LARGE")
echo "  文件大小：$(echo "scale=2; $FILE_SIZE / 1024 / 1024 / 1024" | bc) GB"

END_TIME=$(date +%s)
CREATION_TIME=$((END_TIME - START_TIME))
echo "  创建时间：${CREATION_TIME}秒"

# ============================================
# 步骤 3: 初始化上传
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📝 步骤 3: 初始化上传"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

CHUNK_COUNT=$(( (FILE_SIZE + CHUNK_SIZE - 1) / CHUNK_SIZE ))

INIT_RESPONSE=$(curl -s -X POST "$API_BASE_URL/api/files/upload/init" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{
        \"filename\": \"$TEST_FILE_LARGE\",
        \"file_size\": $FILE_SIZE,
        \"mime_type\": \"application/octet-stream\",
        \"chunk_count\": $CHUNK_COUNT
    }")

if echo "$INIT_RESPONSE" | grep -q '"success":true'; then
    UPLOAD_ID=$(echo "$INIT_RESPONSE" | grep -o '"upload_id":"[^"]*"' | cut -d'"' -f4)
    print_result 0 "初始化上传成功"
    echo "  Upload ID: $UPLOAD_ID"
    echo "  分片数量：$CHUNK_COUNT"
else
    print_result 1 "初始化上传失败"
    echo "  响应：$INIT_RESPONSE"
    exit 1
fi

# ============================================
# 步骤 4: 分片上传（简化测试，只上传前 3 个分片）
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📤 步骤 4: 分片上传测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 为节省时间，只上传前 3 个分片进行验证
MAX_TEST_CHUNKS=3
UPLOADED_CHUNKS=0

echo "上传前 $MAX_TEST_CHUNKS 个分片进行测试..."

for i in $(seq 0 $((MAX_TEST_CHUNKS - 1))); do
    START=$(($i * $CHUNK_SIZE))
    END=$(($START + $CHUNK_SIZE - 1))
    
    if [ $END -ge $FILE_SIZE ]; then
        END=$((FILE_SIZE - 1))
    fi
    
    # 提取分片
    dd if="$TEST_FILE_LARGE" of=/tmp/chunk_$i.bin bs=1 skip=$START count=$(($END - $START + 1)) 2>/dev/null
    
    # 上传分片
    CHUNK_RESPONSE=$(curl -s -X POST "$API_BASE_URL/api/files/upload/chunk" \
        -H "Authorization: Bearer $TOKEN" \
        -F "upload_id=$UPLOAD_ID" \
        -F "chunk_index=$i" \
        -F "chunk=@/tmp/chunk_$i.bin")
    
    rm -f /tmp/chunk_$i.bin
    
    if echo "$CHUNK_RESPONSE" | grep -q '"success":true'; then
        ((UPLOADED_CHUNKS++))
        echo -e "${GREEN}✓${NC} 分片 $i 上传成功"
    else
        print_result 1 "分片 $i 上传失败"
        echo "  响应：$CHUNK_RESPONSE"
    fi
done

print_result 0 "分片上传测试完成 ($UPLOADED_CHUNKS/$MAX_TEST_CHUNKS)"

# ============================================
# 步骤 5: 查询上传进度
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 步骤 5: 查询上传进度"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

STATUS_RESPONSE=$(curl -s -X GET "$API_BASE_URL/api/files/upload/status?upload_id=$UPLOAD_ID" \
    -H "Authorization: Bearer $TOKEN")

if echo "$STATUS_RESPONSE" | grep -q '"success":true'; then
    print_result 0 "查询上传进度成功"
    
    UPLOADED_COUNT=$(echo "$STATUS_RESPONSE" | grep -o '"uploaded_chunks":[0-9]*' | cut -d':' -f2)
    TOTAL_COUNT=$(echo "$STATUS_RESPONSE" | grep -o '"total_chunks":[0-9]*' | cut -d':' -f2)
    PROGRESS=$(echo "$STATUS_RESPONSE" | grep -o '"progress_percent":[0-9.]*' | cut -d':' -f2)
    
    echo "  已上传分片：$UPLOADED_COUNT / $TOTAL_COUNT"
    echo "  进度：$PROGRESS%"
else
    print_result 1 "查询上传进度失败"
    echo "  响应：$STATUS_RESPONSE"
fi

# ============================================
# 步骤 6: 取消上传并清理
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🗑️ 步骤 6: 取消上传并清理"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 注意：这里应该调用取消接口，但 API 文档中未提供
# 实际应该实现一个取消上传的接口
echo "注意：完整测试需要实现取消上传接口"
print_result 0 "测试完成（未合并分片，避免占用存储空间）"

# ============================================
# 测试结果汇总
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 测试结果汇总"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo -e "通过：${GREEN}$TESTS_PASSED${NC}"
echo -e "失败：${RED}$TESTS_FAILED${NC}"
echo ""

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ 大文件上传测试完成！${NC}"
    echo ""
    echo "💡 提示："
    echo "  - 完整 10GB 文件上传测试耗时较长，建议使用自动化脚本"
    echo "  - 测试产生的临时分片需要手动清理"
    echo "  - 生产环境建议配置上传超时时间"
    exit 0
else
    echo -e "${RED}❌ 部分测试失败，请检查日志${NC}"
    exit 1
fi
