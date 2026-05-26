# Private Catalog MVP

## Must-Have Scope
- Merchant private catalog link (slug-based).
- Merchant private/public mode flag.
- Merchant catalog viewable by retailer from web link.
- Cart and order submission from web.
- First order without forced retailer login.
- Retailer form fields: name, phone, shop name, area, address, notes.
- Order persisted in backend DB.
- Order visible in merchant dashboard inbox.
- WhatsApp summary as notification layer (secondary channel).
- Confirmation page with order number + status.
- Basic status states: `pending`, `confirmed`, `preparing`, `out_for_delivery`, `delivered`, `cancelled`.
- Manual debt/balance field placeholder.
- Product onboarding via manual + Excel import.
- Availability states: available / low_stock / unavailable.

## Should-Have
- Reorder from previous order.
- Saved retailer profile after first order.
- Price tiers / special prices per merchant.
- Sales rep mode.
- Basic reports.
- Delivery coordination.

## Later
- Public marketplace discovery.
- Featured placement.
- Promoted products.
- App-generated order fees/commission.
- Payment/reconciliation.
- Advanced inventory.
- Advanced analytics.

## Data Ownership Rules
- System of record: backend DB + dashboard state.
- WhatsApp is alert/notification only.
- Private-link orders and app-marketplace orders must be tagged distinctly.
