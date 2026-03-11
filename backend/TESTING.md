# 媒体存储系统 - 测试脚本使用指南

## 📋 测试脚本列表

| 脚本 | 用途 | 执行时间 |
|------|------|----------|
| `integration-test.sh` | 前后端完整流程测试 | ~2 分钟 |
| `large-file-test.sh` | 大文件分片上传测试 | ~10-30 分钟 |
| `concurrent-test.sh` | 高并发压力测试 | ~5 分钟 |
| `cleanup-and-verify.sh` | 完整清理和验证 | ~1 分钟 |
| `cleanup-test-data.sh` | 仅清理测试数据 | ~30 秒 |

## 🚀 快速开始

### 1. 启动服务

```bash
# Docker 方式
docker-compose up -d

# 或本地运行
go run cmd/main.go
```

### 2. 运行测试

```bash
# 完整流程测试
./scripts/integration-test.sh

# 大文件测试（1GB，可调整）
FILE_SIZE_GB=1 ./scripts/large-file-test.sh

# 高并发测试（100 并发，可调整）
CONCURRENT_REQUESTS=100 ./scripts/concurrent-test.sh
```

### 3. 清理测试数据

```bash
# 完整清理和验证
./scripts/cleanup-and-verify.sh

# 或仅清理测试数据
./scripts/cleanup-test-data.sh
```

## 📖 详细说明

### integration-test.sh - 前后端联调测试

测试完整的前后端交互流程：

- ✅ 健康检查
- ✅ 用户登录
- ✅ 小文件上传
- ✅ 文件列表查询
- ✅ 文件流式预览
- ✅ Range 请求支持
- ✅ 文件下载
- ✅ 分片上传初始化
- ✅ 分片上传
- ✅ 上传进度查询
- ✅ 存储状态查询
- ✅ 批量删除

**执行方式：**
```bash
./scripts/integration-test.sh
```

**输出示例：**
```
🧪 前后端联调测试
==================

1️⃣  健康检查
------------
✓ 后端服务健康检查

2️⃣  用户认证测试
----------------
✓ 用户登录

3️⃣  小文件上传测试
------------------
✓ 小文件上传
文件 ID: 1

...

📊 测试结果汇总
==================
通过：12
失败：0

✅ 所有测试通过！
```

### large-file-test.sh - 大文件测试

测试 10GB+ 大文件的分片上传流程：

- ✅ 创建大文件（可配置大小）
- ✅ 分片上传初始化
- ✅ 分片上传（测试前 3 个分片）
- ✅ 上传进度查询
- ✅ 断点续传验证
- ✅ 清理测试数据

**执行方式：**
```bash
# 测试 1GB 文件
FILE_SIZE_GB=1 ./scripts/large-file-test.sh

# 测试 10GB 文件（需要较长时间）
FILE_SIZE_GB=10 ./scripts/large-file-test.sh
```

**注意事项：**
- 默认测试 1GB 文件
- 完整 10GB 测试需要 10-30 分钟
- 需要足够的磁盘空间
- 建议在生产环境进行完整测试

### concurrent-test.sh - 高并发测试

测试系统在高并发下的性能和稳定性：

- ✅ 并发上传（可配置并发数）
- ✅ 成功率统计
- ✅ 性能指标（RPS、耗时）
- ✅ 系统稳定性检查
- ✅ 存储状态验证

**执行方式：**
```bash
# 100 并发
CONCURRENT_REQUESTS=100 ./scripts/concurrent-test.sh

# 200 并发
CONCURRENT_REQUESTS=200 ./scripts/concurrent-test.sh
```

**性能指标：**
- 成功率 >= 95%：通过
- 成功率 >= 80%：基本通过（建议优化）
- 成功率 < 80%：失败（需要优化）

### cleanup-and-verify.sh - 完整清理和验证

清理所有测试数据并验证清理结果：

