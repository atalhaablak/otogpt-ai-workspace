# Layer conventions

How each layer is structured and what it may depend on. The stack comes from the OtoGPT brief.
**Folder and class names are ASSUMPTION** until checked in the cloned repos. Follow the real repo if it differs,
and update this file.

## Data flow

```
 Flutter app ──┐                                ┌──> Supabase Postgres (EF Core, RLS on)
               │   HTTPS + Supabase JWT         ├──> OpenRouter (AI)
               ├───────────────────> .NET 9 API ┼──> FCM (push to devices)
               │                                └──> Sentry (errors)
 React admin ──┤
               │
               └───────────────────> Supabase Auth (sign-in / session / JWT ONLY)
```

Mobile and admin talk to **two** things only: Supabase Auth (sessions) and the .NET API (all business data).

## .NET 9 API (`repos/api`)

Clean Architecture. Dependencies point inward: **Api → Infrastructure → Application → Domain**.

| Project (ASSUMPTION) | Contains | Must not |
|---|---|---|
| `Domain` | Entities, value objects, enums, domain rules | Reference EF Core, ASP.NET or any other project |
| `Application` | `Features/<Feature>/Commands/<UseCase>/` and `Features/<Feature>/Queries/<UseCase>/`, each with a **command/query + handler + FluentValidation validator + DTO**. Interfaces: `IAppDbContext`, `IClock`, `ICurrentUser`, `IPushSender`, `IAiClient` | Call HTTP, FCM or the DB driver directly |
| `Infrastructure` | EF Core `DbContext`, configurations, **migrations**, FCM sender, OpenRouter client, `SystemClock` | Hold business rules |
| `Api` | Endpoints/controllers, JWT auth (Supabase), DI wiring, ProblemDetails errors | Contain logic beyond mapping request → MediatR |

Rules:
- **Time:** inject `IClock` and never call `DateTime.Now`. Store **UTC** and convert to `Europe/Istanbul` only for
  display and for scheduling logic.
- **Ownership:** every query filters by the current user (or fleet). If the resource belongs to someone else,
  return **404, not 403**, so ids can't be enumerated.
- **Validation:** a FluentValidation validator for every command, run by a MediatR pipeline behaviour.
- **Tests:** unit tests for handlers and validators, using a fake `IClock`. Integration tests against real Postgres
  (ASSUMPTION: xUnit + Testcontainers).

## Flutter mobile (`repos/mobile`)

```
lib/features/<feature>/
  data/          # API client calls, DTOs, repository implementations
  domain/        # models, repository interfaces
  presentation/  # screens, widgets, Riverpod providers/notifiers
```

- **State:** Riverpod. No business logic in widgets.
- **Routing:** one central `go_router` config (ASSUMPTION: `lib/app/router.dart`). Deep links are defined there.
- **l10n:** every string is in ARB files for **TR + EN**. No hardcoded UI text.
- **Push (FCM):** tapping a notification reads a route from the payload and navigates with `go_router`. Handle
  foreground, background and terminated states. The app never sends a push itself.
- **Data:** only through the .NET API. Supabase is used for **auth only** (hook-enforced).
- **Tests:** unit tests for notifiers/repositories and widget tests for screens, with the API mocked.

## React 19 admin (`repos/admin`)

```
src/features/<feature>/
  api/         # typed calls to the .NET API
  components/
  pages/
  hooks/
```

- TypeScript strict. Data only through the API client. Supabase is used for **auth only**.
- Tests next to the code (ASSUMPTION: Vitest + Testing Library).

## Supabase (`repos/supabase`)

| Part | Use |
|---|---|
| Auth | Sign-in and sessions. The API validates the JWT |
| Postgres | Accessed **only by the API**, via EF Core |
| RLS | Enabled on every table as **defence in depth**. No direct client access is granted |
| Storage | Files reached through the API (ASSUMPTION: API-issued signed URLs) |
| Edge Functions | **Not** used for business data |

## OpenRouter adapter

- Implemented in `Infrastructure` behind `IAiClient`. Application code never knows the provider.
- Key and model ids come from server config (env/secret store), never from source or clients.
- Send no personal data in prompts. Set timeouts, and fall back gracefully when AI is unavailable.

## Quality

| Tool | Role |
|---|---|
| GitHub Actions | Format check, analyze/lint and tests for each repo on every PR |
| SonarQube Cloud | Quality gate on new code (coverage, bugs, smells) must pass |
| Sentry | Error tracking in api, mobile and admin. Scrub PII, and send no tokens in breadcrumbs |
