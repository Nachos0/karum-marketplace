# PROJECT_CONTEXT_FOR_AGENTS

Last updated: 2026-05-27
Purpose: Single source of truth for any agent joining this repo to understand current stage, architecture, priorities, and how to append future updates.

## 1) Current Stage (Where We Are Now)

The project is in **Phase 1: Distributor OS + Private Catalog**, with core infrastructure in place and pilot-oriented hardening partially complete.

What this means in practice:
- The platform is no longer app-first marketplace only.
- Main wedge is private merchant catalog ordering (`/m/{slug}`) with guest first order flow.
- Retailer app remains active and important for repeat-order lifecycle.
- Support/realtime operations have been implemented and are at pilot-readiness artifacts stage.

Current readiness snapshot from existing reports:
- Launch readiness (2026-05-23): **68/100**, “YES WITH FIXES”.
- Security and P0 passes improved major risks, but not all risks are closed.
- Pilot/UAT checklists and runbooks are documented, but some steps are operational and still manual.

## 2) System Topology

- Backend/API: `Karum.Api` (.NET, EF Core, PostgreSQL, JWT, SignalR)
- Retailer app: `karum_retailer` (Flutter + Riverpod)
- Merchant web: `merchant-dashboard` (React/Vite/TS)
- Admin web: `admin-panel` (React/Vite/TS)
- Private catalog web: `private-catalog` (React/Vite)

Runtime (current script-based default):
- API: `http://127.0.0.1:5092`
- Merchant: `http://localhost:5173`
- Admin: `http://localhost:5174`
- Private catalog dev: `http://localhost:5175`

## 3) Product Direction and Business Mode

Current product strategy:
- **Private-link ordering first**, marketplace expansion later.
- Separate order channels by source (`private_link`, retailer app, future marketplace).
- Private customer graph must remain private even if public listing appears later.

Phases:
- Phase 1 (active): distributor OS + private catalog.
- Phase 2: repeat-order UX (app/PWA onboarding, reorder, history, balances).
- Phase 3: optional marketplace/public discovery and monetization layers.

## 4) Implemented and Verified Foundations

From architecture + implementation docs:
- OTP auth flow implemented (`send-otp`, `verify-otp`) with role-aware JWT.
- Merchant/admin/retailer role-separated endpoint families exist.
- SignalR realtime hub implemented with reconnect + metrics and optional Redis backplane.
- Support ticket workflow implemented (claim/status/reply/internal notes/macros/rate limits/idempotency/audit logs).
- Private catalog React app exists and deploy script exists:
  - `scripts/deploy_private_catalog.sh`
  - hosted under `Karum.Api/wwwroot/catalog-react`
- Private catalog backend endpoints implemented:
  - `GET /api/catalog/{merchantSlug}`
  - `POST /api/catalog/{merchantSlug}/orders`
  - `POST /api/catalog/orders/{orderNumber}/claim`

## 5) Known Open Risks / Gaps

Highest recurring risks across reports:
1. Flutter architecture duplication and drift:
- Dual screen/provider stacks and dual API service paths still coexist.
- Token storage paths are not fully unified (`karum_jwt` vs legacy `auth_token`).

2. Residual demo/static fallback contamination risk in retailer app:
- `karum_retailer/lib/data/repository.dart` and fallback-driven screens still referenced in reports as not fully removed from all paths.

3. API and configuration consistency gaps:
- Legacy docs still mention port `5091`; runtime scripts and current config mostly use `5092`.
- Some legacy endpoints/controllers still coexist with newer canonical route families.

4. Security hardening not fully complete:
- Password-style legacy auth paths and some verbose 500 error surfaces remain flagged.
- Explicit OTP abuse/rate controls need verification against final policy.

5. Merchant settings persistence mismatch:
- Some fields appear editable in UI but are not fully persisted in backend model/API.

## 6) Operational Reality

What is ready:
- Detailed QA/UAT/pilot/support checklists and runbooks are present.
- Builds were reported passing in dry-runs for backend/admin/merchant.

What still requires execution each release:
- Manual pilot/UAT passes with real users.
- Security and regression re-validation.
- Environment and runtime matrix sanity checks (especially URLs, CORS allowlist, API_URL for mobile).

## 7) Canonical Source Priority (When Docs Conflict)

