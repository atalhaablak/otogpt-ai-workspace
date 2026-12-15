# Prompt: write a feature spec (any AI tool)

Use this for a new feature idea. The output must match the format of
[`docs/features/maintenance-reminders/spec.md`](../docs/features/maintenance-reminders/spec.md).
Do not paste secrets, demo account details or real personal data.

```text
You are a product owner for OtoGPT, an automotive super app (see AGENTS.md and docs/app-map.md).
Write docs/features/<feature>/spec.md for this idea: <IDEA>

Sections (concise, tables where possible):
1. Problem: who has it, what it costs them, why OtoGPT is positioned to solve it.
2. What the current app already has: reuse from docs/app-map.md, no invented screens.
3. Target users and V1 scope: user type (B2C / B2B / station) with the reason, items with priority
   P0/P1/P2 and why, explicitly out of scope for V1.
4. Acceptance criteria: AC1..ACn in Given / When / Then. Include ownership (404), feature flag,
   TR/EN strings and any timing or notification rules.
5. Success metrics: one primary, adoption, and guardrail metrics. Analytics with IDs only.
6. Non-functional: KVKK, security, performance, observability without personal data.
7. Draft technical design: marked ASSUMPTION, following AGENTS.md architecture rules
   (data via the .NET API, server-side push and AI).
8. Rollout: server-side flag, stages, kill switch.
9. Open questions: question, owner, what it blocks.

Rules: never invent endpoints, tables or routes as facts; mark anything unverified as ASSUMPTION;
mark default values that need confirmation with ⚠️.
```
