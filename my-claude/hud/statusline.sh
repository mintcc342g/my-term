#!/usr/bin/env bash
#
# SF-HUD bordered statusline for Claude Code
# Modular: themes/ for colors, render.sh for drawing, config.json for settings
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# ── Config handling (--config mode) ─────────────────────────────
if [ "${1:-}" = "--config" ]; then
  exec "$SCRIPT_DIR/configure.sh"
fi

# ── Read stdin JSON ─────────────────────────────────────────────
input=$(</dev/stdin)

umask 077
cache_dir="$HOME/.claude/my-hud/cache"
tmp_dir="$HOME/.claude/my-hud/tmp"
mkdir -p "$cache_dir" "$tmp_dir" 2>/dev/null || true
chmod 700 "$cache_dir" "$tmp_dir" 2>/dev/null || true

# Text is cut and colored one character at a time below; outside a UTF-8
# locale bash slices by byte and would split every multi-byte glyph.
utf8_probe=$'\xe2\x94\x80'
if [ "${#utf8_probe}" -ne 1 ]; then
  for utf8_locale in en_US.UTF-8 C.UTF-8; do
    { LC_ALL="$utf8_locale"; } 2>/dev/null
    [ "${#utf8_probe}" -eq 1 ] && break
  done
fi

# ── Parse stdin JSON ────────────────────────────────────────────
# Fields are joined with the unit separator: tab counts as whitespace to
# `read`, which merges consecutive tabs and shifts every field after an empty one.
FIELD_SEP=$'\x1f'
IFS=$FIELD_SEP read -r cwd model_name pct input_tokens cache_create cache_read total_duration_ms stdin_rl_5h_pct stdin_rl_5h_reset stdin_rl_wk_pct stdin_rl_wk_reset effort_level < <(
  printf '%s' "$input" | jq -r '[
    (.workspace.current_dir // .cwd // ""),
    (.model.display_name // "Unknown"),
    (.context_window.used_percentage // 0),
    (.context_window.current_usage.input_tokens // 0),
    (.context_window.current_usage.cache_creation_input_tokens // 0),
    (.context_window.current_usage.cache_read_input_tokens // 0),
    (.cost.total_duration_ms // 0),
    (.rate_limits.five_hour.used_percentage // ""),
    (.rate_limits.five_hour.resets_at // ""),
    (.rate_limits.seven_day.used_percentage // ""),
    (.rate_limits.seven_day.resets_at // ""),
    (.effort.level // "")
  ] | map(tostring) | join("\u001f")'
)

[ -z "$cwd" ] && cwd="$PWD"
[ -z "$model_name" ] && model_name="Unknown"
[ -z "$pct" ] && pct=0
pct=$(LC_NUMERIC=C printf "%.0f" "$pct" 2>/dev/null || echo 0)
[ -z "$pct" ] && pct=0
[ -z "$input_tokens" ] && input_tokens=0
[ -z "$cache_create" ] && cache_create=0
[ -z "$cache_read" ] && cache_read=0
[[ "$input_tokens" =~ ^[0-9]+$ ]] || input_tokens=0
[[ "$cache_create" =~ ^[0-9]+$ ]] || cache_create=0
[[ "$cache_read" =~ ^[0-9]+$ ]] || cache_read=0

# ── Shorten path ────────────────────────────────────────────────
# Rules: show last 3 components (like zsh %3~), then …/ truncate if over MAX_DIR_LEN
MAX_DIR_LEN=50
MAX_DIR_DEPTH=3
if [[ "$cwd" == "$HOME"* ]]; then
  short_dir="~${cwd#"$HOME"}"
else
  short_dir="$cwd"
fi

# Keep last MAX_DIR_DEPTH components (sliding window)
_depth=$(printf '%s' "$short_dir" | awk -F/ '{print NF}')
if [ "$_depth" -gt "$MAX_DIR_DEPTH" ]; then
  short_dir=$(printf '%s' "$short_dir" | awk -F/ -v max="$MAX_DIR_DEPTH" '{
    start = NF - max + 1
    for (i=start; i<=NF; i++) { if (i>start) printf "/"; printf "%s", $i }
  }')
fi

# If over MAX_DIR_LEN, replace top dirs with …/
if [ ${#short_dir} -gt $MAX_DIR_LEN ]; then
  short_dir=$(printf '%s' "$short_dir" | awk -F/ -v maxlen="$MAX_DIR_LEN" '{
    for (start=2; start<=NF; start++) {
      s = "…"
      for (i=start; i<=NF; i++) s = s "/" $i
      if (length(s) <= maxlen) { print s; exit }
    }
    print $NF
  }')
fi

# ── Cache hit rate ──────────────────────────────────────────────
total_for_cache=$((input_tokens + cache_create))
if [ $((total_for_cache + cache_read)) -gt 0 ]; then
  cache_pct=$(awk -v cr="$cache_read" -v tc="$total_for_cache" 'BEGIN {printf "%.0f", (cr / (tc + cr)) * 100}')
else
  cache_pct=0
fi

# ── Git branch length limits (truncate to limit+… if longer) ──
MAX_BRANCH_LEN=30      # full mode
COMPACT_BRANCH_LEN=10  # compact mode (consumed by render-compact.sh)
git_branch=""
git_upstream_state=""
git_ahead=0
git_behind=0
if git -C "$cwd" rev-parse --git-dir >/dev/null 2>&1; then
  git_branch=$(git -C "$cwd" branch --show-current 2>/dev/null | tr -d '\n')
  if [ -n "$git_branch" ]; then
    # Compare with the upstream ref when set. Otherwise use the same branch name on the push remote.
    # Resolve the fallback push remote in the same order as git push:
    #   branch.<n>.pushRemote → remote.pushDefault → origin
    cmp_ref=""
    if git -C "$cwd" rev-parse --abbrev-ref "${git_branch}@{upstream}" >/dev/null 2>&1; then
      cmp_ref="${git_branch}@{upstream}"
    else
      fb_remote=$(git -C "$cwd" config --get "branch.${git_branch}.pushRemote" 2>/dev/null \
               || git -C "$cwd" config --get remote.pushDefault 2>/dev/null \
               || echo origin)
      if git -C "$cwd" rev-parse --verify --quiet "refs/remotes/${fb_remote}/${git_branch}" >/dev/null 2>&1; then
        cmp_ref="refs/remotes/${fb_remote}/${git_branch}"
      fi
    fi

    if [ -n "$cmp_ref" ]; then
      git_ahead=$(git -C "$cwd" rev-list --count "${cmp_ref}..HEAD" 2>/dev/null || echo 0)
      git_behind=$(git -C "$cwd" rev-list --count "HEAD..${cmp_ref}" 2>/dev/null || echo 0)
      [[ "$git_ahead" =~ ^[0-9]+$ ]] || git_ahead=0
      [[ "$git_behind" =~ ^[0-9]+$ ]] || git_behind=0
      if [ "$git_ahead" -eq 0 ] && [ "$git_behind" -eq 0 ]; then
        git_upstream_state="synced"
      else
        git_upstream_state="diverged"
      fi
    else
      git_upstream_state="none"
    fi
  fi
fi
if [ -n "$git_branch" ] && [ ${#git_branch} -gt $MAX_BRANCH_LEN ]; then
  git_branch="${git_branch:0:$MAX_BRANCH_LEN}…"
fi

# ── Rate limits (stdin JSON primary, external API fallback) ─────
rl_5h_pct=""
rl_wk_pct=""
rl_5h_reset=""
rl_wk_reset=""
rl_source=""

# 1st: try stdin JSON rate_limits (fresh during active conversation)
# Gate on resets_at: placeholder payloads carry pct=0 with empty resets_at,
# while real payloads always include a future reset timestamp even at 0% usage.
if [ -n "$stdin_rl_5h_reset" ] && [ -n "$stdin_rl_wk_reset" ]; then
  rl_5h_pct="$stdin_rl_5h_pct"
  rl_wk_pct="$stdin_rl_wk_pct"
  rl_5h_reset="$stdin_rl_5h_reset"
  rl_wk_reset="$stdin_rl_wk_reset"
  rl_source="stdin"
fi

# 2nd: external API fallback (only when stdin has no rate_limits)
RL_CACHE="$cache_dir/ratelimit.json"
RL_ERR_MARKER="$cache_dir/ratelimit.err"
RL_LOCK="$cache_dir/ratelimit.lock"

# Defensive: same-user attacker (or accidental link) could redirect reads /
# the atomic mv via a symlink at these paths. mkdir naturally rejects a
# symlink at RL_LOCK so it doesn't need explicit handling here.
[ -L "$RL_CACHE" ] && rm -f "$RL_CACHE"
[ -L "$RL_ERR_MARKER" ] && rm -f "$RL_ERR_MARKER"

# ISO 8601 → Unix epoch (empty string on parse failure).
iso_to_epoch() {
  local iso="$1" clean
  [ -z "$iso" ] && return
  clean=$(printf '%s' "$iso" | sed -E 's/T/ /; s/\.[0-9]+//')
  if [[ "$clean" == *Z ]]; then
    clean="${clean%Z} +0000"
  else
    clean=$(printf '%s' "$clean" | sed -E 's/([+-][0-9]{2}):([0-9]{2})$/ \1\2/')
  fi
  [[ "$clean" =~ \ [+-][0-9]{4}$ ]] || clean="${clean} +0000"
  date -j -f "%Y-%m-%d %H:%M:%S %z" "$clean" +%s 2>/dev/null
}

# Cache is fresh when both 5h and wk resets_at are in the future.
# Single jq call to keep the hot path (every render) cheap.
cache_is_fresh() {
  [ -f "$RL_CACHE" ] || return 1
  local now iso_5h iso_wk epoch_5h epoch_wk
  now=$(date +%s)
  IFS=$FIELD_SEP read -r iso_5h iso_wk < <(
    jq -r '[(.five_hour.resets_at // ""), (.seven_day.resets_at // "")] | map(tostring) | join("\u001f")' \
      < "$RL_CACHE" 2>/dev/null
  )
  if [ -z "$iso_5h" ] || [ -z "$iso_wk" ]; then
    return 1
  fi
  epoch_5h=$(iso_to_epoch "$iso_5h")
  epoch_wk=$(iso_to_epoch "$iso_wk")
  [ -n "$epoch_5h" ] && [ -n "$epoch_wk" ] \
    && [ "$epoch_5h" -gt "$now" ] && [ "$epoch_wk" -gt "$now" ]
}

if [ "$rl_source" != "stdin" ]; then
  # Determine err-backoff state. Marker content is the current backoff window
  # in seconds (set by refresh-ratelimit.sh, doubled per consecutive failure,
  # capped). mtime is the moment of last failure. We do NOT remove the marker
  # here — leaving it in place lets refresh-ratelimit.sh see the previous
  # window and escalate properly on the next failure. A successful fetch
  # removes the marker, resetting the backoff to base.
  _err_in_backoff=0
  _err_marker_mtime=0
  if [ -f "$RL_ERR_MARKER" ]; then
    _err_marker_mtime=$(stat -f %m "$RL_ERR_MARKER" 2>/dev/null || echo 0)
    _err_age=$(($(date +%s) - _err_marker_mtime))
    _err_window=$(tr -dc '0-9' < "$RL_ERR_MARKER" 2>/dev/null)
    [ -z "$_err_window" ] && _err_window=60
    [ "$_err_age" -le "$_err_window" ] && _err_in_backoff=1
    unset _err_age _err_window
  fi

  # Only act on the cache when it isn't fresh: missing, or 5h/wk reset already
  # past. Fresh cache → skip lock-poll and self-fetch entirely.
  if ! cache_is_fresh; then
    # Another session may be fetching right now — wait for it briefly.
    if [ -d "$RL_LOCK" ]; then
      _lock_age=$(($(date +%s) - $(stat -f %m "$RL_LOCK" 2>/dev/null || echo 0)))
      if [ "$_lock_age" -gt 15 ]; then
        rm -rf "$RL_LOCK" 2>/dev/null
      else
        _orig_mtime=$(stat -f %m "$RL_CACHE" 2>/dev/null || echo 0)
        _i=0
        while [ "$_i" -lt 60 ]; do
          _cur_mtime=$(stat -f %m "$RL_CACHE" 2>/dev/null || echo 0)
          [ "$_cur_mtime" -gt "$_orig_mtime" ] && break
          # Compare err marker mtime vs the snapshot taken at entry — a
          # pre-existing stale marker shouldn't short-circuit polling, only a
          # marker freshly written by the in-flight refresh should.
          _cur_err_mtime=$(stat -f %m "$RL_ERR_MARKER" 2>/dev/null || echo 0)
          [ "$_cur_err_mtime" -gt "$_err_marker_mtime" ] && break
          [ ! -d "$RL_LOCK" ] && break
          sleep 0.1
          _i=$((_i + 1))
        done
        unset _i _orig_mtime _cur_mtime _cur_err_mtime
      fi
      unset _lock_age
    fi

    # Still not fresh and not in backoff → fetch ourselves.
    if ! cache_is_fresh && [ "$_err_in_backoff" != 1 ]; then
      if mkdir "$RL_LOCK" 2>/dev/null; then
        trap 'rm -rf "$RL_LOCK" 2>/dev/null' EXIT
        cache_dir="$cache_dir" tmp_dir="$tmp_dir" "$SCRIPT_DIR/refresh-ratelimit.sh" 2>/dev/null || true
        rm -rf "$RL_LOCK" 2>/dev/null
        trap - EXIT
      fi
    fi
  fi
  unset _err_in_backoff _err_marker_mtime

  if [ -f "$RL_CACHE" ] && jq -e '.five_hour' < "$RL_CACHE" >/dev/null 2>&1; then
    IFS=$FIELD_SEP read -r rl_5h_pct rl_5h_reset rl_wk_pct rl_wk_reset < <(
      jq -r '[
        (.five_hour.utilization // ""),
        (.five_hour.resets_at // ""),
        (.seven_day.utilization // ""),
        (.seven_day.resets_at // "")
      ] | map(tostring) | join("\u001f")' < "$RL_CACHE" 2>/dev/null
    )
  fi
fi

if [ -n "$rl_5h_pct" ]; then
  rl_5h_pct=$(LC_NUMERIC=C printf "%.0f" "$rl_5h_pct" 2>/dev/null || echo 0)
else
  rl_5h_pct=0
fi
if [ -n "$rl_wk_pct" ]; then
  rl_wk_pct=$(LC_NUMERIC=C printf "%.0f" "$rl_wk_pct" 2>/dev/null || echo 0)
else
  rl_wk_pct=0
fi

# ── Session duration ────────────────────────────────────────────
[ -z "$total_duration_ms" ] && total_duration_ms=0
total_duration_ms=${total_duration_ms%%.*}
[ -z "$total_duration_ms" ] && total_duration_ms=0
sess_minutes=$((total_duration_ms / 60000))
if [ "$sess_minutes" -lt 60 ]; then
  sess_fmt="${sess_minutes}m"
else
  sess_fmt="$((sess_minutes / 60))h$((sess_minutes % 60))m"
fi

# ── Codex usage (from cache) ────────────────────────────────────
CODEX_USAGE_CACHE="$cache_dir/codex-usage.json"
codex_left_pct=""
# Read codex model + reasoning effort from config.toml
codex_model="Unknown"
codex_effort=""
codex_config="${CODEX_HOME:-$HOME/.codex}/config.toml"
if [ -f "$codex_config" ]; then
  _cm=$(grep '^model ' "$codex_config" 2>/dev/null | head -1 | sed 's/.*= *"//; s/".*//')
  [ -n "$_cm" ] && codex_model="$_cm"
  _ce=$(grep '^model_reasoning_effort' "$codex_config" 2>/dev/null | head -1 | sed 's/.*= *"//; s/".*//')
  [ -n "$_ce" ] && codex_effort="$_ce"
  unset _cm _ce
fi
codex_reset_fmt=""

format_relative() {
  local epoch="${1//[^0-9]/}"
  [ -z "$epoch" ] && return
  local now diff mins hrs days
  now=$(date +%s)
  diff=$((epoch - now))
  [ "$diff" -le 0 ] && return
  mins=$((diff / 60))
  hrs=$((mins / 60))
  days=$((hrs / 24))
  if [ "$days" -gt 0 ]; then
    printf "%dd%dh" "$days" $((hrs % 24))
  elif [ "$hrs" -gt 0 ]; then
    printf "%dh%dm" "$hrs" $((mins % 60))
  else
    printf "%dm" "$mins"
  fi
}

# Format ISO timestamp → relative time (uses iso_to_epoch defined earlier)
format_reset() {
  local reset_epoch
  reset_epoch=$(iso_to_epoch "$1")
  [ -z "$reset_epoch" ] && return
  format_relative "$reset_epoch"
}

# Format a reset value that may be EITHER epoch seconds OR an ISO 8601 string.
# stdin is not single-format: it sends epoch in some sessions and ISO in others
# (and cache is always ISO), so detect by content instead of trusting rl_source.
# All-digits → epoch (format_relative); anything with T/-/: → ISO (format_reset).
format_reset_any() {
  local v="$1"
  [ -z "$v" ] && return
  case "$v" in
    *[!0-9]*) format_reset "$v" ;;
    *)        format_relative "$v" ;;
  esac
}

# Rate limit reset times (source-agnostic: handles epoch and ISO transparently)
rl_5h_reset_fmt=$(format_reset_any "$rl_5h_reset")
rl_wk_reset_fmt=$(format_reset_any "$rl_wk_reset")
[ -z "$rl_5h_reset_fmt" ] && rl_5h_reset_fmt="--"
[ -z "$rl_wk_reset_fmt" ] && rl_wk_reset_fmt="--"

if [ -f "$CODEX_USAGE_CACHE" ] && jq -e '.primary.left_percent' < "$CODEX_USAGE_CACHE" >/dev/null 2>&1; then
  IFS=$'\t' read -r codex_left_pct codex_reset_epoch < <(
    jq -r '[
      (.primary.left_percent // ""),
      (.primary.resets_at // "")
    ] | @tsv' < "$CODEX_USAGE_CACHE" 2>/dev/null
  )
  codex_left_pct=$(LC_NUMERIC=C printf "%.0f" "$codex_left_pct" 2>/dev/null)
  [[ "$codex_left_pct" =~ ^[0-9]+$ ]] || codex_left_pct=""
  codex_reset_fmt=$(format_relative "$codex_reset_epoch")
fi
[ -z "$codex_left_pct" ] && codex_left_pct=0
[ -z "$codex_reset_fmt" ] && codex_reset_fmt="--"

# ── Load config (single jq call) ───────────────────────────────
CONFIG="$SCRIPT_DIR/config.json"
DEFAULT_THEME="aemeath"
IFS=$'\t' read -r theme CONFIG_OW BW sec_workspace sec_claude sec_codex hud_layout hud_display < <(
  jq -r --arg default_theme "$DEFAULT_THEME" '[
    (.theme // $default_theme),
    (.outer_width // 60),
    (.bar_width // 14),
    (.sections.workspace.enabled != false),
    (.sections.claude.enabled != false),
    (.sections.codex.enabled // false),
    (.layout // "classic"),
    (.mode // "auto")
  ] | @tsv' < "$CONFIG" 2>/dev/null
)
[ -z "$theme" ] && theme="$DEFAULT_THEME"
[ "${hud_layout:-}" = "panels" ] || hud_layout="classic"
[ "${hud_display:-}" = "compact" ] || hud_display="auto"
[[ "$CONFIG_OW" =~ ^[0-9]+$ ]] || CONFIG_OW=60
[[ "$BW" =~ ^[0-9]+$ ]] || BW=14

# ── Detect terminal size (walk parent processes to find TTY) ───
# Echoes "COLS ROWS" — stty size returns "rows cols" so we swap.
detect_term_size() {
  local pid=$$ tty_dev="" sz="" rows="" cols=""
  local i=0
  while [ $i -lt 8 ] && [ -n "$pid" ] && [ "$pid" != "0" ]; do
    tty_dev=$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')
    if [ -n "$tty_dev" ] && [ "$tty_dev" != "??" ] && [ "$tty_dev" != "-" ]; then
      # Normalize: add /dev/ prefix if missing
      case "$tty_dev" in
        /dev/*) ;;
        *) tty_dev="/dev/$tty_dev" ;;
      esac
      sz=$(stty size < "$tty_dev" 2>/dev/null)
      rows=${sz%% *}; cols=${sz##* }
      [ -n "$cols" ] && [ "$cols" -gt 0 ] 2>/dev/null && { echo "$cols ${rows:-0}"; return; }
    fi
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
    i=$((i + 1))
  done
  # Fallback
  echo "$(tput cols 2>/dev/null || echo 80) $(tput lines 2>/dev/null || echo 24)"
}

# Width: COLUMNS env first (Claude Code may set it); height: LINES env first.
# Fall back to a single TTY walk for whichever isn't provided.
TERM_WIDTH=""; TERM_HEIGHT=""
[[ "${COLUMNS:-}" =~ ^[0-9]+$ ]] && [ "${COLUMNS}" -gt 0 ] && TERM_WIDTH=$COLUMNS
[[ "${LINES:-}" =~ ^[0-9]+$ ]] && [ "${LINES}" -gt 0 ] && TERM_HEIGHT=$LINES
if [ -z "$TERM_WIDTH" ] || [ -z "$TERM_HEIGHT" ]; then
  read -r _det_cols _det_rows < <(detect_term_size)
  [ -z "$TERM_WIDTH" ] && TERM_WIDTH=$_det_cols
  [ -z "$TERM_HEIGHT" ] && TERM_HEIGHT=$_det_rows
fi
[[ "$TERM_WIDTH" =~ ^[0-9]+$ ]] || TERM_WIDTH=80
[[ "$TERM_HEIGHT" =~ ^[0-9]+$ ]] || TERM_HEIGHT=24

# Height thresholds (rows): below MIN → hide entirely, below COMPACT → force
# compact so the multi-line full HUD doesn't eat scarce vertical space.
MIN_HEIGHT=10
COMPACT_HEIGHT_THRESHOLD=50

# Hide entirely if too short.
if [ "$TERM_HEIGHT" -lt "$MIN_HEIGHT" ] 2>/dev/null; then
  exit 0
fi
# Claude Code draws the status line inside horizontal padding, so the panels
# layout cannot use the full terminal width.
PANELS_SIDE_PADDING=2
PANELS_WIDTH=$(( TERM_WIDTH - 2 * PANELS_SIDE_PADDING ))

# Determine mode based on terminal width AND height
COMPACT_THRESHOLD=80
hud_mode="full"
if [ "$hud_display" = "compact" ] || [ "$TERM_WIDTH" -lt "$COMPACT_THRESHOLD" ] || [ "$TERM_HEIGHT" -lt "$COMPACT_HEIGHT_THRESHOLD" ] 2>/dev/null; then
  hud_mode="compact"
  OW=$TERM_WIDTH
else
  # Full mode: use config outer_width, capped by terminal
  if [ "$TERM_WIDTH" -lt "$CONFIG_OW" ] 2>/dev/null; then
    OW=$TERM_WIDTH
  else
    OW=$CONFIG_OW
  fi
fi

IW=$(( OW - 2 ))

# ── Load theme + render engine ──────────────────────────────────
source "$SCRIPT_DIR/render.sh"
source "$SCRIPT_DIR/render-compact.sh"

# Classic hides below the width of its smallest compact composition
# (render-compact.sh final fallback): "…/dir" + 5H + CTX segments, +2 caps,
# +2 separators. The panels layout measures its own content instead.
if [ "$hud_layout" = "classic" ]; then
  if [[ "$short_dir" == "$HOME" || "$short_dir" == "~" ]]; then
    _mw_dir=" ~ "
  else
    _mw_dir=" …/$(basename "$short_dir") "
  fi
  _mw_5h=" 5H:${rl_5h_pct}% "
  _mw_ctx=" CTX:${pct}% "
  measure_text "$_mw_dir"
  MIN_WIDTH=$(( VIS_W + ${#_mw_5h} + ${#_mw_ctx} + 2 + 2 ))
  if [ "$TERM_WIDTH" -lt "$MIN_WIDTH" ]; then
    exit 0
  fi
fi

# Validate theme name (prevent path traversal)
if [[ ! "$theme" =~ ^[a-zA-Z0-9_-]+$ ]] || [ ! -f "$SCRIPT_DIR/themes/${theme}.sh" ]; then
  theme="$DEFAULT_THEME"
fi
theme_file="$SCRIPT_DIR/themes/${theme}.sh"
source "$theme_file"
source "$SCRIPT_DIR/render-panels.sh"

# ── Render HUD ──────────────────────────────────────────────────
nbsp=$(printf '\302\240')

render_hud() {
  if [ "$hud_layout" = "panels" ]; then
    # Height does not force compact here: the full layout is only one line taller.
    if [ "$hud_display" != "compact" ] && render_panels "$PANELS_WIDTH"; then
      return
    fi
    render_panels_compact "$PANELS_WIDTH" || true
    return
  fi

  if [ "$hud_mode" = "compact" ]; then
    render_compact "$short_dir" "$git_branch" "$model_name" "$rl_5h_pct" "$pct"
    return
  fi

  build_top

  if [ "$sec_workspace" = "true" ]; then
    render_workspace "$short_dir" "$git_branch" "$git_upstream_state" "$git_ahead" "$git_behind"
  fi

  if [ "$sec_claude" = "true" ]; then
    render_claude "$model_name" "$sess_fmt" "${cache_pct}" "$rl_5h_pct" "$rl_5h_reset_fmt" "$rl_wk_pct" "$rl_wk_reset_fmt" "$pct" "$effort_level"
  fi

  if [ "$sec_codex" = "true" ]; then
    render_codex "$codex_model" "$codex_reset_fmt" "$codex_left_pct" "$codex_effort"
  fi

  build_bottom
}

# Pipe: replace spaces with nbsp, prefix each line with ANSI reset.
# The cell right after a Nerd Font icon stays a plain space: terminals such as Ghostty only let an
# icon grow past one cell when a real space follows it, and nbsp does not count.
rst_prefix=$'\033[0m'
esc=$'\033'
pua_icon=$(printf '\363...|\356..|\357[\200-\243].')
render_hud | LC_ALL=C sed -E "s/ /${nbsp}/g; s/((${pua_icon})(${esc}\[[0-9;]*m)*)${nbsp}/\1 /g; s/^/${rst_prefix}/"
