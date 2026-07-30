#!/usr/bin/env bash
set -euo pipefail

# scripts/run-dev.sh -- start backend + frontend dev servers

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

mkdir -p logs data docs config/i18n

trap 'echo "stopping..."; if [ -f "$ROOT_DIR/.dev_backend.pid" ]; then kill "$(cat $ROOT_DIR/.dev_backend.pid)" 2>/dev/null || true; rm -f "$ROOT_DIR/.dev_backend.pid"; fi; exit' INT TERM EXIT

# check dependencies
if ! command -v cargo >/dev/null 2>&1; then
  echo "[ERR] cargo not found -- https://rustup.rs/"
  exit 1
fi
if ! command -v npm >/dev/null 2>&1; then
  echo "[ERR] npm not found -- https://nodejs.org/"
  exit 1
fi

# create sample doc if docs/ is empty
if [ ! "$(ls -A docs/*.md 2>/dev/null)" ]; then
  echo "creating sample doc..."
  cat > docs/welcome.md << 'EOF'
# Welcome to Ducia

A lightweight document management system.

## Features

- Markdown rendering (math formulas $E=mc^2$)
- Authentication (sequence code / user login)
- Multi-language support (zh/en)
- Plugin architecture (storage/auth pluggable)

## Getting Started

Click the upload button to upload your first .md file.
EOF
fi

# install frontend deps on first run
if [ ! -d "node_modules" ]; then
  echo "installing frontend dependencies..."
  npm install
fi

echo "starting backend (cargo run -p ducia-server)..."
cd backend/server
cargo run > "$ROOT_DIR/logs/backend.log" 2>&1 &
echo $! > "$ROOT_DIR/.dev_backend.pid"
cd "$ROOT_DIR"

sleep 2
if curl -s http://127.0.0.1:3001/api/locales > /dev/null 2>&1; then
  echo "[OK] backend ready: http://127.0.0.1:3001"
else
  echo "backend starting... (see logs/backend.log)"
fi

echo "starting frontend: http://localhost:5173"
npm run dev
