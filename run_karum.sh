#!/bin/bash

echo "========================================="
echo "   Kārum Wholesale - MVP Platform Start"
echo "========================================="
echo ""
echo "[1] Starting the Backend API..."

cd Karum.Api
dotnet run &
BACKEND_PID=$!

echo "[*] Backend started with PID $BACKEND_PID"
echo "[*] Waiting 4 seconds for API warmup..."
sleep 4

echo "[2] Opening Merchant Dashboard in browser..."
xdg-open "http://localhost:5091" &>/dev/null &
sleep 1

echo "[3] Opening Admin Panel in browser..."
xdg-open "http://localhost:5091/admin" &>/dev/null &
sleep 1

echo "[4] Starting the Flutter Linux Retailer App..."
cd ../karum_retailer
flutter run -d linux

echo "[*] Flutter app closed. Cleaning up backend..."
kill $BACKEND_PID
echo "[*] Done. Kārum MVP closed."
