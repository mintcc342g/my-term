#!/bin/bash
# installers/pyenv.sh — pyenv + pyenv-virtualenv
# source'd by install.sh

install_pyenv() {
  log_start "brew install pyenv…"

  if ! command -v brew &>/dev/null; then
    log_fail "$L_ERR_NO_BREW"
    return 1
  fi
  brew install pyenv pyenv-virtualenv

  local ZPROFILE="${ZDOTDIR:-$HOME}/.zprofile"
  local ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"

  # brew already puts the pyenv binary on PATH, and `pyenv init` adds the shims.
  rc_upsert_block "$ZPROFILE" "pyenv-path" 'export PYENV_ROOT="$HOME/.pyenv"'

  rc_upsert_block "$ZSHRC" "pyenv-init" 'if command -v pyenv 1>/dev/null 2>&1; then
  eval "$(pyenv init --no-rehash -)"
  if command -v pyenv-virtualenv-init 1>/dev/null 2>&1; then
    eval "$(pyenv virtualenv-init -)"
  fi
fi'
  export ZSHRC_MODIFIED=true

  log_done "pyenv installed."
}
