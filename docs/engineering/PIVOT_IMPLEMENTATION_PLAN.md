# Pivot Implementation Plan

## Step 1: Repository Audit
- Completed architecture map:
  - Backend: `Karum.Api`
  - Retailer app: `karum_retailer`
  - Merchant dashboard: `merchant-dashboard`
  - Admin panel: `admin-panel`
  - Legacy static clients: `Karum.Api/wwwroot`, `Karum.Api/wwwroot/admin`

- Core modules located:
  - Merchant model: `Karum.Api/Models/User.cs` (`class Merchant`)
  - Retailer model: `Karum.Api/Models/User.cs` (`class Retailer`)
  - Product model: `Karum.Api/Models/Product.cs`
  - Order model: `Karum.Api/Models/Order.cs`
  - DB context: `Karum.Api/Data/KarumDbContext.cs`
  - Retailer checkout/order submit: `Karum.Api/Controllers/OrdersController.cs`
  - Merchant order inbox + profile: `Karum.Api/Controllers/MerchantMeController.cs`
  - Retailer app routes: `karum_retailer/lib/main.dart`
  - Retailer app checkout/cart: `karum_retailer/lib/screens/checkout_screen.dart`, `karum_retailer/lib/features/cart/checkout_screen.dart`, `karum_retailer/lib/features/cart/cart_screen.dart`
  - Merchant dashboard orders: `merchant-dashboard/src/pages/Orders.tsx`
  - Merchant dashboard API routes: `merchant-dashboard/src/api/endpoints.ts`
  - Seed/demo data: `karum_retailer/lib/data/repository.dart`, `seed.sql`, migration seed remnants in `Karum.Api/Migrations/*SeedData*`
  - Environment/config: `Karum.Api/appsettings*.json`, `Karum.Api/Properties/launchSettings.json`, `karum_retailer/lib/core/config/runtime_config.dart`, `admin-panel/vite.config.ts`, `merchant-dashboard/vite.config.ts`
  - Tests: `karum_retailer/test/widget_test.dart` (minimal), no robust integration suite discovered.

## Step 2: Data Model / Backend Requirements
- Add merchant catalog routing fields on Merchant:
  - `Slug` (unique), `CatalogMode` (`private`, `public`, `hybrid`), `IsCatalogActive`.
- Add order-channel metadata:
  - `OrderSource` enum (`private_link`, `retailer_app`, `marketplace_app`), optional `SourceRef`.
- Add guest retailer capture fields on Order (or separate `OrderContactSnapshot`):
  - `RetailerName`, `RetailerPhone`, `ShopName`, `Area`, `Address`, `Notes` snapshot for guest orders.
- Add explicit status mapping support:
  - Keep existing `Accepted` backward compatibility, map product wording to `confirmed` at API boundary.

## Step 3: Merchant Slug / Private Catalog Routing
- Backend endpoints to add:
  - `GET /api/catalog/{merchantSlug}` public catalog payload.
  - `POST /api/catalog/{merchantSlug}/orders` guest order submit.
- Candidate files:
  - New controller in `Karum.Api/Controllers` (e.g., `CatalogController.cs`).
  - Merchant updates in `Karum.Api/Models/User.cs`, `Karum.Api/Data/KarumDbContext.cs`, migrations.

## Step 4: Public Ordering Page / Web Flow
- Prefer React web surface first (fastest path):
  - Add route in merchant-dashboard or separate lightweight web client.
- Reuse existing product card/cart logic where possible from Flutter DTO shapes.

## Step 5: Order Submission API
- Implement guest-safe validation and idempotency similar to `OrdersController`.
- Persist to `Orders` with `OrderSource=private_link`.
- Ensure no dependency on retailer-auth-specific fields (`VerificationStatus`, `NeighborhoodZoneId`) for guest path.

## Step 6: Merchant Dashboard Order Inbox
- Extend `merchant-dashboard/src/pages/Orders.tsx` and related types/hooks to show:
  - order source,
  - guest retailer contact snapshot,
  - clear private-link indicator.

## Step 7: WhatsApp Notification Abstraction
- Add adapter interface layer in backend service:
  - build notification payload for WhatsApp, queue/send as secondary event.
- Integrate near existing notification layer:
  - `Karum.Api/Services/NotificationDeliveryService.cs`

## Step 8: App Integration for Repeat Orders
- Keep existing authenticated app flows, but align copy and entry:
  - de-emphasize marketplace-first language,
  - add invite/deep-link to app from successful private-link orders.

## Step 9: Remove/Harden Marketplace-First Assumptions
- Isolate/remove active demo/fallback logic from production paths.
- Gate public marketplace discovery behind feature flags/config.
- Keep private mode default for new merchants.

