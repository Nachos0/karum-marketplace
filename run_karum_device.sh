#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$PATH:$HOME/.dotnet/tools"

# Override when needed:
#   KARUM_LAN_IP=192.168.10.176 ./run_karum_device.sh
#   KARUM_DEVICE_ID=AX3C025722000087 ./run_karum_device.sh
detect_lan_ip() {
  if command -v ip >/dev/null 2>&1; then
    ip -4 route get 1.1.1.1 2>/dev/null | awk '/src/ {for (i=1;i<=NF;i++) if ($i=="src") {print $(i+1); exit}}'
    return 0
  fi
  if command -v hostname >/dev/null 2>&1; then
    hostname -i 2>/dev/null | awk '{print $1}'
    return 0
  fi
  return 1
}

LAN_IP="${KARUM_LAN_IP:-$(detect_lan_ip)}"
API_PORT="${KARUM_API_PORT:-5092}"
API_ORIGIN="http://${LAN_IP}:${API_PORT}"
API_BASE="${API_ORIGIN}/api"

echo "========================================="
echo "   Kārum Wholesale - Device Launcher"
echo "========================================="
echo "LAN IP:    ${LAN_IP}"
echo "API URL:   ${API_BASE}"
echo ""

cleanup() {
  [ -n "${BACKEND_PID:-}" ] && kill "$BACKEND_PID" 2>/dev/null || true
  [ -n "${MERCHANT_PID:-}" ] && kill "$MERCHANT_PID" 2>/dev/null || true
  [ -n "${ADMIN_PID:-}" ] && kill "$ADMIN_PID" 2>/dev/null || true
}

trap cleanup EXIT INT TERM

echo "[1] Starting Backend API on 0.0.0.0:${API_PORT}..."
cd "$SCRIPT_DIR/Karum.Api"
dotnet run --urls "http://0.0.0.0:${API_PORT}" &
BACKEND_PID=$!
echo "    PID: $BACKEND_PID"

echo "[*] Waiting for API..."
for i in $(seq 1 45); do
  if curl -sf "${API_BASE}/settings/exchange-rate" >/dev/null 2>&1; then
    echo "    API ready after ${i}s"
    break
  fi
  sleep 1
done

echo "[2] Starting Merchant Dashboard (5173)..."
cd "$SCRIPT_DIR/merchant-dashboard"
[ -d node_modules ] || npm install --silent
KARUM_API_ORIGIN="$API_ORIGIN" npm run dev &
MERCHANT_PID=$!
echo "    PID: $MERCHANT_PID"

echo "[3] Starting Admin Panel (5174)..."
cd "$SCRIPT_DIR/admin-panel"
[ -d node_modules ] || npm install --silent
KARUM_API_ORIGIN="$API_ORIGIN" npm run dev &
ADMIN_PID=$!
echo "    PID: $ADMIN_PID"

sleep 3
echo ""
echo "Dashboards:"
echo "  Merchant: http://localhost:5173"
echo "  Admin:    http://localhost:5174"
echo ""

echo "[4] Detecting Android phone..."
cd "$SCRIPT_DIR/karum_retailer"
if [ -n "${KARUM_DEVICE_ID:-}" ]; then
  DEVICE="$KARUM_DEVICE_ID"
else
  DEVICE="$(flutter devices 2>/dev/null | awk -F'•' '/android/{gsub(/^[[:space:]]+|[[:space:]]+$/, "", $2); print $2; exit}')"
fi

if [ -z "${DEVICE:-}" ]; then
  echo "No Android device found."
  echo "Set KARUM_DEVICE_ID or connect phone with USB debugging, then retry."
  exit 1
fi

echo "    Target device: $DEVICE"
echo "    Launching Flutter with API_URL=${API_BASE}"
flutter run -d "$DEVICE" --dart-define="API_URL=${API_BASE}"

echo ""
echo "[*] Flutter app closed. Stopping backend and dashboards..."
