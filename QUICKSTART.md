# 快速启动

```bash
# 安装依赖
npm install

# 启动开发模式
make dev

# 浏览器打开 http://localhost:5173

# 停止
make stop
```

# 构建

```bash
make build
```

# 部署

```bash
# 1. 编辑配置
cp scripts/deploy.conf.example scripts/deploy.conf
vim scripts/deploy.conf

# 2. 部署（首次会自动配置 Nginx + HTTPS）
make deploy
```

# 管理员登录

首页点击左下角图标 → 管理面板，按 `config/sequence.json` 中的序列点击按钮。

# 配置

- `config/site.json` — 站点名称
- `config/settings.json` — `"use_database": true` 启用 SQLite
- `config/auth.json` — 删除则回退到序列码认证
- `config/roles.json` — 自定义角色权限
