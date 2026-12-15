# AI orchestration

How a feature moves from idea to rollout with AI agents, and where humans decide.
Rules: [`AGENTS.md`](../../AGENTS.md) · Guardrails: [`guardrails.md`](guardrails.md) · Tools: [`tools.md`](tools.md)

## Roles

| Role | Type | Writes | Never writes |
|---|---|---|---|
| Product owner | Human | `spec.md`, priorities, approves G1/G4 | Code |
| Tech lead | Human | Approves G2/G3, merges PRs, applies migrations beyond dev | - |
| `planner` | Agent | `docs/features/<f>/` (`codebase-notes.md`, `contract.md`, `tasks.md`) | Product code |
| `test-writer` | Agent | Test files only (`*Tests.cs`, `*_test.dart`, `*.test.ts(x)`) with synthetic data | Production code |
| `dotnet-implementer` | Agent | `repos/api/**` (non-test code) | Mobile, admin, tests written by test-writer (no weakening) |
| `flutter-implementer` | Agent | `repos/mobile/**` (non-test code) | API, admin |
| `code-reviewer` | Agent | Nothing (read-only). Returns a verdict | Any file |
| `security-guard` | Agent | Nothing (read-only). Returns a verdict | Any file |

Agent definitions: [`.claude/agents/`](../../.claude/agents/). Skills: [`.claude/skills/`](../../.claude/skills/).

## Flow

```mermaid
flowchart TD
  A[Idea] --> B[Spec: product owner + AI<br/>prompts/write-spec.md]
  B --> G1{{G1: spec approved}}
  G1 --> C[planner: codebase discovery<br/>codebase-notes.md]
  C --> D[planner: contract + schema + routes<br/>contract.md]
  D --> G2{{G2: contract approved}}
  G2 --> T[tasks.md: pick next task<br/>start-task skill]
  subgraph LOOP [Per task: one session, one branch, one PR]
    T --> W[test-writer: failing tests for the ACs]
    W --> I[dotnet- or flutter-implementer: make tests pass]
    I --> S[self-check: format, analyze, test, validate]
    S -->|fail| I
    S --> R[code-reviewer]
    R -->|CHANGES REQUESTED| I
    R -->|APPROVE| SG[security-guard]
    SG -->|FAIL| I
    SG -->|PASS| P[pr-create skill]
  end
  P --> G3{{G3: human review + merge<br/>migrations: G2 SQL review}}
  G3 -->|more tasks| T
  G3 -->|all done| E[Staging E2E]
  E --> G4{{G4: rollout 5% → 50% → 100%}}
```

## Human gates

| Gate | When | Who | Approves |
|---|---|---|---|
| **G1** Spec | Before any planning | Product owner | Scope, priorities, ACs, metrics |
| **G2** Contract + migrations | After T2, and before any migration leaves dev | Tech lead | Endpoints, schema, routes; migration SQL |
| **G3** Every PR | Each task | Human reviewer | Diff, tests, agent verdicts. **Only humans merge** |
| **G4** Rollout | After staging E2E, at each step | Product owner + tech lead | Flag percentage, kill switch tested |

## Agents never

- Merge PRs or push to `main`.
- Run migrations outside the **dev** database.
- Send real push notifications (only dev/test devices).
- Change production feature flags or config.
- Access production data, production DB, or real user accounts.

## Hand-off artifacts

Agents pass work through **files**, not chat memory, so any tool can pick it up.

| From → To | Artifact |
|---|---|
| Product owner → planner | `docs/features/<f>/spec.md` |
| planner → implementers | `codebase-notes.md`, `contract.md`, `tasks.md` |
| test-writer → dotnet-/flutter-implementer | Failing tests on the task branch |
| implementer → code-reviewer, security-guard | Branch diff + self-check output |
| reviewers → human | Verdict (APPROVE / CHANGES REQUESTED, PASS / FAIL) in the PR description |
| Everyone | Open questions → `spec.md` §Open questions |

## Tool choice

| Need | Tool | Why |
|---|---|---|
| Multi-step tasks, subagents, hooks | **Claude Code** (primary) | Agents, skills, hooks and permissions are enforced |
| In-editor edits | Cursor / VS Code Copilot | Same rules via `AGENTS.md`. Use `prompts/implement-task.md` |
| Batch/background tasks | Codex | Reads `AGENTS.md` natively |
| Spec drafting / brainstorming | Any chat AI | `prompts/write-spec.md`. No code or secrets pasted |

## Parallel work

- After **G2**, the API track (T3–T7) and mobile track (T8–T10) run in parallel against the approved `contract.md`.
- One task per branch. Two tasks must not edit the same files at the same time. If they would, run them sequentially.
- If a task needs to change the contract, stop and reopen **G2**. Never change the contract silently.
