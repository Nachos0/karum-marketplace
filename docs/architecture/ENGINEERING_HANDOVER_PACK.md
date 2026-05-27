# Engineering Handover Pack

Date: 2026-05-27
Scope: Current production-intent architecture in this repository.

## 1) Endpoint Matrix By Role

### Shared / Public
- `POST /api/auth/send-otp`: Send OTP for phone login.
- `POST /api/auth/verify-otp`: Verify OTP and issue JWT (role-aware response shape).
- `GET /api/locations/iraq`: Iraq location catalog.

### Retailer Role (`Authorize: Retailer`)
- Discovery and browse
- `GET /api/home`
- `GET /api/products`
- `GET /api/products/categories`
- `GET /api/products/new`
- `GET /api/products/specials`
- `GET /api/products/{id}`
- `GET /api/search`
- `GET /api/search/trending`
- `GET /api/merchants`
- `GET /api/merchants/{id}`
- `GET /api/merchants/{merchantId}/products`

- Checkout and orders
- `POST /api/orders`
- `GET /api/orders/me`
- `GET /api/orders/me/stats`
- `GET /api/orders/{id}`
- `POST /api/orders/{id}/dispute`
- `POST /api/orders/quick-reorder`

- Retailer profile, credit, wallet, loyalty
- `GET /api/retailers/me`
- `PATCH /api/retailers/me`
- `GET /api/retailers/me/stats`
- `GET /api/retailers/me/credit`
- `POST /api/retailers/me/credit/repay`
- `GET /api/retailers/me/wallet`
- `GET /api/retailers/me/points`
- `GET /api/retailers/me/reorder-suggestions`
- `GET /api/retailers/me/referral`
- `GET /api/retailers/me/active-order`

- Retailer utility features
- `GET /api/favorites`
- `POST /api/favorites`
- `DELETE /api/favorites/{productId}`
- `GET /api/saved-lists`
- `POST /api/saved-lists`
- `POST /api/saved-lists/{id}/items`
- `DELETE /api/saved-lists/{id}/items/{productId}`
- `POST /api/saved-lists/{id}/add-to-cart`
- `GET /api/promotions/active`

- Addresses and support
- `GET /api/retailers/me/addresses`
- `POST /api/retailers/me/addresses`
- `PATCH /api/retailers/me/addresses/{id}`
- `PATCH /api/retailers/me/addresses/{id}/default`
- `DELETE /api/retailers/me/addresses/{id}`
- `GET /api/retailers/me/support/tickets`
- `POST /api/retailers/me/support/tickets`
- `GET /api/retailers/me/support/tickets/{id}`
- `POST /api/retailers/me/support/tickets/{id}/messages`

- Notifications
- `GET /api/notifications/me`
- `GET /api/notifications/me/count`
- `POST /api/notifications/me/read-all`
- `PATCH /api/notifications/{id}/read`

### Merchant Role (`Authorize: Merchant`)
- `GET /api/merchants/me/overview`
- `GET /api/merchants/me/counts`
- `GET /api/merchants/me/orders`
- `PATCH /api/merchants/me/orders/{id}/status`
- `GET /api/merchants/me/orders/export`
- `GET /api/merchants/me/products`
- `POST /api/merchants/me/products`
- `PUT /api/merchants/me/products/{id}`
- `PATCH /api/merchants/me/products/{id}`
- `DELETE /api/merchants/me/products/{id}`
- `PATCH /api/merchants/me/products/{id}/stock`
- `GET /api/merchants/me/products/bulk-template`
- `POST /api/merchants/me/products/bulk-upload`
- `GET /api/merchants/me/inventory-alerts`
- `GET /api/merchants/me/inventory/export`
- `GET /api/merchants/me/analytics`
- `GET /api/merchants/me/finances`
- `GET /api/merchants/me/finances/export`
- `GET /api/merchants/me/customers`
- `GET /api/merchants/me/promotions`
- `POST /api/merchants/me/promotions`
- `PATCH /api/merchants/me/promotions/{id}`
- `DELETE /api/merchants/me/promotions/{id}`
- `GET /api/merchants/me/profile`
- `PATCH /api/merchants/me/profile`
- `POST /api/merchants/me/verification`
- `GET /api/notifications/me`

