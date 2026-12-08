#!/usr/bin/env bash
#
# SF-HUD configuration UI — arrow key navigation
# File sync is handled by the top-level Update menu (installers/ai-tools.sh).
#
set -euo pipefail

# Menus hide the cursor and turn terminal echo off; restore both however the script ends.
trap 'printf "\033[?25h" > /dev/tty 2>/dev/null; stty sane < /dev/tty 2>/dev/null' EXIT

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Capture the installer language before ui.sh resets MYTERM_LANG.
# When launched independently, fall back to the language in the installed config.json.
_ENV_LANG="${MYTERM_LANG:-}"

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
  theme=$(jq -r '.theme // "aemeath"' < "$CONFIG" 2>/dev/null)
  # `//` would treat an explicit false as missing and turn the section back on.
  sec_workspace=$(jq -r '.sections.workspace.enabled != false' < "$CONFIG" 2>/dev/null)
  sec_claude=$(jq -r '.sections.claude.enabled != false' < "$CONFIG" 2>/dev/null)
  sec_codex=$(jq -r '.sections.codex.enabled // false' < "$CONFIG" 2>/dev/null)
  layout=$(jq -r '.layout // "classic"' < "$CONFIG" 2>/dev/null)
  [ "$layout" = "panels" ] || layout="classic"
  display_mode=$(jq -r '.mode // "auto"' < "$CONFIG" 2>/dev/null)
  [ "$display_mode" = "compact" ] || display_mode="auto"
}

save_config() {
  local tmp
  tmp=$(mktemp)
  jq --arg theme "$theme" \
     --arg layout "$layout" \
     --arg mode "$display_mode" \
     --argjson ws "$sec_workspace" \
     --argjson cl "$sec_claude" \
     --argjson cx "$sec_codex" \
     '.theme = $theme | .layout = $layout | .mode = $mode | .sections.workspace.enabled = $ws | .sections.claude.enabled = $cl | .sections.codex.enabled = $cx' \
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

next_layout() {
  if [ "$1" = "classic" ]; then echo "panels"; else echo "classic"; fi
}

next_display_mode() {
  if [ "$1" = "auto" ]; then echo "compact"; else echo "auto"; fi
}

# ── Theme cycling (←/→ on the Theme row) ────────────────────────
theme_ids() {
  local themes_dir="$SCRIPT_DIR/themes" manifest="$SCRIPT_DIR/themes/themes.json" id f
  if [ -f "$manifest" ] && jq -e '.themes' "$manifest" >/dev/null 2>&1; then
    while IFS= read -r id; do
      [ -f "$themes_dir/${id}.sh" ] && echo "$id"
    done < <(jq -r '.themes[].id' "$manifest")
  else
    for f in "$themes_dir"/*.sh; do
      [ -e "$f" ] && basename "$f" .sh
    done
  fi
}

cycle_theme() {
  local step=$1 id index=0 current=0
  local -a ids=()
  while IFS= read -r id; do
    [ "$id" = "$theme" ] && current=$index
    ids+=("$id")
    index=$(( index + 1 ))
  done < <(theme_ids)
  [ "$index" -eq 0 ] && return 0
  theme="${ids[$(( (current + step + index) % index ))]}"
}

# ── Theme description (shown beside the Theme row) ──────────────
theme_description() {
  local manifest="$SCRIPT_DIR/themes/themes.json" desc=""
  [ -f "$manifest" ] || return 0

  # Prefer the installer language, then the installed config.json language, then English.
  local lang="${_ENV_LANG:-}"
  [ -z "$lang" ] && lang=$(jq -r '.lang // ""' "$CONFIG" 2>/dev/null)
  [ -z "$lang" ] && lang="en"
  lang_is_known "$lang" || lang="en"

  desc=$(jq -r --arg id "$theme" --arg lang "$lang" '
    [.themes[]? | select(.id == $id)][0]
    | [.desc[$lang], .desc.en, .desc.ja, .desc.ko]
    | map(select(. != null and . != "")) | (.[0] // "")' "$manifest" 2>/dev/null) || desc=""
  [ -n "$desc" ] && printf '“%s”' "$desc"
  return 0
}

# ── Main loop ───────────────────────────────────────────────────
load_config

ROW_THEME=0
ROW_LAYOUT=1
ROW_MODE=2
ROW_WORKSPACE=3
ROW_CLAUDE=4
ROW_CODEX=5
ROW_SAVE=6
MENU_CANCELLED=255
cursor=$ROW_THEME

while true; do
  choice=""

  # Menu rows follow the ROW_* order; only the Theme row carries a description.
  UI_MENU_DESC=("$(theme_description)" "" "" "" "" "" "")
  UI_MENU_START="$cursor" UI_MENU_ADJUST=1 ui_menu "CLAUDE HUD configure" choice \
    "Theme: ${theme}" \
    "Layout: ${layout}" \
    "Mode: ${display_mode}" \
    "Workspace: $(on_off "$sec_workspace")" \
    "Claude: $(on_off "$sec_claude")" \
    "Codex: $(on_off "$sec_codex")" \
    "✓ Save & Exit"

  key="${UI_MENU_KEY:-enter}"
  if [ "$choice" != "$MENU_CANCELLED" ]; then
    cursor=$choice
    # Enter belongs to Save & Exit alone and ←/→/Space to the value rows, so
    # neither a stray Enter changes a value nor a stray arrow saves and exits.
    if [ "$choice" = "$ROW_SAVE" ]; then
      [ "$key" = "enter" ] || continue
    else
      [ "$key" != "enter" ] || continue
    fi
  fi

  case "$choice" in
    "$ROW_THEME") if [ "$key" = "left" ]; then cycle_theme -1; else cycle_theme 1; fi ;;
    "$ROW_LAYOUT") layout=$(next_layout "$layout") ;;
    "$ROW_MODE") display_mode=$(next_display_mode "$display_mode") ;;
    "$ROW_WORKSPACE") sec_workspace=$(toggle "$sec_workspace") ;;
    "$ROW_CLAUDE") sec_claude=$(toggle "$sec_claude") ;;
    "$ROW_CODEX") sec_codex=$(toggle "$sec_codex") ;;
    "$ROW_SAVE")
      save_config
      echo "${UI_GREEN_BOLD}✔${UI_RESET} Settings saved."
      exit 0
      ;;
    "$MENU_CANCELLED")
      echo "${UI_DIM}Cancelled.${UI_RESET}"
      exit 0
      ;;
  esac
done
