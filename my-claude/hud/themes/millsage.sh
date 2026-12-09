#!/bin/bash
# Theme: millsage — mauve to gray gradient with lavender text and the members' colors as accents.
# Member colors are toned down to pastels, except the critical red.

GRAD_START_R=203; GRAD_START_G=166; GRAD_START_B=247
GRAD_END_R=216;   GRAD_END_G=222;   GRAD_END_B=233

DECO_ICON=$'\xef\x93\xb5'  # U+F4F5 oct-north_star, after the band logo's four diamonds and diagonal rays
DECO_FMT="%s"
DECO_USE_GRAD=0
# The theme is sourced on every render, so the mark flickers between Hotaru's green and Kanata's yellow.
MARK_COLORS=("$(fg 170 203 170)" "$(fg 224 224 164)")
DECO_COLOR="${MARK_COLORS[RANDOM % ${#MARK_COLORS[@]}]}"

LB="$(fg 222 208 246)"
FD="$(fg 181 181 222)"       # Nagi
BOFF="$FD"
C_WARN="$(fg 217 181 217)"   # Houka
C_CRIT="$(fg 247 118 142)"   # Natsume
C_BAR="$(fg 175 207 207)"    # Mahoro

C_ICON_DIR="$LB"
C_ICON_GIT="$LB"
C_ICON_EFFORT="$LB"
C_ICON_RESET="$LB"
C_ICON_SESS="$LB"
C_ICON_UPSTREAM="$LB"

C_SEP="$FD"
