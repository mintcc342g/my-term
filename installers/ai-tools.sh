#!/bin/bash
# installers/ai-tools.sh — AI coding agents, Herdr, and Obsidian
# source'd by install.sh

_sync_herdr_config() {
  local config="${HERDR_CONFIG_PATH:-${XDG_CONFIG_HOME:-$HOME/.config}/herdr/config.toml}"
  local themed status=0

  themed=$(mktemp) || return 1
  if ! herdr_config_with_theme "$SCRIPT_DIR/app-configs/herdr/config.toml" "$(theme_active_id)" > "$themed" ||
     ! HERDR_CONFIG_PATH="$themed" herdr config check ||
     ! _install_app_config "$themed" "$config"; then
    status=1
  fi
  rm -f "$themed"
  if [ "$status" -ne 0 ]; then
    log_fail "Could not update Herdr config: $config"
    return 1
  fi
  log_done "Herdr config synced."
}

_herdr_config_issues() {
  HERDR_CONFIG_PATH="$1" herdr config check 2>&1 || true
}

# Rewrites the theme of the installed config, without the backup a full sync makes.
_apply_herdr_theme() {
  command -v herdr &>/dev/null || return 0
  local config="${HERDR_CONFIG_PATH:-${XDG_CONFIG_HOME:-$HOME/.config}/herdr/config.toml}" staged
  if [ -f "$config" ]; then
    staged=$(mktemp) || return 1
    # A config that names its theme in another form (theme.name = …) would end up naming it
    # twice, which Herdr rejects. Compared with the config as it was, so that an issue it
    # already had does not block the theme.
    if ! herdr_config_with_theme "$config" "$1" > "$staged"; then
      rm -f "$staged"
      return 1
    fi
    if [ "$(_herdr_config_issues "$staged")" != "$(_herdr_config_issues "$config")" ]; then
      rm -f "$staged"
      log_fail "Herdr would not accept $config with the theme in it, so it was left as it was."
      return 1
    fi
    replace_file_contents "$staged" "$config" || return 1
  else
    _sync_herdr_config || return 1
  fi
  # Fails when no Herdr server is running, and then there is nothing to reload.
  herdr server reload-config >/dev/null 2>&1 || true
}

