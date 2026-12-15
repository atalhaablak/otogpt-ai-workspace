# Tasks: Maintenance reminders

Spec: [`spec.md`](spec.md). Rules: [`AGENTS.md`](../../../AGENTS.md). Layers: [`layers.md`](../../architecture/layers.md).

**One task = one AI session = one branch = one PR.** Take tasks in order. Never start a task whose dependencies
are not `done` or whose human gate is not approved.

## How to hand a task to an AI tool

| Tool | How |
|---|---|
| Claude Code | `use the start-task skill for T<n>` |
| Cursor / Copilot / Codex | Paste [`prompts/implement-task.md`](../../../prompts/implement-task.md) and replace `<TASK_ID>` with `T<n>` |

The agent reads the spec, this file and the task's inputs. It writes tests first, implements, and opens a PR only
when a human asks it to.

## Status values

`todo` → `in-progress` → `in-review` → `done`. Use `blocked` when waiting for a gate or an open question (note which one).

## Human gates

| Gate | What a human approves |
|---|---|
| **G1** | Spec scope, priorities and acceptance criteria |
| **G2** | API contract + DB schema (T2), and the migration SQL before it is applied (T4) |
| **G3** | Every PR: human review + merge (extra scrutiny for T7 push sending, T4 migration, T5 ownership) |
| **G4** | Staging E2E result and each rollout step (internal → 5% → 50% → 100%) |

## Overview

After **T2** is approved, the **API track (T3–T7)** and the **mobile track (T8–T10)** run **in parallel** against the
approved contract. Mobile uses a mocked API until T5 is deployed to dev.

| ID | Task | Layer | Depends on | Agent | Human gate | ACs | Status |
|---|---|---|---|---|---|---|---|
| T0 | Approve spec | - | - | human | **G1** | all | todo |
| T1 | Read-only codebase discovery → `codebase-notes.md` | all | T0 | planner | - | - | todo |
| T2 | API contract + DB schema + route names → `contract.md` | api, mobile | T1 | planner | **G2** | all | todo |
| T3 | Domain + pure due-date calculator (tests first) | api | T2 | test-writer → dotnet-implementer | - | AC1, AC2, AC4, AC5 | todo |
| T4 | EF Core config + migration (dev DB only, SQL attached) | api | T3 | test-writer → dotnet-implementer | **G2** (migration) | AC8 | todo |
| T5 | CQRS commands/queries + endpoints + ownership + flag | api | T4 | test-writer → dotnet-implementer | - | AC1, AC3, AC9, AC11, AC12 | todo |
| T6 | Scheduler: window, bundling, idempotent log, insurance no double push | api | T5 | test-writer → dotnet-implementer | - | AC3–AC8, AC12 | todo |
| T7 | FCM sender for reminder pushes | api | T6 | test-writer → dotnet-implementer | **G3** + extra scrutiny | AC7, AC10, AC13 | todo |
| T8 | Flutter data layer (API client, DTOs, repository, providers) | mobile | T2 | test-writer → flutter-implementer | - | AC1, AC9 | todo |
| T9 | Flutter UI: setup, list, detail, actions, Kilometre reuse, settings row | mobile | T8 | test-writer → flutter-implementer | - | AC1, AC2, AC3, AC9, AC12, AC13 | todo |
| T10 | Push tap handling + go_router deep links to detail and service flows | mobile | T9 | test-writer → flutter-implementer | - | AC9, AC10 | todo |
| T11 | Analytics events + Sentry (IDs only) | api, mobile | T7, T10 | dotnet- + flutter-implementer | - | metrics (spec §5) | todo |
| T12 | Staging E2E + rollout | all | T11 | human + code-reviewer | **G4** | all, AC12 | todo |
| T13 | Admin read-only view (V1.1, later) | admin | T12 | admin implementer (to define) | - | - | todo |

Every PR goes through `code-reviewer` (APPROVE) and `security-guard` (PASS), then **G3**: a human reviews and merges. Flow: [`orchestration.md`](../../ai/orchestration.md).

### AC coverage

| AC | Tasks |
|---|---|
| AC1 setup + list, B2C only | T3, T5, T8, T9 |
| AC2 no km → month rule, prompt ≤ 1 per 30 days | T3, T9 |
| AC3 insurance from policy, no double push | T5, T6, T9 |
| AC4 km estimate | T3, T6 |
| AC5 date stages + single overdue | T3, T6 |
| AC6 10:00–20:00 window | T6 |
| AC7 bundling, max 1 push/day | T6, T7 |
| AC8 idempotency | T4, T6 |
| AC9 actions | T5, T8, T9, T10 |
| AC10 cold-start deep link | T7, T10 |
| AC11 ownership → 404 | T5 |
| AC12 feature flag + kill switch | T5, T6, T9, T12 |
| AC13 TR/EN strings + settings row | T7, T9 |

---

## Task details

### T0: Approve spec (G1)
- **Inputs:** `spec.md`
- **Outputs:** Spec status "Approved", with Q1 answered or a default accepted
- **Done when:** a product owner has approved scope, priorities and ACs in a PR review

### T1: Codebase discovery (read-only)
- **Inputs:** `repos/*` (after `./scripts/bootstrap.sh`), spec §9 open questions
- **Outputs:** `docs/features/maintenance-reminders/codebase-notes.md`: real folder structure, existing vehicle/km
  storage, policy storage, push sender + device tokens, Sigorta notification stages, job runner, feature flags,
  go_router routes, l10n setup, test setup, migration ownership
