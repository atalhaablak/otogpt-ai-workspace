---
name: flutter-feature
description: Recipe for a Flutter feature in the OtoGPT mobile app - data/domain/presentation layers, Riverpod, central go_router, TR+EN l10n, FCM tap handling, tests. Use when implementing any mobile task.
---

# flutter-feature

Paths are ASSUMPTION. Confirm them in `codebase-notes.md` and follow the real repo.

1. **Data** (`lib/features/<f>/data/`): API client calls to the .NET API (endpoints from `contract.md`), DTOs with
   `fromJson`, and a repository implementation. **No Supabase data calls**: Supabase is for auth only.
2. **Domain** (`lib/features/<f>/domain/`): plain models and repository interfaces.
3. **Presentation** (`lib/features/<f>/presentation/`): screens and widgets, with Riverpod providers/notifiers for
   state. No logic in widgets.
4. **Routing:** add routes to the **central go_router config** using the names from `contract.md`. Deep links resolve
   there.
5. **l10n:** add every string to the TR and EN ARB files and run `flutter gen-l10n`. No hardcoded text.
6. **FCM tap:** read IDs from the payload and navigate with go_router. Handle foreground, background and **terminated**
   states, plus login-required-first and unknown/not-owned id (show not found).
7. **Codegen:** `dart run build_runner build --delete-conflicting-outputs` if the repo uses it.
8. **Tests** (written first by test-writer): notifier/repository unit tests with a mocked API, and widget tests for each
   state (loading, empty, data, error).
9. **Self-check:** `dart format --set-exit-if-changed . && flutter analyze && flutter test`.
