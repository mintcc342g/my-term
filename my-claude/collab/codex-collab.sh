#!/usr/bin/env bash
#
# Inject Claude Code collaboration instructions when a prompt contains @co.
#
# Use a synchronous UserPromptSubmit hook.
# Match @co unless ASCII identifier/path characters are attached to it: text in
# any non-ASCII script may touch @co, while @common/... and user@company.com do not match.
# Strip @co, read the agent configuration, and inject the collaboration instructions.
# Claude Code runs the configured agent commands in parallel through Bash.
#

set -euo pipefail

KEYWORD_AS_WORD_BASH='(^|[^A-Za-z0-9_.-])@co($|[^A-Za-z0-9_/-])'
KEYWORD_AS_WORD_JQ='(?<![A-Za-z0-9_.-])@co(?![A-Za-z0-9_/-])\s*'
AGENTS_CONFIG="$HOME/.claude/my-collab/co-agents.json"

# Parse JSON from stdin.
raw_input="$(cat)"

if printf '%s' "$raw_input" | jq -e '.prompt' >/dev/null 2>&1; then
  prompt="$(printf '%s' "$raw_input" | jq -r '.prompt // ""')"
else
  prompt="$raw_input"
fi

# Exit early when the prompt contains no standalone @co.
if [[ ! "$prompt" =~ $KEYWORD_AS_WORD_BASH ]]; then
  exit 0
fi

# Extract the prompt with @co removed.
clean_prompt="$(printf '%s' "$prompt" | jq -Rrs --arg keyword "$KEYWORD_AS_WORD_JQ" 'gsub($keyword; "") | gsub("^\\s+|\\s+$"; "")')"

if [[ -z "$clean_prompt" || "$clean_prompt" == '""' ]]; then
  printf '%s\n' "[co-mux] Empty prompt."
  exit 0
fi

# Load the agent configuration.
if [[ ! -f "$AGENTS_CONFIG" ]]; then
  printf '%s\n' "[co-mux] Agent config file not found: $AGENTS_CONFIG"
  exit 0
fi

# Validate the agent configuration file.
if [[ -L "$AGENTS_CONFIG" ]]; then
  printf '%s\n' "[co-mux] Agent config file is a symlink. Refusing."
  exit 1
fi
config_owner=$(stat -f %u "$AGENTS_CONFIG" 2>/dev/null)
if [[ "$config_owner" != "$(id -u)" ]]; then
  printf '%s\n' "[co-mux] Agent config file owner differs from the current user."
  exit 1
fi
config_perm=$(stat -f '%Lp' "$AGENTS_CONFIG" 2>/dev/null)
if [[ -n "$config_perm" && $((8#$config_perm & 077)) -ne 0 ]]; then
  chmod 600 "$AGENTS_CONFIG" 2>/dev/null || true
fi

agent_count="$(jq 'length' "$AGENTS_CONFIG" 2>/dev/null || printf '0')"
if [[ "$agent_count" -eq 0 ]]; then
  printf '%s\n' "[co-mux] No agents configured."
  exit 0
fi

# Build a text list of the configured agent commands.
agent_list=""
while IFS=$'\t' read -r name command timeout; do
  [ -z "$timeout" ] || [ "$timeout" = "null" ] && timeout=300000
  agent_list="${agent_list}
- **${name}**: \`${command}\` (timeout: ${timeout}ms)"
done < <(jq -r '.[] | select((.command // "") != "") | [
  .name,
  .command,
  (.timeout // empty)
] | @tsv' "$AGENTS_CONFIG" 2>/dev/null)

if [[ -z "$agent_list" ]]; then
  printf '%s\n' "[co-mux] No agent has a command in $AGENTS_CONFIG."
  exit 0
fi

# Print the collaboration instructions for Claude Code.
DIRECTIVE_FILE="$(dirname "$0")/co-directive.md"
if [[ -L "$DIRECTIVE_FILE" ]]; then
  printf '%s\n' "[co-mux] Directive file is a symlink. Refusing."
  exit 1
fi
if [[ ! -f "$DIRECTIVE_FILE" ]]; then
  printf '%s\n' "[co-mux] Directive file not found: $DIRECTIVE_FILE"
  exit 1
fi

directive=$(<"$DIRECTIVE_FILE")
# Split around the placeholder instead of using ${var//pattern/replacement}:
# Bash 5.2 expands & inside the replacement.
placeholder='{{AGENT_LIST}}'
printf '%s%s%s\n' "${directive%%"$placeholder"*}" "$agent_list" "${directive#*"$placeholder"}"
