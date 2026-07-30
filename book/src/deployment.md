# 服务器部署

本章以**腾讯云轻量应用服务器**为例，介绍如何将 Ducia 部署到公网。

## 前置准备

- 一台云服务器（本文使用腾讯云轻量应用服务器，2C2G，Ubuntu 22.04）
- 一个域名（可选，用于配置 HTTPS）
- 项目代码已推送到 GitHub

## 第一步：登录服务器

```bash
ssh root@<你的服务器IP>
```

腾讯云控制台 → 轻量应用服务器 → 远程连接，或使用本地终端 SSH。

## 第二步：安装依赖

```bash
# 安装 Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
source "$HOME/.cargo/env"

# 安装 Node.js
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt install -y nodejs

# 安装 Nginx
apt update && apt install -y nginx certbot python3-certbot-nginx
```

## 第三步：克隆项目

```bash
git clone <your-repo-url>
cd ducia-listing-framework
```

## 第四步：配置

编辑 `config/site.json` 设置站点名称：

```json
{ "name": "我的文档站" }
```

编辑 `config/auth.json` 修改 JWT 密钥（务必更换默认值）：

```json
{ "jwt_secret": "生成一个随机字符串" }
```

```bash
# 生成随机密钥
openssl rand -hex 32
```

编辑 `config/sequence.json` 修改管理员登录序列（可选）：

```json
{ "sequence": [3, 1, 4, 2, 4] }
```

## 第五步：构建并启动

```bash
# 安装前端依赖并构建
npm install
npm run build

# 编译后端
cd backend && cargo build --release && cd ..

# 启动服务
nohup ./backend/target/release/ducia-server > /tmp/ducia-server.log 2>&1 &
```

## 第六步：配置防火墙

默认服务监听 `0.0.0.0:3001`，需要在云服务器防火墙放行端口。

**腾讯云控制台操作**：

1. 进入轻量应用服务器 → 防火墙
2. 添加规则：协议 `TCP`，端口 `3001`，策略 `允许`
3. 保存

验证：

```bash
curl http://<服务器IP>:3001/api/locales
# 应返回语言列表 JSON
```

浏览器访问 `https://<服务器IP>:3001` 即可看到文档站。

## 第七步：配置 Nginx 反向代理（推荐）

使用域名访问并开启 HTTPS：

### 安装 Nginx 和 Certbot

```bash
apt update && apt install -y nginx certbot python3-certbot-nginx
```

### 配置站点

创建 `/etc/nginx/sites-available/ducia`：

```nginx
server {
    listen 80;
    server_name docs.example.com;   # 替换为你的域名
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name docs.example.com;

    ssl_certificate     /etc/letsencrypt/live/docs.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/docs.example.com/privkey.pem;

    location / {
        proxy_pass http://127.0.0.1:3001;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
    }
}
```

启用站点：

```bash
ln -s /etc/nginx/sites-available/ducia /etc/nginx/sites-enabled/
rm /etc/nginx/sites-enabled/default
nginx -t && systemctl reload nginx
```

### 申请 HTTPS 证书

```bash
certbot --nginx -d docs.example.com
```

按提示操作，Certbot 自动申请 Let's Encrypt 证书并更新 Nginx 配置。

### 自动续期

```bash
# certbot 已自动添加定时任务，验证：
systemctl status certbot.timer
```

## 第八步：开机自启

创建 systemd 服务文件 `/etc/systemd/system/ducia.service`：

```ini
[Unit]
Description=Ducia Server
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/root/ducia-listing-framework
ExecStart=/root/ducia-listing-framework/backend/target/release/ducia-server
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

启用服务：

```bash
systemctl daemon-reload
systemctl enable ducia
systemctl start ducia
```

## 更新部署

使用 `make deploy` 一键部署：

```bash
# 1. 编辑部署配置
cp scripts/deploy.conf.example scripts/deploy.conf
vim scripts/deploy.conf

# 2. 部署（首次自动安装 Nginx + HTTPS）
make deploy
```

或手动更新：

```bash
cd ducia-listing-framework
git pull
npm install && npm run build
cd backend && cargo build --release && cd ..
systemctl restart ducia
```

## 常用运维命令

```bash
# 查看日志
journalctl -u ducia -f

# 重启服务
systemctl restart ducia

# 备份数据
tar -czf backup-$(date +%Y%m%d).tar.gz config/ docs/ data/

# 恢复数据
tar -xzf backup-20240623.tar.gz
```

## 完整架构

```text
Internet
  │
  ▼
Nginx (:80/:443) ─── 反向代理 ──→ ducia-server (:3001)
  │                                  │
  ├── HTTPS (Let's Encrypt)          ├── serve dist/ (前端静态文件)
  └── 域名 docs.example.com          ├── config/ (配置文件)
                                     ├── docs/ (文档内容)
                                     └── data/ (SQLite 数据)
```
