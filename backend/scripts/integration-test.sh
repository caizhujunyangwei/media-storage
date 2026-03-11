#!/bin/bash
# 前后端联调测试脚本
# 用于验证前后端完整流程

set -e

echo "🧪 前后端联调测试"
echo "=================="
echo ""

# 配置
BASE_URL="${BASE_URL:-http://localhost:8080/api}"
TEST_USERNAME="test_user_$(date +%s)"
TEST_PASSWORD="Test123456!"
TOKEN=""
TEST_FILE_IDS=()

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 测试计数
TESTS_PASSED=0
TESTS_FAILED=0

# 打印结果
print_result() {
    local test_name=$1
    local result=$2
    
    if [ "$result" -eq 0 ]; then
        echo -e "${GREEN}✓${NC} $test_name"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}✗${NC} $test_name"
        ((TESTS_FAILED++))
    fi
}

# 清理函数
cleanup() {
    echo ""
    echo "🧹 开始清理测试数据..."
    
    # 删除测试文件
    for file_id in "${TEST_FILE_IDS[@]}"; do
        curl -s -X DELETE "$BASE_URL/files/$file_id" \
            -H "Authorization: Bearer $TOKEN" > /dev/null 2>&1 || true
    done
    
    # 删除测试用户
    if [ -n "$TOKEN" ]; then
        # 需要管理员权限，这里简化处理
        echo "测试用户需手动清理或使用 cleanup-test-data.sh"
    fi
    
    echo "清理完成"
}

# 捕获退出信号
trap cleanup EXIT

# 1. 健康检查
echo "1️⃣  健康检查"
echo "------------"
HEALTH_RESPONSE=$(curl -s -w "%{http_code}" "$BASE_URL/../health" -o /tmp/health_response.txt)
if [ "$HEALTH_RESPONSE" = "200" ]; then
    print_result "后端服务健康检查" 0
else
    print_result "后端服务健康检查" 1
    echo "错误：后端服务未启动或异常"
    exit 1
fi
echo ""

# 2. 用户注册/登录测试
echo "2️⃣  用户认证测试"
echo "----------------"

# 登录（使用默认 admin 账户）
LOGIN_RESPONSE=$(curl -s -X POST "$BASE_URL/auth/login" \
    -H "Content-Type: application/json" \
    -d "{\"username\":\"admin\",\"password\":\"admin123\"}")

TOKEN=$(echo "$LOGIN_RESPONSE" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)

if [ -n "$TOKEN" ] && [ "$TOKEN" != "null" ]; then
    print_result "用户登录" 0
else
    print_result "用户登录" 1
    echo "错误：无法获取 Token"
    echo "响应：$LOGIN_RESPONSE"
    exit 1
fi
echo ""

# 3. 小文件上传测试
echo "3️⃣  小文件上传测试"
echo "------------------"

# 创建测试文件
TEST_FILE="/tmp/test_small_$(date +%s).txt"
echo "这是测试文件内容 - $(date)" > "$TEST_FILE"

UPLOAD_RESPONSE=$(curl -s -X POST "$BASE_URL/files/upload" \
    -H "Authorization: Bearer $TOKEN" \
    -F "file=@$TEST_FILE")

FILE_ID=$(echo "$UPLOAD_RESPONSE" | grep -o '"id":[0-9]*' | cut -d':' -f2)

if [ -n "$FILE_ID" ] && [ "$FILE_ID" != "null" ]; then
    TEST_FILE_IDS+=("$FILE_ID")
    print_result "小文件上传" 0
    echo "文件 ID: $FILE_ID"
else
    print_result "小文件上传" 1
    echo "错误：上传失败"
    echo "响应：$UPLOAD_RESPONSE"
fi
rm -f "$TEST_FILE"
echo ""

# 4. 文件列表测试
echo "4️⃣  文件列表测试"
echo "----------------"

LIST_RESPONSE=$(curl -s "$BASE_URL/files" \
    -H "Authorization: Bearer $TOKEN")

if echo "$LIST_RESPONSE" | grep -q '"success":true'; then
    print_result "获取文件列表" 0
else
    print_result "获取文件列表" 1
    echo "错误：获取列表失败"
fi
echo ""

# 5. 文件预览测试（流式）
echo "5️⃣  文件预览测试"
echo "----------------"

if [ -n "$FILE_ID" ]; then
    PREVIEW_RESPONSE=$(curl -s -w "%{http_code}" "$BASE_URL/files/$FILE_ID/preview" \
        -H "Authorization: Bearer $TOKEN" \
        -o /tmp/preview_response.txt)
    
    if [ "$PREVIEW_RESPONSE" = "200" ] || [ "$PREVIEW_RESPONSE" = "206" ]; then
        print_result "文件流式预览" 0
    else
        print_result "文件流式预览" 1
        echo "HTTP 状态码：$PREVIEW_RESPONSE"
    fi
    
    # 测试 Range 请求
    RANGE_RESPONSE=$(curl -s -w "%{http_code}" "$BASE_URL/files/$FILE_ID/preview" \
        -H "Authorization: Bearer $TOKEN" \
        -H "Range: bytes=0-100" \
        -o /tmp/range_response.txt)
    
    if [ "$RANGE_RESPONSE" = "206" ]; then
        print_result "Range 请求支持" 0
    else
        print_result "Range 请求支持" 1
    fi
