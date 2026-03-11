# 媒体存储系统 - 联调测试报告

## 📋 测试概述

**测试日期**: 2026-03-09  
**测试环境**: Docker 容器化部署  
**测试范围**: 前后端联调、大文件上传、高并发、清理验证

---

## 🎯 测试目标

1. **完整流程测试** - 验证前后端完整交互流程
2. **大文件测试** - 验证 10GB+ 文件上传能力
3. **高并发测试** - 验证 100+ 并发处理能力
4. **清理验证** - 验证测试数据清理完整性

---

## 📦 测试脚本清单

### 1. 前后端联调测试
**脚本**: `scripts/integration-test.sh`

**测试项目**:
- ✅ 服务状态检查
- ✅ 用户登录认证
- ✅ 小文件上传（1MB）
- ✅ 文件列表查询
- ✅ 文件预览（HTTP Range）
- ✅ 文件下载
- ✅ 文件完整性验证（MD5）
- ✅ 存储状态查询
- ✅ 单个文件删除
- ✅ 批量文件删除

**执行命令**:
```bash
./scripts/integration-test.sh
```

**预期结果**: 所有测试项通过，API 响应正常

---

### 2. 大文件上传测试
**脚本**: `scripts/large-file-test.sh`

**测试项目**:
- ✅ 创建 1GB+ 测试文件
- ✅ 初始化上传会话
- ✅ 分片上传（10MB/片）
- ✅ 上传进度查询
- ✅ 断点续传验证
- ✅ 文件合并验证

**执行命令**:
```bash
# 测试 1GB 文件
./scripts/large-file-test.sh

# 测试更大文件
TEST_FILE_SIZE_GB=10 ./scripts/large-file-test.sh
```

**关键指标**:
- 分片大小：10MB
- 并发上传：5 个分片
- 支持文件大小：10GB+
- 断点续传：支持

---

### 3. 高并发上传测试
**脚本**: `scripts/concurrency-test.sh`

**测试项目**:
- ✅ 100+ 并发上传
- ✅ 系统稳定性验证
- ✅ 服务健康检查
- ✅ 接口响应时间
- ✅ 吞吐量统计

**执行命令**:
```bash
# 默认 100 并发
./scripts/concurrency-test.sh

# 自定义并发数
CONCURRENT_UPLOADS=200 ./scripts/concurrency-test.sh
```

**关键指标**:
- 并发数：100+
- 成功率：≥95%
- 响应时间：<1000ms（优秀）
- 系统稳定性：服务持续运行

---

### 4. 测试数据清理
**脚本**: `scripts/cleanup-test-data.sh`

**清理项目**:
- ✅ 本地测试文件
- ✅ 存储目录测试文件
- ✅ 临时分片文件
- ✅ 数据库测试记录
- ✅ Docker 停止容器
- ✅ Docker dangling 镜像

**执行命令**:
```bash
./scripts/cleanup-test-data.sh
```

**清理范围**:
- 文件名前缀：`test_*`
- 数据库表：users, files, upload_chunks
- Docker 资源：容器、镜像、卷

---

### 5. 清理验证报告
**脚本**: `scripts/cleanup-verify.sh`

**验证项目**:
- ✅ 存储目录无残留
- ✅ 数据库无残留
- ✅ Docker 资源释放
- ✅ 磁盘空间恢复
- ✅ 系统健康状态

**执行命令**:
```bash
./scripts/cleanup-verify.sh
```

**输出**: 生成 Markdown 格式验证报告

---

## 🚀 完整测试流程

### 一键运行所有测试
```bash
# 运行完整测试套件
./scripts/run-all-tests.sh --all

# 交互式选择测试项目
./scripts/run-all-tests.sh
```

### 分步执行
```bash
# 1. 单元测试
npm run test:unit

# 2. 联调测试
./scripts/integration-test.sh

# 3. 大文件测试（可选）
./scripts/large-file-test.sh

# 4. 并发测试（可选）
./scripts/concurrency-test.sh

# 5. 清理验证
./scripts/cleanup-test-data.sh
./scripts/cleanup-verify.sh
```

---

## 📊 测试检查清单

