# 清理验证报告

## 执行时间
- **日期**: $(date +%Y-%m-%d)
- **时间**: $(date +%H:%M:%S)
- **时区**: Asia/Shanghai

## 清理范围

### 1. Docker 资源
- [ ] 测试容器已停止并删除
- [ ] Dangling 镜像已清理
- [ ] 未使用的卷已清理

### 2. 存储目录
- [ ] 测试文件已删除
- [ ] 临时分片已清理
- [ ] 存储目录验证通过

### 3. 数据库
- [ ] 测试文件记录已删除
- [ ] 分片上传记录已删除
- [ ] 测试用户已删除
- [ ] 数据库表已优化

### 4. 临时文件
- [ ] /tmp 测试文件已清理
- [ ] 并发测试临时目录已清理

## 验证结果

### 存储目录
- 路径：`/data/media-storage`
- 剩余测试文件：0
- 磁盘使用率：__%

### 数据库
- 测试文件记录：0
- 测试分片记录：0
- 测试用户：0

### Docker 资源
- 运行中容器：0
- 媒体存储镜像：__
- 媒体存储卷：__

## 清理命令

```bash
# 完整清理和验证
./scripts/cleanup-and-verify.sh

# 仅清理测试数据
./scripts/cleanup-test-data.sh

# Docker 清理
docker-compose down -v
docker image prune -f
docker volume prune -f
```

## 手动验证

### 存储目录
```bash
ls -la /data/media-storage/uploads/
ls -la /data/media-storage/chunks/
```

### 数据库
```sql
SELECT COUNT(*) FROM files WHERE filename LIKE 'test_%';
SELECT COUNT(*) FROM upload_chunks WHERE upload_id LIKE 'test_%';
SELECT COUNT(*) FROM users WHERE username LIKE 'test_%';
```

### Docker
```bash
docker ps -a | grep media
docker images | grep media
docker volume ls | grep media
```

## 清理状态

- [ ] 清理完成
- [ ] 验证通过
- [ ] 无残留数据

## 备注

_记录任何特殊情况或手动清理步骤_

---

**执行人**: _______________
**审核人**: _______________
**日期**: _______________
