#!/bin/bash
# Theme: aemeath — Nord8 blue → Nord15 pink

GRAD_START_R=136; GRAD_START_G=192; GRAD_START_B=208
GRAD_END_R=209;   GRAD_END_G=152;   GRAD_END_B=188

TITLE_BG_R=136; TITLE_BG_G=192; TITLE_BG_B=208
TITLE_FG_R=46;  TITLE_FG_G=52;  TITLE_FG_B=64
USER_BG_R=209;  USER_BG_G=152;  USER_BG_B=188
USER_FG_R=46;   USER_FG_G=52;   USER_FG_B=64

DECO_ICON=$'\xf3\xb0\x99\xb4'  # U+F0674 md-creation (sparkle)
DECO_FMT=" %s "
DECO_LEN=3
DECO_USE_GRAD=0
DECO_COLOR="$(fg 209 152 188)"

HI="$(fg 136 192 208)"
HI2="$(fg 136 192 208)"
LB="$(fg 136 192 208)"
FD="$(fg 76 86 106)"
BOFF="$(fg 76 86 106)"
C_WARN="$(fg 209 152 188)"
C_CRIT="$(fg 200 90 140)"
C_BAR="$(fg 176 207 221)"

# Per-icon colors — each theme owns these (currently LB; customize per icon as desired)
C_ICON_DIR="$LB"
C_ICON_GIT="$LB"
C_ICON_EFFORT="$LB"
C_ICON_RESET="$LB"
C_ICON_SESS="$LB"
C_ICON_UPSTREAM="$LB"

C_SEP="$FD"

# Compact powerline segment colors (bg R G B, fg R G B)
COMPACT_FG="$(fg 236 239 244)"  # Nord6 — bright
COMPACT_SEP="$(fg 236 239 244)"  # Nord6 — bright separator
