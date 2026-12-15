#!/bin/bash
# render-boxes.sh — side-by-side boxed HUD and its single-box compact form
# source'd by statusline.sh after render.sh and the theme are loaded
#
# One gradient runs across the whole HUD instead of restarting per box, so
# every border character is colored by its absolute column (HUD_TOTAL_W is the
# HUD width). Layout is therefore two passes: measure all boxes, then paint.
#
# Reads the values statusline.sh computed: short_dir, git_branch,
# git_upstream_state, git_ahead, git_behind, model_name, effort_level, pct,
# sess_fmt, cache_pct, rl_5h_pct, rl_5h_reset_fmt, rl_wk_pct, rl_wk_reset_fmt,
# codex_model, codex_effort, codex_left_pct, codex_reset_fmt, sec_*. The percentages arrive as
# whole numbers. From render.sh it takes the icons, the severity thresholds and shorten_model_name.
#
# Written for bash 3.2 (macOS /bin/bash): results come back through _hud_*
# globals instead of command substitution to keep the per-render fork count low.

HUD_GAP=1
HUD_BAR_W=8
HUD_BOX_CHROME=4          # two borders plus one padding column on each side
HUD_DIVIDER_W=3           # " │ "
HUD_CELL_GAP_W=2
HUD_MIN_BRANCH_LEN=7
HUD_MIN_COMPACT_DIR_LEN=3  # "…/…"

HUD_LBL_MDL='MDL'
HUD_LBL_5H='5H'
HUD_LBL_WK='WK'
HUD_LBL_CTX='CTX'
HUD_LBL_CACHE='CACHE'
HUD_LBL_LEFT='LEFT'

# Values share one neutral gray in every theme; only labels, icons and the ahead/behind counts
# take the theme color.
HUD_VALUE="$(fg 216 222 233)"
HUD_SEP="${C_SEP:-$FD}"
HUD_TOTAL_W=1

# ── Primitives ──────────────────────────────────────────────────
# Sets _hud_g to $1 with each character colored for absolute column $2 onward.
_hud_grad() {
  local text="$1" col=$2 style="${3:-}"
  local i pos r g b piece max=$HUD_TOTAL_W
  [ "$max" -lt 1 ] && max=1
  _hud_g=""
  for ((i=0; i<${#text}; i++)); do
    pos=$(( col + i ))
    [ "$pos" -ge "$max" ] && pos=$(( max - 1 ))
    r=$(( GRAD_START_R + (GRAD_END_R - GRAD_START_R) * pos / max ))
    g=$(( GRAD_START_G + (GRAD_END_G - GRAD_START_G) * pos / max ))
    b=$(( GRAD_START_B + (GRAD_END_B - GRAD_START_B) * pos / max ))
    printf -v piece '\033[38;2;%d;%d;%dm%s' "$r" "$g" "$b" "${text:$i:1}"
    _hud_g+="$piece"
  done
  _hud_g="${style}${_hud_g}${rst}"
}

# Sets _hud_r to $1 repeated $2 times.
_hud_repeat() {
  local n=$2
  [ "$n" -lt 0 ] && n=0
  printf -v _hud_r '%*s' "$n" ''
  _hud_r="${_hud_r// /$1}"
}

_hud_max() { if [ "$1" -gt "$2" ]; then _hud_m=$1; else _hud_m=$2; fi; }

# Sets _hud_cut to $1 shortened to at most $2 columns, ending in … when cut.
_hud_ellipsize() {
  local text="$1" limit=$2
  measure_text "$text"
  if [ "$VIS_W" -le "$limit" ]; then
    _hud_cut="$text"
  else
    [ "$limit" -lt 2 ] && limit=2
    measure_text "$text" $(( limit - 1 ))
    _hud_cut="${VIS_CUT}…"
  fi
}

# Sets _hud_sev to the warning color for percentage $1, or to "" when it is in the normal range.
# With "left" as $2 the percentage counts what remains, so low values are the dangerous ones.
_hud_severity() {
  local value=$1
  _hud_sev=""
  if [ "${2:-}" = left ]; then
    if [ "$value" -le "$LEFT_CRIT_PCT" ]; then _hud_sev="$C_CRIT"
    elif [ "$value" -le "$LEFT_WARN_PCT" ]; then _hud_sev="$C_WARN"
    fi
  elif [ "$value" -ge "$SEV_CRIT_PCT" ]; then _hud_sev="$C_CRIT"
  elif [ "$value" -ge "$SEV_WARN_PCT" ]; then _hud_sev="$C_WARN"
  fi
  return 0
}

# Sets _hud_mark and _hud_mark_gap, the blank cells after it. A Nerd Font icon spreads into the
# cell after it (see icon_cell), so a mark ending in one needs a second cell to show a gap.
_hud_theme_mark() {
  _hud_mark="${DECO_FMT/\%s/$DECO_ICON}"
  _hud_mark_gap=" "
  local LC_ALL=C
  case "${_hud_mark: -4}" in
    $'\xf3'???) _hud_mark_gap="  " ;;
    *) case "${_hud_mark: -3}" in
         $'\xee'??|$'\xef'[$'\x80'-$'\xa3']?) _hud_mark_gap="  " ;;
       esac ;;
  esac
}

