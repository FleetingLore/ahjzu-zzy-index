# Ducia Listing Framework

Rust (Actix-web) + React (Vite) 文档管理系统。

## 快速开始

```bash
npm install
make dev        # 启动开发模式 → http://localhost:5173
make stop       # 停止
```

## 构建

```bash
make build      # 前端 + 后端
```

构建后二进制在 `backend/target/release/ducia-server`，静态文件在 `dist/`。

## 部署

1. 复制并编辑部署配置：

```bash
cp scripts/deploy.conf.example scripts/deploy.conf
# 编辑 scripts/deploy.conf，填入服务器 IP、路径、域名
```

2. 部署（首次会自动安装 Nginx + HTTPS 证书）：

```bash
make deploy
```

## 需要修改的地方

| 文件 | 用途 |
|------|------|
| `config/site.json` | 站点名称 |
| `config/auth.json` | JWT 密钥（`openssl rand -hex 32` 生成） |
| `config/sequence.json` | 管理员登录序列 |
| `config/settings.json` | `use_database: true` 启用 SQLite |
| `scripts/deploy.conf` | 部署目标服务器 |

## 目录结构

```
src/         前端 (React + TypeScript)
backend/     Rust 后端 + 插件
config/      配置文件（站点名、i18n、权限）
docs/        文档内容 (.md)
data/        SQLite 数据库
```

> `.github/workflows/` 目录包含 CI 和文档部署工作流，不需要可直接删除。
