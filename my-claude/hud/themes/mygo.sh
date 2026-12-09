#!/bin/bash
# Theme: MyGO logo blue (#549DC2) to Nord4 light gray.

GRAD_START_R=103;  GRAD_START_G=168; GRAD_START_B=201
GRAD_END_R=216;   GRAD_END_G=222;   GRAD_END_B=233

TITLE_BG_R=103;  TITLE_BG_G=168; TITLE_BG_B=201
TITLE_FG_R=46;  TITLE_FG_G=52;  TITLE_FG_B=64
USER_BG_R=216;  USER_BG_G=222;  USER_BG_B=233
USER_FG_R=46;   USER_FG_G=52;   USER_FG_B=64

DECO_ICON=$'\xef\x84\xa4'  # location-arrow
DECO_FMT="(%s)"
DECO_LEN=3
DECO_USE_GRAD=1

HI="$(fg 103 168 201)"
HI2="$(fg 103 168 201)"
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

# Compact powerline segment colors (bg R G B, fg R G B)
COMPACT_FG="$(fg 255 255 255)"  # Pure white text in compact mode.
COMPACT_SEP="$(fg 255 255 255)"  # Pure white separator.
