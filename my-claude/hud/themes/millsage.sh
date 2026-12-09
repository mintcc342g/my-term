#!/bin/bash
# Theme: millsage — light gray gradient with lavender text

GRAD_START_R=199; GRAD_START_G=205; GRAD_START_B=215
GRAD_END_R=246;   GRAD_END_G=248;   GRAD_END_B=251

DECO_ICON=$'\xef\x93\xb5'  # U+F4F5 oct-north_star, after the band logo's four diamonds and diagonal rays
DECO_FMT="%s"
DECO_USE_GRAD=1

LB="$(fg 222 208 246)"
FD="$(fg 76 86 106)"
BOFF="$FD"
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
