#!/bin/bash
# 高并发联调测试脚本
# 测试 100+ 并发上传请求

set -e

echo "🧪 高并发联调测试 (100+ 并发)"
echo "============================"
echo ""

# 配置
BASE_URL="${BASE_URL:-http://localhost:8080/api}"
CONCURRENT_REQUESTS=${CONCURRENT_REQUESTS:-100}
TOKEN=""

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 临时文件
TEMP_DIR="/tmp/concurrent_test_$$"
mkdir -p "$TEMP_DIR"

# 清理函数
cleanup() {
    echo ""
    echo "🧹 清理临时文件..."
    rm -rf "$TEMP_DIR" 2>/dev/null || true
    echo "清理完成"
}

trap cleanup EXIT

# 1. 登录获取 Token
echo "1️⃣  获取认证 Token"
echo "------------------"

LOGIN_RESPONSE=$(curl -s -X POST "$BASE_URL/auth/login" \
    -H "Content-Type: application/json" \
    -d "{\"username\":\"admin\",\"password\":\"admin123\"}")

TOKEN=$(echo "$LOGIN_RESPONSE" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)

if [ -z "$TOKEN" ] || [ "$TOKEN" = "null" ]; then
    echo -e "${RED}✗ 登录失败${NC}"
    exit 1
fi

echo -e "${GREEN}✓ 登录成功${NC}"
echo ""

# 2. 准备测试文件
echo "2️⃣  准备测试文件"
echo "----------------"

echo "创建 $CONCURRENT_REQUESTS 个测试文件..."
for i in $(seq 1 $CONCURRENT_REQUESTS); do
    echo "并发测试文件 $i - $(date +%s%N)" > "$TEMP_DIR/test_$i.txt"
done

echo -e "${GREEN}✓ 文件准备完成${NC}"
echo ""

# 3. 并发上传测试
echo "3️⃣  并发上传测试 ($CONCURRENT_REQUESTS 并发)"
echo "--------------------------------------------"

START_TIME=$(date +%s.%N)
SUCCESS_COUNT=0
FAIL_COUNT=0

# 使用后台进程并发上传
for i in $(seq 1 $CONCURRENT_REQUESTS); do
    (
        RESPONSE=$(curl -s -w "\n%{http_code}" -X POST "$BASE_URL/files/upload" \
            -H "Authorization: Bearer $TOKEN" \
            -F "file=@$TEMP_DIR/test_$i.txt" 2>/dev/null)
        
        HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
        
        if [ "$HTTP_CODE" = "200" ]; then
            echo "SUCCESS" > "$TEMP_DIR/result_$i"
        else
            echo "FAIL" > "$TEMP_DIR/result_$i"
        fi
    ) &
done

# 等待所有任务完成
wait

END_TIME=$(date +%s.%N)
DURATION=$(echo "$END_TIME - $START_TIME" | bc)

# 统计结果
for i in $(seq 1 $CONCURRENT_REQUESTS); do
    if [ -f "$TEMP_DIR/result_$i" ]; then
        RESULT=$(cat "$TEMP_DIR/result_$i")
        if [ "$RESULT" = "SUCCESS" ]; then
            ((SUCCESS_COUNT++))
        else
            ((FAIL_COUNT++))
        fi
    else
        ((FAIL_COUNT++))
    fi
done

echo ""
echo "⏱️  总耗时：${DURATION}s"
echo "✅ 成功：$SUCCESS_COUNT"
echo "❌ 失败：$FAIL_COUNT"
echo ""

# 计算成功率
SUCCESS_RATE=$((SUCCESS_COUNT * 100 / CONCURRENT_REQUESTS))
echo "成功率：${SUCCESS_RATE}%"
echo ""

# 4. 性能指标
echo "4️⃣  性能指标"
echo "------------"

RPS=$(echo "scale=2; $CONCURRENT_REQUESTS / $DURATION" | bc)
echo "平均 RPS: $RPS 请求/秒"
echo ""

# 5. 系统稳定性检查
echo "5️⃣  系统稳定性检查"
echo "------------------"

# 检查服务是否仍然响应
HEALTH_CHECK=$(curl -s -w "%{http_code}" "$BASE_URL/../health" -o /dev/null)
if [ "$HEALTH_CHECK" = "200" ]; then
    echo -e "${GREEN}✓ 服务仍然健康${NC}"
else
    echo -e "${RED}✗ 服务可能已崩溃${NC}"
fi

# 检查存储状态
STORAGE_RESPONSE=$(curl -s "$BASE_URL/storage/status" \
    -H "Authorization: Bearer $TOKEN")

if echo "$STORAGE_RESPONSE" | grep -q '"success":true'; then
    echo -e "${GREEN}✓ 存储服务正常${NC}"
    
    FILE_COUNT=$(echo "$STORAGE_RESPONSE" | grep -o '"file_count":[0-9]*' | cut -d':' -f2)
    echo "当前文件数：$FILE_COUNT"
else
    echo -e "${YELLOW}⚠ 存储状态查询失败${NC}"
fi
echo ""

# 6. 清理测试数据
echo "6️⃣  清理测试数据"
echo "----------------"

# 获取刚上传的文件列表
FILES_RESPONSE=$(curl -s "$BASE_URL/files?limit=100" \
    -H "Authorization: Bearer $TOKEN")

# 这里简化处理，实际应该解析 JSON 并删除测试文件
echo "提示：请使用 cleanup-test-data.sh 清理测试文件"
echo ""

# 测试结果
echo "============================"
echo "📊 高并发测试结果"
echo "============================"

if [ $SUCCESS_RATE -ge 95 ]; then
    echo -e "${GREEN}✅ 高并发测试通过！${NC}"
    echo "成功率 >= 95%，系统稳定"
elif [ $SUCCESS_RATE -ge 80 ]; then
    echo -e "${YELLOW}⚠ 高并发测试基本通过${NC}"
    echo "成功率 >= 80%，建议优化"
else
    echo -e "${RED}❌ 高并发测试失败${NC}"
    echo "成功率 < 80%，需要优化"
fi

echo ""
echo "并发数：$CONCURRENT_REQUESTS"
echo "成功：$SUCCESS_COUNT"
echo "失败：$FAIL_COUNT"
echo "耗时：${DURATION}s"
echo "RPS: $RPS"
