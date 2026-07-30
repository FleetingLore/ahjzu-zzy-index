#!/usr/bin/env bash

# scripts/stop-dev.sh -- stop dev server

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if [ -f "$ROOT_DIR/.dev_backend.pid" ]; then
  PID=$(cat "$ROOT_DIR/.dev_backend.pid")
  echo "stopping backend (PID: $PID)..."
  kill "$PID" 2>/dev/null || true
  rm -f "$ROOT_DIR/.dev_backend.pid"
  echo "[OK] stopped"
else
  echo "no running backend process"
fi
