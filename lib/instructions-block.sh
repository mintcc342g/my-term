#!/bin/bash
# lib/instructions-block.sh — managed-block helper for AI agent instruction
# markdown files.
#
# Managed instruction blocks live in $SCRIPT_DIR/my-ai/instructions/.
# _install_default_instructions appends a per-name OPTIONAL marker block to the
# destination (the marker name is the source filename minus any .<lang> suffix,
# and is retained for backward compatibility with already-deployed blocks):
#
#   <!-- MYTERM:OPTIONAL:<name>:BEGIN -->
#   <content of optional/<name>.<lang>.md, or shared optional/<name>.md>
#   <!-- MYTERM:OPTIONAL:<name>:END -->
#
# md_refresh_optional_blocks rebuilds each existing OPTIONAL block in place
# (so repo updates to those files propagate on Update). The presence of the
# block markers in the destination is the install record — no manifest needed.
# Opt-out is manual: delete the OPTIONAL block from the destination file.
#
# md_refresh_optional_blocks DST_FILE
#   - For every MYTERM:OPTIONAL:<name>:BEGIN/END pair in DST_FILE, replace its
#     inner content from the source: the install-language variant
#     optional/<name>.<lang>.md if present, else the shared optional/<name>.md
#     (if neither exists, leave the block untouched).
#
# Requires: $SCRIPT_DIR (set by install.sh) + log_step (from install.sh), and
# markers_state / warn_broken_markers / replace_file_contents from file-edit.sh.

# Prints the names of the OPTIONAL blocks whose BEGIN marker is in DST_FILE.
_md_optional_names() {
  # grep returns exit 1 on no-match, which would kill the script under
  # `set -o pipefail`.
  { grep -oE '^<!-- MYTERM:OPTIONAL:[A-Za-z0-9._-]+:BEGIN -->$' "$1" || true; } \
    | sed -E 's/^<!-- MYTERM:OPTIONAL:(.+):BEGIN -->$/\1/' \
    | sort -u
}

md_refresh_optional_blocks() {
  local dst="$1"
  local src_dir="$SCRIPT_DIR/my-ai/instructions"
  [ -f "$dst" ] || return 0
  [ -d "$src_dir" ] || return 0

  local names
  names=$(_md_optional_names "$dst")
  [ -n "$names" ] || return 0

  local lang="${MYTERM_LANG:-en}"
  local name src begin end tmp
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    # Install-language variant wins; fall back to the shared block. If neither
    # exists (source removed from repo), leave the existing block untouched.
    src="$src_dir/${name}.${lang}.md"
    [ -f "$src" ] || src="$src_dir/${name}.md"
    [ -f "$src" ] || continue
    begin="<!-- MYTERM:OPTIONAL:${name}:BEGIN -->"
    end="<!-- MYTERM:OPTIONAL:${name}:END -->"
    # A half-deleted block (BEGIN without END) would otherwise be "refreshed"
    # by dropping everything after it.
    if [ "$(markers_state "$dst" "$begin" "$end")" != "paired" ]; then
      warn_broken_markers "$dst" "$begin"
      continue
    fi

    tmp="$dst.tmp.$$"
    if awk -v src="$src" -v begin="$begin" -v end="$end" '
      function emit_src(   line) {
        print begin
        while ((getline line < src) > 0) print line
        close(src)
        print end
      }
      $0 == begin { in_block = 1; emit_src(); next }
      $0 == end   { in_block = 0; next }
      !in_block   { print }
    ' "$dst" > "$tmp"; then
      replace_file_contents "$tmp" "$dst"
    else
      rm -f "$tmp"
    fi
    chmod 600 "$dst"
  done <<< "$names"
}

# md_remove_optional_blocks DST_FILE
#   - Strip every MYTERM:OPTIONAL:<name>:BEGIN/END block (markers + content)
#     from DST_FILE. Inverse of the append in _install_default_instructions.
#   - User content outside the markers is preserved. No-op if no blocks present;
#     a block whose markers are unpaired is left alone.
md_remove_optional_blocks() {
  local dst="$1"
  [ -f "$dst" ] || return 0

  local names name begin end tmp
  names=$(_md_optional_names "$dst")
  [ -n "$names" ] || return 0

  while IFS= read -r name; do
    [ -n "$name" ] || continue
    begin="<!-- MYTERM:OPTIONAL:${name}:BEGIN -->"
    end="<!-- MYTERM:OPTIONAL:${name}:END -->"
    if [ "$(markers_state "$dst" "$begin" "$end")" != "paired" ]; then
      warn_broken_markers "$dst" "$begin"
      continue
    fi
    tmp="$dst.tmp.$$"
    if awk -v begin="$begin" -v end="$end" '
      $0 == begin { in_block = 1; next }
      $0 == end   { in_block = 0; next }
      !in_block   { print }
    ' "$dst" > "$tmp"; then
      replace_file_contents "$tmp" "$dst"
    else
      rm -f "$tmp"
    fi
  done <<< "$names"
  chmod 600 "$dst"
}
