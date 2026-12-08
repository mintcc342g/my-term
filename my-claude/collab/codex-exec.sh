#!/usr/bin/env bash
#
# Run one @co round with Codex in a read-only sandbox.
#
# Usage: codex-exec.sh [--resume <session_id>] <<'EOF'
#        <prompt>
#        EOF
#
# Prints only the session id and Codex's final message. The --json event
# stream, which carries the output of every command Codex runs, stays in a
# private temp dir and is reduced to the session id, so what Codex reads while
# working never reaches the caller.
#

set -euo pipefail

usage() {
  printf '%s\n' "Usage: codex-exec.sh [--resume <session_id>] < prompt" >&2
  exit 2
}

session_id=""
case "$#" in
  0) ;;
  2) [[ "$1" == "--resume" && "$2" =~ ^[A-Za-z0-9][A-Za-z0-9_-]*$ ]] || usage; session_id="$2" ;;
  *) usage ;;
esac

if [[ -t 0 ]]; then
  printf '%s\n' "[codex-exec] Pass the prompt on stdin." >&2
  exit 2
fi

if ! command -v codex >/dev/null 2>&1; then
  printf '%s\n' "[codex-exec] codex not found in PATH." >&2
  exit 127
fi

umask 077
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
events="$work_dir/events.jsonl"
last_message="$work_dir/last-message.md"
stderr_log="$work_dir/stderr.log"

# Prefer the read-only profile my-term installs, so a round runs under the
# same profile family as an interactive session; fall back to plain read-only
# mode when it is missing.
codex_config="${CODEX_HOME:-$HOME/.codex}/config.toml"
if grep -qF '[permissions.my-term-read-only]' "$codex_config" 2>/dev/null; then
  read_only_override='default_permissions="my-term-read-only"'
else
  read_only_override='sandbox_mode="read-only"'
fi

# `exec resume` has no --sandbox flag. A -c override wins over the sandbox the
# session restores (checked on codex-cli 0.172.0), so pin read-only on every
# round in case the user's codex config defaults to something wider.
if [[ -n "$session_id" ]]; then
  codex_args=(exec resume "$session_id" -c "$read_only_override")
else
  codex_args=(exec -c "$read_only_override")
fi
codex_args+=(--skip-git-repo-check --json -o "$last_message" -)

codex_status=0
codex "${codex_args[@]}" >"$events" 2>"$stderr_log" || codex_status=$?

refresh_usage="$HOME/.claude/my-hud/refresh-codex-usage.sh"
if [[ -f "$refresh_usage" ]]; then
  cache_dir="$HOME/.claude/my-hud/cache" nohup bash "$refresh_usage" >/dev/null 2>&1 &
fi

if [[ "$codex_status" -ne 0 ]]; then
  printf '%s\n' "[codex-exec] codex exited with status $codex_status:" >&2
  tail -n 20 "$stderr_log" >&2
  exit "$codex_status"
fi

thread_id="$(jq -r 'select(.type == "thread.started") | .thread_id' "$events" 2>/dev/null | head -n 1)"
printf 'session_id: %s\n---\n' "${thread_id:-unknown}"
if [[ -s "$last_message" ]]; then
  cat "$last_message"
  printf '\n'
else
  printf '%s\n' "[codex-exec] Codex returned no final message."
fi