- **Done when:** Q2–Q9 are answered with file paths, or marked still open. No code changed. ASSUMPTIONs in
  `layers.md` are confirmed or corrected

### T2: Contract (G2)
- **Inputs:** spec §7, `codebase-notes.md`
- **Outputs:** `docs/features/maintenance-reminders/contract.md`: endpoints with request/response DTOs and error codes
  (404 for not owned), DB schema (tables, columns, indexes, unique keys), push payload (IDs only), go_router route
  names, feature flag name
- **Done when:** a human approves it (G2). From this point both tracks can start

### T3: Domain + due-date calculator
- **Inputs:** `contract.md`, spec §3 (rules, timing)
- **Outputs:** domain entities and enums. A **pure** calculator (no DB, uses `IClock`) for next due date/km, km
  estimate from readings, stage selection (D-30/D-7/D-1/D, ≤ 1,000 km, overdue +7) and season dates from config
- **Done when:** **unit tests written first** cover every rule, including the edge cases (no km, one reading, readings
  < 7 days apart, whichever-first, year boundary). `dotnet test` is green

### T4: EF Core config + migration (G2 migration review)
- **Inputs:** `contract.md` schema, T3 entities
- **Outputs:** entity configurations, a migration for the 4 tables with a unique (reminder, cycle, stage) key, the
  generated **SQL script attached to the PR**, and seed data for `reminder_rules`
- **Done when:** the migration is applied to the **dev DB only**, a human has reviewed the SQL, and it rolls back cleanly

### T5: Commands, queries, endpoints
- **Inputs:** `contract.md`, T3–T4
- **Outputs:** queries/commands (list, upsert, complete, snooze, add odometer reading), each with a validator and DTO.
  Endpoints, ownership filter (**404** if not owned), feature flag check, B2C-only check
- **Done when:** handler and validator tests plus integration tests pass, including other-user → 404 and flag off → 404

### T6: Scheduler
- **Inputs:** T3 calculator, T5 data, Q2 answer (job runner), Q8 answer (Sigorta stages)
- **Outputs:** a background job every 15 minutes that processes due reminders in batches. Rules: 10:00–20:00 Istanbul
  window, bundles to max 1 push per user per day, writes `reminder_notifications` idempotently, skips insurance stages
  already covered by Sigorta notifications, respects the flag and kill switch
- **Done when:** tests use a fake `IClock` for the window, bundling, re-run without duplicates, parallel run and
  flag off. Job metrics are logged without personal data

### T7: FCM sender (G3 + extra scrutiny)
- **Inputs:** T6 output, Q4 answer (existing push sender)
- **Outputs:** reuses or extends the existing sender. TR/EN push copy. Payload holds **IDs only**. Invalid tokens are
  handled
- **Done when:** tests are green, the payload is verified to contain no personal data, and there has been an extra
  human review (G3 extra scrutiny). Tested only on dev/test devices

### T8: Flutter data layer
- **Inputs:** `contract.md` (mock the API until T5 is on dev)
- **Outputs:** `lib/features/reminders/data` + `domain`: API client calls, DTOs, repository, Riverpod providers
- **Done when:** unit tests run against a mocked API, there are no Supabase data calls (hook), and `flutter analyze` is clean

### T9: Flutter UI
- **Inputs:** T8, spec §3 (in-app experience), app-map §4
- **Outputs:** optional-field setup, per-vehicle list (Upcoming / Due soon / Overdue), detail with actions
  (Book now, Done, Snooze 7 days, Turn off), cards on Araçlarım and Home, reuse of the **Kilometre** field, an
  "Add policy" prompt, the **"Bakım hatırlatmaları"** row in notification settings, and all strings in TR + EN ARB
- **Done when:** widget tests cover each list state and action, the UI is hidden when the flag is off, and there are no
  hardcoded strings

### T10: Push tap + deep links
- **Inputs:** T9, Q3 answer (routes), T7 payload
- **Outputs:** FCM tap handling for foreground, background and **terminated** states. A go_router route to the reminder
  detail. Book now goes to the matching service flow with the vehicle pre-selected
- **Done when:** tests cover all three app states, the case where login is required first, and an unknown or
  not-owned id (shows not found)

### T11: Analytics + Sentry
- **Inputs:** spec §5 (events), T7, T10
- **Outputs:** events `reminder_created`, `reminder_push_opened`, `reminder_book_tapped`, `reminder_done`,
  `reminder_snoozed` and `reminder_turned_off` with IDs/types only. Sentry breadcrumbs scrubbed of personal data
- **Done when:** a test or log review shows no plates, names or km values in events or errors

### T12: Staging E2E + rollout (G4)
- **Inputs:** all previous tasks deployed to staging
- **Outputs:** an E2E run of AC1–AC13 on staging with test accounts (no real data), a rollout checklist, and a tested
  kill switch
- **Done when:** a human signs off on G4. Then roll out internal → 5% → 50% → 100%, checking the guardrail metrics
  at each step

### T13: Admin read-only view (V1.1, later)
- **Inputs:** T12 metrics, the funnel needs
- **Outputs:** `src/features/reminders` in the admin: a read-only list of rules and a reminder → booking funnel, data
  via the API only
- **Done when:** scoped as a new spec after V1 launches
