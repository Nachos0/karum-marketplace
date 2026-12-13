# Karum

Karum is a wholesale ordering project. A shop owner browses products and places an order from a phone. Suppliers handle their side of the order in a web dashboard.

## Where to start

- [Retailer app](karum_retailer) — the Flutter app a shop owner uses.
- [Merchant dashboard](merchant-dashboard) — the supplier view, built with React and TypeScript.
- [Admin panel](admin-panel) — a separate React app for managing the marketplace.
- [API](Karum.Api) — ASP.NET Core with Entity Framework Core and PostgreSQL.

To follow an order through the system, start with the [data flow notes](DATA_FLOW_MAP.md) and [orders controller](Karum.Api/Controllers/OrdersController.cs).

## Running a dashboard

From either dashboard folder, run `npm ci` and `npm run dev`. Point `VITE_API_URL` at your own API instance before testing with data.

The backend targets .NET 10. Use a local PostgreSQL database and your own development secrets. The [QA checklist](LAUNCH_QA_CHECKLIST.md) covers the flows that still need checking.
