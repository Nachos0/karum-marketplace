# Architecture Notes (Pivot Baseline)

## Repository Topology
- Backend/API (.NET): `Karum.Api`
- Retailer app (Flutter): `karum_retailer`
- Merchant dashboard (React/Vite): `merchant-dashboard`
- Admin panel (React/Vite): `admin-panel`
- Legacy static clients: `Karum.Api/wwwroot` and `Karum.Api/wwwroot/admin`

## Current Flow Reality
- Current API design is retailer-auth marketplace flow (`[Authorize(Roles = "Retailer")]` on `Home`, `Products`, `Merchants`, `Orders`).
- Order submission currently requires authenticated retailer profile and verification.
- Merchant dashboard reads merchant orders from authenticated merchant endpoints (`/api/merchants/me/*`).

## Key Entities (Current)
- Merchant + Retailer inheritance: `Karum.Api/Models/User.cs`
- Product: `Karum.Api/Models/Product.cs`
- Order + status: `Karum.Api/Models/Order.cs`
- Checkout endpoint: `Karum.Api/Controllers/OrdersController.cs`
- Merchant order inbox/API: `Karum.Api/Controllers/MerchantMeController.cs`

## Known Structural Risks
- Dual Flutter stacks coexist (`lib/screens/*` + `lib/features/*`) and dual provider systems (`lib/providers/*` + `lib/core/providers/*`).
- Demo dataset still present in active code (`karum_retailer/lib/data/repository.dart`).
- Legacy static web clients in `wwwroot` still encode assumptions and local storage behavior.

## Pivot Architecture Direction
- Add private catalog web routes + guest order intake endpoints.
- Preserve existing authenticated retailer app endpoints for phase-2 repeat orders.
- Add order source metadata (`private_link`, `retailer_app`, later `marketplace_app`) for revenue and analytics separation.
- Feature-flag marketplace discovery and visibility.
