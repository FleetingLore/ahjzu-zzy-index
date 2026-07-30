#!/usr/bin/env bash
set -euo pipefail

# scripts/build-docs.sh -- build mdbook docs from cached binary

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BIN_DIR="$ROOT_DIR/.bin"
MDBOOK_VERSION="v0.4.44"
MDBOOK="$BIN_DIR/mdbook"

mkdir -p "$BIN_DIR"

if [ ! -x "$MDBOOK" ]; then
    echo "downloading mdbook ${MDBOOK_VERSION}..."
    case "$(uname -s)" in
        Darwin)  ARCH="x86_64-apple-darwin" ;;
        Linux)   ARCH="x86_64-unknown-linux-gnu" ;;
        *)       echo "unsupported OS"; exit 1 ;;
    esac
    URL="https://github.com/rust-lang/mdBook/releases/download/${MDBOOK_VERSION}/mdbook-${MDBOOK_VERSION}-${ARCH}.tar.gz"
    curl -sSL "$URL" | tar -xz -C "$BIN_DIR"
    chmod +x "$MDBOOK"
    echo "[OK] mdbook installed"
fi

echo "building docs..."
cd "$ROOT_DIR"
"$MDBOOK" build book
echo "[OK] docs built to book/book/"

if [ "${1:-}" = "--serve" ]; then
    echo "serving: http://localhost:3000"
    "$MDBOOK" serve book
fi
