# P0 Fixes Report

## 1) P0-1: Remove production demo/static fallback data

### Files inspected
- `karum_retailer/lib/data/repository.dart`
- `karum_retailer/lib/screens/home_screen.dart`
- `karum_retailer/lib/screens/categories_screen.dart`
- `karum_retailer/lib/screens/search_screen.dart`
- `karum_retailer/lib/screens/product_screen.dart`
- `karum_retailer/lib/screens/checkout_screen.dart`
- `karum_retailer/lib/screens/confirm_order_screen.dart`
- `karum_retailer/lib/screens/account_screen.dart`
- `karum_retailer/lib/screens/edit_profile_screen.dart`

### Files changed
- `karum_retailer/lib/core/config/runtime_config.dart` (new)
- `karum_retailer/lib/screens/home_screen.dart`
- `karum_retailer/lib/screens/categories_screen.dart`
- `karum_retailer/lib/screens/search_screen.dart`
- `karum_retailer/lib/screens/product_screen.dart`
- `karum_retailer/lib/screens/checkout_screen.dart`
- `karum_retailer/lib/screens/confirm_order_screen.dart`
- `karum_retailer/lib/screens/account_screen.dart`
- `karum_retailer/lib/screens/edit_profile_screen.dart`

### Exact fix made
- Added explicit runtime flag handling in `RuntimeConfig`:
  - `DEMO_MODE=true` is now the only way demo fallback data is allowed.
  - In production (`kReleaseMode`), demo mode is disabled.
- Removed direct production fallbacks to `USER`, `MERCHANTS[0]`, `CATS`, `PRODUCTS`, `TRENDING`, and `BANNERS` from active retailer screens.
- Replaced fallback behavior with loading/empty/error UI states when API data is missing.

### Manual verification
- Build/run without `--dart-define=DEMO_MODE=true`.
- Open Home/Categories/Search/Product/Checkout/Account and refresh/reopen screens.
- Confirm no fake merchant/product/profile business values are rendered.
- Confirm missing API responses show loading/empty/error behavior, not demo records.

---

## 2) P0-2: Remove fallback retailer identity from profile/account/checkout

### Files inspected
- `karum_retailer/lib/screens/account_screen.dart`
- `karum_retailer/lib/screens/edit_profile_screen.dart`
- `karum_retailer/lib/screens/checkout_screen.dart`
- `karum_retailer/lib/screens/confirm_order_screen.dart`
- `karum_retailer/lib/data/api_models.dart`
- `Karum.Api/Controllers/RetailerController.cs`
- `Karum.Api/Controllers/OrdersController.cs`

### Files changed
- `karum_retailer/lib/core/profile/profile_requirements.dart` (new)
- `karum_retailer/lib/screens/account_screen.dart`
- `karum_retailer/lib/screens/edit_profile_screen.dart`
- `karum_retailer/lib/screens/checkout_screen.dart`
- `karum_retailer/lib/screens/confirm_order_screen.dart`
- `karum_retailer/lib/data/api_models.dart`
- `Karum.Api/Controllers/RetailerController.cs`
- `Karum.Api/Controllers/OrdersController.cs`

### Exact fix made
- Removed all `USER.*` identity fallbacks in profile/account/checkout/confirm flow.
- Added shared profile validation guard (`ProfileRequirements`) requiring:
  - retailer/shop ID
  - shop name
  - phone/WhatsApp
  - city/address location
  - verification status (when available)
- Checkout and confirm screens now block continuation when:
  - profile is loading
  - profile load failed
  - required identity fields are missing
- Backend now also blocks order creation if retailer identity fields are incomplete or retailer is not verified/premium.
- `GET /api/retailers/me` now returns `verificationStatus` and `isVerified` for client-side enforcement.

### Manual verification
- Retailer with incomplete profile: checkout button disabled/blocked with clear message.
- Force profile API failure: checkout/confirm blocked.
- Retailer with unverified status: backend returns blocked order response.
- Verified retailer with complete profile: flow continues normally.

---

## 3) P0-3: Remove hardcoded realtime fallback host

### Files inspected
- `karum_retailer/lib/core/realtime/realtime_service.dart`
- `karum_retailer/lib/core/constants/api_endpoints.dart`
- `karum_retailer/lib/core/services/api_service.dart`
- `karum_retailer/lib/main.dart`

### Files changed
- `karum_retailer/lib/core/realtime/realtime_service.dart`
- `karum_retailer/lib/core/constants/api_endpoints.dart`
- `karum_retailer/lib/core/services/api_service.dart`
- `karum_retailer/lib/core/config/runtime_config.dart` (new)
- `karum_retailer/lib/main.dart`
- `karum_retailer/CONFIGURATION.md` (new)

