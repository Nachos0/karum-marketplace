# Karum · كارم

Karum is a wholesale ordering project for Iraqi shops. A retailer can place an order from a catalog, and the supplier can review it on the web. The part you can try here is the **merchant dashboard**.

[Open the Arabic dashboard](https://nachos0.github.io/karum-marketplace/) · [Run it locally](merchant-dashboard/README.md) · [How the numbers work](docs/merchant-overview.md)

[![Karum merchant overview with fictional orders, a sales comparison and low stock reminders](docs/merchant-overview.jpg)](https://nachos0.github.io/karum-marketplace/)

## A quick tour

1. Choose **٧ أيام** to see a week of sales. Move across the chart or use the arrow keys to inspect a day.
2. Turn off **مقارنة بالفترة السابقة** to see just the selected period. Open **المبيعات حسب اليوم** for the exact amounts.
3. Under **آخر الطلبات**, select **تم التسليم**. Two of the five recent orders match. Try **ملغي** for the empty state.

The shop names, orders and amounts in the demo are fictional. It runs entirely in your browser. There’s no login and nothing gets sent to a shop.

## Why the numbers differ

An order shows up as soon as a retailer places it. It only counts towards completed sales after delivery. I kept the order count and the sales figure separate so the supplier can see what’s still in progress. The low-stock list always shows the current situation, even when you change the report dates.

## Inside the repo

- [Merchant dashboard](merchant-dashboard) — React, TypeScript, Vite and TanStack Query. The [demo](merchant-dashboard/demo) and the signed-in app share the same [overview component](merchant-dashboard/src/pages/MerchantDesk.tsx).
- [API](Karum.Api) — ASP.NET Core, Entity Framework Core, PostgreSQL and SignalR.
- [Private catalog](private-catalog), [retailer app](karum_retailer) and [admin panel](admin-panel) — the other parts of the project.

The demo covers the read-only overview. Live sign-in, order changes and stock updates require a configured backend. See the [QA checklist](LAUNCH_QA_CHECKLIST.md) for the wider project.
