#!/bin/bash
# lib/lang/en.sh — English message catalog.
# Keep the keys and functions in sync with ko.sh. Verify with the catalog parity check.
# Use UI_* colors from ui.sh, which defines them before loading this file.

# ── Common ──────────────────────────────────────────────────────
L_YES="Yes"
L_NO="No"
L_NO_SKIP="No (Skip)"
L_NO_EXIT="No (Exit)"
L_NO_DONE="No (Done)"
L_UI_HINT="↑↓ move │ Enter select"
L_UI_HINT_ADJUST="↑↓ move │ ←→ · Space change │ Enter save"
L_EXIT_ABORTED="Aborted — exiting installer."

# ── Main menu (install.sh) ──────────────────────────────────────
L_MENU_TITLE="my-term installer"
L_MENU_INSTALL="Install"
L_MENU_UPDATE="Update"
L_UPDATE_REVIEW_TITLE="Review update"
L_UPDATE_WARNING="  ${UI_YELLOW_BOLD}⚠ Continuing changes settings for installed apps.${UI_RESET}\n\n  Herdr · Ghostty            Back up and replace config files that differ.\n  LazyVim                    Back up its config directory if settings have changed.\n  Claude Code · Codex        Update settings for installed tools.\n  my-term Claude HUD         Update the existing HUD settings.\n  my-term wk                 Update hooks and skills if a vault path is configured.\n  newro prompt               Drop the background color behind its git status.\n\n  ${UI_DIM}Codex settings are written by running codex. If this is its first run since a Codex\n  update, macOS may ask whether to open it. Choose Open to apply the settings.${UI_RESET}"
L_MENU_BACK="↩ Back"
L_UPDATE_PROCEED="✓ Apply settings update"
L_MENU_HUD_CONFIG="HUD configure"
L_HUD_SAVED="HUD settings saved."
L_MENU_THEME="Theme"
L_THEME_TITLE="Choose a theme"
# Each line within 60 cells: the theme menu cuts a longer one at the window edge instead of wrapping it.
L_THEME_GHOSTTY_NOTE="  ${UI_YELLOW_BOLD}⚠ Your Ghostty config sets its colors itself.\n    Choosing a theme backs it up as config.bak.* and\n    replaces it with the my-term config.${UI_RESET}"
L_MENU_DELETE="Delete (remove my-term config)"
L_MENU_EXIT="✗ Exit"

# ── Step labels (install.sh ui_confirm_run / ai-tools) ──────────
L_STEP_CONVENIENCE="Utilities"
L_STEP_GIT_SSH="Git SSH keys (multi-account)"
L_STEP_OMZ="Oh-my-zsh + newro theme + zsh plugins"
L_STEP_LANGUAGE_TOOLS="Language version managers"

# ── Convenience tool checklist ──────────────────────────────────
L_CONVENIENCE_CLI="CLI tools"
L_CONVENIENCE_APPS="macOS apps"
L_CONVENIENCE_DEVOPS="DevOps tools"
L_CONVENIENCE_MANAGERS="Package managers"
L_CONVENIENCE_EDITORS="IDEs and editors"
L_CHECKLIST_HINT="↑↓ move │ ←→ actions │ Enter toggle / run"
L_CHECKLIST_SKIP="Skip"
L_CHECKLIST_ALL="Install all"
L_CHECKLIST_EMPTY="Select at least one tool, or choose Skip."

# ── Completion banner (ui.sh ui_print_completion) ───────────────
L_DONE_INSTALL="Installation complete!"
L_DONE_UPDATE="Update complete!"
L_DONE_THEME="Theme changed."
L_DONE_THEME_HINT="Reopen nvim to see it there."
L_DONE_THEME_HINT_GHOSTTY="Reload Ghostty's config (menu: Ghostty → Reload Configuration) and reopen nvim to see it."
L_DONE_DELETE="my-term config removed."
L_DONE_DELETE_HINT="Re-run Install to set it up again."
L_DELETE_CANCELLED="Delete cancelled."
L_DONE_RESTART_CC="Restart Claude Code sessions to apply."

# multi-color note (literal ${HOME} kept via \$).
lang_done_source_zshrc() {
  printf "  Please run ${UI_YELLOW_BOLD}'source \${HOME}/.zprofile && source \${HOME}/.zshrc'${UI_RESET} or ${UI_YELLOW_BOLD}restart${UI_RESET} your shell.\n\n"
}

