#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

EXCLUDES=(
  "!**/node_modules/**"
  "!**/dist/**"
  "!**/build/**"
  "!**/.git/**"
  "!**/bin/**"
  "!**/obj/**"
)
EXCLUDE_ARGS=()
for g in "${EXCLUDES[@]}"; do
  EXCLUDE_ARGS+=(-g "$g")
done

PATTERNS=( \
  -e 'mock' \
  -e 'demo' \
  -e 'sample' \
  -e 'fixture' \
  -e 'dummy' \
  -e 'fake' \
  -e 'placeholder' \
  -e 'fallback' \
  -e 'seed' \
  -e 'FALLBACK_' \
  -e 'INITIAL_' \
  -e 'defaultValue:' \
  -e 'localhost:' \
  -e 'const [A-Z0-9_]+ *= *\[' \
  -e 'static const .* = *\[' \
  -e '\?\? *USER' \
  -e '\?\? *MERCHANTS' \
  -e '\?\? *CATS' \
  -e '\?\? *PRODUCTS' \
)

echo "== Karum Hardcoded Data Audit =="
echo "Root: $ROOT_DIR"
echo

echo "[1/2] Suspicious matches"
rg -n --hidden "${EXCLUDE_ARGS[@]}" "${PATTERNS[@]}" admin-panel merchant-dashboard karum_retailer Karum.Api || true

echo
echo "[2/2] Suspicious files (unique)"
rg -l --hidden "${EXCLUDE_ARGS[@]}" "${PATTERNS[@]}" admin-panel merchant-dashboard karum_retailer Karum.Api | sort -u || true
