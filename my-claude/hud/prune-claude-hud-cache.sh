#!/usr/bin/env bash

set -euo pipefail
umask 077

cache_dir="$HOME/.claude/my-hud/cache"
tmp_dir="$HOME/.claude/my-hud/tmp"

mkdir -p "$cache_dir" "$tmp_dir" 2>/dev/null || exit 0
chmod 700 "$cache_dir" "$tmp_dir" 2>/dev/null || true

stamp="$cache_dir/prune.stamp"
prune_every_seconds=3600
orphan_tmp_seconds=600
general_max_age_seconds=604800

now=$(date +%s)
last=$(stat -f %m "$stamp" 2>/dev/null || echo 0)
age=$((now - last))
if [ "$age" -lt "$prune_every_seconds" ]; then
  exit 0
fi

for f in "$cache_dir"/*; do
  [ -f "$f" ] || continue
  base=$(basename "$f")
  m=$(stat -f %m "$f" 2>/dev/null || echo 0)
  fage=$((now - m))

  # Suffixed names are temporary files left behind by an interrupted write.
  case "$base" in
    ratelimit.json|prune.stamp) max_age_seconds=$general_max_age_seconds ;;
    git-branch.*|ratelimit.*|session-start.*|prune.*) max_age_seconds=$orphan_tmp_seconds ;;
    *) max_age_seconds=$general_max_age_seconds ;;
  esac
  [ "$fage" -gt "$max_age_seconds" ] && rm -f "$f" 2>/dev/null || true
done

# Remove orphaned temporary files.
for f in "$tmp_dir"/*; do
  [ -f "$f" ] || continue
  m=$(stat -f %m "$f" 2>/dev/null || echo 0)
  fage=$((now - m))
  [ "$fage" -gt "$orphan_tmp_seconds" ] && rm -f "$f" 2>/dev/null || true
done

tmp_stamp="$(mktemp "$tmp_dir/prune.stamp.XXXXXX")"
if printf '%s\n' "$now" > "$tmp_stamp"; then
  mv "$tmp_stamp" "$stamp"
else
  rm -f "$tmp_stamp" 2>/dev/null || true
fi
