#!/bin/bash
# Theme: millsage — mauve to gray gradient with lavender text and the members' colors as accents.
# The usage colors take the members' hues from Catppuccin Macchiato, the terminal theme this one
# comes with: paler ones were too close to its lavender text to tell apart.

GRAD_START_R=203; GRAD_START_G=166; GRAD_START_B=247
GRAD_END_R=216;   GRAD_END_G=222;   GRAD_END_B=233

DECO_ICON=$'\xef\x93\xb5'  # U+F4F5 oct-north_star, after the band logo's four diamonds and diagonal rays
DECO_FMT="%s"
DECO_USE_GRAD=0
# The theme is sourced on every render, so the mark flickers between Hotaru's green and Kanata's yellow.
pick_random "$(fg 170 203 170)" "$(fg 224 224 164)"
DECO_COLOR="$PICKED"

LB="$(fg 222 208 246)"
FD="$(fg 181 181 222)"       # Nagi
BOFF="$(fg 91 96 120)"
C_WARN="$(fg 245 189 230)"   # Houka
C_CRIT="$(fg 237 135 150)"   # Natsume
C_BAR="$(fg 139 213 202)"    # Mahoro

C_ICON_DIR="$LB"
C_ICON_GIT="$LB"
C_ICON_EFFORT="$LB"
C_ICON_RESET="$LB"
C_ICON_SESS="$LB"
C_ICON_UPSTREAM="$LB"

# The ahead count keeps the neutral value color.
C_GIT_BEHIND="$(fg "$GRAD_START_R" "$GRAD_START_G" "$GRAD_START_B")"

C_SEP="$FD"
