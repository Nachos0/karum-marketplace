#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$PATH:$HOME/.dotnet/tools"
API_ORIGIN="${KARUM_API_ORIGIN:-http://localhost:5092}"
API_BASE="${API_ORIGIN%/}/api"

echo "========================================="
echo "   Kārum Wholesale - MVP Platform Start"
echo "========================================="
echo ""

cleanup() {
    [ -n "${BACKEND_PID:-}" ] && kill "$BACKEND_PID" 2>/dev/null
    [ -n "${MERCHANT_PID:-}" ] && kill "$MERCHANT_PID" 2>/dev/null
    [ -n "${ADMIN_PID:-}" ] && kill "$ADMIN_PID" 2>/dev/null
}

trap cleanup EXIT INT TERM

# ── Backend ────────────────────────────────────────────────────────────────────
echo "[1] Starting Backend API ($API_ORIGIN)..."
cd "$SCRIPT_DIR/Karum.Api"

if command -v pg_isready >/dev/null 2>&1; then
    if ! pg_isready -h localhost -p 5432 >/dev/null 2>&1; then
        echo "    WARN: PostgreSQL may not be ready on localhost:5432"
    fi
fi

dotnet run &
BACKEND_PID=$!
echo "    PID: $BACKEND_PID"

echo "[*] Waiting for API to be ready..."
for i in $(seq 1 40); do
    if curl -sf "$API_BASE/settings/exchange-rate" >/dev/null 2>&1; then
        echo "    API ready after ${i}s"
        break
    fi
    sleep 1
done

# ── Merchant Dashboard (Vite, port 5173) ──────────────────────────────────────
echo "[2] Starting Merchant Dashboard (port 5173)..."
cd "$SCRIPT_DIR/merchant-dashboard"
if [ ! -d node_modules ]; then
    echo "    Installing dependencies..."
    npm install --silent
fi
KARUM_API_ORIGIN="$API_ORIGIN" npm run dev &
MERCHANT_PID=$!
echo "    PID: $MERCHANT_PID"

# ── Admin Panel (Vite, port 5174) ─────────────────────────────────────────────
echo "[3] Starting Admin Panel (port 5174)..."
cd "$SCRIPT_DIR/admin-panel"
if [ ! -d node_modules ]; then
    echo "    Installing dependencies..."
    npm install --silent
fi
KARUM_API_ORIGIN="$API_ORIGIN" npm run dev &
ADMIN_PID=$!
echo "    PID: $ADMIN_PID"

sleep 3

echo ""
echo "========================================="
echo "  Merchant: http://localhost:5173"
echo "  Admin:    http://localhost:5174"
echo "  API:      $API_ORIGIN"
echo "========================================="

# ── Flutter ────────────────────────────────────────────────────────────────────
echo "[4] Starting Flutter Retailer App..."
cd "$SCRIPT_DIR/karum_retailer"
DEVICE=$(flutter devices 2>/dev/null | grep -E "emulator|android" | head -1 | awk -F'•' '{print $2}' | xargs)

if [ -n "$DEVICE" ]; then
    echo "    Target: Android emulator ($DEVICE)"
    flutter run -d "$DEVICE" --dart-define=API_URL=http://10.0.2.2:5092/api
else
    echo "    Target: Linux desktop"
    flutter run -d linux --dart-define=API_URL="$API_BASE"
fi

echo ""
echo "[*] Flutter app closed. Stopping backend and dashboards..."
