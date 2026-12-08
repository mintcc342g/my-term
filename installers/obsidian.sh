#!/bin/bash
# installers/obsidian.sh — Obsidian app + wiki tooling (@wk hook, wiki vaults)
# source'd by install.sh; called when Obsidian is selected in the AI tools checklist.

install_obsidian() {
  log_start "Obsidian + wiki tooling setup…"

  if ! command -v brew &>/dev/null; then
    log_fail "$L_ERR_NO_BREW"
    return 1
  fi

  # 1. Install Obsidian (consent implied by entering this step). --adopt takes
  # over an Obsidian.app already in /Applications instead of erroring with
  # "It seems there is already an App at …" (see convenience.sh).
  log_step "brew install --cask --adopt obsidian…"
  brew list --cask obsidian &>/dev/null || brew install --cask --adopt obsidian || {
    log_fail "Obsidian install failed"
    return 1
  }
  log_done "Obsidian installed."

  # Prompts are embedded in `read -p` so readline knows their length and can't
  # backspace-erase past them (see _prompt_line).
  # macOS Bash 3.2 does not support read -i, so the prefix appears in the instructions.
  # By default, Readline completes the common prefix on the first Tab and lists matches on the second.
  # show-all-if-ambiguous displays matches immediately.
  # completion-ignore-case matches paths such as ~/documents and ~/Documents.
  # Enable Emacs mode before binding keys because noninteractive shells start with Readline disabled.
  # Use || true so a failed binding is harmless under set -euo pipefail.
  # menu-complete cycles through matches inline with Tab.
  # Shift+Tab (\e[Z) cycles backward.
  # Keep completion case-insensitive for common directory name variations.
  # Keep hidden names out of the cycle unless the user types a leading dot.
  set -o emacs 2>/dev/null || true
  bind '"\t": menu-complete' 2>/dev/null || true
  bind '"\e[Z": menu-complete-backward' 2>/dev/null || true
  bind 'set completion-ignore-case on' 2>/dev/null || true
  bind 'set match-hidden-files off' 2>/dev/null || true

  # 2. Register, edit or remove vaults. Nothing is saved until the user confirms.
  local vaults action
  vaults="$(_configured_wikis)"
  while :; do
    action=""
    if [ -n "$vaults" ]; then
      ui_menu "$L_OBS_MANAGE_TITLE" action \
        "$L_OBS_ADD" "$L_OBS_EDIT" "$L_OBS_REMOVE" "$L_OBS_DONE"
    else
      ui_menu "$L_OBS_MANAGE_TITLE" action "$L_OBS_ADD" "$L_OBS_DONE"
      [ "$action" != "1" ] || action=3
    fi
    case "$action" in
      0) _prompt_wiki_entry "$vaults" vaults ;;
      1) _prompt_wiki_edit "$vaults" vaults ;;
      2) _prompt_wiki_removal "$vaults" vaults ;;
      3) break ;;
      *)
        log_step "$L_OBS_CANCELLED"
        return 0
        ;;
    esac
  done

  # 3. Share one wiki workflow with each installed agent.
  _save_wikis "$vaults"
  if command -v claude &>/dev/null; then
    _sync_claude_wiki
  fi
  if command -v codex &>/dev/null; then
    _sync_codex_wiki
  fi

  # 4. Install default vault files such as schema.md when they are missing.
  local wiki_path
  while IFS= read -r wiki_path; do
    _install_wiki_defaults "$wiki_path"
  done < <(_available_wiki_paths)

  log_done "Obsidian + wiki tooling configured."

  # 5. obsidian-skills plugin guidance — printed AFTER ✔ as a follow-up hint,
  # using the same indented, icon-free style as the completion hints.
  printf "  %s\n" "$L_OBS_PLUGIN_HINT"
  printf "    /plugin marketplace add kepano/obsidian-skills\n"
  printf "    /plugin install obsidian@obsidian-skills\n"
}