# ── Delete (ai-tools.sh delete_ai_tools) ───────────────────────
L_DELETE_CONFIRM_TITLE="Delete my-term config? This cannot be undone."

# Confirmation note: what gets removed vs. kept. Shown as the menu note.
lang_delete_plan() {
  local s="\n"
  s+="   ${UI_RED_BOLD}Will remove:${UI_RESET}\n"
  s+="     ~/.claude/my-hud, my-hooks, my-collab, my-wiki ${UI_DIM}(incl. your HUD theme / collab config)${UI_RESET}\n"
  s+="     ~/.claude/agents/my-term ${UI_DIM}(your own subagents are kept)${UI_RESET}\n"
  s+="     #-- my-term: blocks in ~/.zshrc, ~/.zprofile, ~/.ssh/config\n"
  s+="     OPTIONAL instruction blocks in ~/.claude/CLAUDE.md\n"
  s+="     Managed Codex AGENTS.md blocks and my-term @wk and blocking hooks and files\n"
  s+="     my-term wk skills for installed agents\n"
  s+="     statusLine + my-term hooks in ~/.claude/settings.json\n"
  s+="     codex MCP entry in ~/.claude.json\n"
  s+="     ~/.config/my-term/theme.json ${UI_DIM}(the saved theme; Ghostty and Herdr configs stay as they are)${UI_RESET}\n"
  s+="\n"
  s+="   ${UI_GREEN_BOLD}Will keep:${UI_RESET}\n"
  s+="     ~/.claude/memory ${UI_DIM}(your saved memory)${UI_RESET}\n"
  s+="     SSH key files ~/.ssh/id_* ${UI_DIM}(only the config block is removed)${UI_RESET}\n"
  s+="     permissions.deny security rules in settings.json\n"
  s+="     Codex global permission profile and command rules\n"
  s+="     brew packages, oh-my-zsh, asdf/pyenv, CLI, IDE, Obsidian ${UI_DIM}(and the brew/asdf/pyenv PATH blocks they need)${UI_RESET}\n"
  printf '%s' "$s"
}

# ── Shared error guidance ───────────────────────────────────────
L_ERR_NO_BREW="Homebrew not found. Install Homebrew first."
L_ERR_NO_OMZ="oh-my-zsh not found. Please install oh-my-zsh first."

# ── Required tools (required.sh) ────────────────────────────────
L_REQ_TITLE="Install required tools (Homebrew + jq)?"
L_REQ_NOTE="⚠ Required — declining will exit the installer immediately."
L_REQ_ALREADY="Required tools (Homebrew, jq) already installed — skipping this step."

# ── IDEs (ides.sh) ──────────────────────────────────────────────
L_IDE_CMD_HEADER="Antigravity command setup"
L_IDE_CMD_PROMPT="Enter short command name for antigravity (default: agy)"
L_IDE_INVALID_NAME="Invalid name. Using default: agy"
L_IDE_BINDIR_NOTFOUND="Antigravity bin dir not found. Launch the IDE once, then re-run this step."
L_PROMPT_NAME="name: "

# ── asdf (asdf-langs.sh) ────────────────────────────────────────
lang_asdf_note() {
  printf '%s' " ${UI_YELLOW_BOLD}[WARNING]${UI_RESET} ${UI_RED_BOLD}After installing a language${UI_RESET}, please ${UI_RED_BOLD}uncomment${UI_RESET} its environment configuration in your ${UI_RED_BOLD}.zprofile.${UI_RESET}"
}

# ── Git SSH (git-ssh.sh) ────────────────────────────────────────
L_GITSSH_INTRO_TITLE="Git SSH — multi-account setup"
L_GITSSH_CASEA_TITLE="A default key is already in use"
L_GITSSH_CASEB_TITLE="Existing default key detected — continue?"
L_GITSSH_ANOTHER_TITLE="Create another SSH key?"
L_GITSSH_ENTER_NEXT="Press Enter for the next step…"
L_GITSSH_ENTER_DONE="Press Enter when done…"
L_GITSSH_HOST_LABEL="host [github.com]: "
L_GITSSH_INVALID_HOST="Enter a hostname such as github.com."
L_GITSSH_REGISTER_HOST="Add the public key to your account on %s."
L_GITSSH_NICK_LABEL="nickname: "
L_GITSSH_INVALID_NICK="Invalid nickname (a-z, 0-9, _, - only)."
L_GITSSH_KEY_EXISTS="Key already exists at %s. Enter a different nickname."
L_GITSSH_EMAIL_LABEL="email (key comment): "
L_GITSSH_EMPTY_EMAIL="Enter an email."
L_GITSSH_PUBKEY_LABEL="Public key:"
L_GITSSH_REGISTER_GH="Register it at GitHub Settings → SSH keys:"
L_GITSSH_DIR_LABEL="directory: "
L_GITSSH_DIR_REQUIRED="Directory is required."
L_GITSSH_DIR_INVALID='Use an absolute path without quotes, backticks, $, % or backslashes.'
L_GITSSH_VERIFY="Verify: cd <registered dir> && ssh -T git@%s"

