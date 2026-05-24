# LOGIC_ISSUES_REPORT

Date: 2026-05-24

## Critical

1. Merchant profile saves dropped important fields
- Severity: Critical
- Path: `Karum.Api/Controllers/MerchantMeController.cs`
- Problem: Frontend sends `city` + `minimumOrderValueIQD`, backend ignored both.
- Repro:
  1. Open merchant settings.
  2. Change city/minimum order and save.
  3. Reload profile.
  4. Values revert/never persist.
- Status: Fixed
- Fix: `UpdateProfile` now persists `City` and `MinimumOrderValueIQD`; DTO updated.

2. Admin order detail could show mutable product names instead of order snapshot
- Severity: Critical
- Path: `Karum.Api/Controllers/AdminController.cs`
- Problem: Admin detail used `OrderItem.Product.NameAr`, so renamed/deleted products changed historical order display.
- Repro:
  1. Place order.
  2. Rename product.
  3. Open admin order detail.
  4. Product name appears changed.
- Status: Fixed
- Fix: Prefer immutable snapshot `OrderItem.ProductName`.

## High

3. Accepted merchant orders became operationally invisible in tab workflow
- Severity: High
- Path: `merchant-dashboard/src/pages/Orders.tsx`
- Problem: Action sets order to `Accepted` but UI tabs omitted `Accepted`.
- Repro:
  1. Accept pending order.
  2. Order leaves `Pending` list.
  3. Not visible in next operational tab.
- Status: Fixed
- Fix: Added `Accepted` tab with count.

4. Live forms silently fell back to static location data
- Severity: High
- Paths:
  - `admin-panel/src/pages/Merchants.tsx`
  - `merchant-dashboard/src/pages/Settings.tsx`
- Problem: If `/locations/iraq` failed, forms used hardcoded cities/districts.
- Repro:
  1. Block location API.
  2. Open create merchant / merchant settings.
  3. Static locations still appear.
- Status: Fixed
- Fix: Removed fallback datasets; forms now use API-only data and show explicit error state.

## Medium

5. Retailer app has production routes still coupled to demo repository constants
- Severity: Medium
- Paths: `karum_retailer/lib/data/repository.dart` and many `lib/screens/*.dart`
- Problem: Demo `USER`, `MERCHANTS`, `PRODUCTS`, etc. are still used as runtime fallbacks.
- Status: Not fixed (large refactor required).

6. Retailer realtime service hardcodes private LAN fallback host
- Severity: Medium
- Path: `karum_retailer/lib/core/realtime/realtime_service.dart`
- Problem: default host `192.168.10.176` can point to wrong environment.
- Status: Not fixed.

7. Merchant settings page contains multiple non-persisted fields
- Severity: Medium
- Path: `merchant-dashboard/src/pages/Settings.tsx`
- Problem: UI captures `bio`, `deliveryFee`, `deliveryDays`, payment toggles, but patch payload does not persist them.
- Status: Not fixed (documented to avoid risky schema/API expansion in this pass).

8. Duplicate Flutter data stacks increase behavior drift
- Severity: Medium
- Paths:
  - `karum_retailer/lib/core/providers/app_providers.dart`
  - `karum_retailer/lib/providers/api_providers.dart`
- Problem: overlapping providers/services for similar entities create inconsistent behavior and cache invalidation gaps.
- Status: Not fixed.

## Low

9. Legacy static web clients still exist under `Karum.Api/wwwroot`
- Severity: Low
- Path: `Karum.Api/wwwroot/*`
- Problem: old UI paths include static values and legacy assumptions.
- Status: Not fixed (not currently primary web clients).

10. Hardcoded `localhost` defaults in client configs can drift across environments
- Severity: Low
- Paths: Vite configs + Flutter endpoint defaults.
- Status: Not fixed.
