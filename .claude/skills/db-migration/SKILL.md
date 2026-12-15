---
name: db-migration
description: Safe EF Core migration procedure for the OtoGPT API - dev database only, SQL script attached to the PR, expand-migrate-contract for breaking changes, human review at gate G2. Use whenever a task changes the schema.
---

# db-migration

ASSUMPTION: the schema is owned by EF Core migrations (spec Q6). Stop if `codebase-notes.md` says otherwise.

1. **Design first:** the schema must match the approved `contract.md` (G2). Any change means reopening G2.
2. **Expand → migrate → contract** for breaking changes:
   - **Expand:** add new tables or nullable columns. Old code keeps working.
   - **Migrate:** backfill data in a separate, idempotent step and deploy code that uses the new shape.
   - **Contract:** drop old columns in a **later** PR, after the new code has run in production.
3. **Generate:** `dotnet ef migrations add <Name>` (asks for permission). Review the generated code.
4. **SQL script:** `dotnet ef migrations script <Prev> <Name> --idempotent -o migration.sql`. Attach it to the PR.
5. **Apply on dev only:** against the local/dev database. `dotnet ef database update` is denied for the AI on other
   environments, and humans apply it to staging and production.
6. **Check:** the migration rolls back (`Down`) cleanly, has indexes for every query filter, unique keys where the
   spec needs idempotency, and keeps RLS enabled on new tables (defence in depth).
7. **PR:** label `gate:G2-migration`. A human reviews the SQL before merge.

Never: edit applied migrations, use `supabase db push/reset`, or touch production data.
