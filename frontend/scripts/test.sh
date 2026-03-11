#!/bin/bash

set -e

echo "🧪 开始运行测试..."

# 安装依赖
echo "📦 安装依赖..."
npm ci

# 运行单元测试
echo "📝 运行单元测试..."
npm run test:unit

# 运行 E2E 测试
echo "🌐 运行 E2E 测试..."
npm run test:e2e

echo "✅ 所有测试完成！"
