#!/bin/bash
# installers/ai-tools.sh — AI coding agents, Herdr, and Obsidian
# source'd by install.sh

_sync_herdr_config() (
  local config="${HERDR_CONFIG_PATH:-${XDG_CONFIG_HOME:-$HOME/.config}/herdr/config.toml}"
  local bundled="$SCRIPT_DIR/app-configs/herdr/config.toml"
  local staged existing=/dev/null result

  if [ "${1:-install}" = update ]; then
    if ! HERDR_CONFIG_PATH="$bundled" herdr config check ||
       ! _install_app_config "$bundled" "$config"; then
      log_fail "Could not update Herdr config: $config"
      return 1
    fi
    log_done "Herdr config synced."
    return 0
  fi

  if [ -L "$config" ]; then
    log_step "Herdr config is a symlink — skipping $config."
    return 0
  fi
  if [ -f "$config" ]; then
    existing="$config"
  fi
  mkdir -p "$(dirname "$config")" || return 1
  staged="$(mktemp "$config.XXXXXXXX")" || return 1
  trap 'rm -f -- "$staged"' EXIT
  if [ "$existing" = "$config" ]; then
    cp -p "$config" "$staged" || return 1
  fi

  result=0
  awk '
    function section(line) {
      if (line ~ /^[[:space:]]*\[keys\][[:space:]]*(#.*)?$/) return "keys"
      if (line ~ /^[[:space:]]*\[ui\.sidebar\.agents\][[:space:]]*(#.*)?$/) return "agents"
      return "other"
    }
    function finish_section(    i, key) {
      if (current == "keys") {
        for (i = 1; i <= key_count; i++) {
          key = key_order[i]
          if (!(key in written)) print keys[key]
        }
      }
      if (current == "agents" && !custom_rows) printf "%s", layout
    }
    FILENAME == ARGV[1] {
      if ($0 ~ /^\[/) {
        bundled_section = section($0)
      } else if (bundled_section == "keys" && $0 ~ /^[a-z_]+[[:space:]]*=/) {
        split($0, fields, /[[:space:]]*=/)
        key_order[++key_count] = fields[1]
        keys[fields[1]] = $0
      } else if (bundled_section == "agents") {
        layout = layout $0 "\n"
      }
      next
    }
    skipping_array {
      if ($0 !~ /^[[:space:]]*#/ && $0 ~ /\][[:space:]]*(#.*)?$/) skipping_array = 0
      next
    }
    /^[[:space:]]*\[[^\]"]+\][[:space:]]*(#.*)?$/ || /^[[:space:]]*\[\[/ {
      finish_section()
      current = section($0)
      seen[current] = 1
    }
    current == "keys" && /^[[:space:]]*[a-z_]+[[:space:]]*=/ {
      key = $0
      sub(/^[[:space:]]*/, "", key)
      sub(/[[:space:]]*=.*/, "", key)
      if (key in keys) {
        print keys[key]
        written[key] = 1
        if ($0 ~ /=[[:space:]]*\[/ && $0 !~ /\][[:space:]]*(#.*)?$/) skipping_array = 1
        next
      }
    }
    current == "agents" && /^[[:space:]]*rows[[:space:]]*=/ { custom_rows = 1 }
    { print }
    END {
      if (skipping_array) exit 1
      finish_section()
      if (!("keys" in seen)) {
        print "\n[keys]"
        current = "keys"
        finish_section()
      }
      if (!("agents" in seen)) {
        print "\n[ui.sidebar.agents]"
        printf "%s", layout
      }
    }
  ' "$bundled" "$existing" > "$staged" || result=$?

  if [ "$result" -ne 0 ] || ! HERDR_CONFIG_PATH="$staged" herdr config check; then
    log_fail "Could not validate Herdr config: $config"
    return 1
  fi
  if cmp -s "$staged" "$existing"; then
    return 0
  fi
  mv -f "$staged" "$config" || return 1
  log_done "Herdr shortcuts and Agents rows configured."
)

# @co used to call Codex through `codex mcp-server`, which Codex CLI 0.154.0
# removed. It now runs `codex exec` via my-collab/codex-exec.sh, which also
# refreshes the HUD usage cache, so drop the MCP entry and the PostToolUse hook
# that refreshed usage after each MCP call.
_remove_legacy_codex_mcp() {
  _delete_claude_json_codex

  local SETTINGS="$HOME/.claude/settings.json"
  [ -f "$SETTINGS" ] || return 0
  [ -L "$SETTINGS" ] && return 0
  jq -e '.hooks.PostToolUse[]? | select(.matcher == "mcp__codex__codex")' \
    "$SETTINGS" >/dev/null 2>&1 || return 0

  local tmp
  tmp=$(mktemp)
  if jq '
    .hooks.PostToolUse |= (
      map(if .matcher == "mcp__codex__codex"
          then .hooks |= map(select((.command // "") | test("my-hud/refresh-codex-usage\\.sh") | not))
          else . end)
      | map(select((.hooks // []) | length > 0))
    )
    | if (.hooks.PostToolUse | length) == 0 then del(.hooks.PostToolUse) else . end
  ' "$SETTINGS" > "$tmp"; then
    mv "$tmp" "$SETTINGS"
    chmod 600 "$SETTINGS"
    log_done "settings.json: legacy codex MCP usage hook removed."
  else
    rm -f "$tmp"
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
      brew install codex || {
        log_fail "codex install failed"
        return 1
      }
      log_done "codex installed."
      _setup_ai_alias Codex codex cdx
      _sync_codex_files
      _update_agent_wiki _sync_codex_wiki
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
      brew install opencode
      log_done "opencode installed."
    fi
    if [ "${UI_CHECKLIST_SELECTED[5]}" -eq 1 ]; then
      log_step "brew install herdr…"
      brew install herdr || { log_fail "herdr install failed"; return 1; }
      log_done "herdr installed."
      _sync_herdr_config || return 1
      _setup_ai_alias Herdr herdr hd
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
      brew list --cask claude-code &>/dev/null || brew install --cask claude-code || { log_fail "claude-code install failed"; return 1; }
      log_done "claude-code ready (stable)."
      ;;
    1)
      log_step "brew install claude-code@latest…"
      brew list --cask claude-code@latest &>/dev/null || brew install --cask claude-code@latest || { log_fail "claude-code@latest install failed"; return 1; }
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
    0) _install_hud ;;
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

_sync_claude_files() {
  log_step "configure claude settings…"
  local _old_umask
  _old_umask=$(umask)
  umask 077

  # Verify target paths are not symlinks (prevent symlink attacks)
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
  # mechanism was removed. Idempotent (no-op when marker absent). Safe vs
  # OPTIONAL markers because the awk regex is anchored to the exact line.
  # Can be deleted once all users have run Update at least once.
  local _claude_md="$HOME/.claude/CLAUDE.md"
  if [ -f "$_claude_md" ] && grep -qF '<!-- MYTERM:BEGIN -->' "$_claude_md"; then
    local _cleanup_tmp
    _cleanup_tmp=$(mktemp)
    awk '
      /^<!-- MYTERM:BEGIN -->$/ { in_block = 1; next }
      /^<!-- MYTERM:END -->$/   { in_block = 0; next }
      !in_block                 { print }
    ' "$_claude_md" > "$_cleanup_tmp" && mv "$_cleanup_tmp" "$_claude_md"
    chmod 600 "$_claude_md"
    log_done "legacy MYTERM block removed from $_claude_md"
  fi

  # CLAUDE.md managed blocks: refresh existing ones from repo source, then
  # auto-install the default blocks (response style per install language +
  # shared code style). Both are no-ops when nothing applies, so this is safe
  # on install + Update.
  _sync_agent_instructions "$_claude_md"

  # hooks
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

  # settings.json
  local SETTINGS="$HOME/.claude/settings.json"
  mkdir -p "$HOME/.claude"
  if [ ! -f "$SETTINGS" ]; then
    printf "%s\n" "{}" > "$SETTINGS"
  fi
  chmod 600 "$SETTINGS"

  # Per-key merge: handle each top-level key with appropriate strategy
  local proj_settings="$SCRIPT_DIR/my-claude/settings/settings.json"
  local tmp
  tmp="$(mktemp)"
  cp "$SETTINGS" "$tmp"

  # permissions.deny: replace the rules my-term rendered last time with the
  # current render, and keep every rule the user added themselves.
  local deny_rules previous_rules perm_tmp
  local managed_deny="$HOME/.claude/my-hooks/managed-deny.json"
  if deny_rules="$(perm_claude_deny)"; then
    previous_rules="$(jq -ce 'arrays' "$managed_deny" 2>/dev/null)" || previous_rules='[]'
    perm_tmp=$(mktemp)
    jq --argjson proj "$deny_rules" --argjson previous "$previous_rules" \
      '.permissions.deny = (((.permissions.deny // []) - $previous) + $proj | unique)' \
      "$tmp" > "$perm_tmp" && mv "$perm_tmp" "$tmp"
  else
    log_fail "Could not render the shared deny list — permissions.deny left unchanged."
  fi

  # hooks: migrate legacy paths + add-only merge (never modify existing hooks)
  if jq -e '.hooks' "$proj_settings" >/dev/null 2>&1; then
    # Step 1: Rewrite legacy my-hud/ paths that moved to my-hooks/ or my-collab/
    local rw_tmp
    rw_tmp=$(mktemp)
    if jq '
      def rewrite:
        if type == "string" then
          gsub("my-hud/init-env-bg\\.sh"; "my-hooks/init-env-bg.sh") |
          gsub("my-hud/init-env\\.sh"; "my-hooks/init-env.sh") |
          gsub("my-hud/codex-collab\\.sh"; "my-collab/codex-collab.sh")
        elif type == "object" then with_entries(.value |= rewrite)
        elif type == "array" then map(rewrite)
        else . end;
      .hooks |= rewrite
    ' "$tmp" > "$rw_tmp"; then
      mv "$rw_tmp" "$tmp"
    else
      rm -f "$rw_tmp"
    fi

    # Step 2: Add-only merge — add missing categories, groups and commands;
    # never change or remove what is already there. A group whose matcher the
    # user already has receives only the commands missing from that event.
    local hooks_tmp
    hooks_tmp=$(mktemp)
    if jq -s '
      .[0] as $cur | .[1] as $proj |
      reduce (($proj.hooks // {}) | keys[]) as $cat (
        $cur;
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
    ' "$tmp" "$proj_settings" > "$hooks_tmp"; then
      mv "$hooks_tmp" "$tmp"
    else
      rm -f "$hooks_tmp"
    fi
  fi

  # respondToBashCommands: pull default from source; add-only so a user-set value wins.
  if jq -e 'has("respondToBashCommands")' "$proj_settings" >/dev/null 2>&1; then
    local rtb_tmp
    rtb_tmp=$(mktemp)
    jq --slurpfile p "$proj_settings" '.respondToBashCommands //= $p[0].respondToBashCommands' \
      "$tmp" > "$rtb_tmp" && mv "$rtb_tmp" "$tmp"
  fi

  # statusLine: skip (handled by HUD installer separately)

  mv "$tmp" "$SETTINGS"
  if [ -n "${deny_rules:-}" ]; then
    printf '%s\n' "$deny_rules" > "$managed_deny"
  fi

  umask "$_old_umask"
  log_done "claude settings configured."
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
        local GOFMT_CMD='echo "$TOOL_INPUT" | jq -r '"'"'.file_path // empty'"'"' | while IFS= read -r f; do [[ -n "$f" && "$f" == *.go ]] && gofmt -w -- "$f"; done'
        local gofmt_tmp
        gofmt_tmp="$(mktemp)"
        if jq --arg gofmtCmd "$GOFMT_CMD" \
          '.hooks.PostToolUse[0].hooks += [{"type": "command", "command": $gofmtCmd}]' \
          "$SETTINGS" > "$gofmt_tmp"; then
          mv "$gofmt_tmp" "$SETTINGS"
          log_done "Added gofmt hook to Claude settings."
        else
          rm -f "$gofmt_tmp"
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
# by _sync_hud_files. Run before _sync_hud_files in install/update flows.
_migrate_legacy_hud() {
  local dest="$HOME/.claude/my-hud"
  if [ -f "$dest/powerline-statusline.sh" ] && [ ! -f "$dest/configure.sh" ]; then
    log_step "migrating HUD from legacy powerline layout…"
    rm -f "$dest/powerline-statusline.sh"
    rm -f "$dest/"*.pl 2>/dev/null || true
    log_done "Legacy HUD files removed."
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
# Top-level scripts/lib are pure cp; themes are mirrored (prune orphans).
# Legacy layout cleanup lives in _migrate_legacy_hud. Shared by _install_hud
# and update_ai_tools.
_sync_hud_files() {
  log_step "syncing HUD files…"

  mkdir -p "$HOME/.claude/my-hud/themes" "$HOME/.claude/my-hud/lib"
  chmod 700 "$HOME/.claude" "$HOME/.claude/my-hud"
  cp -f "$SCRIPT_DIR/my-claude/hud/"*.sh "$HOME/.claude/my-hud/"
  chmod +x "$HOME/.claude/my-hud/"*.sh
  _mirror_sh "$SCRIPT_DIR/my-claude/hud/themes" "$HOME/.claude/my-hud/themes"
  # theme manifest is JSON (not .sh) → _mirror_sh skips it; copy explicitly
  cp -f "$SCRIPT_DIR/my-claude/hud/themes/themes.json" "$HOME/.claude/my-hud/themes/" 2>/dev/null || true
  cp -f "$SCRIPT_DIR/lib/ui.sh" "$HOME/.claude/my-hud/lib/"
  # lang catalog — ui.sh bootstraps i18n from lib/lang next to it, so the
  # deployed copy needs it too (keeps HUD configure.sh working standalone).
  mkdir -p "$HOME/.claude/my-hud/lib/lang"
  cp -f "$SCRIPT_DIR/lib/lang/"*.sh "$HOME/.claude/my-hud/lib/lang/"

  # config.json — only copy if not exists (preserve user settings)
  if [ ! -f "$HOME/.claude/my-hud/config.json" ]; then
    cp -f "$SCRIPT_DIR/my-claude/hud/config.json" "$HOME/.claude/my-hud/config.json"
  fi

  # Persist install language (MYTERM_LANG, set by ui_select_language upfront)
  # into config.json so standalone configure.sh localizes the theme menu desc.
  local lcfg="$HOME/.claude/my-hud/config.json"
  if [ -f "$lcfg" ]; then
    local ltmp; ltmp=$(mktemp)
    if jq --arg l "${MYTERM_LANG:-en}" '.lang = $l' "$lcfg" > "$ltmp"; then
      mv "$ltmp" "$lcfg"
    else
      rm -f "$ltmp"
    fi
  fi

  # Heal a stale theme: if config.theme points at a theme the repo no longer
  # ships (renamed/removed), reset it to the repo's own default. Only .theme is
  # rewritten; the default is read from the repo config — no theme name is
  # hardcoded, and a valid selection is left untouched.
  local cfg="$HOME/.claude/my-hud/config.json"
  if [ -f "$cfg" ]; then
    local cur def tmp
    cur=$(jq -r '.theme // empty' "$cfg")
    if [ -n "$cur" ] && [ ! -f "$HOME/.claude/my-hud/themes/$cur.sh" ]; then
      def=$(jq -r '.theme' "$SCRIPT_DIR/my-claude/hud/config.json")
      tmp=$(mktemp)
      if jq --arg t "$def" '.theme = $t' "$cfg" > "$tmp"; then
        mv "$tmp" "$cfg"
        log_step "theme '$cur' no longer exists → reset to '$def'"
      else
        rm -f "$tmp"
      fi
    fi
  fi

  # Ensure statusLine points at the (possibly updated) statusline.sh — value
  # pulled from the source settings so it lives in one place.
  local SETTINGS="$HOME/.claude/settings.json"
  local proj_settings="$SCRIPT_DIR/my-claude/settings/settings.json"
  if [ -f "$SETTINGS" ]; then
    local sl_tmp
    sl_tmp=$(mktemp)
    if jq --slurpfile p "$proj_settings" \
      'if ($p[0].statusLine // null) != null then .statusLine = $p[0].statusLine else . end' \
      "$SETTINGS" > "$sl_tmp"; then
      mv "$sl_tmp" "$SETTINGS"
    else
      rm -f "$sl_tmp"
    fi
  fi

  log_done "HUD files synced."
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
    _sync_herdr_config update || return 1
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
  for dir in my-hud my-hooks my-collab my-wiki; do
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
#   - Owned dirs:  ~/.claude/{my-hud,my-hooks,my-collab,my-wiki} (incl. user-
#                  customized config.json / co-agents.json — true clean slate)
#   - Marker blocks in ~/.zshrc, ~/.zprofile and ~/.ssh/config (#-- my-term:*)
#   - OPTIONAL instruction blocks in CLAUDE.md and AGENTS.md
#   - my-term @wk hooks and wk skills for installed agents
#   - statusLine + my-term hook entries in ~/.claude/settings.json
#   - The codex MCP entry my-term added to ~/.claude.json (exact match only)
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
  if command -v claude &>/dev/null && _has_claude_files; then
    _delete_settings_json
    _delete_owned_dirs
    _delete_claude_json_codex
    _delete_claude_md_optional
    _delete_wk_skill "$HOME/.claude/skills/wk"
  fi
  if command -v codex &>/dev/null && _has_codex_files; then
    _delete_codex_files
  fi
  _delete_rc_blocks
  DELETE_LAST_ACTION="delete"
  log_done "Delete complete. Re-run Install to set things up again."
}

# Remove the dirs my-term fully owns. memory/ is deliberately excluded — it
# holds user-accumulated data that install/update never write. Symlinked
# targets are skipped (defense against symlink-swap into a sensitive path).
_delete_owned_dirs() {
  local d tgt
  for d in my-hud my-hooks my-collab my-wiki; do
    tgt="$HOME/.claude/$d"
    if [ -L "$tgt" ]; then
      log_fail "symlink at $tgt — skipping for safety."
      continue
    fi
    if [ -d "$tgt" ]; then
      rm -rf "$tgt"
      log_done "removed $tgt"
    fi
  done
}

# Strip my-term marker blocks from shell rc files and ~/.ssh/config. All use
# the same `#-- my-term:<tag>:` convention, so rc_remove_block handles each.
# SSH key files referenced by the git-ssh block are left in place.
_delete_rc_blocks() {
  local f t
  local tags="brew-shellenv asdf-shims asdf-golang asdf-java pyenv-path pyenv-init zsh-syntax-highlighting zsh-autosuggestions television git-ssh"
  local tool
  for tool in claude codex herdr; do
    if command -v "$tool" &>/dev/null; then
      tags="$tags $tool-alias"
    fi
  done
  for f in "${ZDOTDIR:-$HOME}/.zshrc" "$HOME/.zshrc" "$HOME/.zprofile"; do
    [ -f "$f" ] || continue
    for t in $tags; do
      rc_remove_block "$f" "$t"
    done
  done
  if [ -f "$HOME/.ssh/config" ] && [ ! -L "$HOME/.ssh/config" ]; then
    rc_remove_block "$HOME/.ssh/config" "git-ssh"
  fi
  log_done "shell rc / ssh config blocks removed."
}

# Remove my-term's settings.json contributions that would otherwise dangle once
# the owned dirs are gone: statusLine (points at my-hud) and any hook entry whose
# command references a deployed my-* script. permissions.deny is KEPT — it is
# additive security hardening that references no my-term file and breaks nothing.
# Individual non-my-term hooks in shared groups (e.g. gofmt) are preserved.
_delete_settings_json() {
  local SETTINGS="$HOME/.claude/settings.json"
  [ -f "$SETTINGS" ] || return 0
  if [ -L "$SETTINGS" ]; then
    log_fail "symlink at $SETTINGS — skipping settings.json cleanup."
    return 0
  fi

  local tmp
  tmp=$(mktemp)
  if jq '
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
  ' "$SETTINGS" > "$tmp"; then
    mv "$tmp" "$SETTINGS"
    chmod 600 "$SETTINGS"
    log_done "settings.json: statusLine + my-term hooks removed (deny rules kept)."
  else
    rm -f "$tmp"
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
  [ -L "$CJ" ] && return 0
  if jq -e '(.mcpServers.codex // empty) == {"command":"codex","args":["mcp-server"]}' \
      "$CJ" >/dev/null 2>&1; then
    local tmp
    tmp=$(mktemp)
    if jq 'del(.mcpServers.codex)' "$CJ" > "$tmp"; then
      mv "$tmp" "$CJ"
      chmod 600 "$CJ"
      log_done "codex MCP entry removed from ~/.claude.json."
    else
      rm -f "$tmp"
      log_fail "~/.claude.json jq failed — left unchanged."
    fi
  fi
}

# Strip opted-in OPTIONAL instruction blocks from the user's CLAUDE.md.
_delete_claude_md_optional() {
  local md="$HOME/.claude/CLAUDE.md"
  [ -f "$md" ] || return 0
  [ -L "$md" ] && return 0
  md_remove_optional_blocks "$md"
  log_done "CLAUDE.md OPTIONAL blocks removed."
}
