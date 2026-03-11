#!/bin/bash
# 清理测试数据脚本

set -e

echo "🧹 开始清理测试数据..."

# 配置
TEST_USER_ID=999
TEST_UPLOAD_PREFIX="test_"

# 1. 删除测试用户
echo "📝 删除测试用户..."
mysql -u media_user -p -h localhost media_storage -e "
  DELETE FROM files WHERE user_id = $TEST_USER_ID;
  DELETE FROM upload_chunks WHERE user_id = $TEST_USER_ID;
  DELETE FROM users WHERE id = $TEST_USER_ID;
" 2>/dev/null || true

# 2. 删除测试文件
echo "📁 删除测试文件..."
STORAGE_PATH="/data/media-storage"
if [ -d "$STORAGE_PATH" ]; then
    rm -rf "$STORAGE_PATH/uploads/test_"* 2>/dev/null || true
    rm -rf "$STORAGE_PATH/chunks/"* 2>/dev/null || true
fi

# 3. 清理临时分片
echo "🗑️ 清理临时分片..."
if [ -d "$STORAGE_PATH/chunks" ]; then
    rm -rf "$STORAGE_PATH/chunks"/* 2>/dev/null || true
fi

# 4. 清理测试数据库记录
echo "🗄️ 清理数据库记录..."
mysql -u media_user -p -h localhost media_storage -e "
  DELETE FROM files WHERE filename LIKE '$TEST_UPLOAD_PREFIX%';
  DELETE FROM upload_chunks WHERE upload_id LIKE '$TEST_UPLOAD_PREFIX%';
" 2>/dev/null || true

# 5. 优化数据库
echo "⚙️ 优化数据库..."
mysql -u media_user -p -h localhost media_storage -e "
  OPTIMIZE TABLE files;
  OPTIMIZE TABLE upload_chunks;
  OPTIMIZE TABLE users;
" 2>/dev/null || true

echo "✅ 测试数据清理完成！"
