# Launch Readiness Report (Closed Beta)

Date: 2026-05-23
Scope: Basra wholesale B2B beta (retailer, supplier/merchant, admin)

## Overall Readiness
- Score: **68 / 100**
- Can launch closed beta?: **YES WITH FIXES**

## Current Architecture Summary
- Backend: ASP.NET Core (`Karum.Api`), EF Core, PostgreSQL, SignalR realtime updates.
- Frontends:
  - `admin-panel`: React + Vite + TypeScript.
  - `merchant-dashboard`: React + Vite + TypeScript.
  - `karum_retailer`: Flutter mobile app.
- Auth: JWT (OTP-based auth present), role model via discriminator (`SuperAdmin`, `Merchant`, `Retailer`).
- Data model highlights: Products with unit/MOQ/stock/tier pricing; Orders and OrderItems with price snapshot fields (`UnitPriceIQD`, `LockedPriceUSD`, `SubtotalIQD`); Notifications; credit/wallet/support modules.

## Critical Blockers (fixed in this pass)
1. Missing authorization on legacy supplier/admin-adjacent endpoints.
- `MerchantController` was callable without auth.
- Impact: unauthorized order/product access and modification risk.
- Fix: restricted controller to `SuperAdmin` only.

2. Missing auth/ownership checks on `UserController` endpoints.
- Wallet/notifications/referrals were readable by userId path.
- Impact: IDOR/privacy breach.
- Fix: added `[Authorize]` + owner-or-admin check.

3. Checkout integrity gaps.
- No MOQ validation and no positive-quantity enforcement.
- No API-level duplicate submit guard.
- No transaction wrapper around multi-write order creation flow.
- Fix: added MOQ and quantity validation, optional idempotency key handling (`X-Idempotency-Key`), and DB transaction around order creation path.

4. JWT secret hardcoded in code.
- Impact: token forgery risk if leaked.
- Fix: secret now loaded from `Jwt:Secret` or `JWT_SECRET`; startup fails if missing.

5. OTP code leakage in response.
- `send-otp` returned `devCode` to client always.
- Fix: `devCode` is now returned only in Development environment.

## High-Priority Issues (not fully fixed)
1. Role policy consistency on all authenticated endpoints is still uneven.
- Some endpoints use `[Authorize]` without strict role requirement where business intent is role-specific.

2. Status model gap vs day-one requirement.
- Implemented statuses differ from requested wholesale set.
- Missing explicit statuses like `rejected`, `partially_delivered`, and payment statuses like `partially_paid`, `cash_on_delivery`, `manual_transfer` as first-class enums.

3. Retailer verification workflow is weak for launch control.
- New OTP retailer currently defaults to verified path in auth flow.
- Needs stricter admin approval gate (or explicit test/verified separation) before real ordering.

## Medium-Priority Issues
1. Frontend lint quality issues (both admin and merchant apps) indicate maintainability risk.
2. Very large JS bundles in dashboards (warning >500KB chunks).
3. Some nullability warnings in backend build.

## Low-Priority Improvements
1. Add richer audit logging for non-support admin actions.
2. Add deeper metrics dashboards for operations and supplier performance.
3. Improve explicit Arabic/RTL testing matrix across all screens.

## Missing Day-One Features / Gaps
1. Full wholesale status taxonomy not aligned with requested list.
2. Partial fulfillment exists but could be formalized with explicit status and clearer admin tooling.
3. Retailer approval/verification gate should be stricter before production ordering.
4. Supplier isolation is strong in `merchants/me` APIs, but legacy endpoints required hard lock (applied).

## Security Risks
- Previously exposed IDOR and unauthenticated mutation endpoints (fixed).
- JWT secret management was unsafe (fixed).
- CORS is currently `AllowAnyOrigin/Method/Header`; acceptable for beta behind controlled clients but should be restricted before scale.
- Password login path appears plaintext-based for email login; should be phased out or hashed if retained.

## Reliability Risks
- Order status model mismatch with operations can cause manual workarounds.
- No comprehensive automated backend test suite for ordering/authz critical paths.
- Potential race windows remain under concurrent stock pressure despite transaction use; full row/version concurrency controls are still recommended later.

## Performance Risks
- Dashboard bundle sizes are large.
- Admin overview aggregates many records in memory; may degrade with scale.
- Some endpoints rely on broad includes; monitor query performance as order volume grows.

## Suggested Beta Limits
- Max suppliers (active): **15**
- Max retailers (active): **120**
- Max SKUs (active): **2,500**
- Max daily orders: **300**

These limits keep operations manageable with manual intervention and current query/bundle profile.

## Recommended Launch Decision
- **Launch as controlled closed beta only after applying env secret config and validating role/access regression tests on staging.**
- Proceed with strict onboarding controls and daily ops checklist.