fi
echo ""

# 6. 文件下载测试
echo "6️⃣  文件下载测试"
echo "----------------"

if [ -n "$FILE_ID" ]; then
    DOWNLOAD_RESPONSE=$(curl -s -w "%{http_code}" "$BASE_URL/files/$FILE_ID/download" \
        -H "Authorization: Bearer $TOKEN" \
        -o /tmp/download_test.txt)
    
    if [ "$DOWNLOAD_RESPONSE" = "200" ]; then
        print_result "文件下载" 0
    else
        print_result "文件下载" 1
    fi
fi
echo ""

# 7. 分片上传测试
echo "7️⃣  分片上传测试"
echo "----------------"

# 创建较大的测试文件（100MB）
LARGE_FILE="/tmp/test_large_$(date +%s).bin"
dd if=/dev/urandom of="$LARGE_FILE" bs=1M count=100 2>/dev/null

# 初始化分片上传
INIT_RESPONSE=$(curl -s -X POST "$BASE_URL/files/upload/init" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"filename\":\"large_test.bin\",\"file_size\":104857600,\"mime_type\":\"application/octet-stream\",\"chunk_count\":10}")

UPLOAD_ID=$(echo "$INIT_RESPONSE" | grep -o '"upload_id":"[^"]*"' | cut -d'"' -f4)

if [ -n "$UPLOAD_ID" ]; then
    print_result "分片上传初始化" 0
    
    # 上传第一个分片
    CHUNK_FILE="/tmp/chunk_0"
    dd if="$LARGE_FILE" of="$CHUNK_FILE" bs=10M count=1 2>/dev/null
    
    CHUNK_RESPONSE=$(curl -s -X POST "$BASE_URL/files/upload/chunk" \
        -H "Authorization: Bearer $TOKEN" \
        -F "upload_id=$UPLOAD_ID" \
        -F "chunk_index=0" \
        -F "chunk=@$CHUNK_FILE")
    
    if echo "$CHUNK_RESPONSE" | grep -q '"success":true'; then
        print_result "分片上传" 0
    else
        print_result "分片上传" 1
    fi
    
    rm -f "$CHUNK_FILE"
    
    # 查询上传进度
    STATUS_RESPONSE=$(curl -s "$BASE_URL/files/upload/status?upload_id=$UPLOAD_ID" \
        -H "Authorization: Bearer $TOKEN")
    
    if echo "$STATUS_RESPONSE" | grep -q '"success":true'; then
        print_result "上传进度查询" 0
    else
        print_result "上传进度查询" 1
    fi
    
    # 注意：这里只上传了一个分片，不执行合并
    echo "提示：分片上传测试未完成合并（仅测试流程）"
else
    print_result "分片上传初始化" 1
fi

rm -f "$LARGE_FILE"
echo ""

# 8. 存储状态测试
echo "8️⃣  存储状态测试"
echo "----------------"

STORAGE_RESPONSE=$(curl -s "$BASE_URL/storage/status" \
    -H "Authorization: Bearer $TOKEN")

if echo "$STORAGE_RESPONSE" | grep -q '"success":true'; then
    print_result "存储状态查询" 0
    
    # 解析并显示存储信息
    TOTAL=$(echo "$STORAGE_RESPONSE" | grep -o '"total_space_gb":[0-9]*' | cut -d':' -f2)
    USED=$(echo "$STORAGE_RESPONSE" | grep -o '"used_space_gb":[0-9]*' | cut -d':' -f2)
    echo "存储信息：总计 ${TOTAL}GB, 已用 ${USED}GB"
else
    print_result "存储状态查询" 1
fi
echo ""

# 9. 批量删除测试
echo "9️⃣  批量删除测试"
echo "----------------"

if [ ${#TEST_FILE_IDS[@]} -gt 0 ]; then
    IDS_JSON=$(printf '%s\n' "${TEST_FILE_IDS[@]}" | jq -s '.')
    
    BATCH_DELETE_RESPONSE=$(curl -s -X POST "$BASE_URL/files/batch-delete" \
        -H "Authorization: Bearer $TOKEN" \
        -H "Content-Type: application/json" \
        -d "{\"ids\":$IDS_JSON}")
    
    if echo "$BATCH_DELETE_RESPONSE" | grep -q '"success":true'; then
        print_result "批量删除" 0
        TEST_FILE_IDS=() # 清空已删除
    else
        print_result "批量删除" 1
    fi
else
    echo "跳过：无测试文件"
fi
echo ""

# 测试结果汇总
echo "=================="
echo "📊 测试结果汇总"
echo "=================="
echo -e "${GREEN}通过：$TESTS_PASSED${NC}"
echo -e "${RED}失败：$TESTS_FAILED${NC}"
echo ""

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}✅ 所有测试通过！${NC}"
    exit 0
else
    echo -e "${RED}❌ 部分测试失败${NC}"
    exit 1
fi
