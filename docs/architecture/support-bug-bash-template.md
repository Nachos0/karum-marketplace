# Support Bug Bash Template

## Session Info
- Date:
- Build Tag:
- Participants:
- Scope:

## Severity Definition
- P0: Production blocker/data loss/security-critical.
- P1: Major workflow break, no workaround.
- P2: Minor issue with workaround.

## Issue Log
| ID | Area | Scenario | Expected | Actual | Severity | Owner | Status |
|---|---|---|---|---|---|---|---|
| 1 | Example | Open ticket from order | Order context attached | Missing order number | P1 |  | Open |

## Required Checks
- Ticket create (help center + order-linked)
- Claim workflow
- Status transitions
- Public vs internal note visibility
- Realtime refresh behavior
- Retry/idempotency duplicate protection
- Rate limit behavior under rapid send
- Audit trail completeness

## Exit Gate
- [ ] All P0 fixed.
- [ ] All P1 fixed.
- [ ] Smoke tests rerun on fixed build.
- [ ] Sign-off captured.