Use this precedence order:
1. **Runtime code and active scripts** (`Karum.Api/Program.cs`, `run_karum.sh`, active controllers, client API configs).
2. **Latest architecture docs**:
- `docs/architecture/ENGINEERING_HANDOVER_PACK.md`
- `DATA_FLOW_MAP.md`
- `docs/architecture/current-platform-map.md` (verify ports carefully)
3. **Historical reports/checklists** (read for context, not absolute truth):
- `LAUNCH_READINESS_REPORT.md`, `P0_FIXES_REPORT.md`, `LOGIC_ISSUES_REPORT.md`, etc.
4. Legacy memory files with old environment assumptions are non-authoritative.

## 8) Active Priorities (Recommended Next Work Queue)

P0:
- Unify Flutter API/token stack and remove legacy path usage.
- Eliminate remaining production fallbacks to demo/static data.
- Rationalize endpoint surface and clearly deprecate legacy controller routes.

P1:
- Standardize API contract shapes across clients (especially auth payload consistency).
- Resolve merchant settings non-persisted fields mismatch (either persist or remove from UI).
- Complete security hardening backlog (error exposure, password path cleanup, OTP anti-abuse policy).

P2:
- Final config standardization and doc cleanup (single port/base URL policy).
- Expand automated integration/contract tests to reduce manual QA burden.

## 9) Agent Update Protocol (Append-Only)

Every future agent must append updates in **Section 10** using this exact template.
Do not rewrite history entries; add a new entry each time.

Required fields per update:
- Date (YYYY-MM-DD)
- Author/Agent
- Scope
- What changed
- Evidence (files/commands/tests)
- Risks introduced or remaining
- Next recommended action

## 10) Change Log (Append Here)

### Entry 2026-05-27-A
- Author/Agent: GPT-5 Codex
- Scope: Consolidated project context from repository markdown reports and architecture docs.
- What changed:
  - Created this canonical context file for agent onboarding and ongoing status tracking.
  - Captured current stage (Phase 1 private catalog + distributor OS), system topology, open risks, and priorities.
  - Added explicit conflict-resolution precedence and append-only update protocol.
- Evidence:
  - Reviewed top-level reports: `LAUNCH_READINESS_REPORT.md`, `P0_FIXES_REPORT.md`, `LOGIC_ISSUES_REPORT.md`, `HARDCODED_DATA_AUDIT.md`, `DATA_FLOW_MAP.md`.
  - Reviewed product direction docs in `docs/product/*`.
  - Reviewed architecture/support docs in `docs/architecture/*` and engineering docs in `docs/engineering/*`.
- Risks remaining:
  - Some status information may drift if future code changes are not logged in this file.
  - Conflicts between historical docs and current runtime may reappear unless this file is maintained.
- Next recommended action:
  - On every significant PR or milestone, append one changelog entry here and include test/build evidence.


## 11) Git Milestones (High-Signal Timeline)

Recent commit history confirms the current phase shift and implementation order:
- 2026-05-26: private catalog initialized (`feat: initialize private catalog with React and Vite`).
- 2026-05-25: runtime config + demo mode controls added; merchant/admin data-handling improvements.
- 2026-05-24 to 2026-05-23: auth/onboarding updates, support macros/action logs, platform map and sprint plan docs.
- 2026-05-08: dashboard/admin expansion and points/team/settings work.
- 2026-05-01: checkout multi-step flow groundwork.
- 2026-04-28: error logging model/service introduction.
- 2026-04-20 to 2026-04-16: OTP foundation, exchange-rate logic, early merchant/product/order capabilities, initial project bootstrap.

Interpretation:
- The repository shows clear evolution from marketplace/mobile core into operations tooling and private-catalog-first pivot in late May 2026.

### Entry 2026-05-27-B
- Author/Agent: GPT-5 Codex
- Scope: Added git-history context to improve reliability of project-stage interpretation.
- What changed:
  - Read last ~80 commit messages.
  - Added high-signal milestone timeline to this file.
- Evidence:
  - Command used: `git log --date=short --pretty=format:"%h | %ad | %an | %s" -n 80`
- Risks remaining:
  - Commit messages summarize intent; details still require file-level diff checks for critical decisions.
- Next recommended action:
  - When a major PR lands, append one bullet in Git Milestones and one changelog entry here.
