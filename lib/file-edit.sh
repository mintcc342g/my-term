#!/bin/bash
# lib/file-edit.sh — helpers for rewriting user-owned files in place.
# Used by rc-block.sh, instructions-block.sh and the installers.

# markers_state FILE BEGIN END
# Prints "paired" when FILE holds exactly one BEGIN line followed by exactly
# one END line, "absent" when it holds neither, and "broken" otherwise.
markers_state() {
  awk -v begin="$2" -v end="$3" '
    $0 == begin { begins++; if (ends) broken = 1 }
    $0 == end   { ends++;   if (!begins) broken = 1 }
    END {
      if (!begins && !ends) print "absent"
      else if (begins == 1 && ends == 1 && !broken) print "paired"
      else print "broken"
    }
  ' "$1" 2>/dev/null
}

# warn_broken_markers FILE BEGIN
warn_broken_markers() {
  printf '✖ %s: the "%s" marker has no matching pair — left untouched. Fix or remove the marker lines by hand.\n' \
    "$1" "$2" >&2
}

# replace_file_contents TMP FILE
# Replaces FILE's content with TMP's and removes TMP, also on failure. A symlinked FILE (a
# dotfiles repo) stays a link and the file keeps its permissions: the new
# content is staged next to the link's target and renamed over it, so an
# interrupt cannot leave FILE half-written. Falls back to writing through FILE
# when the target's directory is not writable.
replace_file_contents() {
  local tmp="$1" target="$2" link staged hops=0
  while [ -L "$target" ]; do
    # A link cycle would never resolve.
    hops=$(( hops + 1 ))
    if [ "$hops" -gt 16 ]; then rm -f "$tmp"; return 1; fi
    link=$(readlink "$target")
    case "$link" in
      /*) target="$link" ;;
      *)  target="$(dirname "$target")/$link" ;;
    esac
  done

  if staged=$(mktemp "$(dirname "$target")/.my-term.XXXXXX" 2>/dev/null); then
    if cat "$tmp" > "$staged" \
       && { [ ! -e "$target" ] || chmod "$(stat -f %Lp "$target")" "$staged"; } \
       && mv "$staged" "$target"; then
      rm -f "$tmp"
      return 0
    fi
    rm -f "$staged" "$tmp"
    return 1
  fi
  # `|| status=$?` keeps a failed write from ending the script under `set -e`
  # before TMP is removed.
  local status=0
  cat "$tmp" > "$target" || status=$?
  rm -f "$tmp"
  return "$status"
}

# without_block FILE BEGIN END
# Prints FILE without the BEGIN line, the END line and everything between them.
without_block() {
  awk -v begin="$2" -v end="$3" '
    $0 == begin { in_block = 1; next }
    $0 == end   { in_block = 0; next }
    !in_block   { print }
  ' "$1"
}

# remove_block FILE BEGIN END
# Removes the BEGIN/END pair and everything between them. A missing FILE or
# block is not an error; unpaired markers are reported and FILE is left alone.
remove_block() {
  [ -f "$1" ] || return 0
  case "$(markers_state "$1" "$2" "$3")" in
    paired) ;;
    absent) return 0 ;;
    *) warn_broken_markers "$1" "$2"; return 0 ;;
  esac

  local tmp
  tmp=$(mktemp) || return 1
  if without_block "$1" "$2" "$3" > "$tmp"; then
    replace_file_contents "$tmp" "$1"
  else
    rm -f "$tmp"
    return 1
  fi
}

# json_edit FILE JQ_ARGS...
# Rewrites FILE with what `jq JQ_ARGS FILE` prints. When jq fails FILE is left
# alone and 1 is returned, so the caller decides what to report.
json_edit() {
  local file="$1" tmp
  shift
  tmp=$(mktemp) || return 1
  if jq "$@" "$file" > "$tmp"; then
    replace_file_contents "$tmp" "$file"
  else
    rm -f "$tmp"
    return 1
  fi
}
