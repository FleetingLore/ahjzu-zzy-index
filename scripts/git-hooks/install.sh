#!/usr/bin/env bash
set -euo pipefail

# scripts/git-hooks/install.sh -- install pre-push hook

HOOK_DIR=".git/hooks"
mkdir -p "$HOOK_DIR"
cp scripts/git-hooks/pre-push "$HOOK_DIR/pre-push"
chmod +x "$HOOK_DIR/pre-push"
echo "[OK] pre-push hook installed. Delete $HOOK_DIR/pre-push to remove."
