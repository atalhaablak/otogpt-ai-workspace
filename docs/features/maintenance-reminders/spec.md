# Spec: Maintenance reminders (Bakım hatırlatmaları)

| | |
|---|---|
| Status | Draft, waiting for Gate G1 (product approval) |
| Owner | AI Product Owner |
| Context | [`AGENTS.md`](../../../AGENTS.md), [`docs/app-map.md`](../../app-map.md), [`layers.md`](../../architecture/layers.md) |
| Tasks | [`tasks.md`](tasks.md) |

⚠️ = default value that a domain owner must confirm. **ASSUMPTION** = not verified against code or the live app.

## 1. Problem

Vehicle owners forget obligations that depend on **mileage or dates**: periodic maintenance, oil change, seasonal tires,
inspection (TÜVTÜRK) and insurance renewal. Missing them costs money (fines, lapsed insurance, engine wear) and safety.
OtoGPT already sells the services that resolve these obligations, but users only come **when they remember**.
Reminders turn a forgotten obligation into a timely, one-tap booking.

## 2. What the current app already has

From [`app-map.md`](../../app-map.md):

| Existing piece | How reminders use it |
|---|---|
| **Kilometre** field on Araçlarım (currently "Kayıtlı değil") | km input for km-based reminders |
| **Poliçelerim** with policy end dates, promising "days left until expiry" | Source of the insurance due date |
| **Sigorta notifications** ("expiry approaching") | Reused for insurance. No second push |
| **Notification settings** matrix (type × in-app / e-mail / push) | New row "Bakım hatırlatmaları" |
| **Service flows** (Bakım, Lastik, Sigorta "Teklif al", station booking) | Target of "Book now" |
| **OtoGPT Asistan** already explains maintenance intervals but offers no action | V2 hook |

## 3. Target users and V1 scope

**V1: B2C owners only.** B2B moves to V2. In the B2B model, drivers **cannot edit vehicle data** (it comes from the
fleet), and Bakım/Lastik require **manager-granted entitlements**, so a driver reminder would end in today's dead end
(app-map observation b). A reminder that can't be acted on is a broken promise.

### Reminder types and priority

| Priority | Type | Rule (default) | Why this priority |
|---|---|---|---|
| **P0** | Vehicle inspection (TÜVTÜRK) | Date entered by the user | Legal obligation with fines, and purely date-based (simple) |
| **P0** | Traffic insurance | **Reuse the existing policy end date** and Sigorta notifications. No double push. If no policy exists → prompt "Add policy" | Legal obligation, and the data is already in the app |
| **P0** | Periodic maintenance | 15,000 km or 12 months, whichever comes first ⚠️ | Core of the feature name, direct link to Bakım bookings |
| **P1** | Oil change | 10,000 km or 12 months ⚠️ | Frequent and high-value, but overlaps periodic maintenance |
| **P1** | Seasonal tire change | Winter from **1 Nov**, summer from **1 Apr** ⚠️ (system config, not hard-coded) | Seasonal, drives Lastik bookings |
| **P2** | Kasko renewal | Policy end date (same mechanism as traffic insurance) | Optional insurance, lower urgency |

### Mileage

- The user enters km in the **existing Kilometre field**. Each save is stored as an odometer reading.
- With **≥ 2 readings ≥ 7 days apart**, estimate daily km and predict the km due date.
- Otherwise use the **month rule only**, and show an in-app prompt to update km **at most every 30 days**.

### Timing

| Rule | Value |
|---|---|
| Date-based stages | D-30, D-7, D-1, D |
| Km-based stages | ≤ 1,000 km left (or 14 days before the estimated date), and at due |
| Overdue | **One** reminder 7 days after due |
| Delivery window | 10:00–20:00 **Europe/Istanbul** only. Anything outside moves to the next 10:00 |
| Frequency cap | Max **one push per user per day**. Several due items are bundled into one push |
| Idempotency | Each (reminder, cycle, stage) is sent at most once |
| Consent | New **"Bakım hatırlatmaları"** row in notification settings (in-app / push) |

### In-app experience

- **Setup:** every field is optional (inspection date, last service date + km, current km). The user can skip anything.
- **List per vehicle**, sorted by urgency: **Upcoming / Due soon / Overdue**. Card on Araçlarım and Home.
- **Actions:**
  - **Book now:** opens the matching service flow with the vehicle pre-selected.
  - **Done:** enter date + km → starts the next cycle.
  - **Snooze 7 days.**
  - **Turn off.**
- **Push** opens the reminder detail (deep link).

| Reminder | "Book now" target |
|---|---|
| Periodic maintenance, oil change | Bakım |
| Seasonal tires | Lastik |
| Traffic insurance, kasko | Sigorta → Teklif al |
| Inspection | ASSUMPTION: inspection service flow (not visible in the B2B demo account) |

### Out of scope for V1 (later)

| Later | Notes |
|---|---|
| **B2B** | Manager-level, vehicle-scoped reminders. Needs the entitlement flow solved first |
| AI-assisted intervals | Per make/model, from a **human-reviewed** interval table (OpenRouter, backend only) |
| Km from completed services | Auto-update km when a service is completed in OtoGPT |
| Admin | Rule editor and reminder → booking funnel in the React admin |
| Partner offers | Offers attached to reminders |
| E-mail / SMS channels | V1 = push + in-app |
| Assistant actions | "Enter my km", "Set a reminder" from OtoGPT Asistan |

## 4. Acceptance criteria