## Step 10: Tests and Launch Checklist
- Add integration tests for:
  - private catalog browsing,
  - guest order submit,
  - order appears in merchant inbox,
  - order source tagging,
  - status transitions and idempotency,
  - no fallback/demo data contamination.

## High-Risk Findings (Strict)
| Priority | File | Issue | Risk | Recommended Fix |
|---|---|---|---|---|
| P0 | `karum_retailer/lib/data/repository.dart` | Large hardcoded merchant/product/order datasets and retailer identity constants are still present. | Demo/static data can leak into active UX and override real backend behavior. | Remove from runtime paths; move to explicit dev-only fixtures package guarded by compile-time flag off by default. |
| P0 | `karum_retailer/lib/core/providers/app_providers.dart` + `karum_retailer/lib/providers/api_providers.dart` | Duplicate provider stacks and auth/cart/profile pipelines coexist. | Divergent cache/state behavior and regressions between old/new screens. | Consolidate to one provider architecture; deprecate the other with migration plan and compiler warnings. |
| P0 | `karum_retailer/lib/core/config/runtime_config.dart` | Defaults API base URL to `http://localhost:5092/api` in non-release. | Wrong environment targeting in QA/dev; accidental misrouting. | Require explicit `API_URL` in all non-test builds; fail fast with clear error. |
| P0 | `Karum.Api/Controllers/OrdersController.cs` | Checkout is `[Authorize(Roles="Retailer")]` and requires verified retailer profile. | Blocks required guest/private-link first-order flow. | Introduce separate guest catalog order endpoint and DTO; do not weaken existing retailer-auth endpoint. |
| P0 | `Karum.Api/Models/Order.cs` + controllers | Status enum uses `Accepted`; pivot requires `confirmed` wording. | Semantic mismatch across channels and docs; analytics inconsistency. | Add API translation layer or enum alias mapping; standardize external status contract. |
| P0 | `Karum.Api/wwwroot/js/app.js` and `Karum.Api/wwwroot/admin/js/admin.js` | Legacy static clients still contain hardcoded local-storage assumptions and direct UI logic. | Old clients can drift from API truth and resurface stale assumptions. | Freeze/deprecate legacy clients or clearly isolate behind feature flags and maintenance boundary. |
| P1 | `merchant-dashboard/src/pages/Settings.tsx` | UI fields (`bio`, `deliveryFee`, `deliveryDays`, payment toggles, license/category) are editable but not persisted by `PATCH /merchants/me/profile`. | Merchant sees saved-looking values that backend ignores. | Either persist fields in backend model or disable/hide until supported; add explicit “not yet saved” labels. |
| P1 | `karum_retailer/lib/constants/app_strings.dart` | Marketplace-first text: “Suppliers”, “Featured Suppliers”, “Add items from suppliers...”. | Conflicts with private-catalog-first GTM messaging. | Replace copy with distributor/private catalog language behind localization update. |
| P1 | `karum_retailer/lib/core/constants/arabic.dart` | OTP demo hint: “enter any 4 digits”. | Undermines trust and production readiness messaging. | Gate strictly to debug/dev or remove entirely from production assets. |
| P1 | `admin-panel/vite.config.ts` + `merchant-dashboard/vite.config.ts` | Localhost API proxy defaults. | Wrong API binding in some environments if env not set. | Enforce env var in CI/prod build and fail build when absent. |
| P2 | `Karum.Api/Migrations/*SeedData*` | Historical seed identities still visible in migration history. | Audit noise/confusion, accidental reuse in reset environments. | Keep migrations immutable but add explicit seed policy docs + ensure runtime seeding does not inject demo users. |
| P2 | `karum_retailer/lib/screens/*` and `karum_retailer/lib/features/*` | Parallel screen trees (legacy + feature-based) both present. | Maintenance overhead and accidental route wiring to stale screens. | Define canonical route tree and mark legacy screens deprecated. |

## Pivot Launch Checklist
- [ ] Can create merchant.
- [ ] Can create merchant private slug.
- [ ] Merchant can upload/add products.
- [ ] Retailer can open private catalog without login.
- [ ] Retailer can submit order from private link.
- [ ] Order persists correctly in backend.
- [ ] Merchant sees order in dashboard inbox.
- [ ] WhatsApp alert can be sent or queued.
- [ ] No demo/fallback data appears after DB data changes.
- [ ] Order number generation remains collision-safe.
- [ ] Environment config has no hardcoded local IPs in deploy paths.
- [ ] Merchant private/public mode works.
- [ ] Marketplace discovery is disabled or feature-gated until phase 3.
