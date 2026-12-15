#!/bin/bash
# Theme: Ave Mujica — blood red throughout, picked against the black of Tomorrow Night Burns,
# with the moon in the members' colors.

GRAD_START_R=152; GRAD_START_G=32;  GRAD_START_B=40
GRAD_END_R=169;   GRAD_END_G=88;    GRAD_END_B=90

DECO_ICON=$'\xef\x86\x86'  # crescent moon
DECO_FMT="%s"
DECO_USE_GRAD=0
# The theme is sourced on every render, so the moon flickers between the members' colors.
MARK_COLORS=(
  "$(fg 187 153 85)"   # Uika    #BB9955
  "$(fg 119 153 119)"  # Mutsumi #779977
  "$(fg 51 85 102)"    # Umiri   #335566
  "$(fg 170 68 119)"   # Nyamu   #AA4477
  "$(fg 119 153 204)"  # Sakiko  #7799CC
)
pick_random "${MARK_COLORS[@]}"
DECO_COLOR="$PICKED"

LB="$(fg 160 48 54)"
FD="$(fg 88 28 32)"
BOFF="$FD"
C_WARN="$(fg 200 95 60)"
C_CRIT="$(fg 235 40 50)"
C_BAR="$(fg 136 36 42)"

# Per-icon colors — each theme owns these (currently LB; customize per icon as desired)
C_ICON_DIR="$LB"
C_ICON_GIT="$LB"
C_ICON_EFFORT="$LB"
C_ICON_RESET="$LB"
C_ICON_SESS="$LB"
C_ICON_UPSTREAM="$LB"

C_GIT_AHEAD="${MARK_COLORS[4]}"   # Sakiko
C_GIT_BEHIND="${MARK_COLORS[0]}"  # Uika

C_SEP="$FD"