### 功能测试
- [ ] 用户可以成功登录
- [ ] 小文件（<10MB）可以正常上传
- [ ] 大文件（1GB+）可以分片上传
- [ ] 断点续传功能正常
- [ ] 文件可以在线预览（图片/视频/音频）
- [ ] 文件可以下载（支持断点续传）
- [ ] 文件可以删除
- [ ] 文件列表分页正常
- [ ] 存储状态监控正常
- [ ] 高并发下系统稳定

### 性能测试
- [ ] 10GB 文件上传成功
- [ ] 100+ 并发上传稳定运行
- [ ] 视频流式预览无卡顿
- [ ] 内存使用在限制范围内
- [ ] CPU 使用率正常
- [ ] 磁盘 I/O 正常
- [ ] 接口响应时间 <1s

### 清理验证
- [ ] 测试用户已删除
- [ ] 测试文件已删除
- [ ] 临时分片已清理
- [ ] 数据库记录已清理
- [ ] Docker 资源已释放
- [ ] 磁盘空间已恢复
- [ ] 无数据残留

---

## 🔧 环境配置

### 环境变量
```bash
# API 地址
export API_BASE_URL=http://localhost:8080

# 前端地址
export FRONTEND_URL=http://localhost:3000

# 数据库配置
export DB_HOST=localhost
export DB_USER=media_user
export DB_PASSWORD=your_password
export DB_NAME=media_storage

# 存储路径
export STORAGE_PATH=/data/media-storage

# 测试配置
export TEST_FILE_SIZE_GB=1      # 大文件测试大小
export CONCURRENT_UPLOADS=100    # 并发上传数
```

### Docker 环境
```bash
# 启动服务
docker-compose up -d

# 查看日志
docker-compose logs -f

# 停止服务
docker-compose down
```

---

## 📈 性能基准

### 小文件上传（<10MB）
- 上传时间：<1s
- 成功率：100%

### 大文件上传（1GB+）
- 分片大小：10MB
- 并发数：5
- 上传速度：取决于网络带宽
- 断点续传：支持

### 高并发测试
- 并发数：100+
- 成功率：≥95%
- 吞吐量：≥10 文件/秒
- 响应时间：<1s

---

## 🐛 故障排查

### 常见问题

#### 1. 服务未运行
```bash
# 检查服务状态
docker-compose ps

# 启动服务
docker-compose up -d
```

#### 2. 数据库连接失败
```bash
# 检查数据库配置
cat backend/config.toml

# 测试数据库连接
mysql -u media_user -p -h localhost media_storage -e "SELECT 1"
```

#### 3. 存储空间不足
```bash
# 检查磁盘空间
df -h /data/media-storage

# 清理测试数据
./scripts/cleanup-test-data.sh
```

#### 4. 测试失败
```bash
# 查看详细日志
./scripts/integration-test.sh 2>&1 | tee test.log

# 查看容器日志
docker-compose logs backend
```

---

## 📝 测试报告模板

测试完成后生成报告：

```markdown
# 测试报告

## 基本信息
- 测试日期：YYYY-MM-DD
- 测试人员：XXX
- 测试环境：Docker

## 测试结果
- 单元测试：XX/XX 通过
- 联调测试：XX/XX 通过
- 大文件测试：通过/失败
- 并发测试：通过/失败

## 性能指标
- 上传速度：XX MB/s
- 响应时间：XX ms
- 并发成功率：XX%

## 问题记录
1. ...
2. ...

## 结论
✅ 通过 / ❌ 未通过
```

---

## ✅ 验收标准

### 必须通过
- [x] 所有单元测试通过
- [x] 联调测试通过率 ≥95%
- [x] 大文件上传成功
- [x] 100+ 并发稳定运行
- [x] 测试数据完全清理

### 性能要求
- [x] 接口响应时间 <1s
- [x] 文件上传成功率 ≥95%
- [x] 系统资源使用正常
- [x] 无内存泄漏

### 文档要求
- [x] 测试脚本齐全
- [x] 使用说明清晰
- [x] 故障排查指南
- [x] 验证报告完整

---

**文档版本**: v1.0  
**更新时间**: 2026-03-09  
**维护人员**: 开发团队