# Read one line from the terminal into the variable named by $2, expanding a
# leading ~ and stripping the trailing slash for Unix convention consistency.
# \001\002 mark non-printing escape sequences (color codes) so readline
# accounts for visible width correctly.
_prompt_line() {
  local prompt=$'\001\033[33;1m\002'" $1"$'\001\033[0m\002' answer
  ui_show_cursor
  read -e -r -p "$prompt" answer < /dev/tty
  answer="${answer/#\~/$HOME}"
  printf -v "$2" '%s' "${answer%/}"
}

# Vault entries are tab-separated lines: name, vault path, project root.
# The project root may be empty; such a vault is used only when named.
_configured_wikis() {
  local config="${XDG_CONFIG_HOME:-$HOME/.config}/my-term/wikis" dir path
  # A saved list is authoritative even when empty, so removed vaults stay removed.
  if [ -f "$config" ]; then
    cat "$config"
    return
  fi
  for dir in "$HOME/.claude/my-wiki" "${CODEX_HOME:-$HOME/.codex}/my-wiki"; do
    if [ -s "$dir/wikis" ]; then
      cat "$dir/wikis"
      return
    fi
  done
  path="$(_legacy_wiki_path)"
  if [ -n "$path" ]; then
    printf '%s\t%s\t\n' "$(basename "$path")" "$path"
  fi
}

# Installations before multi-vault support stored a single vault path.
_legacy_wiki_path() {
  local dir path
  for dir in "${XDG_CONFIG_HOME:-$HOME/.config}/my-term" "$HOME/.claude/my-wiki" "${CODEX_HOME:-$HOME/.codex}/my-wiki"; do
    if [ -s "$dir/wiki-path" ]; then
      cat "$dir/wiki-path"
      return
    fi
    if [ -f "$dir/wk-trigger.sh" ]; then
      # Earlier installations embedded the selected path in the script.
      path="$(sed -nE 's/^WIKI_PATH="(.*)"$/\1/p' "$dir/wk-trigger.sh")"
      if [ -n "$path" ]; then
        printf '%s\n' "$path"
        return
      fi
    fi
  done
}

_available_wiki_paths() {
  local name path root
  while IFS=$'\t' read -r name path root; do
    if [ -d "$path" ]; then
      printf '%s\n' "$path"
    fi
  done < <(_configured_wikis)
}

# $1: entries, $2: name
_drop_wiki_entry() {
  local name rest
  while IFS=$'\t' read -r name rest; do
    if [ -n "$name" ] && [ "$name" != "$2" ]; then
      printf '%s\t%s\n' "$name" "$rest"
    fi
  done <<< "$1"
}

# $1: entries, $2: name, $3: vault path, $4: project root
_set_wiki_entry() {
  _drop_wiki_entry "$1" "$2"
  printf '%s\t%s\t%s\n' "$2" "$3" "$4"
}

