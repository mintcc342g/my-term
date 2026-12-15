#!/bin/bash
# lib/theme.sh — one my-term theme across the HUD, Ghostty, Herdr and Neovim.
# source'd by install.sh
#
# themes/themes.json lists the themes. Whatever a theme leaves out of "apps" and "preview" comes
# from the default theme. The chosen theme is saved as its id and "apps" in theme_state_file,
# which the bundled Neovim config reads at startup. Without that file every app gets the default
# theme.

THEME_MANIFEST="$SCRIPT_DIR/themes/themes.json"
THEME_MENU_CANCELLED=3
THEME_PREVIEW_WIDTH=58

theme_state_file() {
  echo "${XDG_CONFIG_HOME:-$HOME/.config}/my-term/theme.json"
}

# theme_value ID FILTER
# Runs the jq FILTER on theme ID. An unknown ID gives the default theme.
theme_value() {
  jq -r --arg id "$1" "
    (.themes | INDEX(.id)) as \$themes
    | \$themes[.default] as \$default
    | (\$default + \$themes[\$id])
    | .apps = (\$default.apps + .apps)
    | .preview = (\$default.preview + .preview)
    | $2" "$THEME_MANIFEST"
}

# Prints the saved theme id, or nothing when none is saved or the manifest no longer lists it.
theme_saved_id() {
  local id
  id=$(jq -r '.id // empty' "$(theme_state_file)" 2>/dev/null) || return 0
  if [ -n "$id" ] && jq -e --arg id "$id" 'any(.themes[]; .id == $id)' "$THEME_MANIFEST" >/dev/null 2>&1; then
    echo "$id"
  fi
}

theme_active_id() {
  local id
  id=$(theme_saved_id)
  [ -n "$id" ] || id=$(jq -r '.default' "$THEME_MANIFEST")
  echo "$id"
}

theme_save() {
  local file tmp
  file=$(theme_state_file)
  mkdir -p "${file%/*}" || return 1
  tmp=$(mktemp) || return 1
  if theme_value "$1" '{id, apps}' > "$tmp"; then
    replace_file_contents "$tmp" "$file"
  else
    rm -f "$tmp"
    return 1
  fi
}

# Update runs this so that a saved theme picks up changes to its "apps" in the manifest.
theme_resave() {
  local id
  id=$(theme_saved_id)
  if [ -n "$id" ]; then
    theme_save "$id"
    return
  fi
  # A saved theme the manifest no longer lists: the other apps fall back to the default theme,
  # and Neovim only does once the file it reads is gone.
  jq -e '.themes | length > 0' "$THEME_MANIFEST" >/dev/null 2>&1 || return 1
  rm -f "$(theme_state_file)"
}

# Delete runs this. Ghostty and Herdr keep the theme they have, and Neovim goes back to the
# default one. The directory also holds the registered wiki vaults, so it goes only when empty.
theme_forget() {
  local file
  file=$(theme_state_file)
  [ -f "$file" ] || return 0
  rm -f "$file" && log_done "removed $file"
  rmdir "${file%/*}" 2>/dev/null || true
}

# ── Per-app config rewriting ────────────────────────────────────
# Each prints the config with the theme in place, so the installers can compare and back up
# before replacing, while a theme change rewrites the installed file directly.

# ghostty_config_with_theme FILE NAME
# Fails when FILE has no theme line: it then sets its colors itself, and those override a theme.
ghostty_config_with_theme() {
  [ -n "$2" ] && [ "$2" != null ] || return 1
  awk -v name="$2" '
    /^theme[[:space:]]*=/ && !themed { print "theme = " name; themed = 1; next }
    { print }
    END { exit !themed }
  ' "$1"
}

