#!/usr/bin/env bash

# tests/e2e-lock.sh -- lock feature end-to-end test
# usage: bash tests/e2e-lock.sh

set -euo pipefail

BASE="http://localhost:3001"
PASS=0
FAIL=0

log()  { echo "  [LOG] $*"; }
pass() { echo "  [PASS] $*"; ((PASS++)); }
fail() { echo "  [FAIL] $*"; ((FAIL++)); }

echo "=== lock e2e test ==="
echo ""

echo "1. get admin sequence"
SEQ=$(curl -sf "$BASE/api/admin/sequence" | grep -o '\[[0-9,]*\]')
log "sequence: $SEQ"
echo ""

echo "2. create admin session"
TOKEN=$(curl -sf -X POST "$BASE/api/admin/session")
log "token: ${TOKEN:0:20}..."
echo ""

echo "3. check doc 1 current state"
DOC=$(curl -sf "$BASE/api/cats/1")
log "doc: $DOC"
DEPRECATED=$(echo "$DOC" | grep -o '"deprecated":[^,}]*' | cut -d: -f2)
if [ "$DEPRECATED" = "true" ]; then
    log "doc is deprecated, restoring..."
    curl -sf -X PUT "$BASE/api/cats/1/deprecated" \
        -H "Content-Type: application/json" \
        -H "X-Session-Token: $TOKEN" \
        -d '{"deprecated":false}' > /dev/null
fi
echo ""

echo "4. lock doc"
LOCK_RES=$(curl -sf -X PUT "$BASE/api/cats/1/lock" \
    -H "Content-Type: application/json" \
    -H "X-Session-Token: $TOKEN" \
    -d '{"locked":true}')
log "lock result: $LOCK_RES"
echo ""

echo "5. verify locked (admin view)"
DOC=$(curl -sf "$BASE/api/cats/1")
LOCKED=$(echo "$DOC" | grep -o '"locked":[^,}]*' | cut -d: -f2)
log "locked = $LOCKED"
if [ "$LOCKED" = "true" ]; then
    pass "admin confirms: doc is locked"
else
    fail "admin expects locked=true, got $LOCKED"
fi
echo ""

echo "6. logout"
curl -sf -X DELETE "$BASE/api/admin/session" \
    -H "X-Session-Token: $TOKEN" > /dev/null
log "session destroyed"
echo ""

echo "7. verify locked (visitor view)"
DOC=$(curl -sf "$BASE/api/cats/1")
LOCKED=$(echo "$DOC" | grep -o '"locked":[^,}]*' | cut -d: -f2)
DEPRECATED=$(echo "$DOC" | grep -o '"deprecated":[^,}]*' | cut -d: -f2)
log "locked = $LOCKED, deprecated = $DEPRECATED"
if [ "$LOCKED" = "true" ]; then
    pass "visitor confirms: doc is locked"
else
    fail "visitor expects locked=true, got $LOCKED"
fi
echo ""

echo "8. cleanup: unlock + restore"
TOKEN=$(curl -sf -X POST "$BASE/api/admin/session")
curl -sf -X PUT "$BASE/api/cats/1/lock" \
    -H "Content-Type: application/json" \
    -H "X-Session-Token: $TOKEN" \
    -d '{"locked":false}' > /dev/null
curl -sf -X PUT "$BASE/api/cats/1/deprecated" \
    -H "Content-Type: application/json" \
    -H "X-Session-Token: $TOKEN" \
    -d '{"deprecated":false}' > /dev/null
log "cleanup done"
echo ""

echo "=== result: $PASS passed, $FAIL failed ==="
if [ "$FAIL" -gt 0 ]; then exit 1; fi