### Exact fix made
- Removed hardcoded private IP fallback (`192.168.x.x`) from realtime URL construction.
- Centralized API/realtime host source to `RuntimeConfig.apiBaseUrl`.
- Production now fails loudly at startup if `API_URL` is missing.
- Dev localhost default remains allowed only in development mode.

### Manual verification
- Production build without `API_URL`: app should show configuration error immediately.
- Production build with `API_URL`: app should start and realtime should target derived hub URL.
- Development build without `API_URL`: defaults to localhost API.

---

## 4) P0-4: Replace count-based order number generation

### Files inspected
- `Karum.Api/Controllers/OrdersController.cs`
- `Karum.Api/Data/KarumDbContext.cs`
- `Karum.Api/Program.cs`
- `Karum.Api/Models/Order.cs`

### Files changed
- `Karum.Api/Controllers/OrdersController.cs`
- `Karum.Api/Data/KarumDbContext.cs`
- `Karum.Api/Program.cs`
- `Karum.Api/Models/Order.cs`
- `karum_retailer/lib/core/network/api_client.dart`
- `karum_retailer/lib/providers/api_providers.dart`
- `karum_retailer/lib/screens/confirm_order_screen.dart`

### Exact fix made
- Removed `todayCount + 1` order-number generation.
- Added concurrency-safe randomized order number generator:
  - `KRM-YYYYMMDD-XXXXXXXX` (GUID token slice)
- Added unique index protection for order numbers:
  - EF model index (`HasIndex(o => o.OrderNumber).IsUnique()` with non-empty filter)
  - startup SQL safety index: `UX_Orders_OrderNumber_NotEmpty`
- Added idempotency header support in client API calls (`X-Idempotency-Key`) and wired confirm-order submission to send it.
- Existing backend idempotency service is now actually used by retailer client requests.

### Manual verification
- Submit multiple rapid confirmations for same checkout: duplicates should be blocked by idempotency conflict.
- Create many orders quickly: order numbers remain unique and readable.

---

## 5) P0-5: Remove unsafe production localhost/config defaults

### Files inspected
- `Karum.Api/Program.cs`
- `Karum.Api/appsettings.json`
- `Karum.Api/appsettings.Development.json`
- `karum_retailer/lib/core/config/runtime_config.dart`

### Files changed
- `Karum.Api/Program.cs`
- `Karum.Api/appsettings.json`
- `Karum.Api/appsettings.Development.json`
- `Karum.Api/appsettings.example.json` (new)
- `karum_retailer/lib/core/config/runtime_config.dart` (new)
- `karum_retailer/CONFIGURATION.md` (new)

### Exact fix made
- API server now validates required config on startup:
  - `ConnectionStrings:DefaultConnection` required
  - JWT secret required
  - in production, localhost/127.0.0.1 DB connection is rejected
  - in production, known dev JWT secret is rejected
- Moved local dev defaults out of shared `appsettings.json` into `appsettings.Development.json`.
- Base `appsettings.json` now requires explicit values.
- Added `appsettings.example.json` and retailer runtime config docs.

### Manual verification
- Start API in Production with missing/localhost DB config: should fail with clear error.
- Start API in Production with dev JWT secret: should fail with clear error.
- Start API in Development with dev config: should still run.

---

## 6) Test/build results

### Backend (`Karum.Api`)
- `dotnet restore` ✅ passed
- `dotnet build --no-restore` ✅ passed (with pre-existing warnings)
- `dotnet test --no-build` ✅ passed

### Retailer app (`karum_retailer`)
- `flutter pub get` ✅ passed
- `flutter analyze` ⚠️ failed due existing repo-wide lint/warning baseline (105 issues), not a single new compile error blocker from this patch
- `flutter test` ⚠️ failed in existing `App smoke test` due pending timer from `realtimeBootstrapProvider`
- `flutter build apk --debug --dart-define=API_URL=http://localhost:5092/api` ⚠️ skipped/aborted (as requested; known environment/build-process instability)

---

## 7) Remaining risks

- Retailer app has an existing analyzer warning baseline and an existing timer-related widget test failure.
- APK build verification was not completed in this session due environment/process instability.
- Large file formatting touched many lines in edited files; functional scope remains limited to the listed P0 items.

---

## 8) Launch answer

**SAFE ONLY AFTER MANUAL QA**

---

## Manual QA checklist (required)

- [ ] Production mode shows no demo products/suppliers/profile values.
- [ ] Retailer with incomplete profile cannot checkout.
- [ ] Retailer with failed profile load cannot checkout.
- [ ] Missing API/realtime production config fails clearly.
- [ ] Order numbers remain unique after rapid/double checkout.
- [ ] Product/order screens do not fall back to fake data after refresh.
- [ ] Existing real DB data still appears correctly after the fixes.
