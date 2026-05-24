# Launch QA Checklist (Basra Closed Beta)

Date: 2026-05-23
Tester: __________________
Environment: __________________
Build version: __________________

## 1. Retailer Signup/Login
- [ ] OTP send works with Iraqi phone formats (`07...`, `+964...`, `964...`).
- [ ] OTP verify creates/login retailer account correctly.
- [ ] Retailer cannot login as merchant/admin UI accidentally.

## 2. Retailer Approval / Verification
- [ ] New retailer appears in admin retailer list.
- [ ] Admin can mark retailer active/suspended/verified according to policy.
- [ ] Non-approved test users are prevented from real ordering (if policy enabled).

## 3. Product Browsing
- [ ] Retailer can browse categories.
- [ ] Search by Arabic name works.
- [ ] Product card shows: name, supplier, unit, MOQ, stock status, price.

## 4. MOQ Validation
- [ ] Quantity below MOQ is rejected by API with clear error.
- [ ] Quantity <= 0 is rejected by API.

## 5. Cart
- [ ] Cart enforces single-supplier rule for a checkout.
- [ ] Out-of-stock quantity attempts are rejected.
- [ ] Price shown per item matches API calculation.

## 6. Checkout
- [ ] Checkout succeeds with valid data.
- [ ] `X-Idempotency-Key` prevents duplicate order on retry/double-submit.
- [ ] Network error during submit returns clear message and no duplicate order.

## 7. Order Confirmation
- [ ] Retailer sees order number and final total.
- [ ] Line items keep snapshot price even if product price later changes.

## 8. Supplier Accept/Reject / Status
- [ ] Merchant can only see own orders in `/merchants/me/orders`.
- [ ] Merchant status transitions follow allowed sequence.
- [ ] Retailer receives status update notification.

## 9. Admin Edit Order / Recovery
- [ ] Admin can find order by search/filter.
- [ ] Admin can change order status.
- [ ] Admin can handle cancellation reason and follow-up manually.

## 10. Partial Fulfillment
- [ ] Fulfilled quantities can be adjusted where feature is enabled.
- [ ] Final bill updates without negative values/corruption.

## 11. Delivery Status
- [ ] Status progression visible to retailer and merchant.
- [ ] Delivered status sets delivery timestamp.

## 12. Payment Status
- [ ] Payment method persists on order.
- [ ] Payment status updates are visible in admin and merchant flows.

## 13. Cancelled Order
- [ ] Cancel flow works with reason.
- [ ] Stock restoration behavior is verified in current workflow.

## 14. Mobile Testing
- [ ] Retailer flow usable on small screen width.
- [ ] Checkout totals and errors are visible without horizontal scroll.

## 15. Arabic / RTL
- [ ] Arabic text renders correctly.
- [ ] RTL alignment is correct in key screens (catalog, cart, checkout, order detail).

## 16. Permission Testing
- [ ] Retailer token cannot access admin endpoints.
- [ ] Retailer token cannot access merchant-only endpoints.
- [ ] Merchant token cannot access admin endpoints.
- [ ] User cannot access another user wallet/notifications/referrals by changing URL userId.
