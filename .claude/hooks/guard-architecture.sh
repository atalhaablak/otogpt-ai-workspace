#!/usr/bin/env bash
# PostToolUse hook (matcher: Edit|Write|MultiEdit)
# Architecture rule: all business data flows through the .NET API.
# Mobile (Flutter) and admin (React) must not query Supabase directly;
# Supabase Auth is for sessions only.
# Exit 2 = report violation to the AI (the edit already happened; it must be reverted).
# Compatible with macOS bash 3.2.
set -u

if ! command -v jq >/dev/null 2>&1; then
  echo "guard-architecture: jq not installed, check skipped." >&2
  exit 0
fi

input=$(cat)
file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // ""' 2>/dev/null)
[ -z "$file" ] && exit 0

case "$file" in
  *.dart|*.ts|*.tsx) ;;
  *) exit 0 ;;
esac

case "$file" in
  repos/mobile/*|*/repos/mobile/*|repos/admin/*|*/repos/admin/*) ;;
  *) exit 0 ;;
esac

case "$file" in
  /*) path="$file" ;;
  *) path="${CLAUDE_PROJECT_DIR:-.}/$file" ;;
esac
[ -f "$path" ] || exit 0

# Direct Supabase data calls: .from( / .rpc( / .storage.from(
# Language built-ins such as Array.from( or List.from( are ignored.
builtins='(^|[^A-Za-z0-9_])(Array|List|Map|Set|Buffer|Uint8List|Uint8Array|Int32List|Float64List|Iterable|Object|String|Stream|Future|Uri|HashMap|HashSet|LinkedHashMap|SplayTreeMap|Queue|UnmodifiableListView)\.from[[:space:]]*\('
hits=$(grep -nE '\.(from|rpc)[[:space:]]*\(' "$path" | grep -vE "$builtins" || true)

if [ -n "$hits" ]; then
  {
    echo "ARCHITECTURE VIOLATION in $file:"
    echo "$hits" | head -n 10
    echo ""
    echo "Business data must go through the .NET API. Mobile and admin must not call"
    echo "Supabase .from(), .rpc() or .storage.from() directly (Supabase Auth is for sessions only)."
    echo "Revert this change and call the API endpoint instead (add one in repos/api if missing)."
  } >&2
  exit 2
fi

exit 0
