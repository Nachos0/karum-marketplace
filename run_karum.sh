#!/bin/bash
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$PATH:$HOME/.dotnet/tools"
API_ORIGIN="${KARUM_API_ORIGIN:-http://127.0.0.1:5092}"
API_BASE="${API_ORIGIN%/}/api"
LAN_IP="$(ip route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -n 1)"
if [ -z "$LAN_IP" ]; then
    LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
fi
if [ -n "${KARUM_PUBLIC_API_ORIGIN:-}" ]; then
    PUBLIC_API_ORIGIN="$KARUM_PUBLIC_API_ORIGIN"
elif [ -n "$LAN_IP" ]; then
    PUBLIC_API_ORIGIN="http://$LAN_IP:5092"
else
    PUBLIC_API_ORIGIN="$API_ORIGIN"
fi

echo "========================================="
echo "   Kārum Wholesale - MVP Platform Start"
echo "========================================="
echo ""

cleanup() {
    [ -n "${BACKEND_PID:-}" ] && kill "$BACKEND_PID" 2>/dev/null
    [ -n "${MERCHANT_PID:-}" ] && kill "$MERCHANT_PID" 2>/dev/null
    [ -n "${ADMIN_PID:-}" ] && kill "$ADMIN_PID" 2>/dev/null
    [ -n "${CATALOG_PID:-}" ] && kill "$CATALOG_PID" 2>/dev/null
}

trap cleanup EXIT INT TERM

# ── Ensure React Catalog Build Exists ──────────────────────────────────────────
if [ ! -f "$SCRIPT_DIR/Karum.Api/wwwroot/catalog-react/index.html" ]; then
    echo "[0] React catalog build missing. Attempting deploy..."
    if [ -x "$SCRIPT_DIR/scripts/deploy_private_catalog.sh" ]; then
        if ! "$SCRIPT_DIR/scripts/deploy_private_catalog.sh"; then
            echo "    WARN: Could not deploy React catalog automatically."
            echo "    Run: bash scripts/deploy_private_catalog.sh"
        fi
    else
        echo "    WARN: Deploy script not found: scripts/deploy_private_catalog.sh"
    fi
fi

# ── Backend ────────────────────────────────────────────────────────────────────
echo "[1] Starting Backend API ($API_ORIGIN)..."
cd "$SCRIPT_DIR/Karum.Api"

if command -v pg_isready >/dev/null 2>&1; then
    if ! pg_isready -h localhost -p 5432 >/dev/null 2>&1; then
        echo "    WARN: PostgreSQL may not be ready on localhost:5432"
    fi
fi

ASPNETCORE_URLS="http://0.0.0.0:5092" \
CATALOG_PUBLIC_BASE_URL="$PUBLIC_API_ORIGIN" \
Features__PrivateCatalogEnabled=true \
DISABLE_HTTPS_REDIRECT=true \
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
KARUM_API_ORIGIN="$API_ORIGIN" VITE_API_URL="$API_BASE" VITE_CATALOG_ORIGIN="$PUBLIC_API_ORIGIN" npm run dev &
MERCHANT_PID=$!
echo "    PID: $MERCHANT_PID"

# ── Admin Panel (Vite, port 5174) ─────────────────────────────────────────────
echo "[3] Starting Admin Panel (port 5174)..."
cd "$SCRIPT_DIR/admin-panel"
if [ ! -d node_modules ]; then
    echo "    Installing dependencies..."
    npm install --silent
fi
KARUM_API_ORIGIN="$API_ORIGIN" VITE_API_URL="$API_BASE" VITE_CATALOG_ORIGIN="$PUBLIC_API_ORIGIN" npm run dev &
ADMIN_PID=$!
echo "    PID: $ADMIN_PID"

# ── Private Catalog (Vite, port 5175) ─────────────────────────────────────────
echo "[4] Starting Private Catalog (port 5175)..."
cd "$SCRIPT_DIR/private-catalog"
if [ ! -d node_modules ] || [ ! -x node_modules/.bin/vite ]; then
    echo "    Installing dependencies..."
    npm install --silent
fi
if [ ! -x node_modules/.bin/vite ]; then
    echo "    ERROR: private-catalog dependencies are incomplete (vite missing)."
    echo "    Run: cd private-catalog && npm install"
    exit 1
fi
VITE_API_URL="$API_BASE" npm run dev &
CATALOG_PID=$!
echo "    PID: $CATALOG_PID"

sleep 3

echo ""
echo "========================================="
echo "  Merchant: http://localhost:5173"
echo "  Admin:    http://localhost:5174"
echo "  API:      $API_ORIGIN"
echo "  Catalog (LAN): $PUBLIC_API_ORIGIN/m/{merchant-slug}"
echo "  Catalog Dev: http://localhost:5175/m/{merchant-slug}"
echo "========================================="
echo "[*] Services are running (Flutter not started). Press Ctrl+C to stop all."
wait