# Narrowest content width that still fits box $1's title, plus the mark when it is the last box $2.
_hud_min_content_w() {
  local name="$1" last="$2"
  _hud_m=$(( ${#name} + 1 ))
  if [ "$name" = "$last" ] && [ -n "$_hud_mark" ]; then
    _hud_max "$_hud_m" $(( ${#_hud_mark} + 1 + ${#_hud_mark_gap} ))
  fi
}

# ── Cells (set _hud_cell and _hud_cell_vw) ────────────────────────
# _hud_labeled <label> <value> [<value_color>]
_hud_labeled() {
  local label="$1" value="$2" color="${3:-$HUD_VALUE}"
  _hud_cell="${LB}${bold}${label} ${rst}${color}${value}${rst}"
  _hud_cell_vw=$(( ${#label} + 1 + ${#value} ))
}

# _hud_icon_value <icon> <icon_color> <value> [<value_color>]
_hud_icon_value() {
  measure_text "$3"
  icon_cell "$1"
  _hud_cell="${2}${1}${rst}${ICON_GAP}${4:-$HUD_VALUE}${3}${rst}"
  _hud_cell_vw=$(( ICON_CELL_W + VIS_W ))
}

# ── Rows (accumulate cells in _hud_row and _hud_row_vw) ───────────
_hud_row_start() { _hud_row=""; _hud_row_vw=0; }

# Appends the current cell, separated from the previous one by a gap, a divider or a space.
_hud_row_add() {
  if [ -n "$_hud_row" ]; then
    case "${1:-gap}" in
      divider) _hud_row+=" ${HUD_SEP}│${rst} "; _hud_row_vw=$(( _hud_row_vw + HUD_DIVIDER_W )) ;;
      space)   _hud_row+=" ";                  _hud_row_vw=$(( _hud_row_vw + 1 )) ;;
      *)       _hud_repeat " " "$HUD_CELL_GAP_W"
               _hud_row+="$_hud_r";             _hud_row_vw=$(( _hud_row_vw + HUD_CELL_GAP_W )) ;;
    esac
  fi
  _hud_row+="$_hud_cell"
  _hud_row_vw=$(( _hud_row_vw + _hud_cell_vw ))
}

# _hud_model_row <label_w> <model> [<effort>]
# "MDL  <model>  <effort>", the label padded to label_w columns to line up with the metric row below.
_hud_model_row() {
  local label_w=$1 model="$2" effort="${3:-}" label
  printf -v label "%-${label_w}s" "$HUD_LBL_MDL"
  measure_text "$model"
  _hud_row="${LB}${bold}${label}${rst}${HUD_VALUE}${model}${rst}"
  _hud_row_vw=$(( label_w + VIS_W ))
  if [ -n "$effort" ]; then
    _hud_icon_value "$ICON_EFFORT" "$C_ICON_EFFORT" "$effort"
    _hud_row_add gap
  fi
}

_hud_session_row() {
  _hud_row_start
  _hud_severity "$pct"
  _hud_labeled "$HUD_LBL_CTX" "${pct}%" "$_hud_sev";           _hud_row_add gap
  _hud_icon_value "$ICON_SESS" "$C_ICON_SESS" "$sess_fmt";   _hud_row_add gap
  _hud_labeled "$HUD_LBL_CACHE" "${cache_pct}%";              _hud_row_add gap
}

# _hud_metric_cell <label_w> <label> <pct> <reset> <icon_color> [left]
# "LABEL ▰▰▰▱▱▱▱▱ 42%  <icon>2h10m". "left" is passed on to _hud_severity. The cell is only as wide
# as the percentage needs, so its box grows a column when the percentage gains a digit. Outside
# the warning range the bar takes the theme's one bar color, not the gradient: the gradient ends
# near some themes' warning color.
_hud_metric_cell() {
  local label_w=$1 label="$2" value=$3 reset="$4" icon_color="$5"
  _hud_severity "$value" "${6:-}"
  local sev="$_hud_sev"

  local filled=$(( value * HUD_BAR_W / 100 ))
  [ "$filled" -gt "$HUD_BAR_W" ] && filled=$HUD_BAR_W
  local padded pct_str=" ${value}%" fill_str
  printf -v padded "%-${label_w}s" "$label"

  _hud_repeat "$BAR_FILLED" "$filled"
  fill_str="${sev:-$C_BAR}${_hud_r}${rst}"
  _hud_repeat "$BAR_EMPTY" $(( HUD_BAR_W - filled ))
  local bar_str="${fill_str}${BOFF}${_hud_r}${rst}"

  _hud_icon_value "$ICON_RESET" "$icon_color" "$reset"
  _hud_repeat " " "$HUD_CELL_GAP_W"
  _hud_cell="${LB}${bold}${padded}${rst}${bar_str}${sev:-$HUD_VALUE}${pct_str}${rst}${_hud_r}${_hud_cell}"
  _hud_cell_vw=$(( label_w + HUD_BAR_W + ${#pct_str} + HUD_CELL_GAP_W + _hud_cell_vw ))
}

# Sets _hud_cell to "<left padded to left_w> │ <right>".
_hud_two_columns() {
  local left="$1" left_vw=$2 left_w=$3 right="$4" right_vw=$5 sep_color="$6"
  _hud_repeat " " $(( left_w - left_vw ))
  _hud_cell="${left}${_hud_r} ${sep_color}│${rst} ${right}"
  _hud_cell_vw=$(( left_w + HUD_DIVIDER_W + right_vw ))
}

# ── Box ─────────────────────────────────────────────────────────
# _hud_box <abs_col> <content_w> <title> <mark> <row> <row_vw> [<row> <row_vw>]...
# Appends the box to _hud_lines: a top border, one line per row, a bottom border.
# Boxes drawn into the same _hud_lines must have the same number of rows.
# Empty title or mark leaves that border plain.
_hud_box() {
  local col=$1 content_w=$2 title="$3" mark="$4"
  shift 4
  local inner=$(( content_w + 2 ))
  local right_col=$(( col + inner + 1 ))
  local line line_index=0

  if [ -n "$title" ]; then
    local head="╭─ "
    local title_col=$(( col + ${#head} ))
    _hud_grad "$head" "$col"; line="$_hud_g"
    _hud_grad "$title" "$title_col" "$bold"; line+="$_hud_g"
    _hud_repeat "─" $(( inner - ${#title} - ${#head} ))
    _hud_grad " ${_hud_r}╮" $(( title_col + ${#title} )); line+="$_hud_g"
  else
    _hud_repeat "─" "$inner"
    _hud_grad "╭${_hud_r}╮" "$col"; line="$_hud_g"
  fi
  _hud_lines[0]+="$line"

  while [ "$#" -ge 2 ]; do
    line_index=$(( line_index + 1 ))
    _hud_grad "│" "$col"; line="$_hud_g"
    _hud_repeat " " $(( content_w - $2 ))
    line+=" ${1}${_hud_r} "
    _hud_grad "│" "$right_col"; line+="$_hud_g"
    _hud_lines[$line_index]+="$line"
    shift 2
  done
  line_index=$(( line_index + 1 ))

  if [ -n "$mark" ]; then
    local tail="${_hud_mark_gap}─╯"
    local lead=$(( inner - ${#mark} - ${#tail} ))
    local mark_col=$(( col + lead + 2 ))
    _hud_repeat "─" "$lead"
    _hud_grad "╰${_hud_r} " "$col"; line="$_hud_g"
    if [ "${DECO_USE_GRAD:-0}" = "1" ] || [ -z "${DECO_COLOR:-}" ]; then
      _hud_grad "$mark" "$mark_col"; line+="$_hud_g"
    else
      line+="${DECO_COLOR}${mark}${rst}"
    fi
    _hud_grad "$tail" $(( mark_col + ${#mark} )); line+="$_hud_g"
  else
    _hud_repeat "─" "$inner"
    _hud_grad "╰${_hud_r}╯" "$col"; line="$_hud_g"
  fi
  _hud_lines[$line_index]+="$line"
}

_hud_print_lines() {
  local line
  for line in "${_hud_lines[@]}"; do
    printf '%s\n' "$line"
  done
}

# ── Workspace ───────────────────────────────────────────────────
# Fits the directory and branch into $1 columns: the branch is cut first, then
# the directory falls back to its last component. The upstream marker is never
# cut. Sets _hud_ws_cwd / _hud_ws_branch / _hud_ws_up / _hud_ws_up_vw; fails when
# even the shortest form overflows.
_hud_fit_workspace() {
  local budget=$1 room
  _hud_ws_cwd="$short_dir"
  _hud_ws_branch="$git_branch"
  _hud_ws_up=""
  _hud_ws_up_vw=0

  if [ -n "$_hud_ws_branch" ]; then
    _hud_upstream_cell
    _hud_ws_up="$_hud_cell"; _hud_ws_up_vw=$_hud_cell_vw
    icon_cell "$ICON_GIT"
    room=$(( budget - ICON_CELL_W - _hud_ws_up_vw ))
    measure_text "$_hud_ws_branch"
    if [ "$VIS_W" -gt "$room" ]; then
      [ "$room" -le "$HUD_MIN_BRANCH_LEN" ] && return 1
      _hud_ellipsize "$_hud_ws_branch" "$room"
      _hud_ws_branch="$_hud_cut"
    fi
  fi

  icon_cell "$ICON_DIR"
  room=$(( budget - ICON_CELL_W ))
  measure_text "$_hud_ws_cwd"
  if [ "$VIS_W" -gt "$room" ]; then
    _hud_ws_cwd="${_hud_ws_cwd##*/}"
    measure_text "$_hud_ws_cwd"
  fi
  if [ "$VIS_W" -gt "$room" ]; then
    [ "$room" -lt 2 ] && return 1
    _hud_ellipsize "$_hud_ws_cwd" "$room"
    _hud_ws_cwd="$_hud_cut"
  fi
  return 0
}

# Sets _hud_cell to the upstream block "  <marker>[<ahead>N][ <behind>N]" and _hud_cell_vw to its
# width, or to nothing when the branch has no upstream state. Two leading spaces set the block
# apart from the branch; the marker and its arrows read as one item.
_hud_upstream_cell() {
  local marker="" block vw
  local ahead_color="${C_GIT_AHEAD:-$HUD_VALUE}" behind_color="${C_GIT_BEHIND:-$HUD_VALUE}"
  case "$git_upstream_state" in
    synced)   marker="$ICON_GIT_SYNCED" ;;
    none)     marker="$ICON_GIT_NOUPSTREAM" ;;
    diverged) marker="$ICON_GIT_DIVERGED" ;;
  esac
  _hud_cell=""; _hud_cell_vw=0
  [ -z "$marker" ] && return 0

  icon_cell "$marker"
  block="  ${C_ICON_UPSTREAM}${marker}${rst}${ICON_GAP}"
  vw=$(( 2 + ICON_CELL_W ))
  if [ "$git_upstream_state" = diverged ]; then
    if [ "$git_ahead" -gt 0 ]; then
      _hud_icon_value "$ICON_GIT_AHEAD" "$ahead_color" "$git_ahead" "$ahead_color"
      block+="$_hud_cell"; vw=$(( vw + _hud_cell_vw ))
    fi
    if [ "$git_ahead" -gt 0 ] && [ "$git_behind" -gt 0 ]; then
      block+=" "; vw=$(( vw + 1 ))
    fi
    if [ "$git_behind" -gt 0 ]; then
      _hud_icon_value "$ICON_GIT_BEHIND" "$behind_color" "$git_behind" "$behind_color"
      block+="$_hud_cell"; vw=$(( vw + _hud_cell_vw ))
    fi
  fi
  _hud_cell="$block"; _hud_cell_vw=$vw
}

# Sets _hud_row1/_hud_row1_vw and _hud_row2/_hud_row2_vw from the fitted workspace values.
_hud_workspace_rows() {
  _hud_icon_value "$ICON_DIR" "$C_ICON_DIR" "$_hud_ws_cwd"
  _hud_row1="$_hud_cell"; _hud_row1_vw=$_hud_cell_vw
  _hud_row2=""
  _hud_row2_vw=0
  [ -z "$_hud_ws_branch" ] && return 0

  _hud_icon_value "$ICON_GIT" "$C_ICON_GIT" "$_hud_ws_branch"
  _hud_row2="${_hud_cell}${_hud_ws_up}"
  _hud_row2_vw=$(( _hud_cell_vw + _hud_ws_up_vw ))
}

# ── Full layout ─────────────────────────────────────────────────
# render_full <available_width>
# A terminal too narrow for every enabled box sheds boxes before giving up the
# layout: codex first, then workspace, so the claude box is the last to go.
# Fails without printing when not even that fits.
render_full() {
  local avail=$1
  local -a boxes=()
  [ "$sec_workspace" = "true" ] && boxes+=(workspace)
  [ "$sec_claude" = "true" ] && boxes+=(claude)
  [ "$sec_codex" = "true" ] && boxes+=(codex)
  [ "${#boxes[@]}" -eq 0 ] && return 0
  _hud_render_boxes "$avail" "${boxes[@]}" && return 0

  if [ "$sec_codex" = "true" ] && [ "${#boxes[@]}" -gt 1 ]; then
    boxes=("${boxes[@]:0:$(( ${#boxes[@]} - 1 ))}")
    _hud_render_boxes "$avail" "${boxes[@]}" && return 0
  fi
  if [ "${#boxes[@]}" -eq 2 ]; then
    _hud_render_boxes "$avail" claude && return 0
  fi
  return 1
}

# _hud_render_boxes <available_width> <box>...
# Draws the named boxes (workspace, claude, codex) left to right; fails without
# printing when they cannot fit side by side.
_hud_render_boxes() {
  local avail=$1
  shift
  local -a boxes=("$@")
  local count=${#boxes[@]}
  local last="${boxes[$(( count - 1 ))]}"
  local name has_workspace=0 has_claude=0 has_codex=0
  for name in "${boxes[@]}"; do
    case "$name" in
      workspace) has_workspace=1 ;;
      claude)    has_claude=1 ;;
      codex)     has_codex=1 ;;
    esac
  done
  _hud_theme_mark

  local claude_w=0 codex_w=0 workspace_w=0
  local claude_row1="" claude_row1_vw=0 claude_row2="" claude_row2_vw=0
  local codex_row1="" codex_row1_vw=0 codex_row2="" codex_row2_vw=0

  if [ "$has_claude" = 1 ]; then
    # The longest labels (MDL, CTX) take one space; 5H and WK pad up to them.
    local label_w=$(( ${#HUD_LBL_MDL} + 1 ))
    local model="" model_vw session="" session_vw five="" five_vw week="" week_vw left_w
    _hud_model_row "$label_w" "$model_name" "$effort_level"
    model="$_hud_row"; model_vw=$_hud_row_vw
    _hud_session_row
    session="$_hud_row"; session_vw=$_hud_row_vw
    _hud_metric_cell "$label_w" "$HUD_LBL_5H" "$rl_5h_pct" "$rl_5h_reset_fmt" "${C_ICON_RESET_5H:-$C_ICON_RESET}"
    five="$_hud_cell"; five_vw=$_hud_cell_vw
    _hud_metric_cell "$label_w" "$HUD_LBL_WK" "$rl_wk_pct" "$rl_wk_reset_fmt" "${C_ICON_RESET_WK:-$C_ICON_RESET}"
    week="$_hud_cell"; week_vw=$_hud_cell_vw

    _hud_max "$model_vw" "$five_vw"; left_w=$_hud_m
    _hud_two_columns "$model" "$model_vw" "$left_w" "$session" "$session_vw" "${C_SEP_CL_CACHE:-$HUD_SEP}"
    claude_row1="$_hud_cell"; claude_row1_vw=$_hud_cell_vw
    _hud_two_columns "$five" "$five_vw" "$left_w" "$week" "$week_vw" "${C_SEP_CL_5H:-$HUD_SEP}"
    claude_row2="$_hud_cell"; claude_row2_vw=$_hud_cell_vw

    _hud_max "$claude_row1_vw" "$claude_row2_vw"; claude_w=$_hud_m
    _hud_min_content_w claude "$last"
    _hud_max "$claude_w" "$_hud_m"; claude_w=$_hud_m
  fi

  if [ "$has_codex" = 1 ]; then
    local codex_label_w=$(( ${#HUD_LBL_LEFT} + 1 ))
    _hud_model_row "$codex_label_w" "$codex_model" "$codex_effort"
    codex_row1="$_hud_row"; codex_row1_vw=$_hud_row_vw
    _hud_metric_cell "$codex_label_w" "$HUD_LBL_LEFT" "$codex_left_pct" "$codex_reset_fmt" "$C_ICON_RESET" left
    codex_row2="$_hud_cell"; codex_row2_vw=$_hud_cell_vw

    _hud_max "$codex_row1_vw" "$codex_row2_vw"; codex_w=$_hud_m
    _hud_min_content_w codex "$last"
    _hud_max "$codex_w" "$_hud_m"; codex_w=$_hud_m
  fi

  local total=$(( (count - 1) * HUD_GAP ))
  [ "$has_claude" = 1 ] && total=$(( total + claude_w + HUD_BOX_CHROME ))
  [ "$has_codex" = 1 ] && total=$(( total + codex_w + HUD_BOX_CHROME ))

  if [ "$has_workspace" = 1 ]; then
    # The agent boxes keep their full width; the workspace takes what is left.
    local budget=$(( avail - total - HUD_BOX_CHROME ))
    _hud_min_content_w workspace "$last"
    local workspace_min=$_hud_m
    [ "$budget" -lt "$workspace_min" ] && return 1
    _hud_fit_workspace "$budget" || return 1
    _hud_workspace_rows
    _hud_max "$_hud_row1_vw" "$_hud_row2_vw"
    _hud_max "$_hud_m" "$workspace_min"; workspace_w=$_hud_m
    total=$(( total + workspace_w + HUD_BOX_CHROME ))
  fi
  [ "$total" -gt "$avail" ] && return 1

  HUD_TOTAL_W=$total
  _hud_lines=()
  local col=0 mark index=0
  for name in "${boxes[@]}"; do
    index=$(( index + 1 ))
    mark=""
    [ "$name" = "$last" ] && mark="$_hud_mark"

    case "$name" in
      workspace)
        _hud_box "$col" "$workspace_w" workspace "$mark" \
          "$_hud_row1" "$_hud_row1_vw" "$_hud_row2" "$_hud_row2_vw"
        col=$(( col + workspace_w ))
        ;;
      claude)
        _hud_box "$col" "$claude_w" claude "$mark" \
          "$claude_row1" "$claude_row1_vw" "$claude_row2" "$claude_row2_vw"
        col=$(( col + claude_w ))
        ;;
      codex)
        _hud_box "$col" "$codex_w" codex "$mark" \
          "$codex_row1" "$codex_row1_vw" "$codex_row2" "$codex_row2_vw"
        col=$(( col + codex_w ))
        ;;
    esac

    col=$(( col + HUD_BOX_CHROME + HUD_GAP ))
    if [ "$index" -lt "$count" ]; then
      _hud_repeat " " "$HUD_GAP"
      local line_index
      for line_index in "${!_hud_lines[@]}"; do _hud_lines[$line_index]+="$_hud_r"; done
    fi
  done

  _hud_print_lines
}

# ── Compact layout ──────────────────────────────────────────────
# _hud_compact_usage <label> <pct> <reset> <icon_color> <show_reset>
_hud_compact_usage() {
  _hud_severity "$2"
  _hud_labeled "$1" "${2}%" "$_hud_sev"; _hud_row_add divider
  if [ "$5" = 1 ]; then
    _hud_icon_value "$ICON_RESET" "$4" "$3"; _hud_row_add space
  fi
}

# _hud_compact_row <dir> <branch> <model> <hidden_pieces>
# Builds the compact row. hidden_pieces is a space-separated list out of
# branch, model, five_reset, week and week_reset.
_hud_compact_row() {
  local dir="$1" branch="$2" model="$3" hidden=" $4 "
  local show_five_reset=1 show_week_reset=1
  [[ "$hidden" == *" five_reset "* ]] && show_five_reset=0
  [[ "$hidden" == *" week_reset "* ]] && show_week_reset=0

  _hud_row_start
  if [ "$sec_workspace" = "true" ]; then
    _hud_icon_value "$ICON_DIR" "$C_ICON_DIR" "$dir"; _hud_row_add divider
    if [[ "$hidden" != *" branch "* ]]; then
      _hud_icon_value "$ICON_GIT" "$C_ICON_GIT" "$branch"; _hud_row_add divider
    fi
  fi
  [ "$sec_claude" = "true" ] || return 0
  if [[ "$hidden" != *" model "* ]]; then
    _hud_labeled "$HUD_LBL_MDL" "$model"; _hud_row_add divider
  fi
  _hud_compact_usage "$HUD_LBL_5H" "$rl_5h_pct" "$rl_5h_reset_fmt" \
    "${C_ICON_RESET_5H:-$C_ICON_RESET}" "$show_five_reset"
  if [[ "$hidden" != *" week "* ]]; then
    _hud_compact_usage "$HUD_LBL_WK" "$rl_wk_pct" "$rl_wk_reset_fmt" \
      "${C_ICON_RESET_WK:-$C_ICON_RESET}" "$show_week_reset"
  fi
  _hud_severity "$pct"
  _hud_labeled "$HUD_LBL_CTX" "${pct}%" "$_hud_sev"; _hud_row_add divider
}

# render_compact <available_width>
# One untitled single-row box: directory and branch when the workspace section
# is on, model, 5H, WK and CTX when the claude section is on. As the width
# shrinks it drops one piece at a time (details before whole items), then cuts
# the directory name, and fails without printing when that still overflows.
render_compact() {
  local avail=$1
  local room=$(( avail - HUD_BOX_CHROME ))

  local dir="…/${short_dir##*/}"
  if [[ "$short_dir" == "$HOME" || "$short_dir" == "~" ]]; then dir="~"; fi
  _hud_ellipsize "$git_branch" $(( COMPACT_BRANCH_LEN + 1 ))
  local branch="$_hud_cut"
  shorten_model_name "$model_name"
  local model="$SHORT_MODEL"

  local hidden="" piece
  [ -z "$branch" ] && hidden="branch"
  for piece in week_reset five_reset model week branch; do
    _hud_compact_row "$dir" "$branch" "$model" "$hidden"
    [ "$_hud_row_vw" -le "$room" ] && break
    hidden+=" $piece"
  done
  _hud_compact_row "$dir" "$branch" "$model" "$hidden"
  if [ "$_hud_row_vw" -gt "$room" ]; then
    [ "$sec_workspace" = "true" ] || return 1
    measure_text "$dir"
    local dir_room=$(( VIS_W - (_hud_row_vw - room) ))
    [ "$dir_room" -lt "$HUD_MIN_COMPACT_DIR_LEN" ] && return 1
    _hud_ellipsize "$dir" "$dir_room"
    _hud_compact_row "$_hud_cut" "$branch" "$model" "$hidden"
  fi
  [ "$_hud_row_vw" -eq 0 ] && return 1

  HUD_TOTAL_W=$(( _hud_row_vw + HUD_BOX_CHROME ))
  _hud_lines=()
  _hud_theme_mark
  _hud_box 0 "$_hud_row_vw" "" "$_hud_mark" "$_hud_row" "$_hud_row_vw"
  _hud_print_lines
}
