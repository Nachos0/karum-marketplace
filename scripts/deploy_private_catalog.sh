#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/private-catalog"
TARGET_DIR="$ROOT_DIR/Karum.Api/wwwroot/catalog-react"

cd "$APP_DIR"
if [ ! -d node_modules ]; then
  npm install
fi
npm run build

rm -rf "$TARGET_DIR"
mkdir -p "$TARGET_DIR"
cp -R "$APP_DIR/dist"/* "$TARGET_DIR"/

echo "Private catalog deployed to $TARGET_DIR"
