#!/bin/bash
# render.sh — SF-HUD bordered rendering engine
# source'd by statusline.sh after theme is loaded

# ── ANSI helpers ────────────────────────────────────────────────
fg() { printf '\033[38;2;%d;%d;%dm' "$1" "$2" "$3"; }
bg() { printf '\033[48;2;%d;%d;%dm' "$1" "$2" "$3"; }
rst=$'\033[0m'
bold=$'\033[1m'

BG=$'\033[49m'  # terminal default background

# ── Bar glyphs (BMP, system fallback) ───────────────────────────
BAR_FILLED=$'\xe2\x96\xb0'     # U+25B0 black parallelogram
BAR_EMPTY=$'\xe2\x96\xb1'      # U+25B1 white parallelogram

# ── Nerd Font icons ─────────────────────────────────────────────
ICON_DIR=$'\xf3\xb0\x9d\xb0'          # U+F0770 md-folder_open
ICON_GIT=$'\xf3\xb0\x98\xac'          # U+F062C md-source_branch
ICON_GIT_SYNCED=$'\xf3\xb0\x85\xa0'   # U+F0160 md-cloud_check
ICON_GIT_DIVERGED=$'\xf3\xb0\x98\xbf' # U+F063F md-cloud_sync
ICON_GIT_AHEAD=$'\xf3\xb0\x84\xbf'    # U+F013F md-chevron_double_up
ICON_GIT_BEHIND=$'\xf3\xb0\x84\xbc'   # U+F013C md-chevron_double_down
ICON_GIT_NOUPSTREAM=$'\xf3\xb0\x8c\xba' # U+F033A md-link_variant_off
ICON_SESS=$'\xef\x80\x97'             # U+F017 clock
ICON_RESET=$'\xf3\xb0\x9a\xb0'       # U+F06B0 md-update
ICON_EFFORT=$'\xf3\xb0\x88\xb8'       # U+F0238 md-fire (reasoning effort)
LBL_MDL='MDL'                         # model label

# ── Icon renderer ───────────────────────────────────────────────
# Render an icon glyph $1 in color $2. Themes own icon colors via C_ICON_*.
# No bold: the font has no bold face, so the terminal thickens the outline and fills the icons' cutouts.
hud_icon() { icon_cell "$1"; printf '%s%s%s%s%s' "$2" "$1" "$rst" "$BG" "$ICON_GAP"; }

