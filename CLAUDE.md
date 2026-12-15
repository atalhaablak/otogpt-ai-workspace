# CLAUDE.md

All project rules live in AGENTS.md. This file only imports them and adds Claude Code specifics.

@AGENTS.md
@docs/architecture/layers.md
@docs/ai/guardrails.md

## Claude Code specifics

- Hooks in `.claude/settings.json` block secrets, env-file access and direct Supabase calls. If a hook blocks you,
  explain why to the user. Never work around it.
- Use the subagents in `.claude/agents/` and the skills in `.claude/skills/` for planning, implementing and reviewing.
- Use plan mode for any change that spans more than one layer or repo.
- Never push, open PRs or apply migrations unless the user asks. These actions require confirmation.
