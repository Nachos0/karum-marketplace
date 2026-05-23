# Karum Must-Have Sprint Plan (No Order Tracking UI)

## Status Key
- `[x]` Done
- `[ ]` Left

## Scope Rule
- Excluded from this plan: order-tracking widget/UI work.
- Included: real-time app updates and support chat via SignalR.

## Sprint 1 — Realtime Foundation (Backend + App Bootstrap)
### Goals
- Introduce SignalR infrastructure.
- Make app data refresh instantly when realtime events arrive.

### Backend
- [x] Add authenticated SignalR hub: `/hubs/realtime`.
- [x] Add JWT extraction for SignalR query token (`access_token`).
- [x] Add optional Redis backplane for multi-node SignalR scale-out:
  - Package: `Microsoft.AspNetCore.SignalR.StackExchangeRedis`
  - Config: `ConnectionStrings:Redis`
  - Behavior: enabled only when Redis connection string is set.
- [x] Add realtime capacity metrics service + endpoint:
  - Track active connections, total connections/disconnections.
  - Track published event counts by type.
  - Admin endpoint: `GET /api/admin/realtime/metrics`
- [x] Define event contract:
  - `ticket.created`
  - `ticket.updated`
  - `ticket.message.created`
  - `notification.created`
  - `order.updated`

### Flutter
- [x] Add SignalR client service with:
  - token auth
  - auto reconnect with backoff
  - event stream
- [x] Add app bootstrap listener that invalidates Riverpod providers on events:
  - `supportTicketsProvider`
  - `supportTicketMessagesProvider(...)`
  - `notificationsProvider`
  - `notificationCountProvider`
  - `ordersProvider`
  - `activeOrdersProvider`

### Acceptance
- [x] No manual refresh required after ticket reply/status update.
- [x] Notification count and order list can refresh from pushed events.
- [x] Admin can inspect current realtime capacity counters from API.

## Sprint 2 — Support Inbox + Claim Workflow
### Goals
- Enable operational support flow for helper role in admin.

### Backend
- [x] Ticket assignment endpoints and state transitions:
  - claim, status change, reply.
- [x] Emit SignalR events on each mutation.

### Admin
- [x] Support queue page with:
  - unassigned / mine / by-status tabs
  - claim action
  - inline chat panel
  - SLA age indicators

### Acceptance
- [x] Helper can claim ticket and chat without page refresh.

## Sprint 3 — Support Quality + Context
### Goals
- Improve support speed and correctness.

### Features
- [x] Order-linked ticket creation from order detail/help entry.
- [x] Priority/category presets.
- [x] Internal support note (agent-only) field.
- [x] Canned replies/macros in admin.

### Acceptance
- [x] Tickets opened from order include order number and context.

## Sprint 4 — Reliability + Security
### Goals
- Harden realtime and support flows for production.

### Work
- [x] Rate limits for ticket/message endpoints.
- [ ] Audit logs for support actions.
- [x] Retry/idempotency guards for chat send.
- [ ] Connection telemetry (disconnect rate, reconnect latency).

### Acceptance
- [ ] Support/chat remains stable under flaky network.

## Sprint 5 — Release Readiness
### Goals
- Validate real workflows and SLA outcomes.

### Work
- [ ] UAT with support team and pilot retailers.
- [ ] Dashboard metrics:
  - first response time
  - resolution time
  - reopen rate
- [ ] Bug bash and release checklist.

### Acceptance
- [ ] Pilot passes agreed SLA and reliability thresholds.

---

## Immediate Start (Now)
1. [x] Realtime hub endpoint and auth wiring.
2. [x] Flutter SignalR bootstrap + event-driven provider invalidation.
3. [x] Support ticket/chat events emitted from backend mutations.
4. [x] Redis backplane toggle + realtime capacity metrics.
