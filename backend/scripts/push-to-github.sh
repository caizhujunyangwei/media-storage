#!/bin/bash
# GitHub 推送脚本

set -e

echo "📦 推送到 GitHub"
echo ""

# 检查远程仓库
REMOTE=$(git remote get-url origin 2>/dev/null || echo "")

if [ -z "$REMOTE" ]; then
    echo "❌ 未配置远程仓库"
    echo ""
    echo "请执行以下步骤："
    echo "1. 在 GitHub 创建新仓库：https://github.com/new"
    echo "2. 仓库名称建议：media-storage-backend"
    echo "3. 不要初始化 README、.gitignore 或 license"
    echo "4. 创建后执行："
    echo ""
    echo "   git remote add origin git@github.com:YOUR_USERNAME/media-storage-backend.git"
    echo "   git push -u origin main"
    exit 1
fi

echo "远程仓库：$REMOTE"
echo ""

# 尝试推送
echo "🚀 推送代码..."
if git push -u origin main 2>&1; then
    echo ""
    echo "✅ 推送成功！"
    echo "仓库地址：$REMOTE"
else
    echo ""
    echo "❌ 推送失败"
    echo ""
    echo "可能原因："
    echo "1. 仓库不存在 - 请在 GitHub 创建仓库"
    echo "2. 权限问题 - 请检查 SSH 密钥配置"
    echo "3. 远程地址错误 - 请检查 remote 配置"
    echo ""
    echo "创建 GitHub 仓库：https://github.com/new"
    exit 1
fi
