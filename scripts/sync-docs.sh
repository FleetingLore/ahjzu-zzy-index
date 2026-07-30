#!/usr/bin/env bash
set -euo pipefail

# scripts/sync-docs.sh -- sync local docs to remote server

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

# load config
if [ -f "scripts/deploy.conf" ]; then
    source "scripts/deploy.conf"
fi

SERVER="${DEPLOY_SERVER:?set DEPLOY_SERVER}"
REMOTE_USER="${DEPLOY_USER:?set DEPLOY_USER}"
REMOTE_PATH="${DEPLOY_PATH:?set DEPLOY_PATH}"
SSH_PORT="${DEPLOY_PORT:-22}"

echo "=========================================="
echo "  sync docs to $REMOTE_USER@$SERVER"
echo "=========================================="

if [ ! -d "docs" ]; then
    echo "[ERR] docs/ not found"
    exit 1
fi

DOC_COUNT=$(find docs -name "*.md" -type f | wc -l | tr -d ' ')
echo "local docs: $DOC_COUNT"

echo "syncing..."
rsync -avz --delete \
    --exclude='.DS_Store' \
    docs/ "$REMOTE_USER@$SERVER:$REMOTE_PATH/docs/" -e "ssh -p $SSH_PORT"

echo "syncing doc map..."
scp -P "$SSH_PORT" config/docs.json "$REMOTE_USER@$SERVER:/tmp/docs.new.json"
ssh -p "$SSH_PORT" "$REMOTE_USER@$SERVER" << EOF
    set -euo pipefail
    cd "$REMOTE_PATH"

    python3 << 'PY'
import json, os
old_path = 'config/docs.json'
new_path = '/tmp/docs.new.json'
old = {}
if os.path.exists(old_path):
    with open(old_path) as f:
        old = json.load(f)
with open(new_path) as f:
    new = json.load(f)
if 'next_id' in new:
    old['next_id'] = max(old.get('next_id', 1), new['next_id'])
old.setdefault('docs', {})
old['docs'].update(new.get('docs', {}))
with open(old_path, 'w') as f:
    json.dump(old, f, indent=2, ensure_ascii=False)
print('doc map merged')
PY
    rm /tmp/docs.new.json || true
    chown -R $REMOTE_USER:$REMOTE_USER docs config/docs.json || true
    echo "sync done"
EOF

echo ""
echo "[OK] sync complete"
echo "    run 'make deploy' to restart service if needed"