| ID | Given | When | Then |
|---|---|---|---|
| AC1 | A B2C user with a vehicle and the flag on | They open reminders and save an inspection date | A reminder is created with the next due date and appears in the list. B2B accounts do not see the feature |
| AC2 | A user who skips km | They finish setup | Periodic maintenance and oil use the month rule only, and the km prompt appears at most once per 30 days |
| AC3 | A user with a traffic policy (end date set) | Insurance stages come due | The due date comes from the policy, and no extra push is sent beyond the existing Sigorta notification. Without a policy, an "Add policy" prompt is shown |
| AC4 | ≥ 2 km readings ≥ 7 days apart | The scheduler runs | Daily km is estimated, and the km stage fires at ≤ 1,000 km left or 14 days before the estimated date |
| AC5 | A date-based reminder | The scheduler runs on D-30, D-7, D-1, D and D+7 | Exactly one notification per stage is created, and only one overdue reminder is sent |
| AC6 | A stage that becomes due at 22:00 Istanbul time | The scheduler runs | The push is delivered at the next 10:00 Istanbul time |
| AC7 | Two reminders due for the same user on the same day | The scheduler runs | **One** bundled push is sent, and no second push goes out that day |
| AC8 | The scheduler runs twice, or two instances run in parallel | The same stage is due | No duplicate notification exists (unique reminder + cycle + stage) |
| AC9 | A reminder detail | The user taps Book now / Done (date + km) / Snooze / Turn off | They get the service flow with the vehicle pre-selected / the next cycle computed / no notification for 7 days / no more notifications |
| AC10 | The app is **terminated** | The user taps a reminder push | The app cold-starts and opens the reminder detail (after login if needed) |
| AC11 | A user requests reminders or odometer for a vehicle **they do not own** | Any reminder endpoint is called | The API returns **404**. Nothing leaks |
| AC12 | The feature flag is off, or the kill switch is used | The app opens, or the scheduler runs | The UI is hidden, the endpoints return 404, and the scheduler sends nothing from its next run |
| AC13 | Device language TR or EN | Any reminder screen, push or settings row is shown | All strings come from l10n (TR + EN), and the "Bakım hatırlatmaları" settings row respects push off (in-app still shown) |

## 5. Success metrics

| Type | Metric | Target |
|---|---|---|
| **Primary** | Reminder → booking conversion within 7 days of a reminder | Baseline in the first 4 weeks, then set a target |
| Adoption | % of WAU with a vehicle and ≥ 1 active reminder | **30% in 8 weeks** |
| Engagement | Reminder push open rate | Track, compare with other push types |
| Guardrail | Push opt-out rate | Must not rise versus the pre-launch baseline |
| Guardrail | Crash-free sessions | No drop versus the pre-launch baseline |

Analytics events carry **IDs and types only** (e.g. `reminder_created {reminder_id, type}`,
`reminder_push_opened`, `reminder_book_tapped`), with no plates, names or km values.

## 6. Non-functional requirements

- **KVKK:** reminders use only data the user entered or already has in OtoGPT, with notification consent per channel.
- **Server-side:** all scheduling and rules run in the .NET API. The client only displays.
- **Idempotency:** unique notification per reminder + cycle + stage. Safe to re-run.
- **Batch scheduler:** processes due reminders in batches, and is safe with multiple instances.
- **Observability:** Sentry errors and job metrics (due, sent, skipped, failed) **without personal data**.

## 7. Draft technical design (for Gate G2)

**Everything in this section is ASSUMPTION until it has been checked against the product code.**

| Area | Proposal |
|---|---|
| Tables | `reminder_rules` (type, km interval, month interval, season dates) · `vehicle_reminders` (vehicle, type, enabled, last done date/km, next due date/km, snoozed until) · `odometer_readings` (vehicle, km, read at, source) · `reminder_notifications` (reminder, cycle, stage, sent at; **unique reminder + cycle + stage**) |
| Endpoints | `GET /vehicles/{vehicleId}/reminders` · `PUT /vehicles/{vehicleId}/reminders/{type}` (upsert) · `POST …/reminders/{type}/complete` · `POST …/reminders/{type}/snooze` · `POST /vehicles/{vehicleId}/odometer` |
| Scheduler | .NET background job **every 15 min**. Supabase cron was rejected because business logic must stay in the API |
| Push | FCM from the backend. Payload holds **IDs only** (reminder id, vehicle id, type) and no personal data |
| Mobile | `lib/features/reminders/`, with a go_router route to the reminder detail |
| Migrations | EF Core, reviewed by a human |

## 8. Rollout

Server-side feature flag: **internal → 5% → 50% → 100%**, with a **kill switch** that stops pushes from the next
scheduler run. Go to the next stage only if the guardrail metrics hold.

## 9. Open questions

| # | Question | Owner | Blocks |
|---|---|---|---|
| Q1 | Are the default intervals (15,000 km/12 mo, 10,000 km/12 mo, 1 Nov/1 Apr) right? | Domain/service team | Rule seed data |
| Q2 | Which background job runner does the API use (hosted service, Hangfire, Quartz…)? | Backend lead | Scheduler task |
| Q3 | What are the go_router route names and deep-link scheme? | Mobile lead | Push → detail task |
| Q4 | Is there an existing push sender service and device-token table? | Backend lead | Push task |
| Q5 | Which feature-flag mechanism exists (server config, remote config)? | Backend lead | Rollout, AC12 |
| Q6 | Is the schema owned by EF Core migrations or Supabase migrations? | Backend lead | All DB tasks |
| Q7 | How is notification consent stored, and can a new type row be added? | Backend + mobile | Settings row, AC13 |
| Q8 | What stages do current Sigorta expiry notifications use? | Backend lead | AC3 (no double push) |
| Q9 | Can B2C users edit Kilometre today, and where is it stored? | Mobile + backend | Mileage input, AC2/AC4 |
