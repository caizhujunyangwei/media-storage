#!/bin/bash

set -e

echo "🧪 开始前后端联调测试..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 配置
API_BASE_URL="${API_BASE_URL:-http://localhost:8080}"
FRONTEND_URL="${FRONTEND_URL:-http://localhost:3000}"
TEST_USERNAME="test_user_$(date +%s)"
TEST_PASSWORD="Test123456!"
TEST_FILE_SMALL="test-small.txt"
TEST_FILE_LARGE="test-large.bin"
STORAGE_PATH="${STORAGE_PATH:-/data/media-storage}"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 测试计数
TESTS_PASSED=0
TESTS_FAILED=0

# 打印测试结果
print_result() {
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✓${NC} $2"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}✗${NC} $2"
        ((TESTS_FAILED++))
    fi
}

# 清理函数
cleanup() {
    echo ""
    echo "🧹 开始清理测试数据..."
    
    # 删除测试文件
    rm -f "$TEST_FILE_SMALL" "$TEST_FILE_LARGE" 2>/dev/null || true
    
    echo "✓ 本地测试文件已清理"
}

# 捕获退出信号
trap cleanup EXIT

echo ""
echo "📋 测试配置:"
echo "  API 地址：$API_BASE_URL"
echo "  前端地址：$FRONTEND_URL"
echo "  测试用户：$TEST_USERNAME"
echo "  存储路径：$STORAGE_PATH"
echo ""

# ============================================
# 测试 1: 检查服务状态
# ============================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📡 测试 1: 检查服务状态"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 检查后端服务
if curl -f -s "$API_BASE_URL/health" > /dev/null 2>&1; then
    print_result 0 "后端服务运行正常"
else
    print_result 1 "后端服务未运行"
    echo "请确保后端服务已启动：docker-compose up -d backend"
    exit 1
fi

# 检查前端服务
if curl -f -s "$FRONTEND_URL" > /dev/null 2>&1; then
    print_result 0 "前端服务运行正常"
else
    print_result 1 "前端服务未运行"
    echo "请确保前端服务已启动：docker-compose up -d frontend"
    exit 1
fi

# ============================================
# 测试 2: 用户注册和登录
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "👤 测试 2: 用户认证测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 登录测试（假设使用默认管理员账户）
echo "尝试使用默认账户登录..."
LOGIN_RESPONSE=$(curl -s -X POST "$API_BASE_URL/api/auth/login" \
    -H "Content-Type: application/json" \
    -d '{"username":"admin","password":"admin123"}')

if echo "$LOGIN_RESPONSE" | grep -q '"success":true'; then
    print_result 0 "用户登录成功"
    TOKEN=$(echo "$LOGIN_RESPONSE" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
    echo "  Token: ${TOKEN:0:50}..."
else
    print_result 1 "用户登录失败"
    echo "  响应：$LOGIN_RESPONSE"
    # 继续测试，可能后端未初始化
fi

# ============================================
# 测试 3: 小文件上传测试
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📁 测试 3: 小文件上传测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 创建测试文件 (1MB)
echo "创建 1MB 测试文件..."
dd if=/dev/urandom of="$TEST_FILE_SMALL" bs=1M count=1 2>/dev/null
print_result 0 "测试文件创建成功 ($TEST_FILE_SMALL)"

# 上传文件
if [ -n "$TOKEN" ]; then
    UPLOAD_RESPONSE=$(curl -s -X POST "$API_BASE_URL/api/files/upload" \
        -H "Authorization: Bearer $TOKEN" \
        -F "file=@$TEST_FILE_SMALL")
    
    if echo "$UPLOAD_RESPONSE" | grep -q '"success":true'; then
        print_result 0 "小文件上传成功"
        FILE_ID=$(echo "$UPLOAD_RESPONSE" | grep -o '"id":[0-9]*' | cut -d':' -f2)
        echo "  文件 ID: $FILE_ID"
        
        # 保存文件 ID 用于后续测试
        echo "$FILE_ID" > /tmp/test_file_id.txt
    else
        print_result 1 "小文件上传失败"
        echo "  响应：$UPLOAD_RESPONSE"
    fi
else
    print_result 1 "跳过上传测试（未获取到 Token）"
fi

# ============================================
# 测试 4: 文件列表查询
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📋 测试 4: 文件列表查询测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -n "$TOKEN" ]; then
    LIST_RESPONSE=$(curl -s -X GET "$API_BASE_URL/api/files?page=1&limit=10" \
        -H "Authorization: Bearer $TOKEN")
    
    if echo "$LIST_RESPONSE" | grep -q '"success":true'; then
        print_result 0 "文件列表查询成功"
        FILE_COUNT=$(echo "$LIST_RESPONSE" | grep -o '"total":[0-9]*' | cut -d':' -f2)
        echo "  文件总数：$FILE_COUNT"
    else
        print_result 1 "文件列表查询失败"
        echo "  响应：$LIST_RESPONSE"
    fi