# herdr_config_with_theme FILE ID
# Replaces the [theme] tables with one that names the theme's Herdr theme, and recolors the
# sidebar's pane name, which the config sets itself.
herdr_config_with_theme() {
  local table pane_fg
  table=$(theme_value "$2" '"[theme]\nname = \(.apps.herdr.name | tojson)"') || return 1
  pane_fg=$(theme_value "$2" '.apps.herdr.pane_fg // empty') || return 1
  # The table goes through the environment: awk rejects a newline in a -v value.
  THEME_TABLE="$table" awk -v pane_fg="$pane_fg" '
    /^\[theme[].]/ {
      if (!written) { print ENVIRON["THEME_TABLE"]; print ""; written = 1 }
      in_theme = 1
      next
    }
    /^\[/ { in_theme = 0 }
    in_theme { next }
    pane_fg != "" && /token = "pane"/ { sub(/fg = "#[0-9A-Fa-f]+"/, "fg = \"" pane_fg "\"") }
    { print }
    END { if (!written) { print ""; print ENVIRON["THEME_TABLE"] } }
  ' "$1"
}

theme_set_hud() {
  local config="$HOME/.claude/my-hud/config.json"
  [ -f "$config" ] && [ -f "$HOME/.claude/my-hud/themes/$1.sh" ] || return 0
  json_edit "$config" --arg theme "$1" '.theme = $theme'
}

# ── Preview ─────────────────────────────────────────────────────
# A preview is built row by row. _row_add appends TEXT in COLOR, and _row_end pads the row to
# THEME_PREVIEW_WIDTH on background BG. CELLS is for text that bash may not count by character.

# _row_add COLOR TEXT [CELLS]
_row_add() {
  ROW+="$1$2"
  ROW_CELLS=$(( ROW_CELLS + ${3:-${#2}} ))
}

# _row_end BG
_row_end() {
  printf '  %s%s%*s\033[0m\n' "$1" "$ROW" $(( THEME_PREVIEW_WIDTH - ROW_CELLS )) ""
  ROW="" ROW_CELLS=0
}

# _preview_heading APP [APP_THEME]
# A rule across the preview that names the app whose colors the rows below it show.
_preview_heading() {
  local app_theme="${2:+  $2}" rule
  printf -v rule '%*s' $(( THEME_PREVIEW_WIDTH - 4 - ${#1} - ${#app_theme} )) ""
  printf '  %s── %s%s%s%s %s%s\n' "$UI_DIM" "$UI_RESET$UI_BOLD" "$1" "$UI_RESET$UI_DIM" \
    "$app_theme" "${rule// /─}" "$UI_RESET"
}

# _preview_prompt USER_COLOR DIRECTORY_COLOR ARROW_COLOR
# The left side of the newro prompt, which every theme keeps.
_preview_prompt() {
  _row_add "$1" " me "
  _row_add "$2" "[~/my-term] "
  _row_add "$3" "➦ " 2
}

# _theme_preview_hud ID BG
# Draws the HUD sample from the theme's own color file. Runs in a subshell so that the HUD's
# helpers, one of which is named fg, stay out of the installer.
_theme_preview_hud() (
  local id="$1" bg="$2" label=" claude " cells=$(( THEME_PREVIEW_WIDTH - 3 )) i glyph color=""
  source "$SCRIPT_DIR/my-claude/hud/render.sh"
  source "$SCRIPT_DIR/my-claude/hud/themes/$id.sh"

  for ((i = 0; i < cells; i++)); do
    glyph="─"
    if [ "$i" -ge 2 ] && [ "$i" -lt $(( 2 + ${#label} )) ]; then
      glyph="${label:$(( i - 2 )):1}"
    fi
    printf -v color '\033[38;2;%d;%d;%dm' \
      $(( GRAD_START_R + (GRAD_END_R - GRAD_START_R) * i / cells )) \
      $(( GRAD_START_G + (GRAD_END_G - GRAD_START_G) * i / cells )) \
      $(( GRAD_START_B + (GRAD_END_B - GRAD_START_B) * i / cells ))
    _row_add "$color" "$glyph" 1
  done
  if [ "${DECO_USE_GRAD:-0}" != 1 ] && [ -n "${DECO_COLOR:-}" ]; then
    color="$DECO_COLOR"
  fi
  _row_add "$color" " $DECO_ICON " 3
  _row_end "$bg"

  # usage_bar LABEL FILLED PERCENT [SEVERITY_COLOR], six cells wide like a compact HUD bar
  usage_bar() {
    local filled empty
    printf -v filled '%*s' "$2" ""
    printf -v empty '%*s' $(( 6 - $2 )) ""
    _row_add "$FD" "$1 "
    _row_add "${4:-$C_BAR}" "${filled// /$BAR_FILLED}" "$2"
    _row_add "$BOFF" "${empty// /$BAR_EMPTY}" $(( 6 - $2 ))
    _row_add "${4:-$LB}" " $3  "
  }
  _row_add "$LB" " Fable 5.2  "
  usage_bar CTX 1 "21%"
  usage_bar 5H 3 "46%" "$C_WARN"
  usage_bar WK 5 "83%" "$C_CRIT"
  _row_end "$bg"
)

# Prints a terminal in the theme's Ghostty colors, the HUD on that terminal's background, and
# code in its Neovim colors, each under a heading.
_theme_preview() {
  local id="$1" ROW="" ROW_CELLS=0
  local t_bg t_fg t_red t_green t_yellow t_blue t_cyan t_dim
  local n_bg n_fg n_comment n_keyword n_function n_string n_number n_line_nr
  local ghostty_theme colorscheme gap
  IFS=$'\t' read -r t_bg t_fg t_red t_green t_yellow t_blue t_cyan t_dim \
    n_bg n_fg n_comment n_keyword n_function n_string n_number n_line_nr \
    ghostty_theme colorscheme < <(theme_value "$id" '
      def paint(layer):
        ltrimstr("#") | explode
        | map(if . > 96 then . - 87 elif . > 64 then . - 55 else . - 48 end)
        | "\u001b[\(layer);2;\(.[0] * 16 + .[1]);\(.[2] * 16 + .[3]);\(.[4] * 16 + .[5])m";
      .preview.terminal as $t | .preview.nvim as $n
      | [($t.bg | paint(48)), ($t | .fg, .red, .green, .yellow, .blue, .cyan, .dim | paint(38)),
         ($n.bg | paint(48)),
         ($n | .fg, .comment, .keyword, .function, .string, .number, .line_nr | paint(38)),
         .apps.ghostty.theme, .apps.nvim.colorscheme]
      | @tsv')

  _preview_heading "Ghostty" "$ghostty_theme"
  _preview_prompt "$t_green" "$t_blue" "$t_yellow"
  _row_add "$t_fg" "ls"
  # The branch and commit sit at the right edge, 15 cells wide.
  printf -v gap '%*s' $(( THEME_PREVIEW_WIDTH - ROW_CELLS - 15 )) ""
  _row_add "$t_yellow" "${gap}main"
  _row_add "$t_fg" " ["
  _row_add "$t_red" "4657597"
  _row_add "$t_fg" "] "
  _row_end "$t_bg"
  _row_add "$t_blue" " installers/  lib/"
  _row_add "$t_green" "  install.sh"
  _row_add "$t_fg" "  README.md"
  _row_add "$t_cyan" "  themes@"
  _row_end "$t_bg"
  _preview_prompt "$t_green" "$t_blue" "$t_yellow"
  _row_add "$t_dim" "# comment"
  _row_end "$t_bg"

  echo
  _preview_heading "Claude HUD"
  _theme_preview_hud "$id" "$t_bg"

  echo
  _preview_heading "Neovim" "$colorscheme"
  _row_add "$n_line_nr" " 1  "
  _row_add "$n_comment" "-- the theme my-term saved"
  _row_end "$n_bg"
  _row_add "$n_line_nr" " 2  "
  _row_add "$n_keyword" "local function "
  _row_add "$n_function" "colorscheme"
  _row_add "$n_fg" "(retries)"
  _row_end "$n_bg"
  _row_add "$n_line_nr" " 3  "
  _row_add "$n_keyword" "  return "
  _row_add "$n_fg" "retries < "
  _row_add "$n_number" "3"
  _row_add "$n_keyword" " and "
  _row_add "$n_string" "\"$colorscheme\""
  _row_end "$n_bg"
  _row_add "$n_line_nr" " 4  "
  _row_add "$n_keyword" "end"
  _row_end "$n_bg"
}

# The theme menu's preview hook. ui_menu calls it with the focused row and keeps the rows that
# fit; THEME_PREVIEWS is theme_pick's.
_theme_show_preview() {
  printf '%s\n' "${THEME_PREVIEWS[$1]:-}"
}

# ── Menu ────────────────────────────────────────────────────────
# theme_pick RESULT_VAR [NOTE]
# Stores the chosen theme id in RESULT_VAR. NOTE is shown above the themes. Returns
# THEME_MENU_CANCELLED when the user backs out.
# The menu is drawn without wrapping (see UI_MENU_PREVIEW), so a line of NOTE loses its end in a
# window narrower than the line. Nothing checks that: the installer's notes are kept within the
# preview's 60 cells by hand.
theme_pick() {
  local result_var="$1" note="${2:-}"
  local -a ids=() names=() descs=() THEME_PREVIEWS=()
  local id name desc
  while IFS=$'\t' read -r id name desc; do
    ids+=("$id")
    names+=("$name")
    descs+=("${desc:+“${desc}”}")
  done < <(jq -r --arg lang "${MYTERM_LANG:-en}" \
    '.themes[] | [.id, .name, (.desc[$lang] // .desc.en // "")] | @tsv' "$THEME_MANIFEST")
  if [ "${#ids[@]}" -eq 0 ]; then
    log_fail "No themes found in $THEME_MANIFEST"
    return 1
  fi

  # Before any theme is saved, the HUD's own theme is the closest thing to a current choice.
  local focused index start=0
  focused=$(theme_saved_id)
  [ -n "$focused" ] || focused=$(jq -r '.theme // empty' "$HOME/.claude/my-hud/config.json" 2>/dev/null || true)
  for index in "${!ids[@]}"; do
    if [ "${ids[$index]}" = "$focused" ]; then start=$index; fi
  done

  for id in "${ids[@]}"; do
    THEME_PREVIEWS+=("$(_theme_preview "$id")")
  done

  local choice=""
  UI_MENU_DESC=("${descs[@]}" "")
  UI_MENU_START="$start" UI_MENU_PREVIEW=_theme_show_preview UI_MENU_NOTE_BELOW="$note" \
    ui_menu "$L_THEME_TITLE" choice "${names[@]}" "$L_MENU_BACK"
  if ! [ "$choice" -lt "${#ids[@]}" ] 2>/dev/null; then
    return "$THEME_MENU_CANCELLED"
  fi
  printf -v "$result_var" '%s' "${ids[$choice]}"
}
