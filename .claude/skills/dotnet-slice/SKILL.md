---
name: dotnet-slice
description: Recipe for adding a vertical CQRS slice to the OtoGPT .NET 9 API (command/query, handler, validator, DTO, endpoint, tests) following Clean Architecture. Use when implementing any API task.
---

# dotnet-slice

Folder names are ASSUMPTION. Confirm them in `codebase-notes.md` and follow the real repo.

1. **Domain** (`Domain/`): entity/value object changes, with no framework references.
2. **Application** (`Application/Features/<Feature>/Commands|Queries/<UseCase>/`):
   - `<UseCase>Command` or `<UseCase>Query` (MediatR `IRequest<T>`)
   - `<UseCase>Handler`: uses `IAppDbContext`, `ICurrentUser`, `IClock`. Never `DateTime.Now`
   - `<UseCase>Validator` (FluentValidation)
   - `<UseCase>Dto`: matches `contract.md` exactly
3. **Ownership:** every query filters by `ICurrentUser`. If the resource is not owned, throw/return NotFound (**404**).
4. **Feature flag:** if the flag is off, the endpoint returns 404 (spec AC12).
5. **Infrastructure:** EF configuration (see the `db-migration` skill), adapters behind interfaces.
6. **Api:** thin endpoint that maps the request → `ISender.Send` → response, with ProblemDetails on errors and
   `[Authorize]` (Supabase JWT).
7. **Tests** (written first by test-writer): handler and validator unit tests with a fake clock, plus integration
   tests for the endpoint covering 200, 400, 401 and 404 (not owned).
8. **Self-check:** `dotnet format --verify-no-changes && dotnet build && dotnet test`.
