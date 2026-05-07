#!/bin/bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "========================================="
echo "   Kārum — Full Stack"
echo "========================================="

# Kill anything already on these ports
lsof -ti:5091 | xargs kill -9 2>/dev/null
lsof -ti:5173 | xargs kill -9 2>/dev/null
lsof -ti:5174 | xargs kill -9 2>/dev/null
sleep 1

# ── Backend ────────────────────────────────────────────────────────────────────
echo "[1] Starting backend (port 5091)..."
cd "$SCRIPT_DIR/Karum.Api"
dotnet run > /tmp/karum-api.log 2>&1 &
BACKEND_PID=$!
echo "    PID: $BACKEND_PID"

echo "[*] Waiting for API..."
for i in $(seq 1 30); do
    if curl -sf http://localhost:5091/api/auth/send-otp -X POST \
       -H "Content-Type: application/json" \
       -d '{"phoneNumber":"test"}' >/dev/null 2>&1; then
        echo "    API ready after ${i}s"
        break
    fi
    sleep 1
done

# ── Merchant Dashboard ─────────────────────────────────────────────────────────
echo "[2] Starting merchant dashboard (port 5173)..."
cd "$SCRIPT_DIR/merchant-dashboard"
npm run dev > /tmp/karum-dashboard.log 2>&1 &
DASHBOARD_PID=$!
echo "    PID: $DASHBOARD_PID"

# ── Admin Panel ────────────────────────────────────────────────────────────────
echo "[3] Starting admin panel (port 5174)..."
cd "$SCRIPT_DIR/admin-panel"
npm run dev > /tmp/karum-admin.log 2>&1 &
ADMIN_PID=$!
echo "    PID: $ADMIN_PID"

sleep 2
echo ""
echo "========================================="
echo "  Merchant  → http://localhost:5173"
echo "  Admin     → http://localhost:5174"
echo "  API logs  → tail -f /tmp/karum-api.log"
echo "  Admin log → tail -f /tmp/karum-admin.log"
echo "========================================="

xdg-open "http://localhost:5173" 2>/dev/null &
xdg-open "http://localhost:5174" 2>/dev/null &

# ── Wait / Cleanup ─────────────────────────────────────────────────────────────
trap "echo 'Stopping...'; kill $BACKEND_PID $DASHBOARD_PID $ADMIN_PID 2>/dev/null; exit" INT TERM

wait $DASHBOARD_PID
kill $BACKEND_PID $ADMIN_PID 2>/dev/null
