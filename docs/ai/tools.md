# AI tool connections

Which external tools (MCP servers) the AI may use, at what access level, and how each AI tool is configured.
No config file contains a literal token: values come from your local env file (see `.env.example`) or OAuth.

> ⚠️ Server URLs and options change. **Check them against each server's official docs** before relying on them.

## MCP servers

| Server | Why the AI needs it | Access level | Auth |
|---|---|---|---|
| **GitHub** (remote) | Read issues/PRs, check CI status, read code in product repos | Fine-grained PAT, **read-only scopes** where possible. Creating PRs goes through `gh` with a confirmation prompt | `GITHUB_MCP_PAT` (bearer) |
| **Supabase** (hosted) | Inspect schema, RLS policies, logs and advisors while planning (T1/T2) | **DEV project only** (`project_ref=${SUPABASE_DEV_PROJECT_REF}`), **`read_only=true`**. Write tools are also denied in `.claude/settings.json` | OAuth in browser |
| **Sentry** (remote) | Read errors and stack traces for debugging and for rollout monitoring | Read. OAuth with your own account permissions | OAuth |
| **Dart** (`dart mcp-server`) | Analyze, format, run tests, resolve pub packages and inspect the running Flutter app | Local machine only | None |
| **Context7** | Current library docs (Flutter, Riverpod, go_router, EF Core, MediatR, React) to avoid outdated APIs | Public docs, read-only | None (optional API key) |

## Deliberately NOT connected

| Not connected | Why |
|---|---|
| **Production database** (any Supabase prod project) | No AI access to real user data (KVKK) or prod writes. Production is human-only |
| **Firebase / FCM sending** | An AI must never be able to send real push notifications. Pushes go only through backend code + review (T7) |
| **OpenRouter** | It's a product dependency used by the backend, not a dev tool. Its keys live only in server secrets |
| **SonarQube Cloud** | Results arrive as **PR checks** in GitHub Actions. No separate MCP needed |

## Config file per AI tool

| Tool | Instructions | MCP config | Variable syntax |
|---|---|---|---|
| Claude Code | `CLAUDE.md` → `AGENTS.md` | `.mcp.json` (project) | `${VAR}` from the shell env |
| Cursor | `.cursor/rules/otogpt.mdc` → `AGENTS.md` | `.cursor/mcp.json` | `${env:VAR}` |
| VS Code Copilot | `.github/copilot-instructions.md` → `AGENTS.md` | `.vscode/mcp.json` | `${input:id}` (prompted, stored by VS Code) |
| Codex | `AGENTS.md` (native) | `~/.codex/config.toml` (per user, not in repo) | `bearer_token_env_var = "GITHUB_MCP_PAT"` |

Codex example for `~/.codex/config.toml` (check the Codex docs for the current format):

```toml
[mcp_servers.github]
url = "https://api.githubcopilot.com/mcp/"
bearer_token_env_var = "GITHUB_MCP_PAT"

[mcp_servers.dart]
command = "dart"
args = ["mcp-server"]
```

Load the env file into your shell before starting the tool (e.g. `set -a; source <env file>; set +a`). The AI itself
is not allowed to read it.

## Claude Code permissions (`.claude/settings.json`)

| List | Contains | Effect |
|---|---|---|
| `allow` | Read-only git, `git add/commit/switch/branch`, gitleaks, `./scripts/validate.sh`, each layer's format/analyze/test commands, `gh pr view/checks` | Runs without a prompt |
| `ask` | `git push`, `gh pr create`, `dotnet ef migrations add`, dependency installs, `WebFetch` | The human confirms each time |
| `deny` | Reading/editing env and key files, `printenv`/`env`, `rm -rf`, `sudo`, `curl`/`wget`, force push, push to main, `git reset --hard`, history rewrites, `gh pr merge`, `dotnet ef database update`, `supabase db push/reset`, Supabase MCP write tools | Always blocked |

## Hooks

| Hook | Event | Blocks |
|---|---|---|
| `.claude/hooks/block-secrets.sh` | PreToolUse: Bash, Edit, Write, MultiEdit | Secret-looking tokens (Anthropic, OpenRouter, GitHub, AWS, Google, Slack, JWT, private keys), literal values from the local env file, and Bash commands that reference an env file other than `.env.example` |
| `.claude/hooks/guard-architecture.sh` | PostToolUse: Edit, Write, MultiEdit | Dart/TS files under `repos/mobile` or `repos/admin` that call Supabase `.from(`, `.rpc(` or `.storage.from(` (data must go through the .NET API) |

Git-level checks (all tools, not just Claude): `lefthook.yml` runs gitleaks + `validate.sh` on pre-commit and
gitleaks on pre-push.
