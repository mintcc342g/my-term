#!/bin/bash
# Theme: Ave Mujica — blood red throughout, picked against the black of Tomorrow Night Burns

GRAD_START_R=152; GRAD_START_G=32;  GRAD_START_B=40
GRAD_END_R=169;   GRAD_END_G=88;    GRAD_END_B=90

DECO_ICON=$'\xef\x86\x86'  # crescent moon
DECO_FMT="%s"
DECO_USE_GRAD=1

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

C_SEP="$FD"
