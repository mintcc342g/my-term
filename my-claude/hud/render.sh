#!/bin/bash
# render.sh — glyphs, text measuring and thresholds shared by the HUD
# source'd by statusline.sh before the theme, which colors with fg

# ── ANSI helpers ────────────────────────────────────────────────
fg() { printf '\033[38;2;%d;%d;%dm' "$1" "$2" "$3"; }
rst=$'\033[0m'
bold=$'\033[1m'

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
ICON_SESS=$'\xf3\xb0\x94\x9f'       # U+F051F md-timer_sand
ICON_RESET=$'\xf3\xb0\x9a\xb0'       # U+F06B0 md-update
ICON_EFFORT=$'\xf3\xb0\x88\xb8'       # U+F0238 md-fire (reasoning effort)
LBL_MDL='MDL'                         # model label

# ── Icon cells ──────────────────────────────────────────────────
# Icons are never bold: the font has no bold face, so the terminal thickens the outline and
# fills the icons' cutouts.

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

# ── Severity thresholds ─────────────────────────────────────────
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

# ── Workspace upstream ──────────────────────────────────────────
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
