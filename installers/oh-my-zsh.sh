#!/bin/bash
# installers/oh-my-zsh.sh — oh-my-zsh + newro prompt + zsh plugins + PATH
# source'd by install.sh

install_oh_my_zsh() {
  if [ -d "$HOME/.oh-my-zsh" ]; then
    log_step "oh-my-zsh already installed; skipping."
  else
    log_start "install oh-my-zsh…"
    # Downloaded first: `sh -c "$(curl …)"` runs an empty script and succeeds
    # when the download fails.
    local omz_installer
    if ! omz_installer="$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" ||
       [ -z "$omz_installer" ]; then
      log_fail "Could not download the oh-my-zsh installer."
      return 1
    fi
    if ! RUNZSH=no KEEP_ZSHRC=yes sh -c "$omz_installer" || [ ! -d "$HOME/.oh-my-zsh" ]; then
      log_fail "oh-my-zsh install failed."
      return 1
    fi
  fi

  # The prompt reports its own failure, and the plugins are worth setting up without it.
  install_shell_theme || true

  local ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"

  log_start "brew install zsh plugins…"
  if ! command -v brew &>/dev/null; then
    log_fail "$L_ERR_NO_BREW"
    return 1
  fi
  brew install zsh-autosuggestions zsh-syntax-highlighting

  log_step "configure zsh plugins…"
  local brew_prefix
  brew_prefix=$(brew --prefix)
  rc_upsert_block "$ZSHRC" "zsh-syntax-highlighting" "source ${brew_prefix}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
  rc_upsert_block "$ZSHRC" "zsh-autosuggestions" "source ${brew_prefix}/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
  export ZSHRC_MODIFIED=true
  log_done "oh-my-zsh + plugins installed."
}
