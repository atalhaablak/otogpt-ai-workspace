---
name: start-task
description: Run one task from a feature's tasks.md end to end - check gates, branch, plan, delegate to test-writer and implementer, self-check, review, open a PR. Use when the user says "start T<n>" or "use the start-task skill for T<n>". Never merges.
---

# start-task

Input: a task id (e.g. `T5`) and the feature folder (default `docs/features/maintenance-reminders/`).

1. **Pick the task.** Read `AGENTS.md`, `spec.md`, `tasks.md`, plus `codebase-notes.md` and `contract.md` if they exist.
2. **Check that it can start.**
   - Every task in "Depends on" has status `done`.
   - The required human gates (G1–G4) are approved: G1 before T1, G2 before T3–T10 and before a migration leaves dev.
   - Open questions that the task's inputs depend on are answered.
   - If anything is missing, set the status to `blocked` (with the reason), tell the user and **stop**.
3. **Branch.** `git switch -c feat/<feature>-t<n>-<short-name>` inside the right `repos/<layer>`. Set the status to `in-progress`.
4. **Plan.** Write a short plan (files, tests, ACs) and show it to the user before you change code.
5. **Delegate.**
   - `test-writer`: failing tests for the task's ACs.
   - `dotnet-implementer` or `flutter-implementer`: make the tests pass (`dotnet-slice`, `flutter-feature`, `db-migration` skills).
6. **Verify (self-check).** Run the layer's format, analyze and test commands and `./scripts/validate.sh`. If anything fails, go back to step 5.
7. **Review.** Run `code-reviewer`, then `security-guard`. Repeat step 5 until you get `VERDICT: APPROVE` and `SECURITY: PASS`.
8. **PR.** Use the `pr-create` skill **only when the user asks**. Set the status to `in-review`.
9. **Never merge.** G3 means a human reviews and merges. The status changes to `done` after the merge.

Report at the end: task, branch, ACs covered, commands with results, verdicts, open questions.
