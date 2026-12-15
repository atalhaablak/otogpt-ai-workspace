# AGENTS.md: OtoGPT AI Handbook

This file is the **single source of truth** for every AI tool used here (Claude Code, Cursor, Copilot, Codex).
Tool-specific files (`CLAUDE.md`, `.cursor/rules/otogpt.mdc`, `.github/copilot-instructions.md`) only point to it.

> Anything not verified against the product repos or the live app is marked **ASSUMPTION**.
> Never invent endpoints, routes, tables or screens. If something is unknown, ask (see section 9).

---

## 1. Product context

OtoGPT is an **automotive super app**: wash, tires, service, insurance, roadside assistance, appraisal (ekspertiz),
inspection (muayene) and rental in one app. It is **live on the App Store and Google Play with real users**.

| User type | Who | Login |
|---|---|---|
| B2C (Bireysel) | Individual vehicle owners | Supabase Auth session |
| B2B (Kurumsal) | Drivers of company fleets | Plate + password |
| Station (İstasyon) | Service points that deliver services | ASSUMPTION: separate station flow |

**B2B model (observed in the demo app):**
- Vehicle data comes from the fleet and is **read-only for drivers**.
- Using a service requires an **entitlement** (*hizmet hakkı*), granted by the fleet manager or redeemed with a **gift code**.

**Current feature:** maintenance reminders → [`docs/features/maintenance-reminders/`](docs/features/maintenance-reminders/).

## 2. This repository

This is the **AI workspace**, not product code. It holds the handbook, specs, tasks, agents, skills, tool configs
and guardrails. Product repos are cloned by `./scripts/bootstrap.sh` into the git-ignored `repos/` folder:

| Folder | Stack |
|---|---|
| `repos/mobile` | Flutter (Riverpod, go_router), FCM push |
| `repos/api` | .NET 9 (Clean Architecture, CQRS / MediatR, EF Core) |
| `repos/admin` | React 19 + TypeScript |
| `repos/supabase` | Supabase config (Auth, Postgres, Storage) |

If `repos/` is empty you can still do planning, specs, task breakdown and API contract work. Never guess product code.

## 3. Architecture rules (non-negotiable)

1. **All business data flows through the .NET API.**
2. **Mobile and admin never query Supabase directly**: no tables, RPC or Storage calls. A hook blocks this.
3. **Supabase Auth is for sessions only.** The API validates the JWT and enforces ownership on every request.
4. **Schema changes are EF Core migrations**, reviewed by a human before they are applied.
   ASSUMPTION: confirm whether the schema is owned by EF Core migrations or Supabase migrations.
5. **OpenRouter is called only from the backend.** No AI keys in mobile or admin.
6. **Push notifications are sent only from the backend**, via FCM.
7. **Clean Architecture dependency direction:** Api → Infrastructure → Application → Domain. Domain depends on nothing.
8. **Quality:** GitHub Actions + SonarQube Cloud quality gate must pass. Errors go to Sentry, without PII.

Details per layer: [`docs/architecture/layers.md`](docs/architecture/layers.md).

## 4. Glossary

UI is Turkish, code is English. Code names are **proposed**. ASSUMPTION: match the real names once the repos are cloned.

| TR (UI) | EN (code) | Meaning |
|---|---|---|
| Araç / Garaj | `Vehicle` / `Garage` | A user's vehicle / the list of a user's vehicles |
| Plaka | `PlateNumber` | Turkish licence plate. Also the B2B login id |
| Kilometre | `Mileage` (km) | Odometer reading |
| Periyodik bakım | `PeriodicMaintenance` | Scheduled service by km or time interval |
| Yağ değişimi | `OilChange` | Engine oil (and filter) change |
| Mevsimlik lastik değişimi | `SeasonalTireChange` | Summer ↔ winter tire swap |
| Araç muayenesi (TÜVTÜRK) | `VehicleInspection` | Mandatory periodic technical inspection by TÜVTÜRK |
| Zorunlu trafik sigortası | `TrafficInsurance` | Mandatory third-party liability insurance, renewed yearly |
| Kasko | `CascoInsurance` | Optional comprehensive vehicle insurance |
| Ekspertiz | `Appraisal` | Vehicle condition/damage appraisal, e.g. before buying |
| Asistans | `RoadsideAssistance` | Towing and breakdown help |
| Hizmet noktası / İstasyon | `ServicePoint` / `Station` | A place that delivers a service |
| Randevu | `Appointment` | A booked slot at a service point |
| Hatırlatma | `Reminder` | A notification that something is due |
| Hizmet hakkı | `ServiceEntitlement` | B2B right to use a service, granted by the fleet or a gift code |
| Hediye kodu | `GiftCode` | Code that grants an entitlement |
| Kurumsal üyelik | `CorporateMembership` | A user's link to a company fleet |
| Bireysel / Kurumsal | `Individual` / `Corporate` | B2C / B2B account type |
| Filo | `Fleet` | A company's set of vehicles and drivers |
| UTTS | `Utts` | Ulusal Taşıt Tanıma Sistemi: national vehicle ID tag for fuel. The app lists nearby installation points |
| Fırsatlar | `Deals` | Campaigns and offers |
| QR kod | `QrCode` | A QR code the user generates in the app to receive a service at a station |

