# PWA And Catalog Implementation

## Merchant dashboard PWA
- Added `merchant-dashboard/public/manifest.webmanifest`.
- Added `merchant-dashboard/public/sw.js` with static-shell-only caching.
- Registered SW in `merchant-dashboard/src/main.tsx`.
- Added mobile bottom navigation in `merchant-dashboard/src/components/layout/Layout.tsx`.

## Private catalog (Vite + React)
- New app at `private-catalog`.
- Build base is `/catalog-react/` for API-hosted static deployment.
- Added deploy script `scripts/deploy_private_catalog.sh` to build and copy to `Karum.Api/wwwroot/catalog-react`.
- Backend route `/m/{slug}` and `/order/{slug}` now serve only `wwwroot/catalog-react/index.html`.
- Legacy static catalog (`Karum.Api/wwwroot/catalog`) removed.
- Uses API endpoints:
  - `GET /api/catalog/{slug}`
  - `POST /api/catalog/{slug}/orders`
  - `POST /api/auth/send-otp`
  - `POST /api/auth/verify-otp`
  - `POST /api/catalog/orders/{orderNumber}/claim`
  - `GET /api/orders/me`
  - `POST /api/orders/quick-reorder`

## Security hardening implemented in this phase
- Global error middleware now suppresses stack traces and exception internals outside development.
- CORS now requires explicit allowlist via `Cors:AllowedOrigins` in production.
