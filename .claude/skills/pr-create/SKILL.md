---
name: pr-create
description: Open a pull request for a finished task - Conventional Commits, PR template, gate labels, reviewer verdicts. Use only when the user asks to open a PR. Never merges.
---

# pr-create

Preconditions: the self-check is green, `VERDICT: APPROVE` and `SECURITY: PASS` are recorded, and the user asked for a PR.

1. **Commits:** Conventional Commits, `<type>(<scope>): <imperative summary>`, max 72 chars, lowercase.
   Types: feat, fix, docs, chore, ci, refactor, test. One logical change per commit. Stage files explicitly.
2. **Push** the task branch (asks for permission). Never push to `main` and never force-push.
3. **PR body:** follow `.github/pull_request_template.md`:
   - Task id + link to `tasks.md`, ACs covered, spec link
   - Test evidence (commands + results)
   - Reviewer verdicts (code-reviewer, security-guard)
   - ASSUMPTIONs touched / open questions
   - AI-assisted: yes (tool + agents used)
4. **Labels:**
   - `ai-assisted`
   - `gate:G3` on every PR (human review + merge)
   - `gate:G2-migration` if the PR contains a migration
   - `extra-scrutiny` for push sending, auth/ownership, or payments
5. `gh pr create --title "<conventional title>" --body-file <file> --label ...` (asks for permission).
6. Set the task status in `tasks.md` to `in-review`. **Never merge.** Only a human merges (G3).
