# Copilot instructions

The single source of truth is [`AGENTS.md`](../AGENTS.md). Read it first, together with
[`docs/architecture/layers.md`](../docs/architecture/layers.md) and [`docs/ai/guardrails.md`](../docs/ai/guardrails.md).

Three rules that always apply:

1. **All business data flows through the .NET API.** Mobile (Flutter) and admin (React) never query Supabase
   tables, RPC or Storage directly. Supabase Auth is for sessions only.
2. **No secrets, demo account details or real personal data** in code, tests, prompts or docs. Use env variables.
3. **Never invent endpoints, routes or tables.** Mark anything unverified as **ASSUMPTION** and add the question
   to the spec's open questions.
