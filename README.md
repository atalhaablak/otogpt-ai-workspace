# OtoGPT AI Workspace

The AI development workspace for OtoGPT: handbook, specs, tasks, agents, skills, tool configs and guardrails.
Product code is not in this repo. It is cloned into the git-ignored `repos/` folder, and any AI tool can start
building **maintenance reminders** from here.

**Walkthrough video (~6 min, longer than the suggested 3):** https://www.loom.com/share/b5f9462742884a3891fe1172cf548261

## Start in 5 minutes

| # | Step | Command / action |
|---|---|---|
| 1 | Clone | `git clone https://github.com/atalhaablak/otogpt-ai-workspace.git && cd otogpt-ai-workspace` |
| 2 | Bootstrap | `./scripts/bootstrap.sh`: checks tools (git, jq, gitleaks, lefthook), creates your local env file from `.env.example`, installs git hooks, clones product repos |
| 3 | Fill the env file | Product repo URLs, `GITHUB_MCP_PAT`, `SUPABASE_DEV_PROJECT_REF` (**dev** project only). Re-run bootstrap to clone the repos |
| 4 | Open your AI tool | Load the env file into your shell first (`set -a; . ./.env; set +a`), then open Claude Code (`claude`), Cursor, VS Code + Copilot or Codex in this folder. Each one reads `AGENTS.md` through its own pointer file |
| 5 | First task | **Claude Code:** `use the start-task skill for T1`. **Cursor / Copilot / Codex:** paste [`prompts/implement-task.md`](prompts/implement-task.md) with `<TASK_ID>` = `T1` |

No product repos yet? Planning, spec and contract work (T0–T2) still works. See [`tasks.md`](docs/features/maintenance-reminders/tasks.md).

## What is where

| Brief deliverable | File(s) |
|---|---|
| 1. README | `README.md` |
| 2. Project handbook | [`AGENTS.md`](AGENTS.md) (single source) · [`docs/architecture/layers.md`](docs/architecture/layers.md) · pointers: [`CLAUDE.md`](CLAUDE.md), [`.cursor/rules/otogpt.mdc`](.cursor/rules/otogpt.mdc), [`.github/copilot-instructions.md`](.github/copilot-instructions.md) |
| 3. App map | [`docs/app-map.md`](docs/app-map.md) |
| 4. Feature spec | [`docs/features/maintenance-reminders/spec.md`](docs/features/maintenance-reminders/spec.md) |
| 5. Task breakdown | [`docs/features/maintenance-reminders/tasks.md`](docs/features/maintenance-reminders/tasks.md) |
| 6. Orchestration | [`docs/ai/orchestration.md`](docs/ai/orchestration.md) · agents [`.claude/agents/`](.claude/agents/) · skills [`.claude/skills/`](.claude/skills/) · prompts [`prompts/`](prompts/) |
| 7. Tool connections | [`docs/ai/tools.md`](docs/ai/tools.md) · [`.mcp.json`](.mcp.json) · [`.cursor/mcp.json`](.cursor/mcp.json) · [`.vscode/mcp.json`](.vscode/mcp.json) · [`.env.example`](.env.example) |
| 8. Guardrails | [`docs/ai/guardrails.md`](docs/ai/guardrails.md) · [`.claude/settings.json`](.claude/settings.json) · [`.claude/hooks/`](.claude/hooks/) · [`.gitleaks.toml`](.gitleaks.toml) · [`lefthook.yml`](lefthook.yml) · [`.github/workflows/guardrails.yml`](.github/workflows/guardrails.yml) · [`scripts/validate.sh`](scripts/validate.sh) · [`.github/pull_request_template.md`](.github/pull_request_template.md) · [`.github/CODEOWNERS`](.github/CODEOWNERS) |
| 9. First thing I would fix | [`docs/first-fix.md`](docs/first-fix.md) |
| Decision log | [`docs/decisions.md`](docs/decisions.md) |
| Extra: own feature spec | [`docs/features/fleet-entitlement-request/spec.md`](docs/features/fleet-entitlement-request/spec.md): removes the B2B Lastik/Bakım dead end |
| Extra: automation idea | [`docs/extras/automation-idea.md`](docs/extras/automation-idea.md): n8n weekly fleet manager digest |

## Workflow

```
spec ─G1─> discovery + contract ─G2─> per task: tests → implement → self-check → code-reviewer → security-guard → PR ─G3─> staging E2E ─G4─> rollout
```

**G1** spec approved · **G2** contract + migrations · **G3** a human reviews and merges every PR · **G4** rollout
5% → 50% → 100%. Details: [`orchestration.md`](docs/ai/orchestration.md).

## Safety at a glance

| Layer | What it stops |
|---|---|
| Claude Code permissions + hooks | Reading env/key files, secrets in commands or files, destructive git, prod DB commands, Supabase MCP writes, direct Supabase calls from mobile/admin |
| lefthook (all tools) | Commits with secrets (gitleaks) or a broken workspace (`validate.sh`). Pushes with secrets |
| CI (GitHub Actions) | Same checks on every PR and on `main` |
| Humans | G1–G4 gates. Only humans merge, run migrations beyond dev, or touch production |

## Key decisions

| Decision | Why |
|---|---|
| Workspace repo + product repos in `repos/` | No source access, one place for AI setup across four repos, no product code in a public repo |
| `AGENTS.md` as the single source | Codex reads it natively, and Claude/Cursor/Copilot point to it. No drift between tools |
| V1 = B2C, P0 = inspection, traffic insurance, periodic maintenance | B2B drivers can't edit vehicle data and need manager-granted entitlements (dead end today). P0 items are legal obligations or the feature's core and need little new data |
| Scheduler in the .NET API | Business logic stays in the API (architecture rule). Testable and idempotent |
| One task = one PR | Reviewable diffs, fits an AI session, parallel API/mobile tracks |

All decisions with alternatives: [`docs/decisions.md`](docs/decisions.md).

## Not done

- Product repo URLs, SonarQube Cloud config and real MCP connections are **not verified**. MCP URLs/options must be
  checked against official docs ([`tools.md`](docs/ai/tools.md)).
- GitHub branch protection on `main` (required reviews + `guardrails` checks) is not enabled yet.

## How this repo was built

Built step by step with Claude Code prompts between 15:00 and 17:30 on 15 Dec 2026. The general approach was planned
beforehand with AI. Everything OtoGPT-specific came from the brief and my own review of the demo app. All files were
reviewed by me. Commit history shows each step.