# intro note (UI_MENU_NOTE; literal \n for echo -e).
lang_gitssh_intro() {
  local s=""
  s+=" ─────────────────────\n"
  s+=" If you'll create two or more keys, decide which key\n"
  s+=" to use in which directory before you create them.\n"
  s+="\n"
  s+="   e.g.  ~/Documents/my    →  id_my    (personal)\n"
  s+="         ~/Documents/works →  id_work  (work)\n"
  s+="\n"
  s+=" With two or more keys, ssh can't tell which key to use\n"
  s+=" when authenticating to the same host, so you assign\n"
  s+=" a key per directory.\n"
  s+="\n"
  s+=" Set up Git SSH keys now?"
  printf '%s' "$s"
}

# Case A note (managed default exists).
lang_gitssh_caseA_note() {
  local managed="$1"
  local s=""
  s+=" ─────────────────────\n"
  s+=" This key is already in use as your default:\n"
  s+="    ${managed}\n"
  s+="\n"
  s+=" New keys are added with per-directory matching.\n"
  s+="\n"
  s+=" Add a new key?"
  printf '%s' "$s"
}

# Case B note (external default exists).
lang_gitssh_caseB_note() {
  local ext="$1" host="$2"
  local s=""
  s+=" ${UI_DIM}~/.ssh/config already has a 'Host ${host}' entry.${UI_RESET}\n"
  s+=" ${UI_DIM}It will be kept as your default key:${UI_RESET}\n"
  s+="    ${ext}\n"
  s+="\n"
  s+=" ${UI_DIM}Continue if you want to register more keys.${UI_RESET}"
  printf '%s' "$s"
}

# Case D conflict screen (prints to /dev/tty).
lang_gitssh_conflict() {
  local ext="$1" managed="$2" host="$3"
  echo -e "${UI_BLUE_BOLD} Two 'Host ${host}' entries found${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}~/.ssh/config has 'Host ${host}' both inside and outside${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}the managed block. ssh uses only the first match, so one${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}of them is shadowed.${UI_RESET}" > /dev/tty
  echo > /dev/tty
  echo -e " ${UI_DIM}  outside managed (hand-written): ${ext}${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}  inside managed (installer): ${managed}${UI_RESET}" > /dev/tty
  echo > /dev/tty
  echo -e " ${UI_DIM}Clean up ~/.ssh/config yourself, then run again.${UI_RESET}\n" > /dev/tty
}

# nickname help screen.
lang_gitssh_nick_help() {
  local has_default="$1"
  echo -e "${UI_BLUE_BOLD} SSH key — nickname${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}This nickname is used in the key filename (~/.ssh/id_<nickname>).${UI_RESET}" > /dev/tty
  if [ "$has_default" = "false" ]; then
    echo -e " ${UI_DIM}The first key is registered as the default, so no directory is set for it.${UI_RESET}" > /dev/tty
  else
    echo -e " ${UI_DIM}A default key already exists, so this key is made just for a specific directory.${UI_RESET}" > /dev/tty
    echo -e " ${UI_DIM}You create the key in this step, then choose its directory in the next one.${UI_RESET}" > /dev/tty
  fi
  echo -e " ${UI_DIM}${UI_ITALIC}Press Enter without a nickname to stop here and move to the next step.${UI_RESET}\n" > /dev/tty
}

# directory help screen.
lang_gitssh_dir_help() {
  local nickname="${1:-}"
  echo -e "${UI_BLUE_BOLD} SSH key — directory${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}Directory where the '${nickname}' key applies (Tab to autocomplete).${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}   e.g. ~/Documents/works${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}git in this path (and below) picks the '${nickname}' key automatically.${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}The path is created if it doesn't exist.${UI_RESET}\n" > /dev/tty
}

