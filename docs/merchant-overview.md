# Where the merchant overview gets its numbers

The two builds render [MerchantDesk](../merchant-dashboard/src/pages/MerchantDesk.tsx). It takes a report, a selected period and a callback for switching periods. The signed-in app also passes links to orders and inventory.

```mermaid
flowchart LR
  Sample[Local sample data] --> Demo[Demo entry]
  Demo --> Desk[MerchantDesk]
  DB[(PostgreSQL)] --> EF[EF Core]
  EF --> API[MerchantMeController]
  API --> Q[TanStack Query]
  Q --> Page[Overview]
  Page --> Desk
  Events[SignalR] -->|Invalidate report| Q
```

The public build starts in [demo/main.tsx](../merchant-dashboard/demo/main.tsx). It has no API client or session store. Its page policy blocks network connections from scripts. Changing the period recalculates the report from local examples.

In the normal app, [useOverview](../merchant-dashboard/src/hooks/useOverview.ts) calls `GET /api/merchants/me/overview?period=30d`. The [controller](../Karum.Api/Controllers/MerchantMeController.cs) gets the merchant identity from the signed-in request. It accepts `7d`, `30d`, `90d` and `1y`. The client caches each period separately. [Realtime events](../merchant-dashboard/src/hooks/useRealtime.ts) invalidate the overview, with a two-minute refresh while the page is active.

## Database relationships

The names below refer to EF Core entities. [KarumDbContext](../Karum.Api/Data/KarumDbContext.cs) defines their mappings. Merchant and Retailer are roles represented by subclasses of [User](../Karum.Api/Models/User.cs).

```mermaid
erDiagram
  Merchant ||--o{ Product : stocks
  Merchant ||--o{ Order : receives
  Retailer ||--o{ Order : places
  Order ||--o{ OrderItem : contains
  Product ||--o{ OrderItem : appears_in
```

| Display | Calculation |
| --- | --- |
| Completed sales | Sum of `FinalTotalIQD` for delivered orders, grouped by order date in UTC. |
| Orders and average | Count and average total across all orders placed in the period, including pending orders. |
| Customers | Distinct retailer IDs in the period. |
| Latest orders | Five newest orders in the period. Filtering only affects those five. |
| Low stock | Active products where stock is at or below the reorder point. The API supplies up to three names. |
| Best sellers | First five products by order-line subtotal. Their percentages use the sum of those five products as the denominator. |

## Reading the chart

The API returns dates with delivered orders. It aligns the previous period to those dates. A missing day isn’t necessarily a day with zero sales. Use the summary for the full period total and the daily table for the reported dates. The API returns zero for a trend when the previous value is zero, so the overview omits zero change labels.

The pending count and stock reminders are current across the store. They can include activity outside the report dates.