# Sets ICON_GAP to the blank cells that follow icon $1 and ICON_CELL_W to the icon plus that gap.
# Ghostty draws an icon up to two cells wide when a plain space follows it, so the icons whose
# shape is wider than tall need a second blank cell to stay clear of the text after them. The
# ahead/behind arrows render the same size either way, so their count follows them directly.
icon_cell() {
  case "$1" in
    "$ICON_DIR"|"$ICON_GIT"|"$ICON_GIT_SYNCED"|"$ICON_GIT_DIVERGED") ICON_GAP="  " ;;
    "$ICON_GIT_AHEAD"|"$ICON_GIT_BEHIND") ICON_GAP="" ;;
    *) ICON_GAP=" " ;;
  esac
  ICON_CELL_W=$(( 1 + ${#ICON_GAP} ))
}

# ── Gradient ────────────────────────────────────────────────────
grad_fg() {
  local pos=$1 max=$2
  [ "$max" -lt 1 ] && max=1
  local r=$(( GRAD_START_R + (GRAD_END_R - GRAD_START_R) * pos / max ))
  local g=$(( GRAD_START_G + (GRAD_END_G - GRAD_START_G) * pos / max ))
  local b=$(( GRAD_START_B + (GRAD_END_B - GRAD_START_B) * pos / max ))
  fg "$r" "$g" "$b"
}

# ── Severity thresholds (shared by every layout) ────────────────
SEV_WARN_PCT=40        # usage at or above this is a warning
SEV_CRIT_PCT=80
LEFT_WARN_PCT=40       # remaining quota at or below this is a warning
LEFT_CRIT_PCT=20

# Sets SHORT_MODEL to the model name cut after its version number
# ("Opus 4.6 (1M context)" → "Opus 4.6…"), or unchanged when that is not shorter.
shorten_model_name() {
  SHORT_MODEL="$1"
  if [[ "$1" =~ ^([A-Za-z]+\ [0-9]+\.[0-9]+).+ ]]; then
    local cut="${BASH_REMATCH[1]}…"
    [ "${#cut}" -lt "${#1}" ] && SHORT_MODEL="$cut"
  fi
  return 0
}

# ── Display width ───────────────────────────────────────────────
# measure_text <text> [<max_columns>]
# Sets VIS_W to the terminal columns the text occupies (CJK, Hangul and emoji
# take two, combining marks none) and VIS_CUT to the text itself, or with
# max_columns to its longest prefix that fits, VIS_W then being that prefix's width.
measure_text() {
  local limit="${2:-}"
  VIS_W=${#1}; VIS_CUT="$1"
  case "$1" in
    *[![:ascii:]]*) ;;
    *)
      if [ -n "$limit" ] && [ "$VIS_W" -gt "$limit" ]; then
        VIS_CUT="${1:0:$limit}"; VIS_W=$limit
      fi
      return 0
      ;;
  esac

  # Under the C locale bash indexes by byte, which lets the loop decode UTF-8 itself.
  local LC_ALL=C
  local text="$1" total=${#1} i=0 k byte cp len char_w width=0
  while [ "$i" -lt "$total" ]; do
    printf -v byte '%d' "'${text:$i:1}"; byte=$(( byte & 255 ))
    if   [ "$byte" -lt 128 ]; then cp=$byte; len=1
    elif [ "$byte" -lt 224 ]; then cp=$(( byte & 31 )); len=2
    elif [ "$byte" -lt 240 ]; then cp=$(( byte & 15 )); len=3
    else cp=$(( byte & 7 )); len=4
    fi
    for ((k=1; k<len; k++)); do
      printf -v byte '%d' "'${text:$(( i + k )):1}"
      cp=$(( (cp << 6) | (byte & 63) ))
    done
    _codepoint_width "$cp"; char_w=$CODEPOINT_W
    if [ -n "$limit" ] && [ $(( width + char_w )) -gt "$limit" ]; then break; fi
    width=$(( width + char_w ))
    i=$(( i + len ))
  done
  VIS_W=$width; VIS_CUT="${text:0:$i}"
}

# Sets CODEPOINT_W from the East Asian Width ranges that show up in paths and branch names.
_codepoint_width() {
  local cp=$1
  CODEPOINT_W=1
  if (( (cp >= 0x0300 && cp <= 0x036F) || (cp >= 0x1160 && cp <= 0x11FF) \
     || (cp >= 0x200B && cp <= 0x200F) || (cp >= 0xFE00 && cp <= 0xFE0F) )); then
    CODEPOINT_W=0
  elif (( (cp >= 0x1100 && cp <= 0x115F) || (cp >= 0x2E80 && cp <= 0xA4CF && cp != 0x303F) \
       || (cp >= 0xAC00 && cp <= 0xD7A3) || (cp >= 0xF900 && cp <= 0xFAFF) \
       || (cp >= 0xFE30 && cp <= 0xFE4F) || (cp >= 0xFF00 && cp <= 0xFF60) \
       || (cp >= 0xFFE0 && cp <= 0xFFE6) || (cp >= 0x1F300 && cp <= 0x1F64F) \
       || (cp >= 0x1F900 && cp <= 0x1F9FF) || (cp >= 0x20000 && cp <= 0x3FFFD) )); then
    CODEPOINT_W=2
  fi
  return 0
}

# ── Bar builder ─────────────────────────────────────────────────
bar() {
  local i
  local pct=$1 w=$2
  local filled=$(( pct * w / 100 ))
  [ "$filled" -lt 0 ] && filled=0
  [ "$filled" -gt "$w" ] && filled=$w
  local empty=$(( w - filled ))
  local color
  if [ "$pct" -ge "$SEV_CRIT_PCT" ]; then color="$C_CRIT"
  elif [ "$pct" -ge "$SEV_WARN_PCT" ]; then color="$C_WARN"
  else color="$C_BAR"
  fi
  printf '%s' "$color"
  for ((i=0; i<filled; i++)); do printf '%s' "$BAR_FILLED"; done
  printf '%s' "$BOFF"
  for ((i=0; i<empty; i++)); do printf '%s' "$BAR_EMPTY"; done
  printf '%s' "$rst$BG"
}

sev_color() {
  local pct=$1
  if [ "$pct" -ge "$SEV_CRIT_PCT" ]; then printf '%s' "$C_CRIT"
  elif [ "$pct" -ge "$SEV_WARN_PCT" ]; then printf '%s' "$C_WARN"
  else printf '%s' "$HI"
  fi
}

# ── Row builder ─────────────────────────────────────────────────
# Inner horizontal margin (gutter) applied to BOTH sides of every content row.
# Usable content width is therefore IW - 2*PAD (see ROW_INNER below); render
# functions must truncate against ROW_INNER, not IW, or the right border shifts.
PAD=1
ROW_INNER=$(( IW - 2 * PAD ))

row() {
  local content="$1" vw=$2
  local fill=$(( ROW_INNER - vw ))
  [ "$fill" -lt 0 ] && fill=0
  # "│" + PAD spaces + content + (fill + PAD) spaces + "│"
  printf '%s│%s%*s%s%*s%s│%s\n' \
    "$(grad_fg 0 $OW)" "$rst$BG" \
    "$PAD" "" "$content" "$(( fill + PAD ))" "" \
    "$(grad_fg $((OW-1)) $OW)" "$rst"
}

# ── Separator ───────────────────────────────────────────────────
sep_line() {
  local i
  local label=" $1 "
  local label_len=${#label}
  printf '%s├' "$(grad_fg 0 $OW)"
  printf '%s─' "$(grad_fg 1 $OW)"
  local lc="${2:-$FD}"
  printf '%s%s%s' "$lc" "$label" "$rst"
  local fill_start=$(( 2 + label_len ))
  local fill_count=$(( OW - 1 - fill_start ))
  for ((i=0; i<fill_count; i++)); do
    printf '%s─' "$(grad_fg $((fill_start + i)) $OW)"
  done
  printf '%s┤%s\n' "$(grad_fg $((OW-1)) $OW)" "$rst"
}

# ── Top border ──────────────────────────────────────────────────
build_top() {
  local i
  local title=" CLAUDE HUD "
  local tl=${#title}

  printf '%s┌' "$(grad_fg 0 $OW)"
  printf '%s─' "$(grad_fg 1 $OW)"
  printf '%s%s%s' "$(bg $TITLE_BG_R $TITLE_BG_G $TITLE_BG_B)$(fg $TITLE_FG_R $TITLE_FG_G $TITLE_FG_B)$bold" "$title" "$rst"

  local pos=$(( 2 + tl ))
  local fill=$(( OW - pos - DECO_LEN - 2 ))
  [ "$fill" -lt 0 ] && fill=0
  for ((i=0; i<fill; i++)); do
    printf '%s─' "$(grad_fg $((pos + i)) $OW)"
  done

  local deco_pos=$(( pos + fill + 1 ))
  local deco_color
  if [ "${DECO_USE_GRAD:-0}" = "1" ]; then
    deco_color="$(grad_fg $deco_pos $OW)"
  else
    deco_color="${DECO_COLOR:-$(grad_fg $deco_pos $OW)}"
  fi
  local deco_str="${DECO_FMT/\%s/$DECO_ICON}"
  printf '%s%s%s' "$deco_color" "$deco_str" "$rst"

  printf '%s─' "$(grad_fg $((OW-2)) $OW)"
  printf '%s┐%s\n' "$(grad_fg $((OW-1)) $OW)" "$rst"
}

# ── Bottom border ───────────────────────────────────────────────
build_bottom() {
  local i
  local user="${USER:-$(whoami)}"
  local label=" ${user} "
  local ll=${#label}
  local fill=$(( OW - ll - 3 ))
  [ "$fill" -lt 0 ] && fill=0

  printf '%s└' "$(grad_fg 0 $OW)"
  for ((i=0; i<fill; i++)); do
    printf '%s─' "$(grad_fg $((1 + i)) $OW)"
  done
  printf '%s%s%s' "$(bg $USER_BG_R $USER_BG_G $USER_BG_B)$(fg $USER_FG_R $USER_FG_G $USER_FG_B)$bold" "$label" "$rst"
  local pos=$(( 1 + fill + 1 + ll ))
  printf '%s─' "$(grad_fg $((pos+1)) $OW)"
  printf '%s┘%s\n' "$(grad_fg $((OW-1)) $OW)" "$rst"
}

# ── Metric row builders ─────────────────────────────────────────
# Metric rows sit one extra column inward vs other rows (on top of row()'s
# gutter) — the leading sp(1) below. vw layout: " LABEL bar  pct_str".
#   sp(1) + label + sp(1) + bar + sp(2) + pct
_metric_vw() { echo $(( 1 + ${#1} + 1 + BW + 2 + ${#2} )); }

_metric_finish() {
  local content="$1" vw=$2 reset="$3" sess="${4:-}" reset_color="${5:-$C_ICON_RESET}" sep_color="${6:-}"
  local sepc="${sep_color:-${C_SEP:-$FD}}"
  if [ -n "$reset" ]; then
    # " │ <icon cell>reset" → sp(1) + sep(1) + sp(1) + icon cell + reset
    content+=" ${sepc}│${rst}${BG} $(hud_icon "$ICON_RESET" "$reset_color")${LB}${bold}${reset}${rst}${BG}"
    icon_cell "$ICON_RESET"
    vw=$(( vw + 1 + 1 + 1 + ICON_CELL_W + ${#reset} ))
  fi
  if [ -n "$sess" ]; then
    # " │ <icon cell>sess" → sp(1) + sep(1) + sp(1) + icon cell + sess
    content+=" ${sepc}│${rst}${BG} $(hud_icon "$ICON_SESS" "$C_ICON_SESS")${LB}${bold}${sess}${rst}${BG}"
    icon_cell "$ICON_SESS"
    vw=$(( vw + 1 + 1 + 1 + ICON_CELL_W + ${#sess} ))
  fi
  row "$content" "$vw"
}

metric_row() {
  local label="$1" pct=$2 reset="${3:-}" sess="${4:-}" reset_color="${5:-}" sep_color="${6:-}"
  local pct_str sc
  pct_str=$(printf "%3d%%" "$pct")
  sc=$(sev_color "$pct")
  local content
  content=" ${LB}${bold}${label}${rst}${BG} $(bar "$pct" "$BW")${rst}${BG}  ${sc}${pct_str}${rst}${BG}"
  _metric_finish "$content" "$(_metric_vw "$label" "$pct_str")" "$reset" "$sess" "$reset_color" "$sep_color"
}

metric_row_inv() {
  local i
  local label="$1" pct=$2 reset="${3:-}"
  local pct_str sc bar_color
  [[ "$pct" =~ ^[0-9]+$ ]] || pct=0
  pct_str=$(printf "%3d%%" "$pct")
  if [ "$pct" -le "$LEFT_CRIT_PCT" ]; then
    sc="$C_CRIT"; bar_color="$C_CRIT"
  elif [ "$pct" -le "$LEFT_WARN_PCT" ]; then
    sc="$C_WARN"; bar_color="$C_WARN"
  else
    sc="$HI"; bar_color="$C_BAR"
  fi
  local filled=$(( pct * BW / 100 ))
  [ "$filled" -lt 0 ] && filled=0
  [ "$filled" -gt "$BW" ] && filled=$BW
  local empty=$(( BW - filled ))
  local bar_out="${bar_color}"
  for ((i=0; i<filled; i++)); do bar_out+="$BAR_FILLED"; done
  if [ "$filled" -eq 0 ]; then
    for ((i=0; i<empty; i++)); do bar_out+="$BAR_EMPTY"; done
  else
    bar_out+="${BOFF}"
    for ((i=0; i<empty; i++)); do bar_out+="$BAR_EMPTY"; done
  fi
  local content=" ${LB}${bold}${label}${rst}${BG} ${bar_out}${rst}${BG}  ${sc}${pct_str}${rst}${BG}"
  _metric_finish "$content" "$(_metric_vw "$label" "$pct_str")" "$reset"
}

# ── Section renderers ───────────────────────────────────────────
# upstream block visual width: "sp(2) <marker cell>[<arrow cell>N][sp(1) <arrow cell>N]"
# Two leading spaces set it apart from the branch; the marker and its arrows read as one item.
_ws_upstream_vw() {
  local state=$1 ahead=${2:-0} behind=${3:-0} w
  case "$state" in
    synced)   icon_cell "$ICON_GIT_SYNCED" ;;
    none)     icon_cell "$ICON_GIT_NOUPSTREAM" ;;
    diverged) icon_cell "$ICON_GIT_DIVERGED" ;;
    *) echo 0; return ;;
  esac
  w=$(( 2 + ICON_CELL_W ))
  if [ "$state" = diverged ]; then
    icon_cell "$ICON_GIT_AHEAD"
    [ "$ahead" -gt 0 ] && w=$(( w + ICON_CELL_W + ${#ahead} ))
    [ "$ahead" -gt 0 ] && [ "$behind" -gt 0 ] && w=$(( w + 1 ))
    [ "$behind" -gt 0 ] && w=$(( w + ICON_CELL_W + ${#behind} ))
  fi
  echo "$w"
}

# vw layout with branch:    "<dir cell> cwd sp(2) sep(1) sp(1) <git cell> branch [upstream]"
# vw layout without branch: "<dir cell> cwd"
_ws_vw() {
  local up_vw=${3:-0} cwd_w dir_cell_w
  measure_text "$1"; cwd_w=$VIS_W
  icon_cell "$ICON_DIR"; dir_cell_w=$ICON_CELL_W
  if [ -n "$2" ]; then
    measure_text "$2"
    icon_cell "$ICON_GIT"
    echo $(( dir_cell_w + cwd_w + 2 + 1 + 1 + ICON_CELL_W + VIS_W + up_vw ))
  else
    echo $(( dir_cell_w + cwd_w ))
  fi
}

render_workspace() {
  local cwd="$1" git_branch="$2" git_upstream_state="${3:-}"
  local git_ahead="${4:-0}" git_behind="${5:-0}"
  local up_vw
  up_vw=$(_ws_upstream_vw "$git_upstream_state" "$git_ahead" "$git_behind")
  local ws_vw
  ws_vw=$(_ws_vw "$cwd" "$git_branch" "$up_vw")

  # If too wide, truncate branch first (to 7+…)
  measure_text "$git_branch"
  if [ "$ws_vw" -gt "$ROW_INNER" ] && [ "$VIS_W" -gt 8 ]; then
    measure_text "$git_branch" 7
    git_branch="${VIS_CUT}…"
    ws_vw=$(_ws_vw "$cwd" "$git_branch" "$up_vw")
  fi

  # If still too wide, truncate dir to current dir only (upstream marker is preserved)
  if [ "$ws_vw" -gt "$ROW_INNER" ]; then
    cwd=$(basename "$cwd")
    ws_vw=$(_ws_vw "$cwd" "$git_branch" "$up_vw")
  fi

  # If STILL too wide (current dir itself is long), truncate dir with …
  if [ "$ws_vw" -gt "$ROW_INNER" ]; then
    local avail dir_cell_w
    icon_cell "$ICON_DIR"; dir_cell_w=$ICON_CELL_W
    if [ -n "$git_branch" ]; then
      measure_text "$git_branch"
      icon_cell "$ICON_GIT"
      avail=$(( ROW_INNER - dir_cell_w - 2 - 1 - 1 - ICON_CELL_W - VIS_W - up_vw - 1 ))
    else
      avail=$(( ROW_INNER - dir_cell_w - 1 ))
    fi
    [ "$avail" -lt 3 ] && avail=3
    measure_text "$cwd" "$avail"
    cwd="${VIS_CUT}…"
    ws_vw=$(_ws_vw "$cwd" "$git_branch" "$up_vw")
  fi

  # Build upstream block string
  local upstream_block=""
  case "$git_upstream_state" in
    synced)
      upstream_block="  $(hud_icon "$ICON_GIT_SYNCED" "$C_ICON_UPSTREAM")"
      ;;
    none)
      upstream_block="  $(hud_icon "$ICON_GIT_NOUPSTREAM" "$C_ICON_UPSTREAM")"
      ;;
    diverged)
      upstream_block="  $(hud_icon "$ICON_GIT_DIVERGED" "$C_ICON_UPSTREAM")"
      [ "$git_ahead" -gt 0 ] && upstream_block+="$(hud_icon "$ICON_GIT_AHEAD" "$HI2")${HI2}${git_ahead}${rst}${BG}"
      [ "$git_ahead" -gt 0 ] && [ "$git_behind" -gt 0 ] && upstream_block+=" "
      [ "$git_behind" -gt 0 ] && upstream_block+="$(hud_icon "$ICON_GIT_BEHIND" "$HI2")${HI2}${git_behind}${rst}${BG}"
      ;;
  esac

  local ws_content
  if [ -n "$git_branch" ]; then
    ws_content="$(hud_icon "$ICON_DIR" "$C_ICON_DIR")${HI2}${cwd}${rst}${BG}  ${C_SEP_WS:-${C_SEP:-$FD}}│${rst}${BG} $(hud_icon "$ICON_GIT" "$C_ICON_GIT")${HI2}${git_branch}${rst}${BG}${upstream_block}"
  else
    ws_content="$(hud_icon "$ICON_DIR" "$C_ICON_DIR")${HI2}${cwd}${rst}${BG}"
  fi
  sep_line "workspace"
  row "$ws_content" "$ws_vw"
}

# Effort segment for the model row: "  │ <icon cell>effort" (sp2 sep sp + icon cell + effort).
# Sets globals _effort_seg (rendered string) and _effort_vw (visual width, 0 if empty).
# Not a subshell/command-sub so the width assignment reaches the caller.
_build_effort_seg() {
  local effort="$1" sep_color="${2:-}"
  _effort_seg=""
  _effort_vw=0
  [ -z "$effort" ] && return
  local sepc="${sep_color:-${C_SEP:-$FD}}"
  _effort_seg="  ${sepc}│${rst}${BG} $(hud_icon "$ICON_EFFORT" "$C_ICON_EFFORT")${LB}${bold}${effort}${rst}${BG}"
  icon_cell "$ICON_EFFORT"
  _effort_vw=$(( 2 + 1 + 1 + ICON_CELL_W + ${#effort} ))
}

render_claude() {
  local model="$1" sess="$2" cache="$3" rl_5h="$4" rl_5h_reset="$5" rl_wk="$6" rl_wk_reset="$7" ctx="$8" effort="${9:-}"
  local cache_str="${cache}%"
  _build_effort_seg "$effort" "${C_SEP_CL_EFFORT:-}"

  # Row layout: "MDL <model> [effort]  │ CACHE <cache>"  (session moved to CTX row)
  # Everything except <model> is fixed; truncate model when the row overflows.
  local cache_vw=$(( 2 + 1 + 1 + 6 + ${#cache_str} ))  # "  │ CACHE " + cache_str
  local fixed_vw=$(( ${#LBL_MDL} + 1 + _effort_vw + cache_vw ))
  if [ $(( fixed_vw + ${#model} )) -gt "$ROW_INNER" ]; then
    local avail=$(( ROW_INNER - fixed_vw - 1 ))  # -1 for the … glyph
    [ "$avail" -lt 3 ] && avail=3
    model="${model:0:$avail}…"
  fi

  local cl_content="${LB}${bold}${LBL_MDL} ${rst}${BG}${HI2}${model}${rst}${BG}${_effort_seg}  ${C_SEP_CL_CACHE:-${C_SEP:-$FD}}│${rst}${BG} ${LB}${bold}CACHE ${rst}${BG}${HI2}${cache_str}${rst}${BG}"
  local cl_vw=$(( ${#LBL_MDL} + 1 + ${#model} + _effort_vw + cache_vw ))
  sep_line "claude"
  row "$cl_content" "$cl_vw"
  metric_row "5H  " "$rl_5h" "$rl_5h_reset" "" "${C_ICON_RESET_5H:-}" "${C_SEP_CL_5H:-}"
  metric_row "WK  " "$rl_wk" "$rl_wk_reset" "" "${C_ICON_RESET_WK:-}" "${C_SEP_CL_WK:-}"
  metric_row "CTX " "$ctx" "" "$sess" "" "${C_SEP_CL_CTX:-}"
}

render_codex() {
  local model="$1" reset="$2" left="$3" effort="${4:-}"
  _build_effort_seg "$effort"
  local cx_content
  cx_content="${LB}${bold}${LBL_MDL} ${rst}${BG}${HI2}${model}${rst}${BG}${_effort_seg}  ${C_SEP:-$FD}│${rst}${BG} $(hud_icon "$ICON_RESET" "$C_ICON_RESET")${HI2}${reset}${rst}${BG}"
  # "MDL sp model [effort] sp(2) sep sp <icon cell>reset"
  icon_cell "$ICON_RESET"
  local cx_vw=$(( ${#LBL_MDL} + 1 + ${#model} + _effort_vw + 2 + 1 + 1 + ICON_CELL_W + ${#reset} ))
  sep_line "codex"
  row "$cx_content" "$cx_vw"
  metric_row_inv "LEFT" "$left"
}

