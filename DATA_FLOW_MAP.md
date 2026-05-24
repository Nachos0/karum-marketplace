# DATA_FLOW_MAP

Date: 2026-05-24

## Architecture Summary
- Frontend web admin: React 19 + Vite + TypeScript + TanStack Query + Zustand (`admin-panel`).
- Frontend web supplier: React 19 + Vite + TypeScript + TanStack Query + Zustand (`merchant-dashboard`).
- Frontend retailer mobile: Flutter + Riverpod + Dio + GoRouter + Secure Storage + SharedPreferences (`karum_retailer`).
- Backend: ASP.NET Core (`Karum.Api`) with controllers-based REST API.
- DB/ORM: PostgreSQL via EF Core (Npgsql).
- Realtime: SignalR hub (`/hubs/realtime`) with optional Redis backplane.
- Auth: JWT bearer tokens, role claims (`Retailer`, `Merchant`, `SuperAdmin`).
- Config: env + appsettings + Flutter `String.fromEnvironment` defaults.

## Source Of Truth By Entity

### Product
- Source of truth: `Products` + `ProductPriceTiers` tables.
- Write paths:
  - Merchant create/update: `MerchantMeController` (`POST/PUT/PATCH /merchants/me/products...`).
- Read paths:
  - Merchant dashboard: `/merchants/me/products`.
  - Retailer catalog: `/products`, `/products/new`, `/products/specials`, `/products/{id}`.
  - Admin catalog: `/admin/products`.
- Broken/at-risk:
  - Admin order detail previously read current product name, not snapshot (fixed to prefer `OrderItem.ProductName`).

### Supplier (Merchant)
- Source of truth: `Merchants` table.
- Write paths:
  - Merchant self-edit: `PATCH /merchants/me/profile`.
  - Admin verify/suspend/create: `/admin/merchants...`.
- Read paths:
  - Merchant settings: `/merchants/me/profile`.
  - Admin merchants: `/admin/merchants`.
  - Retailer merchant list/details: `/merchants`, `/merchants/{id}`.
- Broken/at-risk:
  - `city` and `minimumOrderValueIQD` were sent by frontend but ignored by backend (fixed).

### Retailer
- Source of truth: `Retailers` table + related support/address/credit tables.
- Write paths:
  - Retailer profile: `PATCH /retailers/me`.
  - Retailer addresses: `/retailers/me/addresses...`.
- Read paths:
  - Retailer app: `/retailers/me`, `/retailers/me/stats`, `/retailers/me/addresses`, etc.
  - Admin retailer list: `/admin/retailers`.
- Broken/at-risk:
  - Retailer Flutter screens still fallback to static `USER` constants in several active routes.

### Order
- Source of truth: `Orders` + `OrderItems` tables.
- Write paths:
  - Retailer checkout: `POST /orders`.
  - Merchant status updates: `PATCH /merchants/me/orders/{id}/status`.
  - Admin force status: `PATCH /admin/orders/{id}/status`.
- Read paths:
  - Retailer orders: `/orders/me`, `/orders/{id}`.
  - Merchant orders: `/merchants/me/orders`.
  - Admin orders: `/admin/orders`, `/admin/orders/{id}`.
- Broken/at-risk:
  - Merchant UI accepted an order into `Accepted` state but had no dedicated tab, creating apparent disappearance from workflow (fixed with Accepted tab).

### Categories / Locations / Units
- Categories:
  - Source: derived from `Products` in `GET /products/categories`.
- Locations:
  - Source: `DeliveryZones` table via `GET /locations/iraq`.
- Units:
  - Source: product enum values in backend model.
- Broken/at-risk:
  - Admin + merchant web were using hardcoded fallback locations on API failure (fixed).
  - Retailer mobile still contains fallback location and static category datasets (not fixed).

## Cache / State Notes
- Web apps use TanStack Query with mutation invalidation in most flows.
- Merchant settings save now explicitly refetches profile after patch.
- Retailer mobile has two overlapping data stacks (`core/providers/app_providers.dart` and `providers/api_providers.dart`), increasing drift risk.