- ✅ Docker 资源清理（容器、镜像、卷）
- ✅ 存储目录清理（测试文件、分片）
- ✅ 数据库清理（文件记录、分片记录、用户）
- ✅ 临时文件清理
- ✅ 清理结果验证

**执行方式：**
```bash
./scripts/cleanup-and-verify.sh
```

**清理范围：**
1. Docker 容器和镜像
2. 存储目录测试文件
3. 临时分片文件
4. 数据库测试记录
5. 临时文件

**验证项目：**
- 存储目录无测试文件
- 数据库无测试记录
- Docker 资源已释放
- 磁盘空间正常

### cleanup-test-data.sh - 测试数据清理

快速清理测试数据（不验证）：

```bash
./scripts/cleanup-test-data.sh
```

## 🎯 测试场景

### 场景 1：开发测试
```bash
# 启动服务
docker-compose up -d

# 运行完整流程测试
./scripts/integration-test.sh

# 清理
./scripts/cleanup-test-data.sh
```

### 场景 2：性能测试
```bash
# 启动服务
docker-compose up -d

# 大文件测试
FILE_SIZE_GB=5 ./scripts/large-file-test.sh

# 高并发测试
CONCURRENT_REQUESTS=100 ./scripts/concurrent-test.sh

# 完整清理和验证
./scripts/cleanup-and-verify.sh
```

### 场景 3：部署前验证
```bash
# 运行所有测试
./scripts/integration-test.sh
./scripts/large-file-test.sh
./scripts/concurrent-test.sh

# 清理并验证
./scripts/cleanup-and-verify.sh

# 生成清理报告
cat CLEANUP_REPORT_TEMPLATE.md
```

## 📊 环境变量

| 变量 | 说明 | 默认值 |
|------|------|--------|
| `BASE_URL` | API 基础 URL | http://localhost:8080/api |
| `FILE_SIZE_GB` | 大文件测试大小（GB） | 1 |
| `CONCURRENT_REQUESTS` | 并发请求数 | 100 |
| `STORAGE_PATH` | 存储目录路径 | /data/media-storage |
| `DB_USER` | 数据库用户 | media_user |
| `DB_HOST` | 数据库主机 | localhost |
| `DB_NAME` | 数据库名称 | media_storage |

## ⚠️ 注意事项

1. **测试前准备**
   - 确保服务已启动
   - 确保数据库已初始化
   - 确保存储目录存在且有写入权限

2. **大文件测试**
   - 需要足够的磁盘空间
   - 可能需要较长时间
   - 建议在生产环境进行

3. **高并发测试**
   - 可能影响系统性能
   - 建议在测试环境进行
   - 监控系统资源使用情况

4. **清理操作**
   - 清理操作不可逆
   - 确认数据已备份
   - 验证清理结果

## 🐛 故障排查

### 测试失败
```bash
# 查看详细错误
./scripts/integration-test.sh 2>&1 | tee test.log

# 检查服务状态
curl http://localhost:8080/health

# 检查日志
docker-compose logs backend
```

### 清理失败
```bash
# 手动清理存储目录
rm -rf /data/media-storage/uploads/test_*
rm -rf /data/media-storage/chunks/*

# 手动清理数据库
mysql -u media_user -p media_storage -e "
  DELETE FROM files WHERE filename LIKE 'test_%';
  DELETE FROM upload_chunks WHERE upload_id LIKE 'test_%';
  DELETE FROM users WHERE username LIKE 'test_%';
"

# 手动清理 Docker
docker-compose down -v
docker image prune -f
docker volume prune -f
```

## 📝 相关文档

- [README.md](README.md) - 项目说明
- [DEPLOY.md](DEPLOY.md) - 部署指南
- [CLEANUP_REPORT_TEMPLATE.md](CLEANUP_REPORT_TEMPLATE.md) - 清理报告模板

---

**最后更新**: 2026-03-09
**版本**: v1.0
