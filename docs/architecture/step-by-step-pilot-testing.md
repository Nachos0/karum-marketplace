# Karum Step-by-Step Pilot Testing

## Tester Info
- Date:
- Tester:
- Backend URL:
- Admin URL:
- Retailer App Build:

## Pre-Checks
- [x] Backend is running (`dotnet run` in `Karum.Api`).
- [x] Admin panel is running.
- [x] Retailer app is running and can log in.
- [x] You have one helper/admin account and one retailer account.

## 1) Open Ticket From Help Center
1. Log in as retailer.
2. Open `Help & Support`.
3. Create a new ticket with:
   - Subject: `Pilot Test - General`
   - Category: `General`
   - Priority: `Normal`
   - Message: `Testing help-center ticket creation`
4. Submit.

Expected:
- [x] Ticket appears in retailer ticket list.
- [x] Ticket appears in admin support queue without refresh.
- [x] Ticket source is `HelpCenter`.

## 2) Open Ticket From Order Context
1. In retailer app, open an active/recent order.
2. Tap help from order details.
3. Create ticket with message: `Testing order-linked ticket`.

Expected:
- [x] Ticket has order number linked in admin.
- [x] Ticket source is `InActionOrder`.
- [x] Category defaults to `OrderIssue` when not manually set.

## 3) Claim Workflow
1. In admin support page, filter to unassigned/open.
2. Click `استلام` on the new ticket.

Expected:
- [x] Assigned admin is set.
- [x] Status moves to `InProgress` (if it was `Open`).
- [x] Retailer/app and admin update without manual refresh.

## 4) Status Transition Rules
1. Open claimed ticket.
2. Change status across valid transitions:
   - `InProgress -> WaitingCustomer`
   - `WaitingCustomer -> Resolved`
   - `Resolved -> Closed`
   - `Closed -> InProgress` (reopen)

Expected:
- [x] Every valid change succeeds.
- [x] Status badges update instantly.
- [x] Reopen actions are reflected in metrics/logs.

## 5) Public Reply vs Internal Note
1. In admin ticket chat, send a normal public reply.
2. Send another message as `internal note` checkbox enabled.
3. Open same ticket as retailer.

Expected:
- [x] Retailer sees public reply.
- [x] Retailer does NOT see internal note.
- [x] Admin sees both with internal-note style label.

## 6) Macros
1. In admin support panel, create a macro:
   - Title: `طلب تفاصيل`
   - Body: `يرجى تزويدنا بصورة أوضح ورقم الطلب`
2. Click macro to insert it into reply input and send.
3. Disable macro and verify it disappears from active macro buttons.

Expected:
- [x] Macro create works.
- [x] Macro inserts correct text.
- [x] Disable/enable updates macro availability.

## 7) Realtime and Capacity
1. Keep admin support page open.
2. Create/reply to tickets from retailer.
3. Observe realtime panel.

Expected:
- [x] Active connections shown.
- [x] Total disconnections increments when clients disconnect.
- [x] Disconnect rate and reconnect latency values are visible.

## 8) Rate Limit Check
1. Send many messages quickly from one account (spam test).

Expected:
- [x] API returns `429` when limit exceeded.
- [x] System remains responsive for other users.

## 9) Idempotency Check
1. Send same chat message twice with same `Idempotency-Key` (Postman/curl).

Expected:
- [x] First request accepted.
- [x] Duplicate request safely ignored (no duplicate message stored).

## 10) Audit Log Check
1. Perform actions: claim, status change, reply, internal note, macro update.
2. Open Admin `Audit Log`.

Expected:
- [x] Support actions appear in audit stream.
- [x] Entries include action/entity context.

## 11) SLA Metrics Check
1. Open support metrics-driven KPIs in admin support page.
2. Verify values after several test tickets.
3. Optionally call `/api/admin/support/metrics`.

Expected:
- [x] `first response` metric non-zero after replies.
- [x] `resolution` metric non-zero after resolved/closed tickets.
- [x] `reopen rate` changes after reopen transitions.

## Final Sign-Off
- [x] No P0 issues found.
- [x] No P1 issues found.
- [x] Pilot ready for live retailer group.

## Defects Found
| ID | Severity (P0/P1/P2) | Area | Steps | Actual | Expected | Owner | Status |
|---|---|---|---|---|---|---|---|
|  |  |  |  |  |  |  |  |
