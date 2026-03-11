#!/bin/bash

set -e

echo "🧪 高并发上传联调测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 配置
API_BASE_URL="${API_BASE_URL:-http://localhost:8080}"
TEST_USERNAME="admin"
TEST_PASSWORD="admin123"
CONCURRENT_UPLOADS="${CONCURRENT_UPLOADS:-100}"  # 并发数
TEST_FILE_SIZE_KB=100  # 每个文件 100KB

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 测试计数
TESTS_PASSED=0
TESTS_FAILED=0
SUCCESSFUL_UPLOADS=0
FAILED_UPLOADS=0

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
    rm -f /tmp/test_concurrent_*.bin 2>/dev/null || true
    rm -f /tmp/upload_result_*.txt 2>/dev/null || true
    echo "✓ 清理完成"
}

trap cleanup EXIT

echo ""
echo "📋 测试配置:"
echo "  API 地址：$API_BASE_URL"
echo "  并发上传数：$CONCURRENT_UPLOADS"
echo "  单个文件大小：${TEST_FILE_SIZE_KB}KB"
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
else
    print_result 1 "登录失败"
    exit 1
fi

# ============================================
# 步骤 2: 创建测试文件
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📁 步骤 2: 创建 $CONCURRENT_UPLOADS 个测试文件"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

START_TIME=$(date +%s)

for i in $(seq 1 $CONCURRENT_UPLOADS); do
    dd if=/dev/urandom of=/tmp/test_concurrent_$i.bin bs=1K count=$TEST_FILE_SIZE_KB 2>/dev/null
done

END_TIME=$(date +%s)
CREATION_TIME=$((END_TIME - START_TIME))

print_result 0 "创建 $CONCURRENT_UPLOADS 个测试文件完成"
echo "  创建时间：${CREATION_TIME}秒"

# ============================================
# 步骤 3: 并发上传测试
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📤 步骤 3: 并发上传测试"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

echo "开始并发上传 $CONCURRENT_UPLOADS 个文件..."
START_TIME=$(date +%s)

# 使用后台进程并发上传
for i in $(seq 1 $CONCURRENT_UPLOADS); do
    (
        RESULT=$(curl -s -w "\n%{http_code}" -X POST "$API_BASE_URL/api/files/upload" \
            -H "Authorization: Bearer $TOKEN" \
            -F "file=@/tmp/test_concurrent_$i.bin" \
            -o /tmp/upload_result_$i.txt)
        
        HTTP_CODE=$(echo "$RESULT" | tail -n1)
        
        if [ "$HTTP_CODE" = "200" ]; then
            echo "SUCCESS" > /tmp/upload_status_$i.txt
        else
            echo "FAILED" > /tmp/upload_status_$i.txt
        fi
    ) &
done

# 等待所有上传完成
wait

END_TIME=$(date +%s)
UPLOAD_TIME=$((END_TIME - START_TIME))

# 统计结果
for i in $(seq 1 $CONCURRENT_UPLOADS); do
    if [ -f /tmp/upload_status_$i.txt ]; then
        STATUS=$(cat /tmp/upload_status_$i.txt)
        if [ "$STATUS" = "SUCCESS" ]; then
            ((SUCCESSFUL_UPLOADS++))
        else
            ((FAILED_UPLOADS++))
        fi
    fi
done

echo ""
echo "上传完成统计:"
echo "  总文件数：$CONCURRENT_UPLOADS"
echo -e "  成功：${GREEN}$SUCCESSFUL_UPLOADS${NC}"
echo -e "  失败：${RED}$FAILED_UPLOADS${NC}"
echo "  总耗时：${UPLOAD_TIME}秒"
echo "  平均速度：$(echo "scale=2; $CONCURRENT_UPLOADS * $TEST_FILE_SIZE_KB / 1024 / $UPLOAD_TIME" | bc) MB/s"

# 计算成功率
SUCCESS_RATE=$(echo "scale=2; $SUCCESSFUL_UPLOADS * 100 / $CONCURRENT_UPLOADS" | bc)

if [ $(echo "$SUCCESS_RATE >= 95" | bc) -eq 1 ]; then
    print_result 0 "并发上传测试成功 (成功率：${SUCCESS_RATE}%)"
else
    print_result 1 "并发上传测试失败 (成功率：${SUCCESS_RATE}%)"
fi

# ============================================
# 步骤 4: 系统稳定性检查
# ============================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🏥 步骤 4: 系统稳定性检查"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 检查后端服务是否仍然响应
HEALTH_RESPONSE=$(curl -s -w "\n%{http_code}" "$API_BASE_URL/health" -o /dev/null)
HTTP_CODE=$(echo "$HEALTH_RESPONSE" | tail -n1)

if [ "$HTTP_CODE" = "200" ]; then
    print_result 0 "后端服务健康检查通过"
else
    print_result 1 "后端服务健康检查失败 (HTTP $HTTP_CODE)"
fi

# 检查文件列表接口响应时间
START_TIME=$(date +%s%N)
LIST_RESPONSE=$(curl -s -X GET "$API_BASE_URL/api/files?page=1&limit=10" \
    -H "Authorization: Bearer $TOKEN" -o /dev/null -w "%{http_code}")
END_TIME=$(date +%s%N)

RESPONSE_TIME=$(( (END_TIME - START_TIME) / 1000000 ))  # 转换为毫秒

if [ "$LIST_RESPONSE" = "200" ]; then
    print_result 0 "文件列表接口响应正常 (${RESPONSE_TIME}ms)"
    
    if [ $RESPONSE_TIME -lt 1000 ]; then
        echo -e "  ${GREEN}响应时间优秀${NC}"
    elif [ $RESPONSE_TIME -lt 3000 ]; then
        echo -e "  ${YELLOW}响应时间正常${NC}"
    else
        echo -e "  ${RED}响应时间较慢${NC}"
    fi
else
    print_result 1 "文件列表接口响应失败"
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
echo "📈 性能指标:"
echo "  并发数：$CONCURRENT_UPLOADS"
echo "  成功率：${SUCCESS_RATE}%"
echo "  吞吐量：$(echo "scale=2; $CONCURRENT_UPLOADS / $UPLOAD_TIME" | bc) 文件/秒"
echo "  平均响应时间：${RESPONSE_TIME}ms"
echo ""

if [ $TESTS_FAILED -eq 0 ] && [ $(echo "$SUCCESS_RATE >= 95" | bc) -eq 1 ]; then
    echo -e "${GREEN}✅ 高并发测试通过！${NC}"
    exit 0
else
    echo -e "${RED}❌ 高并发测试未通过${NC}"
    exit 1
fi
