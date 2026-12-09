#!/bin/bash
# Theme: millsage — light gray gradient with lavender text

GRAD_START_R=199; GRAD_START_G=205; GRAD_START_B=215
GRAD_END_R=246;   GRAD_END_G=248;   GRAD_END_B=251

TITLE_BG_R=199;  TITLE_BG_G=205;  TITLE_BG_B=215
TITLE_FG_R=46;   TITLE_FG_G=52;   TITLE_FG_B=64
USER_BG_R=246;   USER_BG_G=248;   USER_BG_B=251
USER_FG_R=46;    USER_FG_G=52;    USER_FG_B=64

DECO_ICON="❉"  # Firework icon (hanabi).
DECO_FMT=" %s "
DECO_LEN=3
DECO_USE_GRAD=1

HI="$(fg 222 208 246)"
HI2="$(fg 222 208 246)"
LB="$(fg 222 208 246)"
FD="$(fg 76 86 106)"
BOFF="$(fg 76 86 106)"
C_WARN="$(fg 190 168 230)"   # Gauge warning color (pale lavender).
C_CRIT="$(fg 150 112 208)"   # Gauge critical color (slightly deeper lavender).
C_BAR="$(fg 199 205 215)"

C_ICON_DIR="$LB"
C_ICON_GIT="$LB"
C_ICON_EFFORT="$LB"
C_ICON_RESET="$LB"
C_ICON_SESS="$LB"
C_ICON_UPSTREAM="$LB"

C_SEP="$(fg 199 205 215)"

# Compact powerline segment colors (bg R G B, fg R G B)
COMPACT_FG="$(fg 46 52 64)"      # Compact text color (Nord0).
COMPACT_SEP="$(fg 128 138 155)"  # Dark gray separator.
