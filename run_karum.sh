#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "========================================="
echo "   Kārum Wholesale - MVP Platform Start"
echo "========================================="
echo ""

# ── Backend ────────────────────────────────────────────────────────────────────
echo "[1] Starting Backend API (port 5091)..."
cd "$SCRIPT_DIR/Karum.Api"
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

# ── Web dashboards ─────────────────────────────────────────────────────────────
echo "[2] Opening Merchant Dashboard..."
xdg-open "http://localhost:5091" &>/dev/null &

echo "[3] Opening Admin Panel..."
xdg-open "http://localhost:5091/admin" &>/dev/null &
sleep 1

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
    flutter run -d linux \
        --dart-define=API_URL=http://localhost:5091/api
fi

# ── Cleanup ────────────────────────────────────────────────────────────────────
echo ""
echo "[*] Flutter app closed. Stopping backend (PID $BACKEND_PID)..."
kill $BACKEND_PID 2>/dev/null
echo "[*] Done."
