# 媒体存储系统前端 - 部署指南

## 📋 部署前检查

### 环境要求
- ✅ Node.js 18+
- ✅ npm 或 yarn
- ✅ Docker 20.10+ (可选，用于容器化部署)
- ✅ 后端服务运行中 (http://localhost:8080)

### 配置文件检查
1. 复制环境变量文件
```bash
cp .env.example .env
```

2. 修改 `.env` 文件配置
```env
VITE_API_BASE_URL=http://localhost:8080/api
VITE_CHUNK_SIZE=10485760
VITE_MAX_CONCURRENT_UPLOADS=5
```

## 🚀 开发环境部署

### 1. 安装依赖
```bash
npm install
```

### 2. 启动开发服务器
```bash
npm run dev
```

### 3. 访问应用
打开浏览器访问：http://localhost:3000

## 📦 生产环境部署

### 方法一：Docker 部署（推荐）

#### 1. 构建 Docker 镜像
```bash
docker build -t media-storage-frontend .
```

#### 2. 运行容器
```bash
docker run -d -p 3000:80 --name media-frontend media-storage-frontend
```

#### 3. 使用 Docker Compose（推荐）
```bash
# 构建并启动所有服务
docker-compose up -d

# 查看日志
docker-compose logs -f frontend

# 停止服务
docker-compose down
```

### 方法二：手动部署

#### 1. 构建生产版本
```bash
npm run build
```

#### 2. 部署到 Nginx
将 `dist/` 目录内容复制到 Nginx 网站根目录：
```bash
sudo cp -r dist/* /var/www/html/
```

#### 3. 配置 Nginx
使用项目中的 `nginx.conf` 配置：
```bash
sudo cp nginx.conf /etc/nginx/sites-available/media-storage
sudo ln -s /etc/nginx/sites-available/media-storage /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

## 🧪 测试

### 运行单元测试
```bash
npm run test
```

### 运行 E2E 测试
```bash
# 确保开发服务器运行中
npm run dev &

# 运行 E2E 测试
npm run test:e2e
```

### 生成测试覆盖率报告
```bash
npm run test:coverage
```

## 🔧 故障排查

### 常见问题

#### 1. 构建失败
```bash
# 清理 node_modules 并重新安装
rm -rf node_modules package-lock.json
npm install
npm run build
```

#### 2. API 连接失败
检查 `.env` 文件中的 `VITE_API_BASE_URL` 是否正确配置。

#### 3. 端口被占用
修改 `vite.config.ts` 或 `nginx.conf` 中的端口配置。

#### 4. 内存不足
增加 Node.js 内存限制：
```bash
export NODE_OPTIONS="--max-old-space-size=4096"
npm run build
```

### 查看日志

#### Docker 容器日志
```bash
docker logs media-frontend
```

#### Nginx 日志
```bash
sudo tail -f /var/log/nginx/error.log
```

## 📊 性能优化

### 1. 启用 Gzip 压缩
已在 `nginx.conf` 中配置。

### 2. 配置缓存策略
静态资源已配置长期缓存。

### 3. CDN 部署
将 `dist/` 目录上传到 CDN 服务。

## 🔒 安全建议

1. **启用 HTTPS**
   - 使用 Let's Encrypt 获取免费 SSL 证书
   - 配置 Nginx HTTPS

2. **配置安全头**
   - 已在 `nginx.conf` 中配置基本安全头

3. **限制访问**
   - 配置防火墙规则
   - 使用反向代理隐藏真实 IP

## 📈 监控

### 1. 应用监控
- 使用 Sentry 进行错误追踪
- 使用 Google Analytics 进行用户分析

### 2. 性能监控
- 使用 Lighthouse 进行性能测试
- 监控页面加载时间

## 🎯 验收检查清单

### 功能测试
- [ ] 用户可以成功登录
- [ ] 文件可以正常上传（小文件）
- [ ] 大文件可以分片上传（100MB+）
- [ ] 断点续传功能正常
- [ ] 文件可以在线预览（图片/视频/音频）
- [ ] 文件可以下载
- [ ] 文件可以删除
- [ ] 批量删除功能正常
- [ ] 文件列表分页正常
- [ ] 存储状态监控正常

### 性能测试
- [ ] 100MB 文件上传成功
- [ ] 并发上传稳定运行
- [ ] 视频流式预览无卡顿
- [ ] 页面加载时间 < 3 秒

### 安全测试
- [ ] 未登录用户无法访问受保护页面
- [ ] Token 过期自动跳转登录
- [ ] XSS 防护正常
- [ ] CSRF 防护正常

## 📞 技术支持

如有问题，请查看：
- 项目 README.md
- 源代码注释
- 联系开发团队

---

文档版本：v1.0
更新时间：2026-03-09
