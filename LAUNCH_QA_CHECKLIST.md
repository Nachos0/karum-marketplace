# LAUNCH_QA_CHECKLIST

Date: 2026-05-24
Target: Basra closed beta

## A. Cross-Role Data Consistency
- [ ] Edit product in merchant dashboard; verify changed fields appear in retailer catalog after refresh.
- [ ] Edit merchant profile city/minimum order; verify admin merchant list + retailer merchant detail reflect updates.
- [ ] Admin verifies/suspends merchant; verify retailer-side visibility and ordering eligibility update accordingly.
- [ ] Admin changes order status; verify both retailer and merchant order views update.

## B. Persistence / Reload Integrity
- [ ] Update merchant minimum order value, reload settings page, confirm value persists.
- [ ] Update merchant city + delivery zones, reload settings page, confirm values persist.
- [ ] Save retailer profile fields, reopen account/profile screens, confirm no fallback/demo identity appears.
- [ ] Update product price/stock, reload products page, confirm values persist.

## C. Checkout / Pricing / Snapshot
- [ ] Create order, then change product price; old order detail must keep original line-item snapshot price.
- [ ] Quantity below MOQ returns clear API validation error.
- [ ] Quantity above stock returns clear API validation error.
- [ ] Checkout with same idempotency key does not create duplicate order.
- [ ] Double-click checkout submit does not create duplicate order.

## D. Order Workflow
- [ ] Pending -> Accepted -> Preparing -> OutForDelivery -> Delivered transitions follow backend rules.
- [ ] Accepted orders are visible in merchant workflow tab.
- [ ] Cancelled orders include reason and stock restoration behavior is correct.
- [ ] Payment method and payment status render consistently in admin/merchant/retailer screens.

## E. Cache / Realtime
- [ ] After each mutation (product update, profile update, status update), corresponding lists refetch/invalidate.
- [ ] SignalR event `order.updated` triggers visible state update in admin and merchant UIs.
- [ ] Support ticket status/message updates propagate without stale UI state.

## F. Security / Permissions
- [ ] Merchant cannot update another merchant’s products.
- [ ] Retailer token cannot access merchant/admin-only endpoints.
- [ ] Merchant token cannot access admin-only endpoints.
- [ ] Admin-only endpoints reject non-admin roles.

## G. Environment / Configuration
- [ ] Verify production API base URL on all clients (admin, merchant, retailer) before rollout.
- [ ] Verify realtime hub URL does not rely on hardcoded private LAN fallback.
- [ ] Verify location API (`/locations/iraq`) availability; forms must not silently switch to static fake locations.

## H. Regression Smoke
- [ ] `admin-panel` build passes.
- [ ] `merchant-dashboard` build passes.
- [ ] `Karum.Api` build passes.
- [ ] Retailer app static-fallback hotspots reviewed manually (`repository.dart` dependencies).
