#!/usr/bin/env bash
set -euo pipefail

# deploy.sh -- deploy to remote server (called by make deploy / make nginx)

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$SCRIPT_DIR"

# load config: env vars override scripts/deploy.conf
if [ -f "$ROOT_DIR/scripts/deploy.conf" ]; then
    source "$ROOT_DIR/scripts/deploy.conf"
fi

SERVER="${DEPLOY_SERVER:?set DEPLOY_SERVER}"
REMOTE_USER="${DEPLOY_USER:?set DEPLOY_USER}"
REMOTE_PATH="${DEPLOY_PATH:?set DEPLOY_PATH}"
DOMAIN="${DEPLOY_DOMAIN:?set DEPLOY_DOMAIN}"
SSH_PORT="${DEPLOY_PORT:-22}"
BACKEND_PORT="${BACKEND_PORT:-3001}"

MODE="${1:-deploy}"

RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; NC='\033[0m'
log() { echo -e "${CYAN}[*]${NC} $*"; }
ok()  { echo -e "${GREEN}[OK]${NC} $*"; }
err() { echo -e "${RED}[ERR]${NC} $*"; }

# ---- nginx: install and configure Nginx + HTTPS ----
setup_nginx() {
    local conf="/etc/nginx/conf.d/${DOMAIN}.conf"

    log "checking remote Nginx..."
    local has_nginx
    has_nginx=$(ssh -p "$SSH_PORT" "${REMOTE_USER}@${SERVER}" \
        "command -v nginx >/dev/null 2>&1 && echo yes || echo no")

    if [ "$has_nginx" = "no" ]; then
        log "installing Nginx + Certbot..."
        ssh -p "$SSH_PORT" "${REMOTE_USER}@${SERVER}" \
            "apt update -qq && apt install -y -qq nginx certbot python3-certbot-nginx"
        ok "Nginx installed"
    fi

    # check if our config file already exists
    local has_conf
    has_conf=$(ssh -p "$SSH_PORT" "${REMOTE_USER}@${SERVER}" \
        "[ -f $conf ] && echo yes || echo no")

    if [ "$has_conf" = "yes" ]; then
        local has_zzy
        has_zzy=$(ssh -p "$SSH_PORT" "${REMOTE_USER}@${SERVER}" \
            "grep -q 'location /zzy/' $conf 2>/dev/null && echo yes || echo no")
        if [ "$has_zzy" = "yes" ]; then
            ok "/zzy/ location already in ${DOMAIN}.conf, skip"
            return
        fi
        err "${DOMAIN}.conf exists but without /zzy/ location"
        log "Please manually add these location blocks inside the HTTPS server block:"
        echo ""
        echo "    location = /zzy {"
        echo "        return 301 /zzy/;"
        echo "    }"
        echo "    location /zzy/ {"
        echo "        alias ${REMOTE_PATH}/dist/;"
        echo "        try_files \$uri \$uri/ /zzy/index.html;"
        echo "    }"
        echo "    location /api/ {"
        echo "        proxy_pass http://127.0.0.1:${BACKEND_PORT};"
        echo "        proxy_set_header Host \$host;"
        echo "        proxy_set_header X-Real-IP \$remote_addr;"
        echo "        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;"
        echo "        proxy_set_header X-Forwarded-Proto https;"
        echo "    }"
        echo ""
        log "Then run: nginx -t && systemctl reload nginx"
        return
    fi

    # check if another config already serves this domain
    local other_conf
    other_conf=$(ssh -p "$SSH_PORT" "${REMOTE_USER}@${SERVER}" \
        "grep -rl 'server_name.*${DOMAIN}' /etc/nginx/conf.d/ /etc/nginx/sites-enabled/ 2>/dev/null | head -1 || true")

    if [ -n "$other_conf" ]; then
        err "Domain ${DOMAIN} already configured in: ${other_conf}"
        log "Please manually add the following location blocks to its HTTPS server block:"
        echo ""
        echo "    location = /zzy {"
        echo "        return 301 /zzy/;"
        echo "    }"
        echo "    location /zzy/ {"
        echo "        alias ${REMOTE_PATH}/dist/;"
        echo "        try_files \$uri \$uri/ /zzy/index.html;"
        echo "    }"
        echo "    location /api/ {"
        echo "        proxy_pass http://127.0.0.1:${BACKEND_PORT};"
        echo "        proxy_set_header Host \$host;"
        echo "        proxy_set_header X-Real-IP \$remote_addr;"
        echo "        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;"
        echo "        proxy_set_header X-Forwarded-Proto https;"
        echo "    }"
        echo ""
        log "Then run: nginx -t && systemctl reload nginx"
        return
    fi

    log "writing Nginx config (sub-path: /zzy/)..."
    ssh -p "$SSH_PORT" "${REMOTE_USER}@${SERVER}" "cat > $conf" << NGINXEOF
# HTTP -> HTTPS redirect
server {
    listen 80;
    server_name ${DOMAIN};
    return 301 https://\$host\$request_uri;
}

server {
    listen 443 ssl http2;
    server_name ${DOMAIN};

    ssl_certificate     /etc/letsencrypt/live/${DOMAIN}/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/${DOMAIN}/privkey.pem;

    # Exact redirect: /zzy -> /zzy/
    location = /zzy {
        return 301 /zzy/;
    }

    # SPA under /zzy/ sub-path
    location /zzy/ {
        alias ${REMOTE_PATH}/dist/;
        try_files \$uri \$uri/ /zzy/index.html;
    }

    # API proxy
    location /api/ {
        proxy_pass http://127.0.0.1:${BACKEND_PORT};
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
    }
}
NGINXEOF
    ok "Nginx config written"

    log "requesting HTTPS certificate..."
    ssh -p "$SSH_PORT" "${REMOTE_USER}@${SERVER}" \
        "systemctl stop nginx; certbot certonly --standalone -d ${DOMAIN} --non-interactive --agree-tos --email admin@${DOMAIN} 2>&1; systemctl start nginx" || true
    ok "certificate obtained"

    ssh -p "$SSH_PORT" "${REMOTE_USER}@${SERVER}" "nginx -t && systemctl reload nginx"
    ok "Nginx started"
}

