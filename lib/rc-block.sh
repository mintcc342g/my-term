#!/bin/bash
# lib/rc-block.sh — managed-block helper for shell rc files (zshrc/zprofile).
#
# Each managed block is wrapped with a pair of marker lines:
#   #-- my-term:<tag>: start
#   <content...>
#   #-- my-term:<tag>: end
#
# rc_upsert_block FILE TAG CONTENT
#   - If both markers exist in FILE: replace the lines between them with CONTENT.
#   - If neither marker exists: append a fresh marker-wrapped block at EOF.
#   - If the markers are unpaired (one missing, duplicated, or out of order):
#     leave FILE alone, warn and return 1, since rewriting would swallow user
#     content. A caller that does not handle the failure stops under `set -e`.
# CONTENT may be a multi-line string.
#
# Requires: markers_state, warn_broken_markers and replace_file_contents from file-edit.sh.

# rc_has_block FILE TAG
rc_has_block() {
  [ -f "$1" ] && grep -qxF "#-- my-term:${2}: start" "$1" 2>/dev/null
}

rc_upsert_block() {
  local file="$1" tag="$2" content="$3"
  local begin="#-- my-term:${tag}: start"
  local end="#-- my-term:${tag}: end"

  touch "$file"

  case "$(markers_state "$file" "$begin" "$end")" in
    paired)
      local cf tmp
      cf=$(mktemp)
      tmp=$(mktemp)
      printf '%s\n' "$content" > "$cf"
      awk -v begin="$begin" -v end="$end" -v cf="$cf" '
        $0 == begin {
          print
          while ((getline line < cf) > 0) print line
          close(cf)
          in_block = 1
          next
        }
        $0 == end {
          in_block = 0
          print
          next
        }
        !in_block { print }
      ' "$file" > "$tmp" || { rm -f "$cf" "$tmp"; return 1; }
      rm -f "$cf"
      replace_file_contents "$tmp" "$file"
      ;;
    absent)
      printf '\n%s\n%s\n%s\n' "$begin" "$content" "$end" >> "$file"
      ;;
    *)
      warn_broken_markers "$file" "$begin"
      return 1
      ;;
  esac
}

# rc_remove_block FILE TAG
#   - Remove the marker pair and everything between them (inverse of upsert).
#   - No-op if FILE or the block is missing; unpaired markers are left alone.
# Only touches the my-term managed block; user content outside the markers is
# left as-is. The leading blank line upsert may have added is left untouched
# (cosmetic only).
rc_remove_block() {
  local file="$1" tag="$2"
  local begin="#-- my-term:${tag}: start"
  local end="#-- my-term:${tag}: end"

  [ -f "$file" ] || return 0
  case "$(markers_state "$file" "$begin" "$end")" in
    paired) ;;
    absent) return 0 ;;
    *) warn_broken_markers "$file" "$begin"; return 0 ;;
  esac

  local tmp
  tmp=$(mktemp)
  if awk -v begin="$begin" -v end="$end" '
    $0 == begin { in_block = 1; next }
    $0 == end   { in_block = 0; next }
    !in_block   { print }
  ' "$file" > "$tmp"; then
    replace_file_contents "$tmp" "$file"
  else
    rm -f "$tmp"
  fi
}
