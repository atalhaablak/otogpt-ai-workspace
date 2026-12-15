## Task

<!-- e.g. T5: link to docs/features/<feature>/tasks.md -->
Task:
Spec:

## Summary

<!-- What changed and why, 2-4 bullets -->

## Acceptance criteria covered

| AC | Test(s) |
|---|---|
| | |

## How tested

<!-- Commands run and results: format, analyze/lint, tests, ./scripts/validate.sh -->

## Agent reviews

- code-reviewer: <!-- VERDICT: APPROVE / CHANGES REQUESTED -->
- security-guard: <!-- SECURITY: PASS / FAIL -->

## AI usage disclosure

- AI-assisted: yes / no
- Tool(s) and agents/skills used:
- Parts written or changed by hand:

## Checklist

- [ ] No secrets, demo account details or real personal data (synthetic test data only)
- [ ] No direct Supabase data access from mobile/admin. Data goes through the .NET API
- [ ] Ownership enforced (not owned → 404), `IClock` + UTC, TR + EN strings where relevant
- [ ] Tests written first for the ACs and not weakened. All checks green
- [ ] Labels: `gate:G2-migration` if this PR has a migration (SQL attached), `extra-scrutiny` if it sends pushes or touches auth
- [ ] Docs updated (spec/tasks status, ASSUMPTIONs, open questions)