### SuperAdmin Role (`Authorize: SuperAdmin`)
- `GET /api/admin/overview`
- `GET /api/admin/counts`
- `GET /api/admin/orders`
- `GET /api/admin/orders/{id}`
- `PATCH /api/admin/orders/{id}/status`
- `GET /api/admin/merchants`
- `POST /api/admin/merchants`
- `PATCH /api/admin/merchants/{id}/verify`
- `PATCH /api/admin/merchants/{id}/deactivate`
- `GET /api/admin/retailers`
- `PATCH /api/admin/retailers/{id}/credit-limit`
- `PATCH /api/admin/retailers/{id}/suspend`
- `GET /api/admin/disputes`
- `PATCH /api/admin/disputes/{id}/resolve`
- `GET /api/admin/products`
- `PATCH /api/admin/products/{id}/approve`
- `GET /api/admin/finances`
- `GET /api/admin/platform-settings`
- `PATCH /api/admin/platform-settings`
- `GET /api/admin/exchange-rate`
- `POST /api/admin/exchange-rate`
- `GET /api/admin/referral-rewards/pending`
- `POST /api/admin/referral-rewards/{id}/credit`
- `GET /api/admin/promotions`
- `GET /api/admin/audit-log`
- `GET /api/admin/team`
- `POST /api/admin/team`
- `PATCH /api/admin/team/{id}/role`
- `GET /api/admin/support/tickets`
- `GET /api/admin/support/tickets/{id}`
- `PATCH /api/admin/support/tickets/{id}/claim`
- `PATCH /api/admin/support/tickets/{id}/status`
- `POST /api/admin/support/tickets/{id}/messages`
- `GET /api/admin/support/metrics`
- `GET /api/admin/support/macros`
- `POST /api/admin/support/macros`
- `PATCH /api/admin/support/macros/{id}`
- `GET /api/admin/realtime/metrics`

### Guest Private Catalog (Feature-flagged)
- `GET /m/{slug}` and `GET /order/{slug}`: Serve React catalog shell from API static hosting.
- `GET /api/catalog/{merchantSlug}`: Merchant catalog payload by slug.
- `POST /api/catalog/{merchantSlug}/orders`: Guest first-order submission (idempotency + rate limit).
- `GET /api/catalog/orders/{orderNumber}`
- `POST /api/catalog/orders/{orderNumber}/claim`: Link guest order to authenticated retailer account.

### Legacy / Transitional Endpoints (still in code)
- `api/merchant/*` and parts of `api/merchants/*` old style endpoints coexist with `/api/merchants/me/*`.
- `api/settings/*` overlaps conceptually with `/api/admin/platform-settings` and `/api/admin/exchange-rate`.

## 2) Sequence Diagrams (Core Journeys)

### A) OTP Login (Role-resolving)
```mermaid
sequenceDiagram
  participant Client
  participant API as AuthController
  participant DB as PostgreSQL

  Client->>API: POST /api/auth/send-otp (phone)
  API->>DB: Remove old unused OTP + insert new OTP
  API-->>Client: success (+ devCode in Development)

  Client->>API: POST /api/auth/verify-otp (phone, code)
  API->>DB: Validate OTP (unused + unexpired)
  API->>DB: Resolve identity by phone (SuperAdmin > Merchant > Retailer)
  API-->>Client: JWT + role payload
```

### B) Retailer Checkout and Merchant Fulfillment
```mermaid
sequenceDiagram
  participant RetailerApp
  participant API as OrdersController
  participant DB as PostgreSQL
  participant MerchantDash
  participant Hub as SignalR

  RetailerApp->>API: POST /api/orders (JWT, cart, payment method)
  API->>DB: Validate retailer profile + zone + stock + min order
  API->>DB: Price calc (tiers/promotions), create Order + OrderItems
  API->>DB: Save notification for merchant
  API-->>RetailerApp: Order accepted (Pending)

  MerchantDash->>API: PATCH /api/merchants/me/orders/{id}/status
  API->>DB: Validate state transition
  API->>DB: Update order + side effects (credit/referral/stock if needed)
  API->>Hub: Emit order.updated + notification.created
  Hub-->>RetailerApp: realtime update
```

### C) Retailer Support Ticket Lifecycle
```mermaid
sequenceDiagram
  participant RetailerApp
  participant API as RetailerController/AdminController
  participant AdminPanel
  participant DB as PostgreSQL

  RetailerApp->>API: POST /api/retailers/me/support/tickets
  API->>DB: Create ticket (rate limited)
  API-->>RetailerApp: ticket created

  AdminPanel->>API: GET /api/admin/support/tickets
  AdminPanel->>API: PATCH /api/admin/support/tickets/{id}/claim
  AdminPanel->>API: POST /api/admin/support/tickets/{id}/messages
  API->>DB: persist claim + messages + audit logs

  RetailerApp->>API: GET /api/retailers/me/support/tickets/{id}
  API-->>RetailerApp: ticket timeline + statuses
```