# ---- deploy ----
do_deploy() {
    log "building frontend..."
    cd "$ROOT_DIR"
    npm install --silent
    npm run build
    ok "frontend built"

    log "packing..."
    local tmp_tar="/tmp/ducia-deploy.tar.gz"
    tar -czf "$tmp_tar" \
        --exclude=node_modules \
        --exclude=.git \
        --exclude=.github \
        --exclude=backend/target \
        --exclude=nohup.out \
        --exclude='*.tar.gz' \
        --exclude=docs \
        --exclude=config/docs.json \
        --exclude=data \
        dist/ config/ backend/
    ok "packed ($(du -h "$tmp_tar" | cut -f1))"

    log "uploading to ${SERVER}..."
    scp -P "$SSH_PORT" "$tmp_tar" "${REMOTE_USER}@${SERVER}:/tmp/"
    ok "uploaded"

    log "updating remote..."
    ssh -p "$SSH_PORT" "${REMOTE_USER}@${SERVER}" << ENDSSH
set -e
mkdir -p ${REMOTE_PATH}
cd ${REMOTE_PATH}

mkdir -p dist config docs data

[ -f config/docs.json ] && cp config/docs.json /tmp/docs.json.bak || true
tar -xzf /tmp/ducia-deploy.tar.gz
[ -f /tmp/docs.json.bak ] && mv /tmp/docs.json.bak config/docs.json || true
mkdir -p docs data

echo "  building backend..."
source "\$HOME/.cargo/env" 2>/dev/null || true
cd backend && cargo build --release --quiet 2>/dev/null || cargo build --release
cd ..

	# 只杀掉当前端口的旧进程
	fuser -k ${BACKEND_PORT}/tcp 2>/dev/null || true
	sleep 1
	DUCIA_PORT=${BACKEND_PORT} nohup ./backend/target/release/ducia-server > /tmp/ducia-server.log 2>&1 &

rm -f /tmp/ducia-deploy.tar.gz /tmp/docs.json.bak
ENDSSH
    ok "remote updated"

    setup_nginx

    rm -f "$tmp_tar"
    ok "deploy done -> https://${DOMAIN}"
}

# ---- entry ----
case "$MODE" in
    deploy)  do_deploy ;;
    nginx)   setup_nginx ;;
    *)       echo "usage: make deploy  or  make nginx"; exit 1 ;;
esac
