#!/bin/bash
# installers/convenience.sh — CLI tools, macOS apps, DevOps, and editors
# source'd by install.sh

_install_app_config() {
  local source_file="$1" destination="$2" temporary backup
  [ -f "$source_file" ] && [ ! -d "$destination" ] || return 1
  if cmp -s "$source_file" "$destination"; then
    return 0
  fi
  mkdir -p "${destination%/*}" || return 1
  if [ -e "$destination" ] || [ -L "$destination" ]; then
    backup="$(mktemp "$destination.bak.XXXXXXXX")" || return 1
    if ! cp -P "$destination" "$backup"; then
      rm -f -- "$backup"
      return 1
    fi
    log_step "Backed up $destination to $backup"
  fi
  temporary="$(mktemp "$destination.tmp.XXXXXXXX")" || return 1
  if ! cp "$source_file" "$temporary" || ! mv -f -- "$temporary" "$destination"; then
    rm -f -- "$temporary"
    return 1
  fi
}

# Ghostty looks a theme up by file name in themes/ next to its config before its built-in ones.
_install_ghostty_themes() {
  local theme_file
  for theme_file in "$SCRIPT_DIR/app-configs/ghostty/themes"/*; do
    _install_app_config "$theme_file" \
      "${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/themes/${theme_file##*/}" || return 1
  done
}

_sync_ghostty_config() {
  local staged status=0
  _install_ghostty_themes || return 1
  staged=$(mktemp) || return 1
  if ! ghostty_config_with_theme "$SCRIPT_DIR/app-configs/ghostty/config" \
         "$(theme_value "$(theme_active_id)" '.apps.ghostty.theme')" > "$staged" ||
     ! _install_app_config "$staged" "${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/config"; then
    status=1
  fi
  rm -f "$staged"
  return "$status"
}

# True for a config installed before themes: it sets its colors itself, and those would override
# a theme, so applying one replaces the whole file.
_ghostty_config_lacks_theme() {
  local config="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/config"
  _ghostty_installed && [ -f "$config" ] && ! grep -q '^theme[[:space:]]*=' "$config"
}

# Asks a running Ghostty to read its config again. Ghostty has a different way in on each OS, so
# each gets its own function and a line here. Fails where there is none, or when it did not
# work, and the caller then tells the user to reload by hand. A Ghostty that is not running has
# nothing to reload, which is not a failure.
# TODO: Linux — Ghostty's GTK app reloads on SIGUSR2 since 1.2.
_reload_ghostty_config() {
  case "$(uname -s)" in
    Darwin) _reload_ghostty_config_macos ;;
    *) return 1 ;;
  esac
}

# Through Ghostty's AppleScript commands. SIGUSR2 does not work here: the macOS app (1.4) takes
# the signal without reloading.
_reload_ghostty_config_macos() {
  local outcome
  outcome=$(osascript \
    -e 'if application "Ghostty" is running then' \
    -e 'tell application "Ghostty" to perform action "reload_config" on terminal 1' \
    -e 'else' \
    -e 'return "not running"' \
    -e 'end if' 2>/dev/null) || return 1
  [ "$outcome" = true ] || [ "$outcome" = "not running" ]
}

# Rewrites the theme line of the installed config, without the backup a full sync makes.
# Sets GHOSTTY_NEEDS_RELOAD when Ghostty could not be told to pick the change up.
_apply_ghostty_theme() {
  _ghostty_installed || return 0
  local config="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty/config" staged
  _install_ghostty_themes || return 1
  staged=$(mktemp) || return 1
  if [ -f "$config" ] &&
     ghostty_config_with_theme "$config" "$(theme_value "$1" '.apps.ghostty.theme')" > "$staged"; then
    replace_file_contents "$staged" "$config" || return 1
  else
    rm -f "$staged"
    _sync_ghostty_config || return 1
  fi
  _reload_ghostty_config || GHOSTTY_NEEDS_RELOAD=true
}

_ghostty_installed() {
  [ -d /Applications/Ghostty.app ] || [ -d "$HOME/Applications/Ghostty.app" ] ||
    brew list --cask ghostty &>/dev/null
}

GHOSTTY_ICON_FONT_CASK=font-symbols-only-nerd-font

_ghostty_icon_font_installed() {
  brew list --cask "$GHOSTTY_ICON_FONT_CASK" &>/dev/null
}

# The bundled config maps the icon codepoints to "Symbols Nerd Font". Ghostty looks that name up
# among the installed fonts only, so without the cask the mapping is ignored and icons stay small.
# Only the HUD needs the icons at full size, so the installer offers this after the HUD install.
_install_ghostty_icon_font() {
  _ghostty_icon_font_installed && return 0
  log_start "brew install --cask ${GHOSTTY_ICON_FONT_CASK}…"
  if ! brew install --cask --adopt "$GHOSTTY_ICON_FONT_CASK"; then
    log_fail "Could not install the Ghostty icon font ($GHOSTTY_ICON_FONT_CASK). HUD icons will render small."
    return 1
  fi
}

update_convenience_configs() {
  _ghostty_installed || return 0
  if _sync_ghostty_config; then
    log_done "Ghostty config synced."
  else
    log_fail "Could not sync Ghostty config."
    return 1
  fi
}