# @co used to call Codex through `codex mcp-server`, which Codex CLI 0.154.0
# removed. It now runs `codex exec` via my-collab/codex-exec.sh, which also
# refreshes the HUD usage cache, so drop the MCP entry and the PostToolUse hook
# that refreshed usage after each MCP call.
_remove_legacy_codex_mcp() {
  _delete_claude_json_codex

  local SETTINGS="$HOME/.claude/settings.json"
  [ -f "$SETTINGS" ] || return 0
  jq -e '.hooks.PostToolUse[]? | select(.matcher == "mcp__codex__codex")' \
    "$SETTINGS" >/dev/null 2>&1 || return 0

  if json_edit "$SETTINGS" '
    .hooks.PostToolUse |= (
      map(if .matcher == "mcp__codex__codex"
          then .hooks |= map(select((.command // "") | test("my-hud/refresh-codex-usage\\.sh") | not))
          else . end)
      | map(select((.hooks // []) | length > 0))
    )
    | if (.hooks.PostToolUse | length) == 0 then del(.hooks.PostToolUse) else . end
  '; then
    log_done "settings.json: legacy codex MCP usage hook removed."
  else
    log_fail "settings.json jq failed — left unchanged."
  fi
}

install_ai_tools() {
  if ! command -v brew &>/dev/null; then
    ui_log_skipping_dep "$L_AI_MENU_TITLE" Homebrew
    return 0
  fi

  local choice="" claude_configured=false
  local -a UI_CHECKLIST_CATEGORIES=(
    "$L_AI_AGENTS_CATEGORY" "$L_AI_MULTIPLEXERS_CATEGORY" "$L_AI_KNOWLEDGE_CATEGORY"
  )
  local -a UI_CHECKLIST_LABELS=(
    "$(printf '%-16s %s' 'Claude Code' CLI)"
    "$(printf '%-16s %s' Claude "$L_AI_DESKTOP_APP")"
    "$(printf '%-16s %s' Codex CLI)"
    "$(printf '%-16s %s' ChatGPT "$L_AI_DESKTOP_APP")"
    "$(printf '%-16s %s' OpenCode CLI)"
    "Herdr" "Obsidian"
  )
  local -a UI_CHECKLIST_GROUPS=(0 0 0 0 0 1 2) UI_CHECKLIST_SELECTED=()

  ui_checklist "$L_AI_MENU_TITLE" choice
  echo
  if [ "$choice" = install ]; then
    if [ "${UI_CHECKLIST_SELECTED[0]}" -eq 1 ]; then
      _install_claude_code claude_configured
    fi
    if [ "${UI_CHECKLIST_SELECTED[1]}" -eq 1 ]; then
      log_step "brew install --cask claude…"
      if brew list --cask claude &>/dev/null || brew install --cask --adopt claude; then
        log_done "Claude Desktop ready."
      else
        log_fail "Claude Desktop install failed"
      fi
    fi
    if [ "${UI_CHECKLIST_SELECTED[2]}" -eq 1 ]; then
      log_step "brew install codex…"
      if brew install codex; then
        log_done "codex installed."
        _setup_ai_alias Codex codex cdx
        _sync_codex_files
        _update_agent_wiki _sync_codex_wiki
      else
        log_fail "codex install failed"
      fi
    fi
    if [ "$claude_configured" = true ]; then
      _remove_legacy_codex_mcp
    fi
    if [ "${UI_CHECKLIST_SELECTED[3]}" -eq 1 ]; then
      log_step "brew install --cask chatgpt…"
      if brew list --cask chatgpt &>/dev/null || brew install --cask --adopt chatgpt; then
        log_done "ChatGPT Desktop ready."
      else
        log_fail "ChatGPT Desktop install failed"
      fi
    fi
    if [ "${UI_CHECKLIST_SELECTED[4]}" -eq 1 ]; then
      log_step "brew install opencode…"
      if brew install opencode; then
        log_done "opencode installed."
      else
        log_fail "opencode install failed"
      fi
    fi
    if [ "${UI_CHECKLIST_SELECTED[5]}" -eq 1 ]; then
      log_step "brew install herdr…"
      if brew install herdr; then
        log_done "herdr installed."
        _sync_herdr_config || true
        _setup_ai_alias Herdr herdr hd
      else
        log_fail "herdr install failed"
      fi
    fi
    if [ "${UI_CHECKLIST_SELECTED[6]}" -eq 1 ]; then
      install_obsidian
    fi
    sleep "$UI_SKIP_PAUSE"
  else
    ui_log_skipped "$L_AI_MENU_TITLE"
  fi
}

_install_claude_code() {
  local result_var="$1" method=""
  ui_menu "$L_AI_METHOD_TITLE" method \
    "$L_AI_METHOD_STABLE" \
    "$L_AI_METHOD_LATEST"

  case "$method" in
    0)
      log_step "brew install claude-code (stable)…"
      brew list --cask claude-code &>/dev/null || brew install --cask claude-code || { log_fail "claude-code install failed"; return 0; }
      log_done "claude-code ready (stable)."
      ;;
    1)
      log_step "brew install claude-code@latest…"
      brew list --cask claude-code@latest &>/dev/null || brew install --cask claude-code@latest || { log_fail "claude-code@latest install failed"; return 0; }
      log_done "claude-code ready (@latest)."
      ;;
    255)
      return 0
      ;;
  esac

  _setup_ai_alias Claude claude cld

  # Claude settings (memory, CLAUDE.md, settings.json, hooks, collab).
  # Korean-default instruction blocks (response style) are installed inside
  # _sync_claude_files, so they apply on both install and Update.
  _sync_claude_files
  _update_agent_wiki _sync_claude_wiki

  # Per-language PostToolUse hooks (e.g. gofmt). Fresh-install only —
  # Update no longer touches user-defined hooks.
  _setup_language_hooks

  # HUD install offer
  local hud_choice=""
  ui_menu "$L_AI_HUD_TITLE" hud_choice \
    "$L_YES" \
    "$L_NO_SKIP"

  case "$hud_choice" in
    0) _install_hud
       _offer_hud_icon_font ;;
    *) log_step "skipping HUD install." ;;
  esac
  printf -v "$result_var" '%s' true
}

_setup_ai_alias() {
  local tool_name="$1" command_name="$2" default_alias="$3"
  local header prompt alias_name
  printf -v header "$L_AI_ALIAS_HEADER" "$tool_name"
  printf -v prompt "$L_AI_ALIAS_PROMPT" "$command_name" "$default_alias"

  ui_clear_screen
  {
    printf '%s %s%s\n' "$UI_BLUE_BOLD" "$header" "$UI_RESET"
    printf ' ─────────────────────\n'
    printf ' %s%s%s\n\n' "$UI_DIM" "$prompt" "$UI_RESET"
    printf ' %s%s%s' "$UI_YELLOW_BOLD" "$L_AI_ALIAS_LABEL" "$UI_RESET"
  } > /dev/tty
  ui_show_cursor
  read -r alias_name < /dev/tty
  alias_name="${alias_name:-$default_alias}"

  if [[ ! "$alias_name" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
    local message
    printf -v message "$L_AI_INVALID_ALIAS" "$default_alias"
    log_fail "$message"
    alias_name="$default_alias"
  fi

  local ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
  rc_upsert_block "$ZSHRC" "${command_name}-alias" "alias ${alias_name}=\"${command_name}\""
  export ZSHRC_MODIFIED=true
  log_done "alias '${alias_name}=${command_name}' added."
}

# Claude Code scans ~/.claude/agents recursively, so my-term keeps its
# subagents in a subdirectory it owns and never touches the user's own.
# Recreated on every sync so an agent dropped from the repo stops loading.
_sync_claude_agents() {
  local agents="$HOME/.claude/agents" dest="$HOME/.claude/agents/my-term"
  local -a definitions=("$SCRIPT_DIR/my-claude/agents/"*.md)
  # Subagents are optional, so a symlink skips them instead of stopping the
  # hook and settings sync that follows.
  if [ -L "$agents" ] || [ -L "$dest" ]; then
    log_fail "symlink at $agents or $dest — skipping subagents."
    return 0
  fi
  rm -rf "$dest"
  if [ ! -e "${definitions[0]}" ]; then
    log_step "no subagent definitions in the repo — none deployed."
    return 0
  fi
  mkdir -p "$dest"
  chmod 700 "$dest"
  cp -f "${definitions[@]}" "$dest/"
}

_sync_claude_files() {
  log_step "configure claude settings…"
  local _old_umask
  _old_umask=$(umask)
  umask 077

  # Verify target paths are not symlinks (prevent symlink attacks)
  local _tgt
  for _tgt in "$HOME/.claude" "$HOME/.claude/memory" "$HOME/.claude/my-hooks" "$HOME/.claude/my-collab"; do
    if [[ -L "$_tgt" ]]; then
      log_fail "symlink detected at $_tgt — aborting for safety."
      umask "$_old_umask"
      return 1
    fi
  done

  # memory: ensure dir + perms only. Memory files are user-private; never
  # copy from the repo (would overwrite each user's accumulated memory).
  mkdir -p "$HOME/.claude/memory"
  chmod 700 "$HOME/.claude/memory"

  # Legacy master MYTERM block cleanup — one-shot migration after the master
  # mechanism was removed. Can be deleted once all users have run Update at
  # least once.
  local _claude_md="$HOME/.claude/CLAUDE.md"
  local _legacy_begin='<!-- MYTERM:BEGIN -->' _legacy_end='<!-- MYTERM:END -->'
  if [ "$(markers_state "$_claude_md" "$_legacy_begin" "$_legacy_end")" = "paired" ]; then
    remove_block "$_claude_md" "$_legacy_begin" "$_legacy_end"
    log_done "legacy MYTERM block removed from $_claude_md"
  fi

  # CLAUDE.md managed blocks: refresh existing ones from repo source, then
  # auto-install the default blocks (response style per install language +
  # shared code style). Both are no-ops when nothing applies, so this is safe
  # on install + Update.
  _sync_agent_instructions "$_claude_md"

  mkdir -p "$HOME/.claude/my-hooks"
  chmod 700 "$HOME/.claude/my-hooks"
  cp -f "$SCRIPT_DIR/my-claude/hooks/"* "$HOME/.claude/my-hooks/"
  perm_install_command_hook "$HOME/.claude/my-hooks" \
    || log_fail "Could not install the command-blocking hook."
  chmod +x "$HOME/.claude/my-hooks/"*.sh

  # collab — agents config + hook script (verbatim) + the directive with its
  # response language ({{RESPONSE_LANG}}) baked in for the install language, so
  # the @co flow runs end to end in that language (no translation round-trip).
  mkdir -p "$HOME/.claude/my-collab"
  chmod 700 "$HOME/.claude/my-collab"
  local _lang_name; _lang_name="$(lang_response_name)"
  cp -f "$SCRIPT_DIR/my-claude/collab/co-agents.json" \
        "$SCRIPT_DIR/my-claude/collab/codex-collab.sh" \
        "$SCRIPT_DIR/my-claude/collab/codex-exec.sh" "$HOME/.claude/my-collab/"
  sed "s|{{RESPONSE_LANG}}|${_lang_name}|g" "$SCRIPT_DIR/my-claude/collab/co-directive.md" \
    > "$HOME/.claude/my-collab/co-directive.md"
  chmod +x "$HOME/.claude/my-collab/"*.sh
  chmod 600 "$HOME/.claude/my-collab/co-agents.json"
  chmod 600 "$HOME/.claude/my-collab/co-directive.md"

  _sync_claude_agents

  local settings_merged=true
  _merge_claude_settings || settings_merged=false

  umask "$_old_umask"
  if [ "$settings_merged" = true ]; then
    log_done "claude settings configured."
  else
    log_fail "claude files synced, but settings.json was not fully updated. See the details above."
  fi
}

# Merge my-term's defaults into ~/.claude/settings.json, one top-level key at a
# time. statusLine is left to the HUD installer. Returns 1 when any key could
# not be merged; every failed step leaves the file as it was.
_merge_claude_settings() {
  local SETTINGS="$HOME/.claude/settings.json"
  local proj_settings="$SCRIPT_DIR/my-claude/settings/settings.json"
  local merged=0

  if [ ! -f "$SETTINGS" ]; then
    printf "%s\n" "{}" > "$SETTINGS"
  fi
  chmod 600 "$SETTINGS"
  if ! jq -e 'type == "object"' "$SETTINGS" >/dev/null 2>&1; then
    log_fail "$SETTINGS is not a valid JSON object — left unchanged. Fix it and run Update."
    return 1
  fi

  # permissions.deny: replace the rules my-term rendered last time with the
  # current render, and keep every rule the user added themselves.
  local deny_rules previous_rules
  local managed_deny="$HOME/.claude/my-hooks/managed-deny.json"
  if ! deny_rules="$(perm_claude_deny)"; then
    log_fail "Could not render the shared deny list — permissions.deny left unchanged."
    merged=1
  else
    previous_rules="$(jq -ce 'arrays' "$managed_deny" 2>/dev/null)" || previous_rules='[]'
    if json_edit "$SETTINGS" --argjson proj "$deny_rules" --argjson previous "$previous_rules" \
      '.permissions.deny = (((.permissions.deny // []) - $previous) + $proj | unique)'; then
      printf '%s\n' "$deny_rules" > "$managed_deny"
    else
      log_fail "Could not merge the shared deny list — permissions.deny left unchanged."
      merged=1
    fi
  fi

  if jq -e '.hooks' "$proj_settings" >/dev/null 2>&1; then
    # Legacy my-hud/ paths that moved to my-hooks/ or my-collab/.
    json_edit "$SETTINGS" '
      def rewrite:
        if type == "string" then
          gsub("my-hud/init-env-bg\\.sh"; "my-hooks/init-env-bg.sh") |
          gsub("my-hud/init-env\\.sh"; "my-hooks/init-env.sh") |
          gsub("my-hud/codex-collab\\.sh"; "my-collab/codex-collab.sh")
        elif type == "object" then with_entries(.value |= rewrite)
        elif type == "array" then map(rewrite)
        else . end;
      .hooks |= rewrite
    ' || { log_fail "Could not rewrite legacy hook paths in settings.json."; merged=1; }

    # The gofmt hook used to read a $TOOL_INPUT variable that Claude Code never
    # sets; hook input arrives as JSON on stdin.
    json_edit "$SETTINGS" --arg cmd "$(_gofmt_hook_command)" '
      (.hooks.PostToolUse[]?.hooks[]?
        | select((.command // "") | test("^echo \"\\$TOOL_INPUT\" .*gofmt")) | .command) = $cmd
    ' || { log_fail "Could not update the gofmt hook in settings.json."; merged=1; }

    # Add-only merge: add missing categories, groups and commands; never change
    # or remove what is already there. A group whose matcher the user already
    # has receives only the commands missing from that event.
    json_edit "$SETTINGS" --slurpfile defaults "$proj_settings" '
      $defaults[0] as $proj |
      reduce (($proj.hooks // {}) | keys[]) as $cat (
        .;
        if (.hooks[$cat] // null) == null then
          .hooks[$cat] = $proj.hooks[$cat]
        else
          reduce ($proj.hooks[$cat][]?) as $pg (
            .;
            ($pg.matcher // "") as $m |
            ([.hooks[$cat][]? | .matcher // ""] | index($m)) as $existing |
            if $existing != null then
              [.hooks[$cat][]?.hooks[]?.command] as $installed |
              .hooks[$cat][$existing].hooks += [
                $pg.hooks[]? | select(.command as $cmd | $installed | index($cmd) | not)
              ]
            else
              .hooks[$cat] += [$pg]
            end
          )
        end
      )
    ' || { log_fail "Could not merge my-term hooks into settings.json."; merged=1; }
  fi

  # respondToBashCommands: add-only, so a value the user set wins.
  if jq -e 'has("respondToBashCommands")' "$proj_settings" >/dev/null 2>&1; then
    json_edit "$SETTINGS" --slurpfile p "$proj_settings" \
      '.respondToBashCommands //= $p[0].respondToBashCommands' \
      || { log_fail "Could not set respondToBashCommands in settings.json."; merged=1; }
  fi

  return "$merged"
}

_sync_agent_instructions() {
  local dst="$1"
  md_refresh_optional_blocks "$dst"
  _install_default_instructions "$dst"
}

# Add the shared instruction blocks to CLAUDE.md or AGENTS.md.
# File naming decides language handling:
#   <name>.md         — shared block, installed for every language (e.g. code-style)
#   <name>.<lang>.md  — language variant; only the one matching the install
#                       language is installed (e.g. response-style.ko.md)
# Either way the destination block is named <name> (suffix stripped), so the
# marker stays stable across languages and matches already-deployed blocks.
#
# Each block becomes a MYTERM:OPTIONAL:<name>:BEGIN/END pair so that Update
# (md_refresh_optional_blocks) keeps it in sync with the repo source.
_install_default_instructions() {
  local dst="$1"
  local src_dir="$SCRIPT_DIR/my-ai/instructions"
  [ -d "$src_dir" ] || return 0

  local lang="${MYTERM_LANG:-en}"
  local f
  for f in "$src_dir"/*.md; do
    [ -f "$f" ] || continue
    local base suffix name begin end
    base=$(basename "$f" .md)
    # A trailing .en/.ko/.ja marks a language variant; install only the matching
    # one. Anything else is a shared block installed for every language.
    suffix="${base##*.}"
    if lang_is_known "$suffix"; then
      [ "$suffix" = "$lang" ] || continue
      name="${base%.*}"
    else
      name="$base"
    fi
    begin="<!-- MYTERM:OPTIONAL:${name}:BEGIN -->"
    end="<!-- MYTERM:OPTIONAL:${name}:END -->"

    # Existing blocks were refreshed from the same source before this step.
    if [ -f "$dst" ] && grep -qF "$begin" "$dst"; then
      continue
    fi

    mkdir -p "$(dirname "$dst")"
    [ -f "$dst" ] || { : > "$dst"; chmod 600 "$dst"; }
    # Append with a leading blank line for readability.
    {
      printf '\n%s\n' "$begin"
      cat "$f"
      printf '%s\n' "$end"
    } >> "$dst"
    log_done "added instruction: ${name}"
  done
}

# The PostToolUse command that formats an edited Go file. Claude Code passes
# the hook its input as JSON on stdin.
_gofmt_hook_command() {
  printf '%s' 'jq -r '"'"'.tool_input.file_path // empty'"'"' | while IFS= read -r f; do if [[ "$f" == *.go ]]; then gofmt -w -- "$f"; fi; done'
}

# Add PostToolUse hooks for languages detected in PATH. Idempotent — never
# touches existing hooks. Called from fresh-install path only (not Update).
_setup_language_hooks() {
  local SETTINGS="$HOME/.claude/settings.json"
  [ -f "$SETTINGS" ] || return 0

  # Go (gofmt) — only add if Go is installed and the hook isn't there yet
  if command -v go &>/dev/null || command -v gofmt &>/dev/null; then
    if ! grep -q 'gofmt' "$SETTINGS" 2>/dev/null; then
      local gofmt_choice=""
      ui_menu "$L_AI_GOFMT_TITLE" gofmt_choice \
        "$L_YES" \
        "$L_NO_SKIP"
      if [ "$gofmt_choice" = "0" ]; then
        if json_edit "$SETTINGS" --arg gofmtCmd "$(_gofmt_hook_command)" \
          '.hooks.PostToolUse += [{"matcher": "Write|Edit", "hooks": [{"type": "command", "command": $gofmtCmd}]}]'; then
          log_done "Added gofmt hook to Claude settings."
        else
          log_fail "Failed to add gofmt hook (jq error)"
        fi
      fi
    fi
  fi

  # Future languages (Java, Python, etc.) — add branches here.
}

# One-time cleanup of pre-modular HUD layout. Idempotent — does nothing if
# already on the modular layout. Removes only files that the modular layout
# doesn't ship (powerline-statusline.sh, *.pl); other files are overwritten
# by _sync_hud_files. Also drops the config keys of the removed classic
# layout. Run before _sync_hud_files in install/update flows.
_migrate_legacy_hud() {
  local dest="$HOME/.claude/my-hud"
  if [ -f "$dest/powerline-statusline.sh" ] && [ ! -f "$dest/configure.sh" ]; then
    log_step "migrating HUD from legacy powerline layout…"
    rm -f "$dest/powerline-statusline.sh"
    rm -f "$dest/"*.pl 2>/dev/null || true
    log_done "Legacy HUD files removed."
  fi

  local cfg="$dest/config.json"
  if [ -f "$cfg" ] && jq -e 'has("layout") or has("outer_width") or has("bar_width")' "$cfg" >/dev/null 2>&1; then
    json_edit "$cfg" 'del(.layout, .outer_width, .bar_width)' \
      || log_fail "Could not remove the classic layout settings from $cfg"
  fi
}

# Mirror *.sh from src→dst: copy/overwrite the files the repo ships, and prune
# ones it no longer does (renamed/removed). Stops stale themes from lingering
# and defeating statusline's "missing theme → default" fallback. Nothing is
# hardcoded — the repo dir is the source of truth.
_mirror_sh() {
  local src="$1" dst="$2" f base
  mkdir -p "$dst"
  for f in "$dst"/*.sh; do
    [ -e "$f" ] || continue
    base="$(basename "$f")"
    [ -f "$src/$base" ] || rm -f "$f"
  done
  cp -f "$src"/*.sh "$dst"/
}

# Sync HUD scripts/themes/lib without launching the configure UI.
# Scripts and themes are mirrored (prune orphans); lib is pure cp.
# Legacy layout cleanup lives in _migrate_legacy_hud. Shared by _install_hud
# and update_ai_tools.
_sync_hud_files() {
  log_step "syncing HUD files…"

  mkdir -p "$HOME/.claude/my-hud/themes" "$HOME/.claude/my-hud/lib"
  chmod 700 "$HOME/.claude" "$HOME/.claude/my-hud"
  _mirror_sh "$SCRIPT_DIR/my-claude/hud" "$HOME/.claude/my-hud"
  chmod +x "$HOME/.claude/my-hud/"*.sh
  _mirror_sh "$SCRIPT_DIR/my-claude/hud/themes" "$HOME/.claude/my-hud/themes"
  # The theme list moved to the repo's themes/themes.json, and the HUD no longer reads a copy.
  rm -f "$HOME/.claude/my-hud/themes/themes.json"
  cp -f "$SCRIPT_DIR/lib/ui.sh" "$HOME/.claude/my-hud/lib/"
  # lang catalog — ui.sh bootstraps i18n from lib/lang next to it, so the
  # deployed copy needs it too (keeps HUD configure.sh working standalone).
  mkdir -p "$HOME/.claude/my-hud/lib/lang"
  cp -f "$SCRIPT_DIR/lib/lang/"*.sh "$HOME/.claude/my-hud/lib/lang/"

  # config.json — only copy if not exists (preserve user settings)
  if [ ! -f "$HOME/.claude/my-hud/config.json" ]; then
    cp -f "$SCRIPT_DIR/my-claude/hud/config.json" "$HOME/.claude/my-hud/config.json"
  fi

  local cfg="$HOME/.claude/my-hud/config.json"

  local saved_theme
  saved_theme=$(theme_saved_id)
  if [ -n "$saved_theme" ]; then
    theme_set_hud "$saved_theme" || log_fail "Could not set the HUD theme in $cfg"
  fi

  # Heal a stale theme: if config.theme points at a theme the repo no longer
  # ships (renamed/removed), reset it to the repo's own default. The default is
  # read from the repo config, and a valid selection is left untouched.
  local cur def
  cur=$(jq -r '.theme // empty' "$cfg")
  if [ -n "$cur" ] && [ ! -f "$HOME/.claude/my-hud/themes/$cur.sh" ]; then
    def=$(jq -r '.theme' "$SCRIPT_DIR/my-claude/hud/config.json")
    if json_edit "$cfg" --arg t "$def" '.theme = $t'; then
      log_step "theme '$cur' no longer exists → reset to '$def'"
    else
      log_fail "Could not reset the missing HUD theme '$cur' in $cfg"
    fi
  fi

  # statusLine comes from the source settings so its value lives in one place.
  local SETTINGS="$HOME/.claude/settings.json"
  local proj_settings="$SCRIPT_DIR/my-claude/settings/settings.json"
  if [ -f "$SETTINGS" ]; then
    json_edit "$SETTINGS" --slurpfile p "$proj_settings" \
      'if ($p[0].statusLine // null) != null then .statusLine = $p[0].statusLine else . end' \
      || log_fail "Could not point statusLine at the HUD in $SETTINGS"
  fi

  log_done "HUD files synced."
}

_hud_icon_font_missing() {
  _ghostty_installed && ! _ghostty_icon_font_installed
}

# Asked as its own step after the HUD install. A declined or failed font install leaves the HUD
# usable with small icons, so neither stops the installer.
_offer_hud_icon_font() {
  _hud_icon_font_missing || return 0
  local font_choice=""
  UI_MENU_NOTE="$L_AI_HUD_FONT_NOTE" ui_menu "$L_AI_HUD_FONT_TITLE" font_choice \
    "$L_YES" \
    "$L_NO_SKIP"
  case "$font_choice" in
    0) _install_ghostty_icon_font || true ;;
    *) log_step "skipping the HUD icon font." ;;
  esac
}

_install_hud() {
  log_step "install HUD statusline…"
  _migrate_legacy_hud
  _sync_hud_files
  log_step "configure HUD…"
  MYTERM_LANG="${MYTERM_LANG:-en}" bash "$HOME/.claude/my-hud/configure.sh"
}

# Pull the latest CLI and HUD config from this repo. No brew/alias
# prompts, no interactive HUD configure — just file sync. Idempotent.
update_ai_tools() {
  log_start "Updating AI tools config from this repo…"
  local wiki_paths
  wiki_paths="$(_available_wiki_paths)"

  if command -v claude &>/dev/null; then
    _sync_claude_files
    _remove_legacy_codex_mcp
    if [ -n "$wiki_paths" ]; then
      _sync_claude_wiki
    fi
    if [ -f "$HOME/.claude/my-hud/configure.sh" ] \
       || [ -f "$HOME/.claude/my-hud/statusline.sh" ] \
       || [ -f "$HOME/.claude/my-hud/powerline-statusline.sh" ]; then
      _migrate_legacy_hud
      _sync_hud_files
      # Update installs nothing the user was not asked about, so it only points at the font.
      if _hud_icon_font_missing; then
        log_step "HUD icons render small in Ghostty without its icon font: brew install --cask $GHOSTTY_ICON_FONT_CASK"
      fi
    fi
  else
    log_step "Claude Code not installed — skipping Claude config sync."
  fi

  if command -v codex &>/dev/null; then
    _sync_codex_files
    if [ -n "$wiki_paths" ]; then
      _sync_codex_wiki
    fi
  else
    log_step "Codex not installed — skipping Codex config sync."
  fi

  if command -v herdr &>/dev/null; then
    _sync_herdr_config || return 1
  fi

  if command -v claude &>/dev/null || command -v codex &>/dev/null; then
    local name wiki_path root
    while IFS=$'\t' read -r name wiki_path root; do
      [ -n "$wiki_path" ] || continue
      if [ -d "$wiki_path" ]; then
        _install_wiki_defaults "$wiki_path"
      else
        log_fail "Wiki directory unavailable: $wiki_path"
      fi
    done < <(_configured_wikis)
  fi
}

_has_claude_files() {
  local dir
  for dir in my-hud my-hooks my-collab my-wiki agents/my-term; do
    [ ! -d "$HOME/.claude/$dir" ] || return 0
  done
  _has_wk_skill "$HOME/.claude/skills/wk" ||
    grep -qF '<!-- MYTERM:OPTIONAL:' "$HOME/.claude/CLAUDE.md" 2>/dev/null
}

# ── Delete: remove my-term's deployed footprint (inverse of install/update) ──
# Pure removal. Explains scope, then requires an explicit Yes before touching
# anything. Re-run Install afterwards to set things up again — Update only
# re-syncs the agents and would NOT restore the removed shell rc / ssh blocks.
#
# Removed:
#   - Owned dirs:  ~/.claude/{my-hud,my-hooks,my-collab,my-wiki,agents/my-term} (incl. user-
#                  customized config.json / co-agents.json — true clean slate)
#   - Marker blocks in ~/.zshrc, ~/.zprofile and ~/.ssh/config (#-- my-term:*),
#     except the PATH blocks of tools that stay installed (brew, asdf, pyenv)
#   - OPTIONAL instruction blocks in CLAUDE.md and AGENTS.md
#   - my-term @wk hooks and wk skills for installed agents
#   - statusLine + my-term hook entries in ~/.claude/settings.json
#   - The codex MCP entry my-term added to ~/.claude.json (exact match only)
#   - The saved theme, ~/.config/my-term/theme.json (the wiki vault list next to it stays)
#
# Preserved (never touched):
#   - ~/.claude/memory  (user-accumulated; install/update never write it)
#   - SSH key files (~/.ssh/id_*) — credentials; only the config block is removed
#   - permissions.deny security rules in settings.json (additive hardening)
#   - Codex global permission profile and command rules
#   - Third-party tools (brew packages, oh-my-zsh, asdf/pyenv, CLI, IDE, Obsidian)
#   - Any user content outside my-term markers
delete_ai_tools() {
  # Explain scope, then require explicit confirmation. Nothing is removed yet.
  local choice=""
  UI_MENU_NOTE="$(lang_delete_plan)" ui_menu "$L_DELETE_CONFIRM_TITLE" choice \
    "$L_YES" \
    "$L_NO"
  echo
  if [ "$choice" != "0" ]; then
    # Cancelled — ui_print_completion prints a single line, no banner.
    DELETE_LAST_ACTION="delete-cancelled"
    return 0
  fi

  log_start "Deleting my-term footprint…"
  # What my-term left behind is removed whether or not the CLI is still
  # installed: none of this needs the CLI, and a user who uninstalled it first
  # would otherwise keep the leftovers.
  if _has_claude_files; then
    _delete_settings_json
    _delete_owned_dirs
    _delete_claude_json_codex
    _delete_claude_md_optional
    _delete_wk_skill "$HOME/.claude/skills/wk"
  fi
  if _has_codex_files; then
    _delete_codex_files
  fi
  _delete_rc_blocks
  theme_forget
  DELETE_LAST_ACTION="delete"
  log_done "Delete complete. Re-run Install to set things up again."
}

# Remove the dirs my-term fully owns. memory/ is deliberately excluded — it
# holds user-accumulated data that install/update never write. Symlinked
# targets are skipped (defense against symlink-swap into a sensitive path).
_delete_owned_dirs() {
  local d tgt
  for d in my-hud my-hooks my-collab my-wiki agents/my-term; do
    tgt="$HOME/.claude/$d"
    if [ -L "$tgt" ]; then
      log_fail "symlink at $tgt — skipping for safety."
      continue
    fi
    # agents/ is the user's directory, so a symlinked one is not followed either.
    if [ "$d" = agents/my-term ] && [ -L "$HOME/.claude/agents" ]; then
      [ ! -e "$tgt" ] || log_fail "symlink at $HOME/.claude/agents — skipping $tgt for safety."
      continue
    fi
    if [ -d "$tgt" ]; then
      rm -rf "$tgt"
      log_done "removed $tgt"
    fi
  done
  # agents/ also holds the user's own subagents, so it goes only when empty.
  rmdir "$HOME/.claude/agents" 2>/dev/null || true
}

# Strip my-term marker blocks from shell rc files and ~/.ssh/config. All use
# the same `#-- my-term:<tag>:` convention, so rc_remove_block handles each.
# SSH key files referenced by the git-ssh block are left in place.
_delete_rc_blocks() {
  local dir f t
  # brew-shellenv, asdf-* and pyenv-* stay: Delete leaves those tools installed,
  # and without their PATH blocks a new shell no longer finds them.
  local tags="zsh-syntax-highlighting zsh-autosuggestions television git-ssh claude-alias codex-alias herdr-alias"
  for dir in "${ZDOTDIR:-$HOME}" "$HOME"; do
    for f in "$dir/.zshrc" "$dir/.zprofile"; do
      for t in $tags; do
        rc_remove_block "$f" "$t"
      done
    done
  done
  rc_remove_block "$HOME/.ssh/config" "git-ssh"
  log_done "shell rc / ssh config blocks removed (PATH blocks of installed tools kept)."
}

# Remove my-term's settings.json contributions that would otherwise dangle once
# the owned dirs are gone: statusLine (points at my-hud) and any hook entry whose
# command references a deployed my-* script. permissions.deny is KEPT — it is
# additive security hardening that references no my-term file and breaks nothing.
# Individual non-my-term hooks in shared groups (e.g. gofmt) are preserved.
_delete_settings_json() {
  local SETTINGS="$HOME/.claude/settings.json"
  [ -f "$SETTINGS" ] || return 0

  if json_edit "$SETTINGS" '
    (if ((.statusLine.command // "") | test("my-hud/statusline\\.sh")) then del(.statusLine) else . end)
    | (if has("hooks") then
        .hooks |= (
          with_entries(
            .value |= (
              map(.hooks |= map(select(
                .command != "bash $HOME/.claude/my-wiki/wk-trigger.sh"
                and ((.command // "") | test("my-hooks/|my-collab/|my-hud/") | not)
              )))
              | map(select((.hooks // []) | length > 0))
            )
          )
          | with_entries(select((.value // []) | length > 0))
        )
      else . end)
  '; then
    log_done "settings.json: statusLine + my-term hooks removed (deny rules kept)."
  else
    log_fail "settings.json jq failed — left unchanged."
  fi
}

# Remove the codex MCP server entry my-term added to ~/.claude.json, but only
# when it exactly matches what my-term used to write — never clobber a
# user-customized codex entry. ~/.claude.json also holds Claude session state;
# we touch nothing else.
_delete_claude_json_codex() {
  local CJ="$HOME/.claude.json"
  [ -f "$CJ" ] || return 0
  if jq -e '(.mcpServers.codex // empty) == {"command":"codex","args":["mcp-server"]}' \
      "$CJ" >/dev/null 2>&1; then
    if json_edit "$CJ" 'del(.mcpServers.codex)'; then
      log_done "codex MCP entry removed from ~/.claude.json."
    else
      log_fail "~/.claude.json jq failed — left unchanged."
    fi
  fi
}

# Strip opted-in OPTIONAL instruction blocks from the user's CLAUDE.md.
_delete_claude_md_optional() {
  local md="$HOME/.claude/CLAUDE.md"
  [ -f "$md" ] || return 0
  md_remove_optional_blocks "$md"
  log_done "CLAUDE.md OPTIONAL blocks removed."
}