## 3) Dependency Map + Refactor Priorities

### Runtime Components
- API host: ASP.NET Core (`Karum.Api/Program.cs`)
- Persistence: EF Core + Npgsql (`Karum.Api/Data/KarumDbContext.cs`)
- Realtime: SignalR (`Karum.Api/Hubs/RealtimeHub.cs`)
- Background jobs: `CreditMonitoringService`
- Web clients: React/Vite apps in `merchant-dashboard`, `admin-panel`, `private-catalog`
- Mobile client: Flutter app in `karum_retailer`

### Auth/Token Storage Matrix
- Merchant web: `localStorage.karum_token`
- Admin web: `localStorage.karum_admin_token`
- Retailer mobile (new path): secure storage key `karum_jwt`
- Retailer mobile (legacy path): shared prefs `auth_token`

### Known Coupling / Drift Risks
1. Flutter dual architecture paths (`lib/screens/*` + `lib/features/*`, dual provider trees).
2. Flutter dual network stack (`core/network/api_client.dart` vs `core/services/api_service.dart`).
3. Legacy controller surfaces (`MerchantController`, old `MerchantsController` routes) overlap newer `/merchants/me` design.
4. Configuration drift risk on API port/base URL (`5091` in some docs, `5092` in runtime script/default mobile dev URL).
5. Private catalog + retailer app + merchant dashboard now share order domain but still have different client assumptions.

### Refactor Priority Stack
1. **P0: API Surface Rationalization**
   Consolidate on canonical endpoint families (`/api/merchants/me`, `/api/admin`, `/api/retailers`, `/api/catalog`) and freeze legacy ones.
2. **P0: Flutter Network/Token Unification**
   Remove `auth_token` path and old service stack after migrating all call sites to one client.
3. **P1: Shared API Contract Layer**
   Generate or hand-maintain OpenAPI-first DTO contracts consumed by web and mobile clients.
4. **P1: Status/State Machine Centralization**
   Move order transition rules to a dedicated domain service to reduce controller logic sprawl.
5. **P2: Config Single Source**
   Standardize API origin/port across scripts, docs, env examples, and Flutter defaults.

## 4) 30-60-90 Day Stabilization Plan

### Day 0-30 (Stabilize + Observe)
- Freeze API contract for critical journeys: OTP login, checkout, merchant status updates, support ticketing.
- Add API endpoint inventory check in CI (route diff against baseline).
- Introduce error budget dashboards from `ErrorLog` + support metrics.
- Create synthetic E2E smoke tests:
  - Retailer OTP -> submit order -> merchant accepts -> retailer receives status update.
  - Retailer creates support ticket -> admin claims/responds -> retailer sees reply.
- Publish a single runtime matrix (env vars, ports, feature flags, JWT settings).

### Day 31-60 (Consolidate + De-risk)
- Migrate Flutter completely to unified network/token stack.
- Deprecate and gate legacy endpoints with warning logs.
- Extract order transition and pricing logic from controllers into application services.
- Add regression tests for pricing tiers, promo application, and payment methods (COD/Credit/Wallet).
- Normalize role response shape for `/auth/verify-otp` (consistent envelope).

### Day 61-90 (Scale + Harden)
- Introduce contract tests between API and each client.
- Add idempotency and rate-limit coverage for all write-heavy endpoints (not only catalog/support).
- Implement release train with staged environments and rollback playbooks.
- Finalize decommission of legacy static clients and legacy controller routes.
- Deliver architecture ADR set (auth model, order model, support model, private catalog model).

## Operational Runbook Notes
- Primary orchestrator script: `run_karum.sh`
- Default local runtime in script:
  - API: `http://127.0.0.1:5092`
  - Merchant: `http://localhost:5173`
  - Admin: `http://localhost:5174`
  - Private catalog dev: `http://localhost:5175`
- API startup auto-runs EF migrations and creates some tables defensively.

## Suggested Ownership Model
- Platform/API owner: auth, orders domain, support domain, migrations.
- Merchant app owner: catalog/inventory/order-ops surfaces.
- Admin app owner: governance/ops/support tooling.
- Mobile owner: retailer UX and single-client architecture convergence.
- Cross-cutting owner: observability, CI contracts, release process.
