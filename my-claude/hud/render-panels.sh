#!/bin/bash
# render-panels.sh — side-by-side boxed HUD and its single-box compact fallback
# source'd by statusline.sh after render.sh and the theme are loaded
#
# One gradient runs across the whole HUD instead of restarting per box, so
# every border character is colored by its absolute column (PN_TOTAL_W is the
# HUD width). Layout is therefore two passes: measure all boxes, then paint.
#
# Reads the values statusline.sh computed: short_dir, git_branch,
# git_upstream_state, git_ahead, git_behind, model_name, effort_level, pct,
# sess_fmt, cache_pct, rl_5h_pct, rl_5h_reset_fmt, rl_wk_pct, rl_wk_reset_fmt,
# codex_model, codex_effort, codex_left_pct, codex_reset_fmt, sec_*.
# From render.sh it takes the icons, the severity thresholds and shorten_model_name.
#
# Written for bash 3.2 (macOS /bin/bash): results come back through _pn_*
# globals instead of command substitution to keep the per-render fork count low.

PN_GAP=1
PN_BAR_W=8
PN_BOX_CHROME=4          # two borders plus one padding column on each side
PN_DIVIDER_W=3           # " │ "
PN_CELL_GAP_W=2
PN_METRIC_LABEL_W=5      # label column: the longest label (LEFT) and one space
PN_MIN_BRANCH_LEN=7
PN_MIN_COMPACT_DIR_LEN=3  # "…/…"

PN_LBL_5H='5H'
PN_LBL_WK='WK'
PN_LBL_CTX='CTX'
PN_LBL_CACHE='CACHE'
PN_LBL_LEFT='LEFT'
ICON_SESS_PANELS=$'\xf3\xb0\x94\x9f'   # U+F051F md-timer_sand

# Values share one neutral gray in every theme; only labels and icons take the theme color.
PN_VALUE="$(fg 216 222 233)"
PN_SEP="${C_SEP:-$FD}"
PN_TOTAL_W=1

