#!/bin/bash
# installers/shell-theme.sh — newro zsh theme
# source'd by install.sh

# The theme paints the git status on palette color 0, which only some terminal themes keep close
# to their background. Without it the status sits on the terminal's own background.
_newro_on_terminal_background() {
  sed 's/%K{black}//g' "$1"
}

# Update runs this, so that a prompt installed before that change gets it without another clone.
update_shell_theme() {
  local theme="${HOME}/.oh-my-zsh/themes/newro_vcs.zsh-theme" tmp
  [ -f "$theme" ] && grep -q '%K{black}' "$theme" || return 0
  tmp=$(mktemp) || return 1
  if ! _newro_on_terminal_background "$theme" > "$tmp"; then
    rm -f "$tmp"
    return 1
  fi
  replace_file_contents "$tmp" "$theme" || return 1
  log_done "newro prompt now draws the git status on the terminal background."
}

install_shell_theme() {
  log_start "install newro theme…"

  if [ ! -d "${HOME}/.oh-my-zsh" ]; then
    log_fail "$L_ERR_NO_OMZ"
    return 1
  fi

  local ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"

  local tmp_dir
  tmp_dir=$(mktemp -d)
  log_step "clone newro theme (pinned commit)…"
  if ! git clone -q https://gitlab.com/newrovp/develconfig.git "$tmp_dir/newrovp"; then
    log_fail "Could not clone the newro theme."
    rm -rf "$tmp_dir"
    return 1
  fi
  if ! git -C "$tmp_dir/newrovp" checkout dcfac8cef1cc18058adf1233da6d6d4dfa8449e4 -q; then
    log_fail "newro theme commit verification failed."
    rm -rf "$tmp_dir"
    return 1
  fi

  if ! _newro_on_terminal_background "$tmp_dir/newrovp/newro_vcs.zsh-theme" \
       > "${HOME}/.oh-my-zsh/themes/newro_vcs.zsh-theme"; then
    log_fail "Could not copy the newro theme into oh-my-zsh."
    rm -rf "$tmp_dir"
    return 1
  fi

  rm -rf "$tmp_dir"

  # Only the oh-my-zsh default is switched; a theme the user chose is kept.
  local default_theme='^ZSH_THEME="robbyrussell"'
  if grep -q "$default_theme" "$ZSHRC" 2>/dev/null; then
    local zshrc_tmp
    zshrc_tmp=$(mktemp)
    if sed "s/$default_theme/ZSH_THEME=\"newro_vcs\"/" "$ZSHRC" > "$zshrc_tmp"; then
      replace_file_contents "$zshrc_tmp" "$ZSHRC"
      log_done "newro theme installed."
    else
      rm -f "$zshrc_tmp"
      log_fail "newro theme copied, but ZSH_THEME could not be changed in $ZSHRC"
    fi
  else
    log_done "newro theme copied. ZSH_THEME is not the oh-my-zsh default, so it was left as is; set ZSH_THEME=\"newro_vcs\" to use it."
  fi
}
