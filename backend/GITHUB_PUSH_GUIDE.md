# 创建 GitHub 仓库并推送代码

## 方式一：手动创建（推荐，最快）

### 1. 创建 GitHub 仓库

1. 打开 https://github.com/new
2. 仓库名：`media-storage`
3. 描述：媒体文件存储系统 - 支持大文件分片上传、流式预览、高并发处理
4. 公开（Public）或私有（Private）自选
5. **不要** 勾选 "Add a README file"
6. 点击 "Create repository"

### 2. 推送后端代码

```bash
cd /home/admin/.openclaw/workspace/media-storage-backend

# 修改远程仓库地址（替换为你的用户名）
git remote set-url origin git@github.com:YOUR_USERNAME/media-storage.git

# 推送
git push -u origin main
```

### 3. 推送前端代码

```bash
cd /home/admin/.openclaw/workspace/media-storage-frontend

# 修改远程仓库地址
git remote set-url origin git@github.com:YOUR_USERNAME/media-storage.git

# 推送（前端代码在 frontend 目录）
git subtree add --prefix=frontend . master
git subtree push --prefix=frontend origin main
```

或者更简单的方式 - 把前端代码合并到后端仓库：

```bash
# 在后端仓库根目录
cd /home/admin/.openclaw/workspace/media-storage-backend

# 复制前端代码到 frontend 目录
cp -r ../media-storage-frontend/* ./frontend/

# 提交并推送
git add frontend/
git commit -m "feat: 添加前端代码"
git push origin main
```

---

## 方式二：使用 GitHub CLI（如果已安装）

```bash
# 创建仓库
gh repo create media-storage --public --description "媒体文件存储系统"

# 推送后端
cd media-storage-backend
git remote set-url origin git@github.com:YOUR_USERNAME/media-storage.git
git push -u origin main

# 添加前端代码
cp -r ../media-storage-frontend/* ./frontend/
git add frontend/
git commit -m "feat: 添加前端代码"
git push origin main
```

---

## 方式三：使用 GitHub Token（自动化）

1. 创建 Personal Access Token：
   - 访问 https://github.com/settings/tokens
   - 点击 "Generate new token (classic)"
   - 勾选 `repo` 权限
   - 生成并复制 Token

2. 使用 Token 创建仓库：

```bash
# 设置 Token（替换 YOUR_TOKEN）
export GITHUB_TOKEN=YOUR_TOKEN

# 创建仓库
curl -X POST "https://api.github.com/user/repos" \
  -H "Authorization: token $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  -d '{"name":"media-storage","private":false,"description":"媒体文件存储系统"}'

# 推送后端
cd media-storage-backend
git remote set-url origin https://github.com/YOUR_USERNAME/media-storage.git
git push -u origin main

# 添加前端代码
cp -r ../media-storage-frontend/* ./frontend/
git add frontend/
git commit -m "feat: 添加前端代码"
git push origin main
```

---

## 推送完成后的仓库结构

```
media-storage/
├── backend/           # 后端代码
│   ├── cmd/
│   ├── internal/
│   ├── sql/
│   ├── scripts/
│   ├── tests/
│   ├── config.toml.example
│   ├── Dockerfile
│   └── README.md
│
├── frontend/          # 前端代码
│   ├── src/
│   ├── public/
│   ├── tests/
│   ├── scripts/
│   ├── .env.example
│   ├── Dockerfile
│   └── README.md
│
├── docker-compose.yml
├── README.md
└── .gitignore
```

---

## 验证推送成功

1. 打开 https://github.com/YOUR_USERNAME/media-storage
2. 确认代码已上传
3. 检查文件结构是否完整

---

## 需要帮助？

如果遇到问题，请告诉我：
1. 你的 GitHub 用户名
2. 遇到的具体错误信息
3. 我可以帮你调整推送策略