# ── Obsidian (obsidian.sh) ──────────────────────────────────────
L_OBS_STORAGE_TITLE="Wiki storage type"
L_OBS_STORAGE_LOCAL="Local"
L_OBS_CANCELLED="Obsidian wiki setup cancelled."
L_OBS_WIKIPATH_LABEL="wiki path: "
L_OBS_NAME_LABEL="wiki name: "
L_OBS_ROOT_LABEL="target directory: "
L_OBS_MANAGE_TITLE="Manage wikis"
L_OBS_ADD="Register a wiki"
L_OBS_EDIT="Edit a wiki"
L_OBS_EDIT_NOTE="Pick the wiki to edit."
L_OBS_REMOVE="Remove a wiki"
L_OBS_DONE="✓ Save and continue"
L_OBS_REMOVE_TITLE="Wiki to remove"
L_OBS_REMOVE_NOTE="Only unregisters it; the local repository is kept."
L_OBS_COL_NAME="Wiki name"
L_OBS_COL_PATH="Wiki directory"
L_OBS_COL_ROOT="Target directory"
L_OBS_PLUGIN_HINT="After first Claude Code launch, manually install the obsidian-skills plugin:"

# wiki path help screen (storage: 0=local 1=icloud 2=git).
lang_obs_wikipath_help() {
  local storage="$1"
  echo -e "${UI_BLUE_BOLD} Wiki path${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}Enter the local directory path for the wiki (Tab to autocomplete).${UI_RESET}" > /dev/tty
  case "$storage" in
    0)
      echo -e " ${UI_DIM}  Local — any directory works.${UI_RESET}\n" > /dev/tty
      ;;
    1)
      echo -e " ${UI_DIM}  iCloud Drive — Obsidian's standard iCloud vault path:${UI_RESET}" > /dev/tty
      echo -e " ${UI_DIM}    ~/Library/Mobile Documents/iCloud~md~obsidian/Documents/<vault-name>${UI_RESET}\n" > /dev/tty
      ;;
    2)
      echo -e " ${UI_DIM}  Git — point to the local git repository directory to use.${UI_RESET}" > /dev/tty
      echo -e " ${UI_DIM}  No repo yet? Give a path and the directory is created for you.${UI_RESET}" > /dev/tty
      echo -e " ${UI_DIM}     e.g. ~/Documents/my-notes${UI_RESET}\n" > /dev/tty
      ;;
  esac
}

lang_obs_name_help() {
  echo -e "${UI_BLUE_BOLD} Wiki name${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}Enter the name you will call this wiki by in a conversation.${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}  e.g. works, my${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}Entering a registered name replaces that wiki's settings.${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}Press Enter on an empty line to go back.${UI_RESET}\n" > /dev/tty
}

lang_obs_root_help() {
  local name="$1"
  echo -e "${UI_BLUE_BOLD} Target directory${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}Parent directory of the projects the '${name}' wiki covers (Tab to autocomplete).${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}   e.g. ~/Documents/works${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}Using @wk in this path (and below) selects the '${name}' wiki automatically.${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}Leave empty to use this wiki only when you name it.${UI_RESET}\n" > /dev/tty
}

# ── AI tools (ai-tools.sh) ──────────────────────────────────────
L_AI_MENU_TITLE="AI tools"
L_AI_AGENTS_CATEGORY="AI coding agents"
L_AI_DESKTOP_APP="Desktop app"
L_AI_MULTIPLEXERS_CATEGORY="Terminal multiplexers"
L_AI_KNOWLEDGE_CATEGORY="Knowledge management"
L_AI_METHOD_TITLE="Claude Code install method"
L_AI_METHOD_STABLE="Stable (stable version)"
L_AI_METHOD_LATEST="Latest (newest version, not the stabilized one)"
L_AI_ALIAS_HEADER="%s alias setup"
L_AI_ALIAS_PROMPT="Enter alias for %s command (default: %s)"
L_AI_ALIAS_LABEL="alias: "
L_AI_INVALID_ALIAS="Invalid alias name. Using default: %s"
L_AI_HUD_TITLE="Install HUD statusline?"
L_AI_HUD_FONT_TITLE="Install the HUD icon font (Symbols Nerd Font)?"
L_AI_HUD_FONT_NOTE="  ${UI_DIM}HUD icons look small with Mono fonts unless this font is installed.\n  Runs: brew install --cask font-symbols-only-nerd-font${UI_RESET}"
L_AI_GOFMT_TITLE="Go detected — add gofmt hook to Claude?"