## 5. How work flows

```
spec ─G1─> contract ─G2─> one task per branch/PR: test-writer → implementer → code-reviewer → security-guard ─G3─> human merge ─G4─> rollout
```

- Specs live in `docs/features/<feature>/spec.md` and tasks in `tasks.md` next to them.
- One task = one branch = one PR. Write or update tests before the implementation.
- `code-reviewer` (APPROVE) and `security-guard` (PASS) check every diff. A **human** approves and merges (G3).
- Roles, handoffs and approval gates: [`docs/ai/orchestration.md`](docs/ai/orchestration.md).

## 6. Commands

**Workspace**

| Command | Purpose |
|---|---|
| `./scripts/bootstrap.sh` | Clone the product repos into `repos/` (URLs from your local env file) |
| `./scripts/validate.sh` | Workspace checks: required files, JSON, secrets, frontmatter |
| `lefthook install` | Enable the pre-commit / pre-push hooks (gitleaks + validate) |

**Per layer.** ASSUMPTION: confirm these in each product repo (scripts, package manager, project paths).

| Layer | Format | Analyze / lint | Test | Other |
|---|---|---|---|---|
| api (.NET) | `dotnet format` | `dotnet build` (warnings as errors) | `dotnet test` | `dotnet ef migrations add <Name>` (asks first) |
| mobile (Flutter) | `dart format .` | `flutter analyze` | `flutter test` | `dart run build_runner build --delete-conflicting-outputs`, `flutter gen-l10n` |
| admin (React) | `npm run format` | `npm run lint`, `npm run typecheck` | `npm test` | - |
| supabase | - | - | - | Local only. `supabase db push/reset` is denied |

## 7. Guardrails (summary)

- **No secrets** in files, commands, prompts or logs. Reference env variables. Hooks and gitleaks block secrets.
- **No production access.** Only dev/local projects, and Supabase MCP is read-only.
- **No real personal data or demo account details** in any file, test fixture or prompt.
- **Tests are required.** New behaviour needs tests, and all layer tests must pass before a PR.
- **No direct Supabase data calls** from mobile/admin (enforced by a hook).
- **Humans approve** schema migrations, dependency installs, pushes, PR creation and merges.
- **Never bypass a guardrail.** If a hook blocks you, explain why and ask.

Full rules: [`docs/ai/guardrails.md`](docs/ai/guardrails.md).

## 8. Definition of done

- [ ] Meets the task's acceptance criteria and links to the spec
- [ ] Tests written first, and they pass: `dotnet test`, `flutter test` and `npm test` as relevant
- [ ] Format and analyze/lint are clean, and the SonarQube quality gate passes
- [ ] Architecture rules hold (data via the API, ownership enforced, UTC times, TR + EN strings)
- [ ] No secrets or personal data. `./scripts/validate.sh` and gitleaks pass
- [ ] Docs updated (spec, tasks status, ASSUMPTIONs resolved or still marked)
- [ ] `code-reviewer`: APPROVE, `security-guard`: PASS, and a human approved (G3)

## 9. When unsure

**Stop.** Do not guess an endpoint, table, route, screen or business rule.
Write the question into the **Open questions** section of the feature's `spec.md`, mark related text as
**ASSUMPTION**, and continue only with work that does not depend on the answer.