else
    print_result 1 "跳过查询测试（未获取到 Token）"
fi

# ============================================
# 测试 5: 文件预览测试
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "👁️ 测试 5: 文件预览测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f /tmp/test_file_id.txt ]; then
    FILE_ID=$(cat /tmp/test_file_id.txt)
    
    # 测试预览接口（Range 请求）
    PREVIEW_RESPONSE=$(curl -s -w "\n%{http_code}" -X GET "$API_BASE_URL/api/files/$FILE_ID/preview" \
        -H "Authorization: Bearer $TOKEN" \
        -H "Range: bytes=0-1024" \
        -o /tmp/preview_test.bin)
    
    HTTP_CODE=$(echo "$PREVIEW_RESPONSE" | tail -n1)
    
    if [ "$HTTP_CODE" = "206" ] || [ "$HTTP_CODE" = "200" ]; then
        print_result 0 "文件预览成功 (HTTP $HTTP_CODE)"
        echo "  预览数据大小：$(wc -c < /tmp/preview_test.bin) bytes"
    else
        print_result 1 "文件预览失败 (HTTP $HTTP_CODE)"
    fi
    
    rm -f /tmp/preview_test.bin
else
    print_result 1 "跳过预览测试（无测试文件）"
fi

# ============================================
# 测试 6: 文件下载测试
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "⬇️ 测试 6: 文件下载测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f /tmp/test_file_id.txt ]; then
    FILE_ID=$(cat /tmp/test_file_id.txt)
    
    # 测试下载接口
    DOWNLOAD_RESPONSE=$(curl -s -w "\n%{http_code}" -X GET "$API_BASE_URL/api/files/$FILE_ID/download" \
        -H "Authorization: Bearer $TOKEN" \
        -o /tmp/download_test.bin)
    
    HTTP_CODE=$(echo "$DOWNLOAD_RESPONSE" | tail -n1)
    
    if [ "$HTTP_CODE" = "206" ] || [ "$HTTP_CODE" = "200" ]; then
        print_result 0 "文件下载成功 (HTTP $HTTP_CODE)"
        echo "  下载数据大小：$(wc -c < /tmp/download_test.bin) bytes"
        
        # 验证文件完整性
        ORIGINAL_MD5=$(md5sum "$TEST_FILE_SMALL" | cut -d' ' -f1)
        DOWNLOADED_MD5=$(md5sum /tmp/download_test.bin | cut -d' ' -f1)
        
        if [ "$ORIGINAL_MD5" = "$DOWNLOADED_MD5" ]; then
            print_result 0 "文件完整性验证通过 (MD5: ${ORIGINAL_MD5:0:16}...)"
        else
            print_result 1 "文件完整性验证失败"
            echo "  原始 MD5: $ORIGINAL_MD5"
            echo "  下载 MD5: $DOWNLOADED_MD5"
        fi
    else
        print_result 1 "文件下载失败 (HTTP $HTTP_CODE)"
    fi
    
    rm -f /tmp/download_test.bin
