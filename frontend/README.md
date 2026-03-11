# 媒体存储系统 - 前端

基于 React + TypeScript 的媒体文件存储前端应用，支持大文件分片上传、视频在线预览、文件管理。

## 🚀 功能特性

### 核心功能
- ✅ 用户登录认证（JWT Token）
- ✅ 文件上传（支持拖拽、分片上传、进度显示）
- ✅ 文件列表（分页、筛选、搜索）
- ✅ 文件预览（图片/视频/音频在线播放）
- ✅ 文件下载（支持断点续传）
- ✅ 文件管理（删除、批量删除）
- ✅ 存储状态监控

### 关键特性
- 📦 分片上传（10MB 每片，5 片并发）
- 💾 超大文件支持（10GB+）
- 🎬 视频流式播放（HTTP Range）
- 📱 响应式设计
- 🔄 错误处理和重试机制
- ⏸️ 断点续传

## 🛠️ 技术栈

- **React 18** - UI 框架
- **TypeScript** - 类型安全
- **TailwindCSS** - 样式
- **Axios** - HTTP 客户端
- **Zustand** - 状态管理
- **React Router** - 路由
- **Vite** - 构建工具
- **Vitest** - 单元测试
- **Playwright** - E2E 测试

## 📋 前置要求

- Node.js 18+
- npm 或 yarn
- 后端服务运行中（http://localhost:8080）

## 🔧 安装

```bash
# 克隆项目
cd media-storage-frontend

# 安装依赖
npm install

# 复制环境变量文件
cp .env.example .env
```

## 🚀 开发

```bash
# 启动开发服务器
npm run dev

# 访问 http://localhost:3000
```

## 📦 构建

```bash
# 生产构建
npm run build

# 预览构建结果
npm run preview
```

## 🧪 测试

### 单元测试
```bash
# 运行单元测试
npm run test

# 生成测试覆盖率报告
npm run test:coverage
```

### E2E 测试
```bash
# 运行 E2E 测试
npm run test:e2e
```

### 联调测试
```bash
# 运行完整测试套件
./scripts/run-all-tests.sh --all

# 只运行联调测试
./scripts/run-all-tests.sh --integration

# 只运行大文件测试
./scripts/run-all-tests.sh --large-file

# 只运行并发测试
./scripts/run-all-tests.sh --concurrency

# 只运行清理验证
./scripts/run-all-tests.sh --cleanup
```

### 独立测试脚本
```bash
# 前后端联调测试
./scripts/integration-test.sh

# 大文件上传测试（1GB+）
./scripts/large-file-test.sh

# 高并发上传测试（100+ 并发）
./scripts/concurrency-test.sh

# 清理测试数据
./scripts/cleanup-test-data.sh

# 生成清理验证报告
./scripts/cleanup-verify.sh
```

## 🐳 Docker 部署

```bash
# 构建镜像
docker build -t media-storage-frontend .

# 运行容器
docker run -d -p 3000:80 media-storage-frontend

# 或使用 docker-compose（推荐）
docker-compose up -d
```

## 📁 项目结构

```
media-storage-frontend/
├── src/
│   ├── components/       # 可复用组件
│   │   ├── FileUpload.tsx
│   │   ├── FileList.tsx
│   │   ├── FilePreview.tsx
│   │   ├── Layout.tsx
│   │   └── StorageStatus.tsx
│   ├── pages/           # 页面组件
│   │   ├── LoginPage.tsx
│   │   ├── DashboardPage.tsx
│   │   └── UploadPage.tsx
│   ├── services/        # API 服务
│   │   ├── request.ts
│   │   ├── auth.ts
│   │   └── file.ts
│   ├── store/           # 状态管理
│   │   ├── authStore.ts
│   │   └── uploadStore.ts
│   ├── hooks/           # 自定义 Hooks
│   │   ├── usePagination.ts
│   │   ├── useLoading.ts
│   │   └── useFileUpload.ts
│   ├── utils/           # 工具函数
│   ├── types/           # TypeScript 类型
│   ├── App.tsx
│   ├── main.tsx
│   └── index.css
├── tests/
│   ├── unit/            # 单元测试
│   └── e2e/             # E2E 测试
├── public/
├── Dockerfile
├── nginx.conf
├── package.json
├── tsconfig.json
├── vite.config.ts
└── README.md
```

## 🔌 API 配置

在 `.env` 文件中配置 API 地址：

```env
VITE_API_BASE_URL=http://localhost:8080/api
VITE_CHUNK_SIZE=10485760
VITE_MAX_CONCURRENT_UPLOADS=5
```

## 📝 使用说明

### 登录
1. 访问 http://localhost:3000/login
2. 输入用户名和密码
3. 点击登录

### 上传文件
1. 点击导航栏"上传文件"
2. 拖拽文件或点击选择文件
3. 查看上传进度
4. 等待上传完成

### 管理文件
1. 在首页查看文件列表
2. 使用筛选和搜索功能
3. 点击文件预览
4. 删除不需要的文件

## 🎯 性能优化

- 代码分割（Code Splitting）
- 懒加载（Lazy Loading）
- 图片优化
- 缓存策略
- Gzip 压缩

## 🔒 安全特性

- JWT Token 认证
- HTTPS 支持
- XSS 防护
- CSRF 防护
- 安全头设置

## 📄 许可证

MIT

## 👥 贡献

欢迎提交 Issue 和 Pull Request！

## 📞 联系方式

如有问题，请提交 Issue 或联系开发团队。
