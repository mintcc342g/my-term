#!/bin/bash
# Theme: MyGO logo blue (#549DC2) to Nord4 light gray, with the mark in the members' colors.

GRAD_START_R=103;  GRAD_START_G=168; GRAD_START_B=201
GRAD_END_R=216;   GRAD_END_G=222;   GRAD_END_B=233

DECO_ICON=$'\xf3\xb0\x86\x8c'  # compass-outline
DECO_FMT="%s"
DECO_USE_GRAD=0
# The theme is sourced on every render, so the mark flickers between the members' colors,
# each mixed 40% toward white into a pastel.
MARK_COLORS=(
  "$(fg 173 214 235)"  # Tomori #77BBDD
  "$(fg 255 184 194)"  # Anon   #FF8899
  "$(fg 173 235 173)"  # Raana  #77DD77
  "$(fg 255 235 184)"  # Soyo   #FFDD88
  "$(fg 173 173 204)"  # Taki   #7777AA
)
pick_random "${MARK_COLORS[@]}"
DECO_COLOR="$PICKED"

LB="$(fg 103 168 201)"
FD="$(fg 76 86 106)"
BOFF="$FD"
C_WARN="$(fg 250 250 186)"
C_CRIT="$(fg 255 240 60)"
C_BAR="$(fg 160 195 217)"

# Per-icon colors — each theme owns these (currently LB except where customized)
C_ICON_DIR="$LB"
C_ICON_GIT="$LB"
C_ICON_EFFORT="$LB"
C_ICON_RESET="$LB"
C_ICON_SESS="$LB"
C_ICON_UPSTREAM="$LB"

C_GIT_AHEAD="${MARK_COLORS[0]}"   # Tomori
C_GIT_BEHIND="${MARK_COLORS[1]}"  # Anon

C_SEP="$(fg 255 255 136)"
