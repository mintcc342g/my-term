#!/bin/bash
# render-compact.sh — compact 1-line HUD with per-char gradient bg
# source'd by statusline.sh — requires render.sh + theme already loaded
#
# Full gradient across entire line. Round caps at start/end.

PL_CAP=$'\xee\x82\xbc'   # U+E0BC — both caps, fg/bg swapped per side
: "${rst:=$'\033[0m'}"   # ensure rst is defined even if sourced standalone
: "${COMPACT_BRANCH_LEN:=10}"  # branch limit; statusline.sh overrides, default for standalone

# Print text with per-character gradient bg, fixed bright fg
# Inline gradient calc to avoid per-char subshell fork
_grad_text() {
  local text="$1" spos=$2 tw=$3
  [ "$tw" -lt 1 ] && tw=1
  local i ch pos bgr bgg bgb
  for ((i=0; i<${#text}; i++)); do
    ch="${text:$i:1}"
    pos=$((spos + i))
    [ "$pos" -ge "$tw" ] && pos=$((tw - 1))
    [ "$pos" -lt 0 ] && pos=0
    bgr=$(( GRAD_START_R + (GRAD_END_R - GRAD_START_R) * pos / tw ))
    bgg=$(( GRAD_START_G + (GRAD_END_G - GRAD_START_G) * pos / tw ))
    bgb=$(( GRAD_START_B + (GRAD_END_B - GRAD_START_B) * pos / tw ))
    printf '\033[48;2;%d;%d;%dm%s%s' "$bgr" "$bgg" "$bgb" "${COMPACT_FG}" "$ch"
  done
}


# _compact_segments <dir> <branch> <model> <5h_pct> <ctx_pct>
# Builds _compact_segs and _compact_w (caps and separators included), honoring
# the section toggles. An empty branch or model leaves that segment out.
_compact_segments() {
  local compact_dir="$1" git_branch="$2" model="$3" rl_5h="$4" ctx="$5"
  _compact_segs=()
  if [ "${sec_workspace:-true}" = "true" ]; then
    _compact_segs+=(" ${compact_dir} ")
    [ -n "$git_branch" ] && _compact_segs+=(" ${git_branch} ")
  fi
  if [ "${sec_claude:-true}" = "true" ]; then
    [ -n "$model" ] && _compact_segs+=(" ${model} ")
    _compact_segs+=(" 5H:${rl_5h}% " " CTX:${ctx}% ")
  fi

  local count=${#_compact_segs[@]} s
  _compact_w=$(( 2 + count - 1 ))
  for ((s=0; s<count; s++)); do
    measure_text "${_compact_segs[$s]}"
    _compact_w=$(( _compact_w + VIS_W ))
  done
}

render_compact() {
  local cwd="$1" git_branch="$2" model="$3" rl_5h="$4" ctx="$5"

  # Dir: …/current_dir
  local dir_name
  dir_name=$(basename "$cwd")
  local compact_dir="…/${dir_name}"
  if [[ "$cwd" == "$HOME" || "$cwd" == "~" ]]; then compact_dir="~"; fi

  # Branch: max COMPACT_BRANCH_LEN columns
  measure_text "$git_branch"
  if [ "$VIS_W" -gt "$COMPACT_BRANCH_LEN" ]; then
    measure_text "$git_branch" "$COMPACT_BRANCH_LEN"
    git_branch="${VIS_CUT}…"
  fi

  # Model: keep up to version number (e.g. "Opus 4.6..")
  if [ -n "$model" ]; then
    shorten_model_name "$model"
    model="$SHORT_MODEL"
  fi

  # Progressive truncation: the model goes first, then the branch.
  _compact_segments "$compact_dir" "$git_branch" "$model" "$rl_5h" "$ctx"
  if [ "$_compact_w" -gt "$OW" ]; then
    model=""
    _compact_segments "$compact_dir" "$git_branch" "$model" "$rl_5h" "$ctx"
  fi
  if [ "$_compact_w" -gt "$OW" ]; then
    git_branch=""
    _compact_segments "$compact_dir" "$git_branch" "$model" "$rl_5h" "$ctx"
  fi

  local count=${#_compact_segs[@]} total_w=$_compact_w s
  [ "$count" -eq 0 ] && return 0
  local -a segs=("${_compact_segs[@]}")

  # Left cap: bg=segment, fg=terminal (E0BC diagonal: dark top-left corner)
  printf '\033[48;2;%d;%d;%dm\033[38;2;46;52;64m%s' "$GRAD_START_R" "$GRAD_START_G" "$GRAD_START_B" "$PL_CAP"

  # Render segments with ∣ separator between them
  local cursor=0
  local sep=$'\xe2\x88\xa3'  # U+2223
  for ((s=0; s<count; s++)); do
    local seg="${segs[$s]}"
    measure_text "$seg"
    local seg_len=$VIS_W
    _grad_text "$seg" "$cursor" "$total_w"
    cursor=$((cursor + seg_len))
    # Add separator between segments (not after last)
    if [ $((s + 1)) -lt "$count" ]; then
      local spos=$cursor
      [ "$spos" -ge "$total_w" ] && spos=$((total_w - 1))
      local sbgr=$(( GRAD_START_R + (GRAD_END_R - GRAD_START_R) * spos / total_w ))
      local sbgg=$(( GRAD_START_G + (GRAD_END_G - GRAD_START_G) * spos / total_w ))
      local sbgb=$(( GRAD_START_B + (GRAD_END_B - GRAD_START_B) * spos / total_w ))
      printf '\033[48;2;%d;%d;%dm%s%s' "$sbgr" "$sbgg" "$sbgb" "${COMPACT_SEP}" "$sep"
      cursor=$((cursor + 1))
    fi
  done

  # Right cap: fg=segment at last char position, bg=terminal
  local rpos=$((cursor - 1))
  [ "$rpos" -lt 0 ] && rpos=0
  [ "$rpos" -ge "$total_w" ] && rpos=$((total_w - 1))
  local last_bgr=$(( GRAD_START_R + (GRAD_END_R - GRAD_START_R) * rpos / total_w ))
  local last_bgg=$(( GRAD_START_G + (GRAD_END_G - GRAD_START_G) * rpos / total_w ))
  local last_bgb=$(( GRAD_START_B + (GRAD_END_B - GRAD_START_B) * rpos / total_w ))
  printf '\033[38;2;%d;%d;%dm\033[48;2;46;52;64m%s%s\n' "$last_bgr" "$last_bgg" "$last_bgb" "$PL_CAP" "$rst"
}
