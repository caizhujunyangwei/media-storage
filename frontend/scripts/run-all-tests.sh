#!/bin/bash

set -e

echo "🧪 媒体存储系统 - 完整测试套件"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 配置
API_BASE_URL="${API_BASE_URL:-http://localhost:8080}"
FRONTEND_URL="${FRONTEND_URL:-http://localhost:3000}"
RUN_ALL="${RUN_ALL:-false}"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 测试统计
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
SKIPPED_TESTS=0

print_header() {
    echo ""
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

print_result() {
    ((TOTAL_TESTS++))
    if [ $1 -eq 0 ]; then
        echo -e "${GREEN}✓${NC} $2"
        ((PASSED_TESTS++))
        return 0
    else
        echo -e "${RED}✗${NC} $2"
        ((FAILED_TESTS++))
        return 1
    fi
}

show_usage() {
    echo "用法：./scripts/run-all-tests.sh [选项]"
    echo ""
    echo "选项:"
    echo "  --unit          只运行单元测试"
    echo "  --integration   只运行联调测试"
    echo "  --large-file    只运行大文件测试"
    echo "  --concurrency   只运行并发测试"
    echo "  --cleanup       只运行清理验证"
    echo "  --all           运行所有测试（默认）"
    echo "  --help          显示帮助信息"
    echo ""
    echo "环境变量:"
    echo "  API_BASE_URL    后端 API 地址 (默认：http://localhost:8080)"
    echo "  FRONTEND_URL    前端地址 (默认：http://localhost:3000)"
    echo "  RUN_ALL         是否运行所有测试 (默认：false)"
}

# 解析参数
while [[ $# -gt 0 ]]; do
    case $1 in
        --unit)
            RUN_UNIT=true
            shift
            ;;
        --integration)
            RUN_INTEGRATION=true
            shift
            ;;
        --large-file)
            RUN_LARGE_FILE=true
            shift
            ;;
        --concurrency)
            RUN_CONCURRENCY=true
            shift
            ;;
        --cleanup)
            RUN_CLEANUP=true
            shift
            ;;
        --all)
            RUN_ALL=true
            shift
            ;;
        --help)
            show_usage
            exit 0
            ;;
        *)
            echo "未知选项：$1"
            show_usage
            exit 1
            ;;
    esac
done

# 如果没有指定任何测试类型，运行所有测试
if [ -z "$RUN_UNIT" ] && [ -z "$RUN_INTEGRATION" ] && [ -z "$RUN_LARGE_FILE" ] && \
   [ -z "$RUN_CONCURRENCY" ] && [ -z "$RUN_CLEANUP" ]; then
    RUN_ALL=true
fi

echo "📋 测试配置:"
echo "  API 地址：$API_BASE_URL"
echo "  前端地址：$FRONTEND_URL"
echo "  测试模式：${RUN_ALL:-部分测试}"
echo ""

# ============================================
# 单元测试
# ============================================
if [ "$RUN_ALL" = true ] || [ "$RUN_UNIT" = true ]; then
    print_header "📝 阶段 1: 单元测试"
    
    if npm run test:unit 2>&1 | tail -20; then
        print_result 0 "单元测试通过"
    else
        print_result 1 "单元测试失败"
    fi
fi

# ============================================
# 联调测试
# ============================================
if [ "$RUN_ALL" = true ] || [ "$RUN_INTEGRATION" = true ]; then
    print_header "🔗 阶段 2: 前后端联调测试"
    
    # 检查服务是否运行
    if ! curl -f -s "$API_BASE_URL/health" > /dev/null 2>&1; then
        echo -e "${YELLOW}⚠️  后端服务未运行，跳过联调测试${NC}"
        echo "   启动后端：docker-compose up -d backend"
        ((SKIPPED_TESTS++))
        ((TOTAL_TESTS++))
    else
        if bash scripts/integration-test.sh 2>&1 | tail -30; then
            print_result 0 "联调测试通过"
        else
            print_result 1 "联调测试失败"
        fi
    fi
