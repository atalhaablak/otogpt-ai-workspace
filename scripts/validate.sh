#!/usr/bin/env bash
# Workspace consistency and safety checks.
# Runs in lefthook pre-commit and CI. Works on macOS bash 3.2 and outside a git repo.
# Exit 0 = all checks passed, 1 = at least one failure.
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

FAILS=0
pass() { printf '  ok    %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; FAILS=$((FAILS + 1)); }
warn() { printf '  warn  %s\n' "$1"; }
section() { printf '\n== %s\n' "$1"; }

IS_GIT=0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 && IS_GIT=1

# ---------------------------------------------------------------------------
# REQUIRED FILES - extend this list as the workspace grows.
# ---------------------------------------------------------------------------
REQUIRED_FILES=(
  # Step 1: security foundation
  .gitignore
  .env.example
  .gitleaks.toml
  .editorconfig
  lefthook.yml
  .claude/settings.json
  .claude/hooks/block-secrets.sh
  .claude/hooks/guard-architecture.sh
  scripts/validate.sh
  # Step 2: handbook
  AGENTS.md
  CLAUDE.md
  .cursor/rules/otogpt.mdc
  .github/copilot-instructions.md
  docs/architecture/layers.md
  # Step 3: app map + first fix
  docs/app-map.md
  docs/first-fix.md
  # Step 4: feature spec
  docs/features/maintenance-reminders/spec.md
  # Step 5: task breakdown
  docs/features/maintenance-reminders/tasks.md
  # Step 6: orchestration
  docs/ai/orchestration.md
  .claude/agents/planner.md
  .claude/agents/test-writer.md
  .claude/agents/dotnet-implementer.md
  .claude/agents/flutter-implementer.md
  .claude/agents/code-reviewer.md
  .claude/agents/security-guard.md
  .claude/skills/start-task/SKILL.md
  .claude/skills/dotnet-slice/SKILL.md
  .claude/skills/flutter-feature/SKILL.md
  .claude/skills/db-migration/SKILL.md
  .claude/skills/pr-create/SKILL.md
  prompts/implement-task.md
  prompts/write-spec.md
  # Step 7: tools + guardrails
  .mcp.json
  .cursor/mcp.json
  .vscode/mcp.json
  docs/ai/tools.md
  docs/ai/guardrails.md
  docs/decisions.md
  # Step 8: usability + CI
  README.md
  scripts/bootstrap.sh
  .github/workflows/guardrails.yml
  .github/pull_request_template.md
  .github/CODEOWNERS
  # --- add files from later steps below this line ---
)
# ---------------------------------------------------------------------------

section "Required files"
for f in "${REQUIRED_FILES[@]}"; do
  if [ -f "$f" ]; then pass "$f"; else fail "missing: $f"; fi
done

section "JSON files parse"
if command -v jq >/dev/null 2>&1; then
  found=0
  while IFS= read -r f; do
    found=1
    if jq empty "$f" >/dev/null 2>&1; then pass "$f"; else fail "invalid JSON: $f"; fi
  done < <(find . \( -path ./.git -o -path ./repos -o -path '*/node_modules' \) -prune -o -type f -name '*.json' -print | sort)
  [ "$found" -eq 0 ] && pass "no JSON files"
else
  fail "jq not installed (brew install jq)"
fi

section "Agent and skill frontmatter (name + description)"
found=0
for f in .claude/agents/*.md .claude/skills/*/SKILL.md; do
  [ -f "$f" ] || continue
  found=1
  fm=$(awk 'NR==1 && $0!="---" {exit} NR>1 && $0=="---" {exit} NR>1 {print}' "$f")
  if printf '%s\n' "$fm" | grep -q '^name:[[:space:]]*[^[:space:]]' &&
     printf '%s\n' "$fm" | grep -q '^description:[[:space:]]*[^[:space:]]'; then
    pass "$f"
  else
    fail "missing name/description frontmatter: $f"
  fi
done
[ "$found" -eq 0 ] && pass "no agents or skills yet"

section "Hooks and scripts are executable"
for f in .claude/hooks/* scripts/*.sh; do
  [ -f "$f" ] || continue
  if [ -x "$f" ]; then pass "$f"; else fail "not executable: $f (chmod +x $f)"; fi
done

section ".env is ignored and not tracked"
if [ "$IS_GIT" -eq 1 ]; then
  # --no-index: check the ignore rules even if the file was force-added
  if git check-ignore -q --no-index .env; then pass ".env is git-ignored"; else fail ".env is not git-ignored"; fi
  if git check-ignore -q --no-index .env.example; then fail ".env.example must not be ignored"; else pass ".env.example is trackable"; fi
  tracked=$(git ls-files --cached | grep -E '(^|/)\.env($|\.)' | grep -v '\.env\.example$' || true)
  if [ -z "$tracked" ]; then pass "no .env files tracked or staged"; else fail "tracked/staged env files: $tracked"; fi
else
  warn "not a git repo; checking .gitignore content only"
  if grep -qx '\.env' .gitignore 2>/dev/null; then pass ".gitignore lists .env"; else fail ".gitignore does not list .env"; fi
fi

section "MCP configs contain no literal tokens"
found=0
for f in .mcp.json .cursor/mcp.json .vscode/mcp.json; do
  [ -f "$f" ] || continue
  found=1
  if grep -Eiq 'bearer[[:space:]]+[^$[:space:]"]{8,}' "$f" ||
     grep -Eq '(sk-ant-|sk-or-v1-|ghp_|github_pat_|sb_secret_|eyJ[A-Za-z0-9_-]{10,}\.)' "$f"; then
    fail "literal token in $f (use an env variable reference)"
  else
    pass "$f"
  fi
done
[ "$found" -eq 0 ] && pass "no MCP configs yet"

section "Gitleaks scan (working tree, ignored files excluded)"
if command -v gitleaks >/dev/null 2>&1; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  if [ "$IS_GIT" -eq 1 ]; then
    list_cmd() { git ls-files -co --exclude-standard; }
  else
    list_cmd() {
      find . \( -path ./.git -o -path ./repos -o -path '*/node_modules' \) -prune -o -type f -print |
        sed 's|^\./||' | grep -vE '(^|/)\.env($|\.)' | grep -vE '\.(pem|p12|key)$'
      [ -f .env.example ] && echo .env.example
    }
  fi
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    mkdir -p "$tmp/$(dirname "$f")" && cp "$f" "$tmp/$f"
  done < <(list_cmd | sort -u)
  if gitleaks dir "$tmp" --config "$ROOT/.gitleaks.toml" --redact --no-banner --log-level error >/dev/null 2>&1; then
    pass "no leaks found"
  else
    fail "gitleaks found possible secrets (run: gitleaks dir . --redact -v)"
  fi
else
  warn "gitleaks not installed; skipped (brew install gitleaks)"
fi

printf '\n'
if [ "$FAILS" -gt 0 ]; then
  printf 'validate.sh: %d check(s) failed\n' "$FAILS"
  exit 1
fi
printf 'validate.sh: all checks passed\n'
exit 0