else
    print_result 1 "跳过下载测试（无测试文件）"
fi

# ============================================
# 测试 7: 存储状态查询
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 测试 7: 存储状态查询"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -n "$TOKEN" ]; then
    STORAGE_RESPONSE=$(curl -s -X GET "$API_BASE_URL/api/storage/status" \
        -H "Authorization: Bearer $TOKEN")
    
    if echo "$STORAGE_RESPONSE" | grep -q '"success":true'; then
        print_result 0 "存储状态查询成功"
        
        # 提取存储信息
        TOTAL_SPACE=$(echo "$STORAGE_RESPONSE" | grep -o '"total_space_gb":[0-9.]*' | cut -d':' -f2)
        USED_SPACE=$(echo "$STORAGE_RESPONSE" | grep -o '"used_space_gb":[0-9.]*' | cut -d':' -f2)
        USAGE_PERCENT=$(echo "$STORAGE_RESPONSE" | grep -o '"usage_percent":[0-9.]*' | cut -d':' -f2)
        
        echo "  总容量：${TOTAL_SPACE} GB"
        echo "  已使用：${USED_SPACE} GB"
        echo "  使用率：${USAGE_PERCENT}%"
    else
        print_result 1 "存储状态查询失败"
        echo "  响应：$STORAGE_RESPONSE"
    fi
else
    print_result 1 "跳过存储状态测试（未获取到 Token）"
fi

# ============================================
# 测试 8: 文件删除测试
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🗑️ 测试 8: 文件删除测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -f /tmp/test_file_id.txt ]; then
    FILE_ID=$(cat /tmp/test_file_id.txt)
    
    DELETE_RESPONSE=$(curl -s -X DELETE "$API_BASE_URL/api/files/$FILE_ID" \
        -H "Authorization: Bearer $TOKEN")
    
    if echo "$DELETE_RESPONSE" | grep -q '"success":true'; then
        print_result 0 "文件删除成功"
    else
        print_result 1 "文件删除失败"
        echo "  响应：$DELETE_RESPONSE"
    fi
    
    rm -f /tmp/test_file_id.txt
else
    print_result 1 "跳过删除测试（无测试文件）"
fi

# ============================================
# 测试 9: 批量删除测试
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🗑️ 测试 9: 批量删除测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -n "$TOKEN" ]; then
    # 先获取文件列表
    LIST_RESPONSE=$(curl -s -X GET "$API_BASE_URL/api/files?page=1&limit=5" \
        -H "Authorization: Bearer $TOKEN")
    
    # 提取文件 IDs（简化处理，实际应该用 jq）
    FILE_IDS=$(echo "$LIST_RESPONSE" | grep -o '"id":[0-9]*' | head -3 | cut -d':' -f2 | tr '\n' ',' | sed 's/,$//')
    
    if [ -n "$FILE_IDS" ]; then
        BATCH_DELETE_RESPONSE=$(curl -s -X POST "$API_BASE_URL/api/files/batch-delete" \
            -H "Authorization: Bearer $TOKEN" \
            -H "Content-Type: application/json" \
            -d "{\"ids\":[$FILE_IDS]}")
        
        if echo "$BATCH_DELETE_RESPONSE" | grep -q '"success":true'; then
            print_result 0 "批量删除成功"
            DELETED_COUNT=$(echo "$BATCH_DELETE_RESPONSE" | grep -o '"deleted":[0-9]*' | cut -d':' -f2)
            echo "  删除数量：$DELETED_COUNT"
        else
            print_result 1 "批量删除失败"
            echo "  响应：$BATCH_DELETE_RESPONSE"
        fi
    else
        print_result 0 "跳过批量删除（无文件可删除）"
    fi
else
    print_result 1 "跳过批量删除测试（未获取到 Token）"
fi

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
    echo -e "${GREEN}✅ 所有联调测试通过！${NC}"
    exit 0
else
    echo -e "${RED}❌ 部分测试失败，请检查日志${NC}"
    exit 1
fi