fi

# ============================================
# 大文件测试
# ============================================
if [ "$RUN_ALL" = true ] || [ "$RUN_LARGE_FILE" = true ]; then
    print_header "💾 阶段 3: 大文件上传测试"
    
    if ! curl -f -s "$API_BASE_URL/health" > /dev/null 2>&1; then
        echo -e "${YELLOW}⚠️  后端服务未运行，跳过大文件测试${NC}"
        ((SKIPPED_TESTS++))
        ((TOTAL_TESTS++))
    else
        echo -e "${YELLOW}⚠️  大文件测试耗时较长，是否继续？(y/n)${NC}"
        read -r response
        if [[ "$response" =~ ^[Yy]$ ]]; then
            if bash scripts/large-file-test.sh 2>&1 | tail -30; then
                print_result 0 "大文件测试通过"
            else
                print_result 1 "大文件测试失败"
            fi
        else
            echo -e "${YELLOW}⊘ 跳过大文件测试${NC}"
            ((SKIPPED_TESTS++))
            ((TOTAL_TESTS++))
        fi
    fi
fi

# ============================================
# 并发测试
# ============================================
if [ "$RUN_ALL" = true ] || [ "$RUN_CONCURRENCY" = true ]; then
    print_header "⚡ 阶段 4: 高并发上传测试"
    
    if ! curl -f -s "$API_BASE_URL/health" > /dev/null 2>&1; then
        echo -e "${YELLOW}⚠️  后端服务未运行，跳过并发测试${NC}"
        ((SKIPPED_TESTS++))
        ((TOTAL_TESTS++))
    else
        echo -e "${YELLOW}⚠️  并发测试会创建大量文件，是否继续？(y/n)${NC}"
        read -r response
        if [[ "$response" =~ ^[Yy]$ ]]; then
            if bash scripts/concurrency-test.sh 2>&1 | tail -30; then
                print_result 0 "并发测试通过"
            else
                print_result 1 "并发测试失败"
            fi
        else
            echo -e "${YELLOW}⊘ 跳过并发测试${NC}"
            ((SKIPPED_TESTS++))
            ((TOTAL_TESTS++))
        fi
    fi
fi

# ============================================
# 清理验证
# ============================================
if [ "$RUN_ALL" = true ] || [ "$RUN_CLEANUP" = true ]; then
    print_header "🧹 阶段 5: 清理和验证"
    
    echo "是否执行清理操作？(y/n)"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        if bash scripts/cleanup-test-data.sh 2>&1 | tail -30; then
            print_result 0 "清理操作完成"
        else
            print_result 1 "清理操作失败"
        fi
        
        if bash scripts/cleanup-verify.sh 2>&1 | tail -30; then
            print_result 0 "验证报告生成完成"
        else
            print_result 1 "验证报告生成失败"
        fi
    else
        echo -e "${YELLOW}⊘ 跳过清理操作${NC}"
        ((SKIPPED_TESTS++))
        ((TOTAL_TESTS++))
    fi
fi

# ============================================
# 测试结果汇总
# ============================================
print_header "📊 测试结果汇总"

echo ""
echo "测试统计:"
echo -e "  总计：${BLUE}$TOTAL_TESTS${NC}"
echo -e "  通过：${GREEN}$PASSED_TESTS${NC}"
echo -e "  失败：${RED}$FAILED_TESTS${NC}"
echo -e "  跳过：${YELLOW}$SKIPPED_TESTS${NC}"
echo ""

SUCCESS_RATE=0
if [ $TOTAL_TESTS -gt 0 ]; then
    SUCCESS_RATE=$(echo "scale=2; $PASSED_TESTS * 100 / $TOTAL_TESTS" | bc)
fi

echo "成功率：${SUCCESS_RATE}%"
echo ""

if [ $FAILED_TESTS -eq 0 ]; then
    echo -e "${GREEN}✅ 所有测试通过！${NC}"
    exit 0
else
    echo -e "${RED}❌ 部分测试失败${NC}"
    exit 1
fi
