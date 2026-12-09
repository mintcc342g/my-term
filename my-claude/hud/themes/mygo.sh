#!/bin/bash
# Theme: MyGO logo blue (#549DC2) to Nord4 light gray.

GRAD_START_R=103;  GRAD_START_G=168; GRAD_START_B=201
GRAD_END_R=216;   GRAD_END_G=222;   GRAD_END_B=233

DECO_ICON=$'\xef\x84\xa4'  # location-arrow
DECO_FMT="(%s)"
DECO_USE_GRAD=1

LB="$(fg 103 168 201)"
FD="$(fg 76 86 106)"
BOFF="$(fg 76 86 106)"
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

C_SEP="$(fg 255 255 136)"
