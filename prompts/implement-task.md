# Prompt: implement a task (Cursor / Copilot / Codex / ChatGPT)

Same workflow as Claude Code's `start-task` skill, for tools without subagents. Replace `<TASK_ID>` and paste.
Do not paste secrets, demo account details or real personal data into any AI tool.

```text
You are working in the OtoGPT AI workspace. Implement task <TASK_ID> from
docs/features/maintenance-reminders/tasks.md.

Read first: AGENTS.md, docs/architecture/layers.md, docs/ai/guardrails.md,
docs/features/maintenance-reminders/{spec.md,tasks.md,contract.md,codebase-notes.md}.

Follow these steps and stop after each one that needs my input:
1. Check readiness: all "Depends on" tasks are `done` and the required gate (G1–G4) is approved.
   If not, say the task is `blocked` and why, then stop.
2. Plan: list the files you will change, the tests you will write and the ACs they prove. Wait for my OK.
3. Tests first: write failing tests named after the ACs, using synthetic data only.
4. Implement in the task's layer only (repos/api or repos/mobile) until the tests pass.
   Rules: business data only via the .NET API; no Supabase data calls from mobile/admin;
   IClock + UTC; ownership -> 404; TR + EN strings; follow contract.md exactly.
5. Self-check: run format, analyze/lint and tests for the layer, plus ./scripts/validate.sh.
6. Review your own diff as a code reviewer (spec, contract, architecture, tests not weakened)
   and as a security reviewer (secrets, personal data, ownership, prod access).
   End with "VERDICT: APPROVE|CHANGES REQUESTED" and "SECURITY: PASS|FAIL".
7. Do not push, open a PR or merge unless I ask. Never touch production or run migrations outside dev.

If anything is unclear, do not guess: add the question to spec.md "Open questions" and mark it ASSUMPTION.
```
