# Support UAT Runbook

## Objective
Execute pilot UAT for support workflows and collect SLA outcomes.

## Scope
- Retailer app support flow
- Admin support queue/chat
- Realtime behavior
- Support SLA metrics pipeline

## Preconditions
- Backend and admin-panel deployed from tested build tag.
- Pilot retailers selected and onboarded.
- Helper/admin accounts provisioned with correct roles.
- Monitoring enabled for:
  - `/api/admin/support/metrics`
  - `/api/admin/realtime/metrics`
  - `/api/admin/audit-log`

## Test Matrix
- Open ticket from Help Center.
- Open ticket from order detail (order context attached).
- Claim + status progression by helper.
- Public reply + internal note behavior.
- Retailer message reply from app.
- Network interruption/reconnect during live chat.
- Duplicate send with identical `Idempotency-Key`.
- Burst send rate to verify `429` limits.

## Data Collection
- Capture support metrics every 4 hours:
  - first response average minutes
  - resolution average hours
  - reopen rate %
- Capture realtime metrics every 4 hours:
  - disconnect rate/minute
  - reconnect latency avg ms
- Capture support action logs for sampled tickets.

## Exit Criteria
- SLA targets met for defined pilot window.
- No open P0/P1 issues.
- No critical data integrity defects in ticket/chat flows.

## Outputs
- Pilot report with SLA tables and issue summary.
- Go/No-Go recommendation signed by support + engineering.
