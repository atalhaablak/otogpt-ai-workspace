#!/usr/bin/env bash
# One-time setup for the OtoGPT AI workspace. Safe to re-run.
# - checks tools, creates the local env file from .env.example, installs git hooks,
#   clones product repos into repos/ (URLs from the local env file, if set).
# Compatible with macOS bash 3.2.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

ENV_FILE="$ROOT/.env"
EXAMPLE_FILE="$ROOT/.env.example"
MISSING=0

say()  { printf '%s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }

step "Required tools"
for t in git jq gitleaks lefthook; do
  if command -v "$t" >/dev/null 2>&1; then say "  ok       $t"; else say "  MISSING  $t  (brew install $t)"; MISSING=1; fi
done

step "Optional tools (needed for the product repos / AI tools)"
for t in flutter dart dotnet node gh claude; do
  if command -v "$t" >/dev/null 2>&1; then say "  ok       $t"; else say "  -        $t (not installed)"; fi
done

if [ "$MISSING" -eq 1 ]; then
  say ""
  say "Install the missing required tools, then re-run ./scripts/bootstrap.sh"
  exit 1
fi

step "Local env file"
if [ -f "$ENV_FILE" ]; then
  say "  exists, left unchanged"
else
  cp "$EXAMPLE_FILE" "$ENV_FILE"
  say "  created from .env.example (fill in your own values; it is git-ignored)"
fi

step "Git hooks"
chmod +x .claude/hooks/*.sh scripts/*.sh
say "  hooks and scripts are executable"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  lefthook install >/dev/null && say "  lefthook installed (pre-commit: gitleaks + validate, pre-push: gitleaks)"
else
  say "  not a git repo, skipped lefthook install"
fi

step "Product repos -> repos/"
mkdir -p repos
# Read values without sourcing the file (no code execution from env files).
get_env() {
  grep -E "^[[:space:]]*$1=" "$ENV_FILE" 2>/dev/null | tail -n 1 | sed -e "s/^[^=]*=//" -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'\$/\1/"
}
for pair in mobile:OTOGPT_MOBILE_REPO_URL api:OTOGPT_API_REPO_URL admin:OTOGPT_ADMIN_REPO_URL supabase:OTOGPT_SUPABASE_REPO_URL; do
  name=${pair%%:*}
  var=${pair#*:}
  url=$(get_env "$var")
  case "$url" in
    ""|*your-org*|replace-me) say "  -        repos/$name  ($var not set)"; continue ;;
  esac
  if [ -d "repos/$name/.git" ]; then
    say "  ok       repos/$name  (already cloned)"
  elif git clone --quiet "$url" "repos/$name"; then
    say "  cloned   repos/$name"
  else
    say "  FAILED   repos/$name  (check $var and your git access)"
  fi
done

step "Next steps"
cat <<'EOF'
  1. Fill in your local env file (repo URLs, GITHUB_MCP_PAT, SUPABASE_DEV_PROJECT_REF), then re-run this script.
  2. Load it into your shell before starting an AI tool:  set -a; . ./.env; set +a
  3. Open your AI tool in this folder (Claude Code: `claude`; Cursor; VS Code + Copilot; Codex).
  4. Start the first task: "use the start-task skill for T1" (Claude Code)
     or paste prompts/implement-task.md with <TASK_ID> = T1 (other tools).
  5. Before each commit: ./scripts/validate.sh (runs automatically via lefthook).
EOF