install_convenience() {
  local -a UI_CHECKLIST_CATEGORIES=(
    "$L_CONVENIENCE_CLI" "$L_CONVENIENCE_APPS"
    "$L_CONVENIENCE_DEVOPS" "$L_CONVENIENCE_MANAGERS" "$L_CONVENIENCE_EDITORS"
  )
  # category index | installer type | package name or editor label
  # Optional cask fields: function that installs the bundled config | menu label
  local -a tools=(
    '0|formula|ripgrep' '0|formula|fd' '0|formula|bat'
    '0|formula|television' '0|formula|tree' '0|formula|tmux' '0|formula|telnet'
    '1|cask|maccy'
    '1|cask|rectangle'
    '1|cask|macs-fan-control'
    '1|cask|alt-tab'
    '1|cask|postman'
    '1|cask|stats'
    '1|cask|fork'
    '1|cask|notion'
    '1|cask|ghostty|_sync_ghostty_config'
    '2|formula|awscli' '2|formula|helm' '2|formula|argocd'
    '2|formula|istioctl' '2|formula|k9s'
    '3|formula|oven-sh/bun/bun'
    '4|cask|visual-studio-code||VS Code'
    '4|editor|Antigravity' '4|editor|LazyVim'
  )
  local -a UI_CHECKLIST_LABELS=() UI_CHECKLIST_GROUPS=() UI_CHECKLIST_SELECTED=()
  local tool group kind choice="" index package install_config label
  for tool in "${tools[@]}"; do
    IFS='|' read -r group kind package install_config label <<< "$tool"
    UI_CHECKLIST_GROUPS+=("$group")
    UI_CHECKLIST_LABELS+=("${label:-$package}")
  done
  ui_checklist "$L_STEP_CONVENIENCE" choice
  echo
  if [ "$choice" != install ]; then
    ui_log_skipped "$L_STEP_CONVENIENCE"
    return 0
  fi

  # Homebrew + jq are installed by install_required (installers/required.sh).
  # Update only after the user chooses Install with a nonempty selection.
  log_start "brew update…"
  brew update

  local -a formulae=() casks=() editors=()
  local television_selected=0
  for ((index=0; index<${#tools[@]}; index++)); do
    [ "${UI_CHECKLIST_SELECTED[$index]}" -eq 1 ] || continue
    IFS='|' read -r group kind package install_config label <<< "${tools[$index]}"
    case "$kind" in
      formula) formulae+=("$package") ;;
      cask) casks+=("$index") ;;
      editor) editors+=("$package") ;;
    esac
    [ "$package" = television ] && television_selected=1
  done
  local app_setup_incomplete=0
  if [ "${#formulae[@]}" -gt 0 ]; then
    log_start "brew install ${formulae[*]}…"
    if ! brew install "${formulae[@]}"; then
      log_fail "Some CLI tools could not be installed. See the brew output above."
      app_setup_incomplete=1
    fi
  fi
  if [ "${#casks[@]}" -gt 0 ]; then
    for index in "${casks[@]}"; do
      IFS='|' read -r group kind package install_config label <<< "${tools[$index]}"
      log_start "brew install --cask ${package}…"
      # Adopt existing manually installed apps; skip brew-managed casks.
      if ! brew list --cask "$package" &>/dev/null && ! brew install --cask --adopt "$package"; then
        log_fail "$package install failed"
        app_setup_incomplete=1
        continue
      fi
      [ -n "$install_config" ] || continue
      if "$install_config"; then
        log_done "$package config installed. Restart the app if it is running."
      else
        log_fail "Could not install $package config. See app-configs and the README for manual setup."
        app_setup_incomplete=1
      fi
    done
  fi

  # TODO: Offer Docker and its related CLI tool in a separate optional menu.

  # television shell integration. `tv init zsh` calls compdef, so load the
  # completion system first — otherwise new shells print "command not found:
  # compdef" when compinit hasn't run yet (e.g. oh-my-zsh installed with
  # KEEP_ZSHRC doesn't wire it in). `-i` skips insecure dirs without prompting.
  if [ "$television_selected" -eq 1 ] && command -v tv >/dev/null; then
    local ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
    rc_upsert_block "$ZSHRC" "television" 'if (( ! $+functions[compdef] )); then
  autoload -Uz compinit && compinit -i
fi
eval "$(tv init zsh)"'
    export ZSHRC_MODIFIED=true
  fi

  # Editor setup can require a first launch. Continue with the other selection
  # if an editor cannot complete setup in this run.
  local editor_setup_incomplete=0
  if [ "${#editors[@]}" -gt 0 ]; then
    local editor
    for editor in "${editors[@]}"; do
      case "$editor" in
        Antigravity) _install_antigravity || editor_setup_incomplete=1 ;;
        LazyVim)     _install_lazyvim || editor_setup_incomplete=1 ;;
      esac
    done
  fi

  if [ "$editor_setup_incomplete" -eq 0 ] && [ "$app_setup_incomplete" -eq 0 ]; then
    log_done "convenience tools installed."
  fi
  sleep "$UI_SKIP_PAUSE"
}
