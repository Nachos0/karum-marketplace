# Pilot Readiness Plan

## Architecture findings
- Backend API: `Karum.Api` (.NET 10), bound to `5092` in `launchSettings` and `run_karum.sh`.
- Merchant dashboard: `merchant-dashboard` (Vite + React).
- Admin panel: `admin-panel` (Vite + React).
- Legacy catalog: `Karum.Api/wwwroot/catalog` (static JS).
- New private catalog module: `private-catalog` (Vite + React).

## Changes implemented
- Added secure guest-order claim API: `POST /api/catalog/orders/{orderNumber}/claim` (retailer auth + phone match).
- Tightened CORS in `Program.cs` to configured origins (no `AllowAnyOrigin` in production).
- Added merchant dashboard PWA baseline (manifest + service worker + mobile nav).
- Added Vite+React private catalog app scaffold and API flow.

## Remaining risks
- OTP is currently development-first; real SMS provider and anti-abuse checks are still required.
- Some controllers still return verbose errors in 500 responses.
- `private-catalog` needs deployment wiring (build + host path) before production traffic.
