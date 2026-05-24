# Support Release Readiness Checklist

## UAT Setup
- [ ] Select pilot retailers (minimum 10 active retailers across 3 cities).
- [ ] Assign support team shifts and helper-role accounts.
- [ ] Freeze release branch and tag build version for UAT.
- [ ] Define SLA targets:
  - First response time target (minutes)
  - Resolution time target (hours)
  - Reopen rate target (%)

## Functional UAT
- [ ] Ticket creation from Help Center works.
- [ ] Ticket creation from order context includes order number.
- [ ] Helper can claim ticket.
- [ ] Helper can change ticket status through valid transitions.
- [ ] Helper can send public reply and internal note.
- [ ] Retailer never sees internal notes.
- [ ] Admin macros can be created, disabled, and reused.
- [ ] Realtime updates reflect without page refresh.

## Reliability & Security
- [ ] Rate limits verified for ticket/message endpoints (`429` observed under spam).
- [ ] Idempotency key prevents duplicate message insertion.
- [ ] Support action audit logs are written for claim/status/reply/macro updates.
- [ ] Realtime telemetry visible (disconnect rate + reconnect latency).

## Data & Metrics Validation
- [ ] First response metric is non-zero and plausible.
- [ ] Resolution metric is non-zero and plausible.
- [ ] Reopen rate metric is visible and stable.
- [ ] Metrics validated against manual sample tickets.

## Bug Bash
- [ ] Run bug bash session with support + product + engineering.
- [ ] Log all issues by severity (P0/P1/P2).
- [ ] Fix all P0 and P1 before release candidate.
- [ ] Re-run smoke tests on fixed build.

## Go/No-Go
- [ ] Pilot SLA thresholds met for agreed period.
- [ ] No open P0/P1 bugs.
- [ ] Incident rollback owner assigned.
- [ ] Final sign-off from support lead + engineering lead.
