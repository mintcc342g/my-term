#!/usr/bin/env bash
#
# SF-HUD configuration UI — arrow key navigation
# File sync is handled by the top-level Update menu (installers/ai-tools.sh).
#
set -euo pipefail

# Menus hide the cursor and turn terminal echo off; restore both however the script ends.
trap 'printf "\033[?25h" > /dev/tty 2>/dev/null; stty sane < /dev/tty 2>/dev/null' EXIT

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Config location: use installed config if exists, else project
if [ -f "$HOME/.claude/my-hud/config.json" ]; then
  CONFIG="$HOME/.claude/my-hud/config.json"
elif [ -f "$SCRIPT_DIR/config.json" ]; then
  CONFIG="$SCRIPT_DIR/config.json"
else
  echo "Error: config.json not found" >&2
  exit 1
fi

# Source shared UI
if [ -f "$SCRIPT_DIR/../../lib/ui.sh" ]; then
  source "$SCRIPT_DIR/../../lib/ui.sh"
elif [ -f "$HOME/.claude/my-hud/lib/ui.sh" ]; then
  source "$HOME/.claude/my-hud/lib/ui.sh"
else
  echo "Error: lib/ui.sh not found" >&2
  exit 1
fi

# ── Load / Save config ──────────────────────────────────────────
load_config() {
  # `//` would treat an explicit false as missing and turn the section back on.
  sec_workspace=$(jq -r '.sections.workspace.enabled != false' < "$CONFIG" 2>/dev/null)
  sec_claude=$(jq -r '.sections.claude.enabled != false' < "$CONFIG" 2>/dev/null)
  sec_codex=$(jq -r '.sections.codex.enabled // false' < "$CONFIG" 2>/dev/null)
  display_mode=$(jq -r '.mode // "auto"' < "$CONFIG" 2>/dev/null)
  [ "$display_mode" = "compact" ] || display_mode="auto"
}

save_config() {
  local tmp
  tmp=$(mktemp)
  jq --arg mode "$display_mode" \
     --argjson ws "$sec_workspace" \
     --argjson cl "$sec_claude" \
     --argjson cx "$sec_codex" \
     '.mode = $mode | .sections.workspace.enabled = $ws | .sections.claude.enabled = $cl | .sections.codex.enabled = $cx' \
     < "$CONFIG" > "$tmp" && mv "$tmp" "$CONFIG" && return 0
  rm -f "$tmp"
  echo "${UI_RED_BOLD}✖${UI_RESET} Could not save settings to ${CONFIG}." >&2
  return 1
}

toggle() {
  if [ "$1" = "true" ]; then echo "false"; else echo "true"; fi
}

on_off() {
  if [ "$1" = "true" ]; then echo "ON"; else echo "OFF"; fi
}

next_display_mode() {
  if [ "$1" = "auto" ]; then echo "compact"; else echo "auto"; fi
}

# ── Main loop ───────────────────────────────────────────────────
load_config

ROW_MODE=0
ROW_WORKSPACE=1
ROW_CLAUDE=2
ROW_CODEX=3
ROW_SAVE=4
MENU_CANCELLED=255
# Not 0: install.sh holds the screen on the "saved" line after this script, and must not after a cancel.
EXIT_CANCELLED=3
cursor=$ROW_MODE

while true; do
  choice=""

  # Menu rows follow the ROW_* order.
  UI_MENU_START="$cursor" UI_MENU_ADJUST=1 ui_menu "CLAUDE HUD configure" choice \
    "Mode: ${display_mode}" \
    "Workspace: $(on_off "$sec_workspace")" \
    "Claude: $(on_off "$sec_claude")" \
    "Codex: $(on_off "$sec_codex")" \
    "✓ Save"

  key="${UI_MENU_KEY:-enter}"
  if [ "$choice" != "$MENU_CANCELLED" ]; then
    cursor=$choice
    # Enter belongs to Save alone and ←/→/Space to the value rows, so
    # neither a stray Enter changes a value nor a stray arrow saves and exits.
    if [ "$choice" = "$ROW_SAVE" ]; then
      [ "$key" = "enter" ] || continue
    else
      [ "$key" != "enter" ] || continue
    fi
  fi

  case "$choice" in
    "$ROW_MODE") display_mode=$(next_display_mode "$display_mode") ;;
    "$ROW_WORKSPACE") sec_workspace=$(toggle "$sec_workspace") ;;
    "$ROW_CLAUDE") sec_claude=$(toggle "$sec_claude") ;;
    "$ROW_CODEX") sec_codex=$(toggle "$sec_codex") ;;
    "$ROW_SAVE")
      save_config
      echo "${UI_GREEN_BOLD}✔${UI_RESET} ${L_HUD_SAVED:-Settings saved.}"
      exit 0
      ;;
    "$MENU_CANCELLED") exit "$EXIT_CANCELLED" ;;
  esac
done
