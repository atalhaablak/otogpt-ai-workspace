# Decisions

Key decisions made while building this workspace, so a reader can see why things are the way they are.
Newest at the bottom. Add a row whenever a choice is not obvious.

| # | Decision | Options considered | Why |
|---|---|---|---|
| D1 | **AI workspace repo + product repos cloned into git-ignored `repos/`** | Monorepo with product code · AI files copied into each product repo · separate workspace | There's no source access in the challenge, and one place for specs, agents and guardrails serves all four product repos. Product code never leaks into this public repo |
| D2 | **`AGENTS.md` as the single source of truth**. `CLAUDE.md`, Cursor rule and Copilot file only point to it | Separate full instructions per tool · `CLAUDE.md` as master | `AGENTS.md` is read natively by Codex and works as a reference for Cursor/Copilot. One file means no drift between tools |
| D3 | **Security first**: hooks, permissions, gitleaks and lefthook in the very first commit | Add guardrails at the end | Every later commit, including AI-written ones, was protected from the start. The repo is public |
| D4 | **V1 = B2C owners only**, B2B in V2 | B2C + B2B together · B2B first (demo account is B2B) | B2B drivers can't edit vehicle data and Bakım/Lastik need manager-granted entitlements, so a driver reminder would end in a dead end today |
| D5 | **P0 = inspection, traffic insurance, periodic maintenance**. P1 oil + seasonal tires. P2 kasko | All types equal · km-based types first | P0 items are legal obligations or the core of the feature name, and need little or no new data. P1 overlaps or is seasonal. Kasko is optional |
| D6 | **Reuse existing insurance data and Sigorta notifications** | New insurance reminder with its own pushes | Policy end dates and "expiry approaching" notifications already exist. Duplicating them would double-push users and split the data |
| D7 | **Reminder scheduler as a .NET background job** in the API | Supabase cron / Edge Functions · client-side local notifications | The architecture rule says business logic stays in the API. Server-side is testable, idempotent and works across devices |
| D8 | **One task = one session = one branch = one PR** | Feature-sized PRs · free-form AI sessions | Small diffs are reviewable by humans (G3), fit an AI context window, and let the API and mobile tracks run in parallel |
| D9 | **Strict hooks, false positives accepted** (any env file mention blocked, prefix deny rules backed by `ask` on push) | Looser pattern matching · no hooks, rely on review | A false positive costs a rephrase, a leaked secret costs a rotation and history rewrite. Limits documented in [`ai/guardrails.md`](ai/guardrails.md#7-known-limits) |
