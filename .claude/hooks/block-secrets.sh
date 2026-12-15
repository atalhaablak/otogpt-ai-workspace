#!/usr/bin/env bash
# PreToolUse hook (matcher: Bash|Edit|Write|MultiEdit)
# Blocks tool calls that would write or run secret-looking content.
# Exit 2 = block (stderr is shown to the AI). Exit 0 = allow.
# Compatible with macOS bash 3.2. Requires jq (fails closed without it).
set -u

block() {
  echo "BLOCKED by .claude/hooks/block-secrets.sh: $1" >&2
  echo "Never put secrets in files or commands. Reference an env variable instead (see .env.example)." >&2
  exit 2
}

command -v jq >/dev/null 2>&1 || block "jq is required (brew install jq)."

input=$(cat)
tool=$(printf '%s' "$input" | jq -r '.tool_name // ""' 2>/dev/null) || block "could not parse hook input."

# Only the NEW content is checked, so removing a secret is still allowed.
text=$(printf '%s' "$input" | jq -r '
  .tool_input
  | [.command, .content, .new_string, ((.edits // []) | .[]? | .new_string)]
  | map(select(type == "string")) | join("\n")' 2>/dev/null) || block "could not parse tool input."

# --- 1. References to .env files (anything except .env.example) ---
is_env_name() {
  case "$1" in
    .env.example) return 1 ;;
    .env|.env.*|.env\**) return 0 ;;
  esac
  return 1
}

if [ "$tool" = "Bash" ]; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // ""')
  set -f  # no glob expansion of words like .env*
  for word in $(printf '%s' "$cmd" | tr " \t'\"=<>:;|&()\`{},\$" '\n'); do
    if is_env_name "${word##*/}"; then
      block "the command references '$word'. Only .env.example may be used by AI tools."
    fi
  done
  set +f
fi

file_path=$(printf '%s' "$input" | jq -r '.tool_input.file_path // ""')
if [ -n "$file_path" ] && is_env_name "${file_path##*/}"; then
  block "editing '${file_path##*/}' is not allowed. Only .env.example may be edited."
fi

# --- 2. Secret-looking tokens ---
while IFS='|' read -r label regex; do
  [ -z "$label" ] && continue
  if printf '%s' "$text" | grep -Eq -e "$regex"; then
    block "content contains what looks like a $label."
  fi
done <<'PATTERNS'
Anthropic API key|sk-ant-[A-Za-z0-9_-]{20,}
OpenRouter API key|sk-or-v1-[A-Za-z0-9]{20,}
GitHub token|gh[pousr]_[A-Za-z0-9]{30,}
GitHub fine-grained PAT|github_pat_[A-Za-z0-9_]{20,}
AWS access key|(AKIA|ASIA)[0-9A-Z]{16}
Google API key|AIza[0-9A-Za-z_-]{35}
Slack token|xox[abposr]-[A-Za-z0-9-]{10,}
Slack webhook URL|hooks\.slack\.com/services/[A-Za-z0-9/]+
Supabase secret key|sb_secret_[A-Za-z0-9_-]{20,}
JWT|eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}
private key|-----BEGIN ([A-Z]+ )*PRIVATE KEY-----
PATTERNS

# --- 3. Literal values from the local .env (values never printed) ---
project_dir="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
env_file="$project_dir/.env"
example_file="$project_dir/.env.example"

if [ -f "$env_file" ] && [ -n "$text" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|\#*) continue ;; esac
    case "$line" in *=*) ;; *) continue ;; esac
    key=$(printf '%s' "${line%%=*}" | sed -e 's/^export[[:space:]]*//' -e 's/[[:space:]]//g')
    val=$(printf '%s' "${line#*=}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' \
      -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'\$/\1/")
    [ ${#val} -lt 6 ] && continue
    # Skip unchanged placeholders copied from .env.example.
    if [ -f "$example_file" ] && grep -Fqx -- "$key=$val" "$example_file"; then
      continue
    fi
    if printf '%s' "$text" | grep -Fq -- "$val"; then
      block "content contains the value of $key from your local .env."
    fi
  done < "$env_file"
fi

exit 0
