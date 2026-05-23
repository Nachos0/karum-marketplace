#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$PATH:$HOME/.dotnet/tools"

echo "========================================="
echo "   Kārum Wholesale - MVP Platform Start"
echo "========================================="
echo ""

# ── Backend ────────────────────────────────────────────────────────────────────
echo "[1] Starting Backend API (port 5091)..."
cd "$SCRIPT_DIR/Karum.Api"

# DB preflight (PostgreSQL)
if command -v pg_isready >/dev/null 2>&1; then
    if ! pg_isready -h localhost -p 5432 >/dev/null 2>&1; then
        echo "    ERROR: PostgreSQL is not ready on localhost:5432"
        echo "    Start PostgreSQL first, then run this script again."
        exit 1
    fi
else
    echo "    WARN: pg_isready not found; skipping DB readiness check."
fi

dotnet run &
BACKEND_PID=$!
echo "    PID: $BACKEND_PID"

echo "[*] Waiting for API to be ready..."
for i in $(seq 1 30); do
    if curl -sf http://localhost:5091/health >/dev/null 2>&1 || \
       curl -sf http://localhost:5091/api/settings/exchange-rate >/dev/null 2>&1; then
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
npm run dev &
MERCHANT_PID=$!
echo "    PID: $MERCHANT_PID"

# ── Admin Panel (Vite, port 5174) ─────────────────────────────────────────────
echo "[3] Starting Admin Panel (port 5174)..."
cd "$SCRIPT_DIR/admin-panel"
if [ ! -d node_modules ]; then
    echo "    Installing dependencies..."
    npm install --silent
fi
npm run dev &
ADMIN_PID=$!
echo "    PID: $ADMIN_PID"

# Wait for Vite servers to start
sleep 3

# Open browsers


# ── Flutter ────────────────────────────────────────────────────────────────────
echo "[4] Starting Flutter Retailer App..."
cd "$SCRIPT_DIR/karum_retailer"

# Detect target: prefer Android emulator if running, else Linux desktop
DEVICE=$(flutter devices 2>/dev/null | grep -E "emulator|android" | head -1 | awk -F'•' '{print $2}' | xargs)

if [ -n "$DEVICE" ]; then
    echo "    Target: Android emulator ($DEVICE)"
    flutter run -d "$DEVICE" \
        --dart-define=API_URL=http://10.0.2.2:5091/api
else
    echo "    Target: Linux desktop"
    flutter run -d linux  \
        --dart-define=API_URL=http://localhost:5091/api
fi

# ── Cleanup ────────────────────────────────────────────────────────────────────
echo ""
echo "[*] Flutter app closed. Stopping all services..."
kill $BACKEND_PID 2>/dev/null
kill $MERCHANT_PID 2>/dev/null
kill $ADMIN_PID 2>/dev/null
echo "[*] Done."