# Terminal cells a string occupies, counting each multibyte character
# (Hangul, kana, kanji) as two cells.
_display_width() {
  local chars=${#1} LC_ALL=C
  echo $(( chars + (${#1} - chars) / 2 ))
}

_home_relative() {
  case "$1" in
    "$HOME"/*) printf '%s\n' "~${1#"$HOME"}" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

_rule() {
  local i
  for ((i=0; i<$1; i++)); do
    printf '─'
  done
}

# Registered vaults as aligned plain-text lines: header, rule, then one row per vault.
_wiki_table_lines() {
  local name path root width i name_width=0 path_width=0 root_width=0
  local -a names=("$L_OBS_COL_NAME") paths=("$L_OBS_COL_PATH") roots=("$L_OBS_COL_ROOT")
  while IFS=$'\t' read -r name path root; do
    if [ -n "$name" ]; then
      names+=("$name")
      paths+=("$(_home_relative "$path")")
      roots+=("$(_home_relative "${root:--}")")
    fi
  done <<< "$1"

  for ((i=0; i<${#names[@]}; i++)); do
    width=$(_display_width "${names[$i]}")
    [ "$width" -le "$name_width" ] || name_width=$width
    width=$(_display_width "${paths[$i]}")
    [ "$width" -le "$path_width" ] || path_width=$width
    width=$(_display_width "${roots[$i]}")
    [ "$width" -le "$root_width" ] || root_width=$width
  done

  for ((i=0; i<${#names[@]}; i++)); do
    printf '%s%*s   %s%*s   %s\n' \
      "${names[$i]}" "$(( name_width - $(_display_width "${names[$i]}") ))" "" \
      "${paths[$i]}" "$(( path_width - $(_display_width "${paths[$i]}") ))" "" \
      "${roots[$i]}"
    if [ "$i" -eq 0 ]; then
      printf '%s   %s   %s\n' "$(_rule "$name_width")" "$(_rule "$path_width")" "$(_rule "$root_width")"
    fi
  done
}

_wiki_table() {
  local line
  while IFS= read -r line; do
    printf '   %s%s%s\n' "$UI_DIM" "$line" "$UI_RESET"
  done < <(_wiki_table_lines "$1")
}

_wiki_name_at() {
  local name rest i=0
  while IFS=$'\t' read -r name rest; do
    [ -n "$name" ] || continue
    if [ "$i" -eq "$2" ]; then
      printf '%s\n' "$name"
      return
    fi
    i=$((i + 1))
  done <<< "$1"
}

# Menu whose rows are the vault table. Stores the selected vault's name in the
# variable named by $4, or nothing for back and cancel.
_pick_wiki() {
  local line picked="" i=0 header="" rule=""
  local -a rows=()
  while IFS= read -r line; do
    case "$i" in
      0) header=$line ;;
      1) rule=$line ;;
      *) rows+=("$line") ;;
    esac
    i=$((i + 1))
  done < <(_wiki_table_lines "$1")

  # Seven columns of indent match the "  ❯ 1) " prefix ui_menu puts before each row.
  UI_MENU_HEADER="       ${UI_DIM}${header}${UI_RESET}"$'\n'"       ${UI_DIM}${rule}${UI_RESET}" \
  UI_MENU_NOTE_BELOW=" ${UI_DIM}$3${UI_RESET}" \
    ui_menu "$2" picked "${rows[@]}" "$L_UPDATE_BACK"
  printf -v "$4" '%s' "$(_wiki_name_at "$1" "$picked")"
}

# Ask for one vault and store the updated entries in the variable named by $2.
# $3 names the vault to edit; without it the name is asked for, and reusing a
# registered name replaces that vault. Cancel or an empty answer changes nothing.
_prompt_wiki_entry() {
  local entries="$1" name="${3:-}" storage="" wiki_path root
  if [ -z "$name" ]; then
    ui_clear_screen
    lang_obs_name_help
    if [ -n "$entries" ]; then
      { _wiki_table "$entries"; echo; } > /dev/tty
    fi
    _prompt_line "$L_OBS_NAME_LABEL" name
    [ -n "$name" ] || return 0
  fi

  ui_menu "$L_OBS_STORAGE_TITLE" storage \
    "$L_OBS_STORAGE_LOCAL" \
    "iCloud Drive" \
    "Git"
  [ "$storage" != "255" ] || return 0

  ui_clear_screen
  lang_obs_wikipath_help "$storage"
  _prompt_line "$L_OBS_WIKIPATH_LABEL" wiki_path
  [ -n "$wiki_path" ] || return 0
  if [ ! -d "$wiki_path" ]; then
    mkdir -p "$wiki_path" || { log_fail "Failed to create $wiki_path"; return 1; }
  fi

  ui_clear_screen
  lang_obs_root_help "$name"
  _prompt_line "$L_OBS_ROOT_LABEL" root

  printf -v "$2" '%s' "$(_set_wiki_entry "$entries" "$name" "$wiki_path" "$root")"
}

_prompt_wiki_edit() {
  local entries="$1" name
  _pick_wiki "$entries" "$L_OBS_EDIT" "$L_OBS_EDIT_NOTE" name
  if [ -n "$name" ]; then
    _prompt_wiki_entry "$entries" "$2" "$name"
  fi
}

# Unregister one vault and store the updated entries in the variable named by $2.
# The vault directory and its notes stay on disk.
_prompt_wiki_removal() {
  local entries="$1" name
  _pick_wiki "$entries" "$L_OBS_REMOVE_TITLE" "$L_OBS_REMOVE_NOTE" name
  if [ -n "$name" ]; then
    printf -v "$2" '%s' "$(_drop_wiki_entry "$entries" "$name")"
  fi
}

_save_wikis() (
  local dir="${XDG_CONFIG_HOME:-$HOME/.config}/my-term" tmp
  umask 077
  mkdir -p "$dir"
  tmp="$(mktemp "$dir/.wikis.XXXXXX")"
  trap 'rm -f "$tmp"' EXIT
  printf '%s\n' "$1" > "$tmp"
  mv -f "$tmp" "$dir/wikis"
  rm -f "$dir/wiki-path"
)

_update_agent_wiki() {
  if [ -n "$(_available_wiki_paths)" ]; then
    "$1"
  fi
}

_sync_claude_wiki() {
  _sync_wiki_files "$HOME/.claude/my-wiki"
  _setup_wiki_hook
  _sync_or_delete_wk_skill "$HOME/.claude/my-wiki" "$HOME/.claude/skills/wk"
}

_sync_wiki_files() (
  local dest="$1" vaults
  umask 077
  vaults="$(_configured_wikis)"

  if [ -L "$dest" ]; then
    log_fail "Cannot update symlinked wiki directory: $dest"
    return 1
  fi

  mkdir -p "$dest"
  chmod 700 "$dest"
  local tmp
  tmp="$(mktemp -d "$dest/.sync.XXXXXX")"
  trap 'rm -f "$tmp/wikis" "$tmp/wk-directive.md" "$tmp/wk-trigger.sh"; rmdir "$tmp"' EXIT
  printf '%s\n' "$vaults" > "$tmp/wikis"
  sed "s|{{RESPONSE_LANG}}|$(lang_response_name)|g" "$SCRIPT_DIR/my-ai/wiki/wk-directive.md" \
    > "$tmp/wk-directive.md"
  cp "$SCRIPT_DIR/my-ai/wiki/wk-trigger.sh" "$tmp/wk-trigger.sh"
  chmod 700 "$tmp/wk-trigger.sh"
  mv -f "$tmp/wikis" "$tmp/wk-directive.md" "$tmp/wk-trigger.sh" "$dest/"
  rm -f "$dest/wiki-path"
)

_has_wk_skill() {
  [ ! -L "$1" ] && [ ! -L "$1/SKILL.md" ] &&
    grep -qxF '<!-- managed by my-term -->' "$1/SKILL.md" 2>/dev/null
}

_sync_wk_skill() (
  local wiki_dir="$1" dest="$2" tmp
  if [ -L "$dest" ] || { { [ -e "$dest/SKILL.md" ] || [ -L "$dest/SKILL.md" ]; } && ! _has_wk_skill "$dest"; }; then
    log_step "Keeping existing wk skill: $dest"
    return 0
  fi

  umask 077
  mkdir -p "$dest"
  tmp="$(mktemp "$dest/.skill.XXXXXX")"
  trap 'rm -f "$tmp"' EXIT
  cat "$SCRIPT_DIR/my-ai/wiki/wk/SKILL.md" > "$tmp"
  printf '\n' >> "$tmp"
  /bin/bash "$wiki_dir/wk-trigger.sh" --instructions >> "$tmp"
  mv -f "$tmp" "$dest/SKILL.md"
)

# The skill embeds the vault list, so it cannot exist without a usable vault.
_sync_or_delete_wk_skill() {
  if [ -n "$(_available_wiki_paths)" ]; then
    _sync_wk_skill "$1" "$2"
  else
    _delete_wk_skill "$2"
  fi
}

_delete_wk_skill() {
  local dest="$1"
  if _has_wk_skill "$dest"; then
    rm -f "$dest/SKILL.md"
    rmdir "$dest" 2>/dev/null || true
  fi
}

# Install default vault files such as schema.md when they are missing.
# Keep existing vault files to preserve user edits.
# Used on initial installation and on Update to restore missing defaults.
#
# $1: wiki_path
# Replace these placeholders:
#   {{WIKI_NAME}}    → basename of wiki_path
#   {{INSTALL_DATE}} — current date (YYYY-MM-DD)
_install_wiki_defaults() {
  local wiki_path="${1:-}"

  if [ -z "$wiki_path" ]; then
    log_fail "_install_wiki_defaults called without wiki_path argument"
    return 1
  fi
  if [ ! -d "$wiki_path" ]; then
    log_fail "wiki path does not exist: $wiki_path"
    return 1
  fi

  local wiki_dir="$SCRIPT_DIR/my-ai/wiki"
  if [ ! -d "$wiki_dir" ]; then
    return 0
  fi

  local wiki_name install_date
  wiki_name=$(basename "$wiki_path")
  install_date=$(date +%Y-%m-%d)

  # The installer deploys wk-* through _sync_wiki_files.
  # This step copies the remaining default files into the vault.
  local _lang_name; _lang_name="$(lang_response_name)"
  local src dst base escaped_name
  escaped_name="$(printf '%s' "$wiki_name" | sed 's/[\\&|]/\\&/g')"
  for src in "$wiki_dir"/*; do
    [ -f "$src" ] || continue
    base=$(basename "$src")
    case "$base" in
      wk-*) continue ;;                 # Skip the files deployed with the hook.
    esac
    # Keep any existing vault file, such as a customized schema.md.
    dst="$wiki_path/$base"
    if [ -e "$dst" ]; then
      log_step "wiki default exists, keep user copy: $base"
      continue
    fi
    sed -e "s|{{WIKI_NAME}}|${escaped_name}|g" \
        -e "s|{{INSTALL_DATE}}|${install_date}|g" \
        -e "s|{{RESPONSE_LANG}}|${_lang_name}|g" \
        "$src" > "$dst"
    log_done "installed wiki default: $base"
  done
}

# Add @wk UserPromptSubmit hook to ~/.claude/settings.json if not present.
# Idempotent — checks for existing matcher before adding.
_setup_wiki_hook() {
  local SETTINGS="$HOME/.claude/settings.json"
  if [ ! -f "$SETTINGS" ]; then
    log_step "skip @wk hook — ~/.claude/settings.json not found (install Claude Code first)."
    return 0
  fi

  if jq -e '.hooks.UserPromptSubmit[]? | select(.matcher == "@wk")' "$SETTINGS" >/dev/null 2>&1; then
    log_step "@wk hook already registered."
    return 0
  fi

  local _old_umask
  _old_umask=$(umask)
  umask 077
  local hook_tmp
  hook_tmp=$(mktemp)
  if jq '.hooks.UserPromptSubmit //= [] | .hooks.UserPromptSubmit += [{
    "matcher": "@wk",
    "hooks": [{
      "type": "command",
      "command": "bash $HOME/.claude/my-wiki/wk-trigger.sh"
    }]
  }]' "$SETTINGS" > "$hook_tmp"; then
    mv "$hook_tmp" "$SETTINGS"
    log_done "@wk hook registered in settings.json."
  else
    rm -f "$hook_tmp"
    log_fail "Failed to register @wk hook (jq error)"
  fi
  umask "$_old_umask"
}
