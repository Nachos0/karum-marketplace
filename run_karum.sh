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
echo "[*] Waiting 3 seconds for API warmup..."
sleep 3

echo "[2] Starting the Flutter Linux Retailer App..."
cd ../karum_retailer
flutter run -d linux

echo "[*] Flutter app closed. Cleaning up backend..."
kill $BACKEND_PID
echo "[*] Done. Kārum MVP closed."
