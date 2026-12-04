#!/usr/bin/env bash
#
# Inject wiki context when a submitted Claude Code or Codex prompt contains @wk.

set -euo pipefail

if [[ "${1:-}" != --instructions ]]; then
  raw_input="$(cat)"
  if printf '%s' "$raw_input" | jq -e '.prompt' >/dev/null 2>&1; then
    prompt="$(printf '%s' "$raw_input" | jq -r '.prompt // ""')"
  else
    prompt="$raw_input"
  fi
  [[ "$prompt" == *"@wk"* ]] || exit 0
fi

# Read vault entries as data so shell metacharacters stay literal.
hook_dir="$(dirname "$0")"
vault_file="$hook_dir/wikis"
vault_list=""
if [[ -f "$vault_file" && ! -L "$vault_file" ]]; then
  while IFS=$'\t' read -r name path root || [[ -n "$name" ]]; do
    [[ -n "$name" && -d "$path" ]] || continue
    if [[ -n "$root" ]]; then
      root="\`$root\`"
    fi
    vault_list+="  - \`$name\` — vault: \`$path\` — project root: ${root:-none}"$'\n'
  done < "$vault_file"
fi

if [ -z "$vault_list" ]; then
  [[ "${1:-}" != --instructions ]] || exit 1
  cat <<EOF
[wiki context load failed]

\`@wk\` was detected but no wiki vault is registered, or none of the registered vault directories exist.

Please guide the user to:
  - reconfigure via the "Obsidian + wiki tooling" step of my-term install.sh
EOF
  exit 0
fi

# Load the directive and substitute the registered vaults.
DIRECTIVE_FILE="$hook_dir/wk-directive.md"
if [[ -L "$DIRECTIVE_FILE" ]]; then
  printf '%s\n' "[@wk] Directive file is a symlink. Refusing."
  exit 1
fi
if [ ! -f "$DIRECTIVE_FILE" ]; then
  printf '%s\n' "[@wk] Directive file not found: $DIRECTIVE_FILE"
  exit 1
fi

directive=$(<"$DIRECTIVE_FILE")
# Split around the placeholder instead of using ${var//pattern/replacement}:
# Bash 3.2 keeps the replacement's quotes and Bash 5.2 expands & inside it.
placeholder='{{WIKI_VAULTS}}'
printf '%s%s%s\n' "${directive%%"$placeholder"*}" "${vault_list%$'\n'}" "${directive#*"$placeholder"}"
