# Current Platform Map

## 1) System Topology
- Backend: `Karum.Api` (.NET API, EF Core, PostgreSQL, JWT)
- Client A: `karum_retailer` (Flutter retailer app)
- Client B: `merchant-dashboard` (React/Vite merchant app)
- Client C: `admin-panel` (React/Vite super-admin app)

## 2) Runtime + Ports
- API: `http://localhost:5091` (routes under `/api/...`)
- Merchant dashboard: `http://localhost:5173`
- Admin panel: `http://localhost:5174`
- Orchestrated by `run_karum.sh`

## 3) Auth + Identity Flow
- Login method: OTP (`/api/auth/send-otp`, `/api/auth/verify-otp`)
- API issues JWT with role claim (`SuperAdmin`, `Merchant`, `Retailer`)
- Token storage:
  - Retailer app: secure storage key `karum_jwt` (new layer), and legacy `auth_token` in older service layer
  - Merchant dashboard: `localStorage.karum_token`
  - Admin panel: `localStorage.karum_admin_token`

## 4) Backend Layering
- API host/middleware/config: `Karum.Api/Program.cs`
- Controllers: `Karum.Api/Controllers/*` (role-based endpoint groups)
- Business services: `Karum.Api/Services/*`
- Persistence: `Karum.Api/Data/KarumDbContext.cs`
- DB migrations: `Karum.Api/Migrations/*`

## 5) Endpoint Ownership

### Retailer app (`karum_retailer`)
- Auth: `/auth/send-otp`, `/auth/verify-otp`
- Browse/search: `/home`, `/products`, `/products/categories`, `/products/new`, `/products/specials`, `/search`, `/merchants`, `/merchants/{id}`, `/merchants/{id}/products`
- Orders: `/orders`, `/orders/me`, `/orders/me/stats`, `/orders/{id}`, `/orders/{id}/dispute`, `/orders/quick-reorder`
- Retailer profile + finance: `/retailers/me`, `/retailers/me/stats`, `/retailers/me/active-order`, `/retailers/me/points`, `/retailers/me/credit`, `/retailers/me/wallet`, `/retailers/me/referral`, `/retailers/me/reorder-suggestions`
- Notifications: `/notifications/me`, `/notifications/me/count`, `/notifications/me/read-all`, `/notifications/{id}/read`
- Utility: `/promotions/active`, `/favorites`, `/saved-lists`, `/settings/exchange-rate`

### Merchant dashboard (`merchant-dashboard`)
- Auth: `/auth/send-otp`, `/auth/verify-otp`
- Merchant me suite:
  - `/merchants/me/overview`, `/merchants/me/counts`
  - `/merchants/me/orders`, `/merchants/me/orders/{id}/status`, `/merchants/me/orders/export`
  - `/merchants/me/products`, `/merchants/me/products/{id}`, `/merchants/me/products/{id}/stock`, `/merchants/me/products/bulk-upload`, `/merchants/me/products/bulk-template`
  - `/merchants/me/inventory-alerts`, `/merchants/me/inventory/export`
  - `/merchants/me/analytics`
  - `/merchants/me/finances`, `/merchants/me/finances/export`
  - `/merchants/me/customers`
  - `/merchants/me/promotions` (+ patch/delete by id)
  - `/merchants/me/profile`, `/merchants/me/verification`
- Notifications: `/notifications/me`

### Admin panel (`admin-panel`)
- Auth: `/auth/send-otp`, `/auth/verify-otp`
- Admin suite (`/admin/...`):
  - `overview`, `counts`
  - `orders`, `orders/{id}`, `orders/{id}/status`
  - `merchants` (+ verify/deactivate/create)
  - `retailers` (+ credit-limit/suspend)
  - `disputes` (+ resolve)
  - `products` (+ approve)
  - `finances`
  - `platform-settings`
  - `exchange-rate`
  - `referral-rewards/pending`, `referral-rewards/{id}/credit`
  - `promotions`
  - `audit-log`
  - `team` (+ invite/role update)

## 6) Core Data Domains
- Identity/users: `User`, `SuperAdmin`, `Merchant`, `Retailer`
- Commerce: `Product`, `ProductPriceTier`, `Order`, `OrderItem`
- Financial: `Wallet`, `WalletTransaction`, `RetailerCredit`, `CreditTransaction`, `RepaymentSchedule`, `ExchangeRate`
- Growth/engagement: `ReferralReward`, `Promotion`, `RetailerPoints`, `PointsTransaction`, `Notification`
- Ops/governance: `Dispute`, `ErrorLog`, `SystemSetting`, `DeliveryZone`, favorites/saved lists

## 7) Data Flow by Journey
1. Retailer order:
   OTP login -> browse/search products -> add cart -> checkout (`/orders`) -> merchant processes order (`/merchants/me/orders...`) -> status updates reflected to retailer (`/orders/me`, notifications)
2. Merchant ops:
   OTP login -> manage catalog/stock/promotions -> monitor orders/customers/finances/analytics -> export reports
3. Admin governance:
   OTP login -> monitor platform KPIs, verify/deactivate merchants, manage disputes/retailer credit/exchange rate/promotions/team/settings

## 8) Known Architecture Risks
1. Flutter has duplicated API stacks (`api_client.dart` vs `api_service.dart`) and token-key mismatch (`karum_jwt` vs `auth_token`)
2. Root-level `Data/Models` appear legacy; active backend is under `Karum.Api/`
3. Hardcoded fallback API URL exists in Flutter endpoint constants (`String.fromEnvironment` default), which can drift across machines
