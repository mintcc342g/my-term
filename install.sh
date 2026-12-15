#!/bin/bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
YELLOW_BOLD=$'\033[33;1m'
BLUE_BOLD=$'\033[34;1m'
RED_BOLD=$'\033[31;1m'
GREEN_BOLD=$'\033[32;1m'
RESET=$'\033[0m'

log_start() { echo "${BLUE_BOLD}➜${RESET} $*"; }
log_step()  { echo "${YELLOW_BOLD}⚙${RESET} $*"; }
log_fail()  { echo "${RED_BOLD}✖${RESET} $*"; }
log_done()  { echo "${GREEN_BOLD}✔${RESET} $*"; }

if [ "$(uname -s)" != "Darwin" ]; then
    echo "${RED_BOLD}NOT SUPPORT OS${RESET}"
    exit 1
fi

# ── Source shared UI + installers ───────────────────────────────
source "$SCRIPT_DIR/lib/ui.sh"
source "$SCRIPT_DIR/lib/file-edit.sh"
source "$SCRIPT_DIR/lib/theme.sh"
source "$SCRIPT_DIR/lib/rc-block.sh"
source "$SCRIPT_DIR/lib/instructions-block.sh"
source "$SCRIPT_DIR/lib/permissions.sh"
source "$SCRIPT_DIR/installers/required.sh"
source "$SCRIPT_DIR/installers/convenience.sh"
source "$SCRIPT_DIR/installers/git-ssh.sh"
source "$SCRIPT_DIR/installers/ides.sh"
source "$SCRIPT_DIR/installers/oh-my-zsh.sh"
source "$SCRIPT_DIR/installers/shell-theme.sh"
source "$SCRIPT_DIR/installers/asdf-langs.sh"
source "$SCRIPT_DIR/installers/pyenv.sh"
source "$SCRIPT_DIR/installers/language-tools.sh"
source "$SCRIPT_DIR/installers/ai-tools.sh"
source "$SCRIPT_DIR/installers/codex.sh"
source "$SCRIPT_DIR/installers/obsidian.sh"

# ── Terminal cleanup on exit/interrupt ──────────────────────────
trap 'printf "\033[?25h" 2>/dev/null; stty sane 2>/dev/null' EXIT
# Without an explicit exit a trapped signal only runs the handler and the script carries on.
trap 'exit 130' INT
trap 'exit 143' TERM

# ── Language selection ──────────────────────────────────────────
# ui.sh already loaded the default (en); let the user switch up front so all
# subsequent menus/prompts render in one language.
ui_select_language

# ── Component orchestrator (Yes/No per component, dependency-aware) ──
run_install_interactive() {
  log_start "Running installer…"

  # Required tools first — declines exit the script entirely.
  install_required

  # oh-my-zsh before every other step: it only writes its .zshrc template (which
  # supplies `source oh-my-zsh.sh`, compinit, and the default theme its newro
  # step rewrites) when no .zshrc exists yet — so it has to run before anything
  # else creates one.
  ui_confirm_if_command brew "$L_STEP_OMZ" install_oh_my_zsh "Homebrew"

  install_convenience

  ui_confirm_run "$L_STEP_GIT_SSH" install_git_ssh

  install_language_tools
  install_ai_tools
}

# ── Theme menu ──────────────────────────────────────────────────
# Returns THEME_MENU_CANCELLED when the user backs out, and 1 when an app could not be themed.
# Neovim needs no step of its own: it reads the saved theme when it starts.
run_theme_menu() {
  local picked="" note="" failed=0
  if _ghostty_config_lacks_theme; then note="$L_THEME_GHOSTTY_NOTE"; fi
  theme_pick picked "$note" || return

  echo
  log_start "Applying the $picked theme…"
  if ! theme_save "$picked"; then
    log_fail "Could not save the theme to $(theme_state_file)"
    return 1
  fi
  theme_set_hud "$picked" || { log_fail "Could not set the HUD theme."; failed=1; }
  _apply_ghostty_theme "$picked" || { log_fail "Could not set the Ghostty theme."; failed=1; }
  _apply_herdr_theme "$picked" || { log_fail "Could not set the Herdr theme."; failed=1; }
  return "$failed"
}

# ── Main menu ───────────────────────────────────────────────────
# my-claude/hud/configure.sh exits with this when the user backs out without saving.
HUD_CONFIG_CANCELLED=3
while true; do
  choice=""
  menu_items=()
  menu_actions=()

  menu_items+=("$L_MENU_INSTALL");  menu_actions+=("install")
  menu_items+=("$L_MENU_UPDATE");   menu_actions+=("update")

  # Show Delete when my-term config is left to remove, whether or not the
  # agent CLI is still installed.
  if _has_claude_files || _has_codex_files; then
    menu_items+=("$L_MENU_DELETE"); menu_actions+=("delete")
  fi

  # HUD configure menu only when modular HUD is installed.
  # Legacy users won't see this until they run Update once (which migrates).
  if [ -f "$HOME/.claude/my-hud/configure.sh" ]; then
    menu_items+=("$L_MENU_HUD_CONFIG"); menu_actions+=("hud-config")
  fi

  # The theme menu reads themes/themes.json with jq, which Install sets up.
  if command -v jq &>/dev/null; then
    menu_items+=("$L_MENU_THEME"); menu_actions+=("theme")
  fi

  menu_items+=("$L_MENU_EXIT");   menu_actions+=("exit")

  ui_menu "$L_MENU_TITLE" choice "${menu_items[@]}"

  [ "$choice" = "255" ] && exit 0
  action="${menu_actions[$choice]:-exit}"

  case "$action" in
    install)      last_action="install" ; run_install_interactive ; break ;;
    update)
      update_choice=""
      UI_MENU_NOTE_BELOW="$L_UPDATE_WARNING" ui_menu "$L_UPDATE_REVIEW_TITLE" update_choice \
        "$L_MENU_BACK" "$L_UPDATE_PROCEED"
      [ "$update_choice" = 1 ] || continue
      last_action="update"
      theme_resave || log_fail "Could not refresh the saved theme."
      update_shell_theme || log_fail "Could not update the newro prompt."
      # _deploy_lazyvim_config and update_convenience_configs report their own failure and
      # must not skip what follows. update_ai_tools runs last and unguarded: `|| true`
      # would switch off `set -e` inside it, and it relies on that to stop at a failed copy.
      _deploy_lazyvim_config update || true
      update_convenience_configs || true
      update_ai_tools
      break ;;
    delete)       delete_ai_tools ; last_action="${DELETE_LAST_ACTION:-delete}" ; break ;;
    hud-config)
      hud_status=0
      MYTERM_LANG="${MYTERM_LANG:-en}" bash "$SCRIPT_DIR/my-claude/hud/configure.sh" || hud_status=$?
      case "$hud_status" in
        # configure.sh has just said it saved; without a pause the menu draws over that line
        # before it can be read.
        0) ui_pause 1 ;;
        "$HUD_CONFIG_CANCELLED") ;;
        # configure.sh reports its own failure, which the menu would draw over.
        *) exit 1 ;;
      esac
      continue ;;
    theme)
      theme_status=0
      run_theme_menu || theme_status=$?
      [ "$theme_status" = "$THEME_MENU_CANCELLED" ] && continue
      # The completion screen clears the terminal, which would hide what failed.
      [ "$theme_status" = 0 ] || exit 1
      last_action="theme"
      break ;;
    exit)         exit 0 ;;
  esac
done

ui_print_completion "$last_action"