# ── Primitives ──────────────────────────────────────────────────
# Sets _pn_g to $1 with each character colored for absolute column $2 onward.
_pn_grad() {
  local text="$1" col=$2 style="${3:-}"
  local i pos r g b piece max=$PN_TOTAL_W
  [ "$max" -lt 1 ] && max=1
  _pn_g=""
  for ((i=0; i<${#text}; i++)); do
    pos=$(( col + i ))
    [ "$pos" -ge "$max" ] && pos=$(( max - 1 ))
    r=$(( GRAD_START_R + (GRAD_END_R - GRAD_START_R) * pos / max ))
    g=$(( GRAD_START_G + (GRAD_END_G - GRAD_START_G) * pos / max ))
    b=$(( GRAD_START_B + (GRAD_END_B - GRAD_START_B) * pos / max ))
    printf -v piece '\033[38;2;%d;%d;%dm%s' "$r" "$g" "$b" "${text:$i:1}"
    _pn_g+="$piece"
  done
  _pn_g="${style}${_pn_g}${rst}"
}

# Sets _pn_r to $1 repeated $2 times.
_pn_repeat() {
  local n=$2
  [ "$n" -lt 0 ] && n=0
  printf -v _pn_r '%*s' "$n" ''
  _pn_r="${_pn_r// /$1}"
}

_pn_max() { if [ "$1" -gt "$2" ]; then _pn_m=$1; else _pn_m=$2; fi; }

# Sets _pn_cut to $1 shortened to at most $2 columns, ending in … when cut.
_pn_ellipsize() {
  local text="$1" limit=$2
  measure_text "$text"
  if [ "$VIS_W" -le "$limit" ]; then
    _pn_cut="$text"
  else
    [ "$limit" -lt 2 ] && limit=2
    measure_text "$text" $(( limit - 1 ))
    _pn_cut="${VIS_CUT}…"
  fi
}

# Sets _pn_sev to the warning color for percentage $1, or to "" when it is in
# the normal range. $2=1 means $1 counts what is left, so low values are the dangerous ones.
_pn_severity() {
  local value=$1 remaining="${2:-0}"
  [[ "$value" =~ ^[0-9]+$ ]] || value=0
  _pn_sev=""
  if [ "$remaining" = 1 ]; then
    if [ "$value" -le "$LEFT_CRIT_PCT" ]; then _pn_sev="$C_CRIT"
    elif [ "$value" -le "$LEFT_WARN_PCT" ]; then _pn_sev="$C_WARN"
    fi
  elif [ "$value" -ge "$SEV_CRIT_PCT" ]; then _pn_sev="$C_CRIT"
  elif [ "$value" -ge "$SEV_WARN_PCT" ]; then _pn_sev="$C_WARN"
  fi
  return 0
}

# Sets _pn_mark to the theme mark without the padding DECO_FMT adds for the classic frame.
_pn_theme_mark() {
  _pn_mark="${DECO_FMT/\%s/$DECO_ICON}"
  _pn_mark="${_pn_mark#"${_pn_mark%%[! ]*}"}"
  _pn_mark="${_pn_mark%"${_pn_mark##*[! ]}"}"
}

# Narrowest content width that still fits box $1's title, plus the mark when it is the last box $2.
_pn_min_content_w() {
  local name="$1" last="$2"
  _pn_m=$(( ${#name} + 1 ))
  if [ "$name" = "$last" ] && [ -n "$_pn_mark" ]; then
    _pn_max "$_pn_m" $(( ${#_pn_mark} + 2 ))
  fi
}

# ── Cells (set _pn_cell and _pn_cell_vw) ────────────────────────
# _pn_labeled <label> <value> [<value_color>]
_pn_labeled() {
  local label="$1" value="$2" color="${3:-$PN_VALUE}"
  _pn_cell="${LB}${bold}${label} ${rst}${color}${value}${rst}"
  _pn_cell_vw=$(( ${#label} + 1 + ${#value} ))
}

# _pn_icon_value <icon> <icon_color> <value>
_pn_icon_value() {
  measure_text "$3"
  icon_cell "$1"
  _pn_cell="${2}${1}${rst}${ICON_GAP}${PN_VALUE}${3}${rst}"
  _pn_cell_vw=$(( ICON_CELL_W + VIS_W ))
}

# ── Rows (accumulate cells in _pn_row and _pn_row_vw) ───────────
_pn_row_start() { _pn_row=""; _pn_row_vw=0; }

# Appends the current cell, separated from the previous one by a gap, a divider or a space.
_pn_row_add() {
  if [ -n "$_pn_row" ]; then
    case "${1:-gap}" in
      divider) _pn_row+=" ${PN_SEP}│${rst} "; _pn_row_vw=$(( _pn_row_vw + PN_DIVIDER_W )) ;;
      space)   _pn_row+=" ";                  _pn_row_vw=$(( _pn_row_vw + 1 )) ;;
      *)       _pn_repeat " " "$PN_CELL_GAP_W"
               _pn_row+="$_pn_r";             _pn_row_vw=$(( _pn_row_vw + PN_CELL_GAP_W )) ;;
    esac
  fi
  _pn_row+="$_pn_cell"
  _pn_row_vw=$(( _pn_row_vw + _pn_cell_vw ))
}

# "MDL  <model>  <effort>", the label padded to $3 columns to line up with the metric row below.
_pn_model_row() {
  local model="$1" effort="${2:-}" label_w="${3:-$PN_METRIC_LABEL_W}" label
  printf -v label "%-${label_w}s" "$LBL_MDL"
  _pn_row="${LB}${bold}${label}${rst}${PN_VALUE}${model}${rst}"
  _pn_row_vw=$(( label_w + ${#model} ))
  if [ -n "$effort" ]; then
    _pn_icon_value "$ICON_EFFORT" "$C_ICON_EFFORT" "$effort"
    _pn_row_add gap
  fi
}

_pn_session_row() {
  _pn_row_start
  _pn_severity "$pct"
  _pn_labeled "$PN_LBL_CTX" "${pct}%" "$_pn_sev";                   _pn_row_add gap
  _pn_icon_value "$ICON_SESS_PANELS" "$C_ICON_SESS" "$sess_fmt";    _pn_row_add gap
  _pn_labeled "$PN_LBL_CACHE" "${cache_pct}%";                      _pn_row_add gap
}

# Sets _pn_m to the width of the metric cell "LABEL ▰▰▰▱▱▱▱▱ 42%  <icon>2h10m": label column $1,
# percentage $2, reset text $3. The cell is only as wide as the percentage needs, so its box grows
# a column when the percentage gains a digit.
_pn_metric_w() {
  local value="$2"
  [[ "$value" =~ ^[0-9]+$ ]] || value=0
  icon_cell "$ICON_RESET"
  _pn_m=$(( $1 + PN_BAR_W + 1 + ${#value} + 1 + PN_CELL_GAP_W + ICON_CELL_W + ${#3} ))
}

# _pn_metric_cell <label> <pct> <reset> <icon_color> <abs_col> [remaining] [label_w]
# remaining is passed on to _pn_severity. Outside the warning range the bar takes the gradient.
_pn_metric_cell() {
  local label="$1" value="$2" reset="$3" icon_color="$4" col=$5 remaining="${6:-0}"
  local label_w="${7:-$PN_METRIC_LABEL_W}"
  [[ "$value" =~ ^[0-9]+$ ]] || value=0
  _pn_severity "$value" "$remaining"
  local sev="$_pn_sev"

  local filled=$(( value * PN_BAR_W / 100 ))
  [ "$filled" -gt "$PN_BAR_W" ] && filled=$PN_BAR_W
  local padded pct_str=" ${value}%" fill_str
  printf -v padded "%-${label_w}s" "$label"

  _pn_repeat "$BAR_FILLED" "$filled"
  if [ -n "$sev" ]; then
    fill_str="${sev}${_pn_r}${rst}"
  else
    _pn_grad "$_pn_r" $(( col + label_w ))
    fill_str="$_pn_g"
  fi
  _pn_repeat "$BAR_EMPTY" $(( PN_BAR_W - filled ))
  local bar_str="${fill_str}${BOFF}${_pn_r}${rst}"

  _pn_icon_value "$ICON_RESET" "$icon_color" "$reset"
  _pn_repeat " " "$PN_CELL_GAP_W"
  _pn_cell="${LB}${bold}${padded}${rst}${bar_str}${sev:-$PN_VALUE}${pct_str}${rst}${_pn_r}${_pn_cell}"
  _pn_metric_w "$label_w" "$value" "$reset"
  _pn_cell_vw=$_pn_m
}

# Sets _pn_cell to "<left padded to left_w> │ <right>".
_pn_two_columns() {
  local left="$1" left_vw=$2 left_w=$3 right="$4" right_vw=$5 sep_color="$6"
  _pn_repeat " " $(( left_w - left_vw ))
  _pn_cell="${left}${_pn_r} ${sep_color}│${rst} ${right}"
  _pn_cell_vw=$(( left_w + PN_DIVIDER_W + right_vw ))
}

# ── Box ─────────────────────────────────────────────────────────
# _pn_box <abs_col> <content_w> <title> <mark> <row> <row_vw> [<row> <row_vw>]...
# Appends the box to _pn_lines: a top border, one line per row, a bottom border.
# Boxes drawn into the same _pn_lines must have the same number of rows.
# Empty title or mark leaves that border plain.
_pn_box() {
  local col=$1 content_w=$2 title="$3" mark="$4"
  shift 4
  local inner=$(( content_w + 2 ))
  local right_col=$(( col + inner + 1 ))
  local line line_index=0

  if [ -n "$title" ]; then
    local head="╭─ "
    local title_col=$(( col + ${#head} ))
    _pn_grad "$head" "$col"; line="$_pn_g"
    _pn_grad "$title" "$title_col" "$bold"; line+="$_pn_g"
    _pn_repeat "─" $(( inner - ${#title} - ${#head} ))
    _pn_grad " ${_pn_r}╮" $(( title_col + ${#title} )); line+="$_pn_g"
  else
    _pn_repeat "─" "$inner"
    _pn_grad "╭${_pn_r}╮" "$col"; line="$_pn_g"
  fi
  _pn_lines[0]+="$line"

  while [ "$#" -ge 2 ]; do
    line_index=$(( line_index + 1 ))
    _pn_grad "│" "$col"; line="$_pn_g"
    _pn_repeat " " $(( content_w - $2 ))
    line+=" ${1}${_pn_r} "
    _pn_grad "│" "$right_col"; line+="$_pn_g"
    _pn_lines[$line_index]+="$line"
    shift 2
  done
  line_index=$(( line_index + 1 ))

  if [ -n "$mark" ]; then
    local tail=" ─╯"
    local lead=$(( inner - ${#mark} - ${#tail} ))
    local mark_col=$(( col + lead + 2 ))
    _pn_repeat "─" "$lead"
    _pn_grad "╰${_pn_r} " "$col"; line="$_pn_g"
    if [ "${DECO_USE_GRAD:-0}" = "1" ] || [ -z "${DECO_COLOR:-}" ]; then
      _pn_grad "$mark" "$mark_col"; line+="$_pn_g"
    else
      line+="${DECO_COLOR}${mark}${rst}"
    fi
    _pn_grad "$tail" $(( mark_col + ${#mark} )); line+="$_pn_g"
  else
    _pn_repeat "─" "$inner"
    _pn_grad "╰${_pn_r}╯" "$col"; line="$_pn_g"
  fi
  _pn_lines[$line_index]+="$line"
}

_pn_print_lines() {
  local line
  for line in "${_pn_lines[@]}"; do
    printf '%s\n' "$line"
  done
}

# ── Workspace ───────────────────────────────────────────────────
# Fits the directory and branch into $1 columns: the branch is cut first, then
# the directory falls back to its last component. The upstream marker is never
# cut. Sets _pn_ws_cwd / _pn_ws_branch / _pn_ws_up_vw; fails when even the
# shortest form overflows.
_pn_fit_workspace() {
  local budget=$1 room
  _pn_ws_cwd="$short_dir"
  _pn_ws_branch="$git_branch"
  _pn_ws_up_vw=0

  if [ -n "$_pn_ws_branch" ]; then
    _pn_ws_up_vw=$(_ws_upstream_vw "$git_upstream_state" "$git_ahead" "$git_behind")
    icon_cell "$ICON_GIT"
    room=$(( budget - ICON_CELL_W - _pn_ws_up_vw ))
    measure_text "$_pn_ws_branch"
    if [ "$VIS_W" -gt "$room" ]; then
      [ "$room" -le "$PN_MIN_BRANCH_LEN" ] && return 1
      _pn_ellipsize "$_pn_ws_branch" "$room"
      _pn_ws_branch="$_pn_cut"
    fi
  fi

  icon_cell "$ICON_DIR"
  room=$(( budget - ICON_CELL_W ))
  measure_text "$_pn_ws_cwd"
  if [ "$VIS_W" -gt "$room" ]; then
    _pn_ws_cwd="${_pn_ws_cwd##*/}"
    measure_text "$_pn_ws_cwd"
  fi
  if [ "$VIS_W" -gt "$room" ]; then
    [ "$room" -lt 2 ] && return 1
    _pn_ellipsize "$_pn_ws_cwd" "$room"
    _pn_ws_cwd="$_pn_cut"
  fi
  return 0
}

# Sets _pn_row1/_pn_row1_vw and _pn_row2/_pn_row2_vw from the fitted workspace values.
_pn_workspace_rows() {
  _pn_icon_value "$ICON_DIR" "$C_ICON_DIR" "$_pn_ws_cwd"
  _pn_row1="$_pn_cell"; _pn_row1_vw=$_pn_cell_vw
  _pn_row2=""
  _pn_row2_vw=0
  [ -z "$_pn_ws_branch" ] && return 0

  local upstream="" marker=""
  case "$git_upstream_state" in
    synced)   marker="$ICON_GIT_SYNCED" ;;
    none)     marker="$ICON_GIT_NOUPSTREAM" ;;
    diverged) marker="$ICON_GIT_DIVERGED" ;;
  esac
  if [ -n "$marker" ]; then
    icon_cell "$marker"
    upstream="  ${C_ICON_UPSTREAM}${marker}${rst}${ICON_GAP}"
  fi
  if [ "$git_upstream_state" = diverged ]; then
    if [ "$git_ahead" -gt 0 ]; then
      _pn_icon_value "$ICON_GIT_AHEAD" "$PN_VALUE" "$git_ahead"; upstream+="$_pn_cell"
    fi
    [ "$git_ahead" -gt 0 ] && [ "$git_behind" -gt 0 ] && upstream+=" "
    if [ "$git_behind" -gt 0 ]; then
      _pn_icon_value "$ICON_GIT_BEHIND" "$PN_VALUE" "$git_behind"; upstream+="$_pn_cell"
    fi
  fi
  _pn_icon_value "$ICON_GIT" "$C_ICON_GIT" "$_pn_ws_branch"
  _pn_row2="${_pn_cell}${upstream}"
  _pn_row2_vw=$(( _pn_cell_vw + _pn_ws_up_vw ))
}

# ── Full layout ─────────────────────────────────────────────────
# render_panels <available_width>
# A terminal too narrow for every enabled box sheds boxes before giving up the
# layout: codex first, then workspace, so the claude box is the last to go.
# Fails without printing when not even that fits.
render_panels() {
  local avail=$1
  local -a boxes=()
  [ "$sec_workspace" = "true" ] && boxes+=(workspace)
  [ "$sec_claude" = "true" ] && boxes+=(claude)
  [ "$sec_codex" = "true" ] && boxes+=(codex)
  [ "${#boxes[@]}" -eq 0 ] && return 0
  _pn_render_boxes "$avail" "${boxes[@]}" && return 0

  if [ "$sec_codex" = "true" ] && [ "${#boxes[@]}" -gt 1 ]; then
    boxes=("${boxes[@]:0:$(( ${#boxes[@]} - 1 ))}")
    _pn_render_boxes "$avail" "${boxes[@]}" && return 0
  fi
  if [ "${#boxes[@]}" -eq 2 ]; then
    _pn_render_boxes "$avail" claude && return 0
  fi
  return 1
}

# _pn_render_boxes <available_width> <box>...
# Draws the named boxes (workspace, claude, codex) left to right; fails without
# printing when they cannot fit side by side.
_pn_render_boxes() {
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
  _pn_theme_mark

  local claude_w=0 codex_w=0 workspace_w=0
  local claude_model_cell="" claude_model_vw=0 claude_session="" claude_session_vw=0
  local claude_left_w=0 codex_model_cell="" codex_model_vw=0

  # The claude box's longest labels (MDL, CTX) take one space; 5H and WK pad up to them.
  local claude_label_w=$(( ${#LBL_MDL} + 1 )) metric_w
  if [ "$has_claude" = 1 ]; then
    _pn_model_row "$model_name" "$effort_level" "$claude_label_w"
    claude_model_cell="$_pn_row"; claude_model_vw=$_pn_row_vw
    _pn_session_row
    claude_session="$_pn_row"; claude_session_vw=$_pn_row_vw
    _pn_metric_w "$claude_label_w" "$rl_5h_pct" "$rl_5h_reset_fmt"; metric_w=$_pn_m
    _pn_max "$claude_model_vw" "$metric_w"
    claude_left_w=$_pn_m
    _pn_metric_w "$claude_label_w" "$rl_wk_pct" "$rl_wk_reset_fmt"; metric_w=$_pn_m
    _pn_max "$claude_session_vw" "$metric_w"
    claude_w=$(( claude_left_w + PN_DIVIDER_W + _pn_m ))
    _pn_min_content_w claude "$last"
    _pn_max "$claude_w" "$_pn_m"; claude_w=$_pn_m
  fi

  if [ "$has_codex" = 1 ]; then
    _pn_model_row "$codex_model" "$codex_effort"
    codex_model_cell="$_pn_row"; codex_model_vw=$_pn_row_vw
    _pn_metric_w "$PN_METRIC_LABEL_W" "$codex_left_pct" "$codex_reset_fmt"; metric_w=$_pn_m
    _pn_max "$codex_model_vw" "$metric_w"
    codex_w=$_pn_m
    _pn_min_content_w codex "$last"
    _pn_max "$codex_w" "$_pn_m"; codex_w=$_pn_m
  fi

  local total=$(( (count - 1) * PN_GAP ))
  [ "$has_claude" = 1 ] && total=$(( total + claude_w + PN_BOX_CHROME ))
  [ "$has_codex" = 1 ] && total=$(( total + codex_w + PN_BOX_CHROME ))

  if [ "$has_workspace" = 1 ]; then
    # The agent boxes keep their full width; the workspace takes what is left.
    local budget=$(( avail - total - PN_BOX_CHROME ))
    _pn_min_content_w workspace "$last"
    local workspace_min=$_pn_m
    [ "$budget" -lt "$workspace_min" ] && return 1
    _pn_fit_workspace "$budget" || return 1
    _pn_workspace_rows
    _pn_max "$_pn_row1_vw" "$_pn_row2_vw"
    _pn_max "$_pn_m" "$workspace_min"; workspace_w=$_pn_m
    total=$(( total + workspace_w + PN_BOX_CHROME ))
  fi
  [ "$total" -gt "$avail" ] && return 1

  PN_TOTAL_W=$total
  _pn_lines=()
  local col=0 mark content_col index=0
  for name in "${boxes[@]}"; do
    index=$(( index + 1 ))
    mark=""
    [ "$name" = "$last" ] && mark="$_pn_mark"
    content_col=$(( col + 2 ))

    case "$name" in
      workspace)
        _pn_box "$col" "$workspace_w" workspace "$mark" \
          "$_pn_row1" "$_pn_row1_vw" "$_pn_row2" "$_pn_row2_vw"
        col=$(( col + workspace_w ))
        ;;
      claude)
        local row1 row1_vw row2 row2_vw five five_vw
        _pn_two_columns "$claude_model_cell" "$claude_model_vw" "$claude_left_w" \
          "$claude_session" "$claude_session_vw" "${C_SEP_CL_CACHE:-$PN_SEP}"
        row1="$_pn_cell"; row1_vw=$_pn_cell_vw
        _pn_metric_cell "$PN_LBL_5H" "$rl_5h_pct" "$rl_5h_reset_fmt" "${C_ICON_RESET_5H:-$C_ICON_RESET}" \
          "$content_col" 0 "$claude_label_w"
        five="$_pn_cell"; five_vw=$_pn_cell_vw
        _pn_metric_cell "$PN_LBL_WK" "$rl_wk_pct" "$rl_wk_reset_fmt" "${C_ICON_RESET_WK:-$C_ICON_RESET}" \
          $(( content_col + claude_left_w + PN_DIVIDER_W )) 0 "$claude_label_w"
        _pn_two_columns "$five" "$five_vw" "$claude_left_w" \
          "$_pn_cell" "$_pn_cell_vw" "${C_SEP_CL_5H:-$PN_SEP}"
        row2="$_pn_cell"; row2_vw=$_pn_cell_vw
        _pn_box "$col" "$claude_w" claude "$mark" "$row1" "$row1_vw" "$row2" "$row2_vw"
        col=$(( col + claude_w ))
        ;;
      codex)
        _pn_metric_cell "$PN_LBL_LEFT" "$codex_left_pct" "$codex_reset_fmt" "$C_ICON_RESET" "$content_col" 1
        _pn_box "$col" "$codex_w" codex "$mark" \
          "$codex_model_cell" "$codex_model_vw" "$_pn_cell" "$_pn_cell_vw"
        col=$(( col + codex_w ))
        ;;
    esac

    col=$(( col + PN_BOX_CHROME + PN_GAP ))
    if [ "$index" -lt "$count" ]; then
      _pn_repeat " " "$PN_GAP"
      local line_index
      for line_index in "${!_pn_lines[@]}"; do _pn_lines[$line_index]+="$_pn_r"; done
    fi
  done

  _pn_print_lines
}

# ── Compact layout ──────────────────────────────────────────────
# _pn_compact_usage <label> <pct> <reset> <icon_color> <show_reset>
_pn_compact_usage() {
  _pn_severity "$2"
  _pn_labeled "$1" "${2}%" "$_pn_sev"; _pn_row_add divider
  if [ "$5" = 1 ]; then
    _pn_icon_value "$ICON_RESET" "$4" "$3"; _pn_row_add space
  fi
}

# _pn_compact_row <dir> <branch> <model> <hidden_pieces>
# Builds the compact row. hidden_pieces is a space-separated list out of
# branch, model, five_reset, week and week_reset.
_pn_compact_row() {
  local dir="$1" branch="$2" model="$3" hidden=" $4 "
  local show_five_reset=1 show_week_reset=1
  [[ "$hidden" == *" five_reset "* ]] && show_five_reset=0
  [[ "$hidden" == *" week_reset "* ]] && show_week_reset=0

  _pn_row_start
  if [ "$sec_workspace" = "true" ]; then
    _pn_icon_value "$ICON_DIR" "$C_ICON_DIR" "$dir"; _pn_row_add divider
    if [[ "$hidden" != *" branch "* ]]; then
      _pn_icon_value "$ICON_GIT" "$C_ICON_GIT" "$branch"; _pn_row_add divider
    fi
  fi
  [ "$sec_claude" = "true" ] || return 0
  if [[ "$hidden" != *" model "* ]]; then
    _pn_labeled "$LBL_MDL" "$model"; _pn_row_add divider
  fi
  _pn_compact_usage "$PN_LBL_5H" "$rl_5h_pct" "$rl_5h_reset_fmt" \
    "${C_ICON_RESET_5H:-$C_ICON_RESET}" "$show_five_reset"
  if [[ "$hidden" != *" week "* ]]; then
    _pn_compact_usage "$PN_LBL_WK" "$rl_wk_pct" "$rl_wk_reset_fmt" \
      "${C_ICON_RESET_WK:-$C_ICON_RESET}" "$show_week_reset"
  fi
  _pn_severity "$pct"
  _pn_labeled "$PN_LBL_CTX" "${pct}%" "$_pn_sev"; _pn_row_add divider
}

# render_panels_compact <available_width>
# One untitled single-row box: directory and branch when the workspace section
# is on, model, 5H, WK and CTX when the claude section is on. As the width
# shrinks it drops one piece at a time (details before whole items), then cuts
# the directory name, and fails without printing when that still overflows.
render_panels_compact() {
  local avail=$1
  local room=$(( avail - PN_BOX_CHROME ))

  local dir="…/${short_dir##*/}"
  if [[ "$short_dir" == "$HOME" || "$short_dir" == "~" ]]; then dir="~"; fi
  _pn_ellipsize "$git_branch" $(( COMPACT_BRANCH_LEN + 1 ))
  local branch="$_pn_cut"
  shorten_model_name "$model_name"
  local model="$SHORT_MODEL"

  local hidden="" piece
  [ -z "$branch" ] && hidden="branch"
  for piece in week_reset five_reset model week branch; do
    _pn_compact_row "$dir" "$branch" "$model" "$hidden"
    [ "$_pn_row_vw" -le "$room" ] && break
    hidden+=" $piece"
  done
  _pn_compact_row "$dir" "$branch" "$model" "$hidden"
  if [ "$_pn_row_vw" -gt "$room" ]; then
    [ "$sec_workspace" = "true" ] || return 1
    measure_text "$dir"
    local dir_room=$(( VIS_W - (_pn_row_vw - room) ))
    [ "$dir_room" -lt "$PN_MIN_COMPACT_DIR_LEN" ] && return 1
    _pn_ellipsize "$dir" "$dir_room"
    _pn_compact_row "$_pn_cut" "$branch" "$model" "$hidden"
  fi
  [ "$_pn_row_vw" -eq 0 ] && return 1

  PN_TOTAL_W=$(( _pn_row_vw + PN_BOX_CHROME ))
  _pn_lines=()
  _pn_theme_mark
  _pn_box 0 "$_pn_row_vw" "" "$_pn_mark" "$_pn_row" "$_pn_row_vw"
  _pn_print_lines
}
