# Spec: Fleet entitlement request (Hizmet hakkı talebi)

| | |
|---|---|
| Status | **Proposal** (extra). Not yet at Gate G1 |
| Owner | AI Product Owner |
| Context | [`AGENTS.md`](../../../AGENTS.md), [`docs/app-map.md`](../../app-map.md) (observation b, flow F3) |

⚠️ = default value that a domain owner must confirm. **ASSUMPTION** = not verified against code or the live app.

## 1. Problem

B2B drivers without an entitlement for Lastik or Bakım hit a **dead end**: "your entitlement is not defined, ask
your fleet manager", with only "Tamam" and "Haklarımı gör" (app-map F3, observation b). The driver has to leave the
app and contact the manager by phone or messaging. The request is lost or delayed, the vehicle misses maintenance,
and OtoGPT loses a booking it could have served. It is the same gap that keeps maintenance reminders B2C-only in V1.

## 2. What the current app already has

| Existing piece | How this feature uses it |
|---|---|
| Lastik/Bakım dead-end sheet ("Tamam", "Haklarımı gör") | Gets a third action: **"Request from fleet manager"** |
| Hizmet Haklarım (entitlement list) | Shows request status next to existing entitlements |
| Read-only vehicle data from the fleet (Araçlarım) | Vehicle is pre-filled and not editable |
| Notification types **Hak ve kota** and **Hizmet** | Reused for "request approved / rejected" |
| Nearby stations, station detail with service + price | The driver can still browse while waiting |
| Gift code (Hediye Kodum Var) | Unchanged. Remains the other way to get an entitlement |

## 3. Target users and V1 scope

**V1: B2B drivers (request) and fleet managers (decide).** B2C has no entitlement model, so it is not affected.

| Priority | Item | Why |
|---|---|---|
| **P0** | Driver sends a request from the dead-end sheet: vehicle (pre-filled, read-only), service (Lastik / Bakım sub-service), optional note (max 280 chars ⚠️) | Removes the dead end, the core of the feature |
| **P0** | Manager approves or rejects (optional reason). Approval **creates the entitlement** through the existing entitlement mechanism | Without a decision path the request is useless |
| **P0** | Driver sees status (Pending / Approved / Rejected) in Hizmet Haklarım and gets a notification on decision | Closes the loop and avoids repeat requests |
| **P0** | Driver can still browse nearby stations and prices for that service while pending | Keeps intent in the app |
| **P1** | Duplicate guard: one open request per vehicle + service. Requests auto-expire after 14 days ⚠️ | Avoids spam and stale queues |
| **P1** | Manager gets a notification for new requests | Faster decisions |
| **P2** | Manager can set quantity/validity on approval (default: 1 use, 30 days ⚠️) | Flexibility. The default works without it |

**Out of scope for V1:** auto-approval rules or budgets, multi-level approval, price quotes, B2C, bulk approval, and
any change to how entitlements are consumed.

**Manager surface:** ASSUMPTION. Where fleet managers work today is unknown (Q1). V1 uses that surface if it exists,
otherwise a minimal approve/reject page behind a fleet-manager role.

## 4. Acceptance criteria

| ID | Given | When | Then |
|---|---|---|---|
| AC1 | A B2B driver without a Bakım entitlement | They tap a Bakım service | The sheet shows "Request from fleet manager" in addition to "Tamam" and "Haklarımı gör" |
| AC2 | The request form | It opens | The vehicle is pre-filled and read-only, the service is pre-selected, and the note is optional with a length limit |
| AC3 | A submitted request | The driver opens Hizmet Haklarım | The request shows as **Pending** with service and date |
| AC4 | An open request for the same vehicle + service | The driver tries again | No second request is created, and the existing one is shown |
| AC5 | A pending request | The manager of **that fleet** approves | An entitlement is created, the request becomes **Approved**, the driver is notified, and the service becomes bookable |
| AC6 | A pending request | The manager rejects with an optional reason | The request becomes **Rejected** with the reason, and the driver is notified |
| AC7 | A manager of **another fleet**, or a driver who doesn't own the request | They read or decide the request | The API returns **404** |
| AC8 | A pending request | The driver browses stations for that service | Stations and prices are visible. Booking stays disabled until approved |
| AC9 | A request with no decision for 14 days ⚠️ | The expiry job runs | The status becomes **Expired** and the driver can request again |
| AC10 | The feature flag is off | The driver hits the dead end | The current behaviour is unchanged and the endpoints return 404 |
| AC11 | Device language TR or EN | Any screen or notification of this feature is shown | All strings come from l10n (TR + EN) |
| AC12 | The decision notification | The app is terminated and the driver taps it | The app opens the request detail (cold-start deep link) |

## 5. Success metrics

| Type | Metric | Target |
|---|---|---|
| **Primary** | Requests approved → booking within 7 days | Baseline in 4 weeks, then set a target |
| Adoption | % of B2B drivers hitting the dead end who submit a request | 40% in 8 weeks ⚠️ |
| Speed | Median time from request to decision | < 24 h ⚠️ |
| Guardrail | Rejection rate. Support tickets about entitlements | No rise in tickets. Track rejection reasons |

Analytics events carry IDs and types only (`entitlement_request_created {request_id, service_type}`, `..._decided`).

## 6. Non-functional requirements

- **KVKK:** the note is free text, so warn the driver not to enter personal data. Notes are excluded from analytics and logs.
- **Authorization:** only the request's driver and that fleet's managers can see it. Everyone else gets 404.
- **Audit:** every decision is stored with who, when and the result.
- **Server-side:** all state changes go through the .NET API, and push notifications come from the backend.

## 7. Draft technical design

**ASSUMPTION** until checked against the product code (especially the existing entitlement model).

| Area | Proposal |
|---|---|
| Table | `entitlement_requests` (vehicle, fleet, driver, service type, note, status, decided by, decided at, reason, expires at). Partial unique index on open requests per vehicle + service |
| Endpoints | `POST /vehicles/{vehicleId}/entitlement-requests` · `GET /me/entitlement-requests` · `GET /fleets/{fleetId}/entitlement-requests?status=pending` · `POST /fleets/{fleetId}/entitlement-requests/{id}/approve` and `/reject` |
| Approval | Calls the existing entitlement-grant logic, in the same transaction as the status change |
| Jobs | Daily expiry job in the API |
| Mobile | Third action on the dead-end sheet, request form, status in Hizmet Haklarım |

## 8. Rollout

Server-side flag per fleet: one pilot fleet → 10 fleets → all, with a kill switch. Go to the next stage only if
support tickets don't rise.

## 9. Open questions

| # | Question | Owner | Blocks |
|---|---|---|---|
| Q1 | Where do fleet managers work today (web portal, admin role, nothing)? | Product + backend | Manager surface, AC5/AC6 |
| Q2 | How are entitlements modelled and granted today (quantity, validity, per service)? | Backend lead | Approval logic |
| Q3 | Can a fleet have several managers, and who gets notified? | Product | P1 manager notification |
| Q4 | Are defaults for note length, expiry and quantity/validity acceptable? | Product + fleet customers | P1/P2 items |
| Q5 | Should the driver see the price that the fleet would pay? | Product + sales | AC8 |
