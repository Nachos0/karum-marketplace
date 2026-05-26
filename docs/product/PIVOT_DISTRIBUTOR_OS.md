# Karum Pivot: Distributor OS First

## Positioning
Primary external positioning:
- Private digital ordering catalog for wholesalers and distributors.

Merchant pitch:
- Send your customers one link. They choose products, submit the order, and you receive it organized in your dashboard instead of messy WhatsApp messages.

Internal strategy:
- Tools first, marketplace later.

## Strategic Shift
Old model:
- App-first B2B marketplace requiring simultaneous supplier + retailer network effects.

New model:
- Distributor OS core + private catalog ordering link as first wedge.
- Retailer app remains important, but as repeat-order channel (not first required channel).

## Product Phases
1. Phase 1: Private catalog ordering
- Per-merchant ordering link (`/m/{slug}` or `/order/{slug}`).
- Retailer can order without app install and without forced login for first order.
- Orders persist in backend/dashboard; WhatsApp is notification only.

2. Phase 2: Repeat ordering layer
- Invite repeat retailers to app/PWA for fast reorder, history, balances, saved address, status.

3. Phase 3: Optional marketplace/network
- Enable only after private-link volume is proven.
- Merchant opt-in public discovery.
- Private customer graph remains private forever.

## Required Product Modes
- Private Mode:
  - Link-based access to merchant catalog.
  - No automatic public listing.
- Public Mode:
  - Merchant-controlled opt-in to marketplace discovery.
- Rule:
  - Marketplace features must never expose private merchant customer lists.
