# Real Testing Checklist

- [ ] Merchant login works on phone browser.
- [ ] Merchant dashboard screens usable on phone (orders/products/settings).
- [ ] Browser can install merchant dashboard as PWA.
- [ ] Merchant can create/manage products.
- [ ] Merchant private catalog link opens from phone.
- [ ] Retailer submits first order without login.
- [ ] Merchant sees incoming private-link order.
- [ ] Merchant can update order status.
- [ ] Retailer OTP login works after first order.
- [ ] Guest order can be claimed only by matching verified retailer phone.
- [ ] Retailer sees only own order history in `/api/orders/me`.
- [ ] Reorder loads items via `/api/orders/quick-reorder` and handles unavailable stock.
- [ ] Run `scripts/deploy_private_catalog.sh` and verify `/m/{merchantSlug}` serves React catalog from `wwwroot/catalog-react` (no legacy HTML fallback).
- [ ] API and links work on configured domain/port `:5092`.
- [ ] No hardcoded local IP/localhost used in production runtime config.
- [ ] CORS uses explicit allowlist in production.
