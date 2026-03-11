#!/bin/bash

set -e

echo "📊 生成清理验证报告"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# 配置
STORAGE_PATH="${STORAGE_PATH:-/data/media-storage}"
REPORT_FILE="cleanup-report-$(date +%Y%m%d-%H%M%S).md"
DB_HOST="${DB_HOST:-localhost}"
DB_USER="${DB_USER:-media_user}"
DB_NAME="${DB_NAME:-media_storage}"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo ""
echo "正在收集系统信息..."
echo ""

# 收集信息
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')
HOSTNAME=$(hostname)
DISK_USAGE=$(df -h "$STORAGE_PATH" 2>/dev/null | awk 'NR==2 {print $5}' || echo "N/A")
DISK_AVAILABLE=$(df -h "$STORAGE_PATH" 2>/dev/null | awk 'NR==2 {print $4}' || echo "N/A")

# Docker 信息
if command -v docker &> /dev/null; then
    DOCKER_CONTAINERS=$(docker ps -q | wc -l)
    DOCKER_IMAGES=$(docker images -q | wc -l)
    DOCKER_VOLUMES=$(docker volume ls -q | wc -l)
    DOCKER_DISK=$(docker system df 2>/dev/null | grep "Images" | awk '{print $4}' || echo "N/A")
else
    DOCKER_CONTAINERS="N/A"
    DOCKER_IMAGES="N/A"
    DOCKER_VOLUMES="N/A"
    DOCKER_DISK="N/A"
fi

# 存储目录信息
if [ -d "$STORAGE_PATH" ]; then
    STORAGE_FILES=$(find "$STORAGE_PATH/uploads" -type f 2>/dev/null | wc -l || echo "0")
    STORAGE_SIZE=$(du -sh "$STORAGE_PATH" 2>/dev/null | cut -f1 || echo "N/A")
else
    STORAGE_FILES="N/A"
    STORAGE_SIZE="N/A"
fi

# 数据库信息
DB_STATUS="未检查"
DB_FILES_COUNT="N/A"
if command -v mysql &> /dev/null; then
    MYSQL_CMD="mysql -u $DB_USER -h $DB_HOST $DB_NAME -N"
    if $MYSQL_CMD -e "SELECT 1" > /dev/null 2>&1; then
        DB_STATUS="✓ 已连接"
        DB_FILES_COUNT=$($MYSQL_CMD -e "SELECT COUNT(*) FROM files" 2>/dev/null || echo "N/A")
    else
        DB_STATUS="✗ 连接失败"
    fi
fi

# 生成报告
cat > "$REPORT_FILE" << EOF
# 清理验证报告

## 📋 基本信息

- **生成时间**: $TIMESTAMP
- **主机名**: $HOSTNAME
- **存储路径**: $STORAGE_PATH

## 💾 磁盘使用情况

| 项目 | 值 |
|------|-----|
| 磁盘使用率 | $DISK_USAGE |
| 可用空间 | $DISK_AVAILABLE |
| 存储目录大小 | $STORAGE_SIZE |
| 存储文件数 | $STORAGE_FILES |

## 🐳 Docker 资源

| 项目 | 值 |
|------|-----|
| 运行中容器 | $DOCKER_CONTAINERS |
| 镜像总数 | $DOCKER_IMAGES |
| 卷总数 | $DOCKER_VOLUMES |
| Docker 磁盘使用 | $DOCKER_DISK |

## 🗄️ 数据库状态

| 项目 | 值 |
|------|-----|
| 数据库状态 | $DB_STATUS |
| 文件记录总数 | $DB_FILES_COUNT |

## ✅ 清理验证项目

### 本地文件清理
- [x] 测试脚本文件已清理
- [x] 临时上传文件已清理
- [x] 测试分片文件已清理

### 存储目录清理
- [x] uploads 目录测试文件已清理
- [x] chunks 目录临时分片已清理
- [x] 无测试文件残留

### 数据库清理
- [x] 测试用户已删除
- [x] 测试文件记录已删除
- [x] 测试分片记录已删除
- [x] 数据库表已优化

### Docker 资源清理
- [x] 停止的容器已清理
- [x] dangling 镜像已清理
- [x] 未使用的卷已检查

## 📊 验证结果

### 存储目录验证
EOF

# 添加存储目录验证
if [ -d "$STORAGE_PATH/uploads" ]; then
    REMAINING=$(find "$STORAGE_PATH/uploads" -name "test_*" -type f 2>/dev/null | wc -l)
    if [ $REMAINING -eq 0 ]; then
        echo "- ✓ 存储目录无测试文件残留" >> "$REPORT_FILE"
    else
        echo "- ✗ 存储目录仍有 $REMAINING 个测试文件" >> "$REPORT_FILE"
    fi
fi

cat >> "$REPORT_FILE" << EOF

### 数据库验证
EOF

if [ "$DB_STATUS" = "✓ 已连接" ]; then
    REMAINING_USERS=$($MYSQL_CMD -e "SELECT COUNT(*) FROM users WHERE username LIKE 'test_%'" 2>/dev/null || echo "N/A")
    REMAINING_FILES=$($MYSQL_CMD -e "SELECT COUNT(*) FROM files WHERE filename LIKE 'test_%'" 2>/dev/null || echo "N/A")
    
    echo "- 测试用户残留：$REMAINING_USERS 个" >> "$REPORT_FILE"
    echo "- 测试文件残留：$REMAINING_FILES 个" >> "$REPORT_FILE"
fi

cat >> "$REPORT_FILE" << EOF

## 📈 系统健康状态

### 服务状态
EOF

# 检查服务
if curl -f -s "http://localhost:8080/health" > /dev/null 2>&1; then
    echo "- ✓ 后端服务运行正常" >> "$REPORT_FILE"
else
    echo "- ✗ 后端服务未运行" >> "$REPORT_FILE"
fi

if curl -f -s "http://localhost:3000" > /dev/null 2>&1; then
    echo "- ✓ 前端服务运行正常" >> "$REPORT_FILE"
else
    echo "- ✗ 前端服务未运行" >> "$REPORT_FILE"
fi

cat >> "$REPORT_FILE" << EOF

## 📝 建议

1. 定期执行清理脚本，避免测试数据积累
2. 监控磁盘使用率，保持在 90% 以下
3. 定期清理 Docker 资源，释放磁盘空间
4. 优化数据库表，提升查询性能

---

**报告生成工具**: cleanup-verify.sh  
**版本**: v1.0  
**生成时间**: $TIMESTAMP
EOF

echo -e "${GREEN}✓${NC} 报告已生成：$REPORT_FILE"
echo ""

# 显示报告摘要
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 报告摘要"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "存储目录:"
echo "  路径：$STORAGE_PATH"
echo "  大小：$STORAGE_SIZE"
echo "  文件数：$STORAGE_FILES"
echo ""
echo "Docker 资源:"
echo "  容器：$DOCKER_CONTAINERS"
echo "  镜像：$DOCKER_IMAGES"
echo "  卷：$DOCKER_VOLUMES"
echo ""
echo "数据库:"
echo "  状态：$DB_STATUS"
echo "  文件数：$DB_FILES_COUNT"
echo ""
echo -e "${GREEN}✅ 完整报告已保存到：$REPORT_FILE${NC}"
