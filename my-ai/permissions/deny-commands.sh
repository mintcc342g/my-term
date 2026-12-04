#!/bin/bash
# PreToolUse hook shared by Claude Code and Codex. It refuses a shell command
# in which the agent itself reaches for something on my-term's deny list:
#   - a denied program named anywhere in the command        (denied-commands)
#   - a denied file or directory named anywhere in it       (denied-paths)
#   - a recursive read (grep -r, rg, tar, cp -r, …) of a directory holding one
# and a Codex apply_patch call that targets a denied file or directory.
# Only the command text is judged. Programs the command starts are not
# restricted, so a test run can still load the project's .env.
# The installer writes both lists next to this script.

deny() {
  jq -n --arg reason "$1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }' 2>/dev/null && exit 0
  # Without jq there is no JSON answer; exit code 2 is the other way to block.
  printf '%s\n' "$1" >&2
  exit 2
}

list_dir="$(dirname "$0")"
read_list() { grep -v '^[[:space:]]*$' "$list_dir/$1" 2>/dev/null; }

denied_commands="$(read_list denied-commands | paste -sd '|' -)"
denied_paths="$(read_list denied-paths)"
# Without the lists nothing can be checked, so refuse rather than let it all through.
if [ -z "$denied_commands" ] || [ -z "$denied_paths" ]; then
  deny "my-term cannot read its deny lists in $list_dir. Run the my-term installer's Update."
fi

name_start='(^|[^[:alnum:]_.-])'
name_end='($|[^[:alnum:]_.-])'

# Each list entry is a file name, a path suffix, or a glob. A bare word such as
# `secrets` only counts next to a slash, so it can still be used as an ordinary
# word in a command.
path_pattern=""
while IFS= read -r entry && IFS= read -r <&3 entry_regex; do
  case "$entry" in
    .*|*/*|*\**) entry_regex="${name_start}${entry_regex}${name_end}" ;;
    *) entry_regex="(/${entry_regex}${name_end}|${name_start}${entry_regex}/)" ;;
  esac
  path_pattern="${path_pattern:+$path_pattern|}$entry_regex"
done <<< "$denied_paths" 3< <(sed -e 's/[.[\^$+?(){}|]/\\&/g' -e 's/\*/[^\/[:space:]]*/g' <<< "$denied_paths")

deny_named_path() {
  local named_path
  named_path="$(grep -Eio -m 1 "$path_pattern" <<< "$1" | head -n 1 | tr -d '[:space:]')"
  [ -z "$named_path" ] || deny "my-term blocks direct access to '$named_path'."
}

# A recursive read never names the file, so look inside the directory it
# covers. Tools built on ripgrep skip what git ignores, and some skip hidden
# entries too; a listed file such a tool would not open is not a reason to block.
find_denied_entry() {
  local directory="$1" include_hidden="$2" skip_gitignored="$3" entry found match=()
  while IFS= read -r entry; do
    if [ "$include_hidden" = false ] && [[ "$entry" == .* ]]; then continue; fi
    [ ${#match[@]} -eq 0 ] || match+=(-o)
    if [[ "$entry" == */* ]]; then match+=(-ipath "*/$entry"); else match+=(-iname "$entry"); fi
  done <<< "$denied_paths"
  [ ${#match[@]} -gt 0 ] || return 0
  while IFS= read -r found; do
    if [ "$skip_gitignored" = true ] \
      && git -C "$(dirname "$found")" check-ignore -q "$found" 2>/dev/null; then
      continue
    fi
    printf '%s\n' "$found"
    return 0
  done < <(find "$directory" -maxdepth 6 \
    \( -name .git -o -name node_modules -o -name .venv -o -name venv \
       -o -name site-packages -o -name __pycache__ \) -prune \
    -o \( "${match[@]}" \) -print 2>/dev/null | head -n 50)
}

payload="$(cat)"
working_dir="$(jq -r '.cwd // empty' <<< "$payload" 2>/dev/null)"
shell_command="$(jq -r '
  .tool_input | (.command // .cmd // empty)
  | if type == "array" then map(tostring) | join(" ") else tostring end
' <<< "$payload" 2>/dev/null)"

# An unknown payload shape is judged as raw text, so a schema change blocks too
# much rather than nothing.
[ -n "$shell_command" ] || shell_command="$payload"

# Codex edits files with apply_patch, whose command is the patch itself. Only
# the files it targets are judged, so a patch may still mention a listed name
# in the lines it writes.
if [ "$(jq -r '.tool_name // empty' <<< "$payload" 2>/dev/null)" = apply_patch ]; then
  patch_targets="$(sed -n -E 's/^\*\*\* (Add File|Update File|Delete File|Move to): //p' <<< "$shell_command")"
  deny_named_path "${patch_targets:-$shell_command}"
  exit 0
fi

# Quotes and backslashes inside a word reach the same target, and so does any
# letter case on a case-insensitive filesystem.
unquoted_text="$(tr -d "\"'\\\\" <<< "$shell_command")"

named_command="$(grep -Eio -m 1 "${name_start}(${denied_commands})${name_end}" <<< "$unquoted_text" \
  | grep -Eio "$denied_commands" | head -n 1)"
[ -z "$named_command" ] || deny "my-term blocks every command that names '$named_command'."

deny_named_path "$unquoted_text"

while IFS= read -r segment; do
  read -ra words <<< "$segment"
  while [ ${#words[@]} -gt 0 ]; do
    case "${words[0]}" in
      *=*|sudo|env|command|exec|nohup|time|--) words=("${words[@]:1}") ;;
      *) break ;;
    esac
  done
  [ ${#words[@]} -gt 0 ] || continue

  program="$(tr '[:upper:]' '[:lower:]' <<< "${words[0]##*/}")"
  arguments=" ${words[*]:1} "
  if [ "$program" = cd ] && [ ${#words[@]} -gt 1 ]; then
    target="${words[1]/#\~/$HOME}"
    [[ "$target" == /* ]] || target="${working_dir:-.}/$target"
    [ -d "$target" ] && working_dir="$target"
    continue
  fi

  include_hidden=true
  skip_gitignored=false
  copies_to_last_path=false
  default_directory=""
  case "$program" in
    grep|egrep|fgrep)
      [[ "$arguments" =~ \ -[[:alpha:]]*[rR]|\ --(dereference-)?recursive\  ]] || continue
      default_directory="." ;;
    rg|ag)
      default_directory="."
      if [[ "$arguments" =~ \ (--unrestricted|--no-ignore[a-z-]*|-[[:alpha:]]*[ua][[:alpha:]]*)\  ]]; then
        :
      elif [[ "$arguments" =~ \ (--hidden|-[[:alpha:]]*\.)\  ]]; then
        skip_gitignored=true
      else
        include_hidden=false
        skip_gitignored=true
      fi ;;
    ack)
      default_directory="." ;;
    cp|rsync|scp)
      [[ "$arguments" =~ \ -[[:alpha:]]*[rRa]|\ --(recursive|archive)\  ]] || continue
      copies_to_last_path=true ;;
    tar)
      # Unpacking or listing an archive reads nothing from the folder.
      [[ "${words[1]:-}" =~ ^-?[[:alpha:]]*[xt] ]] && continue ;;
    zip) ;;
    *) continue ;;
  esac

  paths=()
  for word in "${words[@]:1}"; do
    [[ "$word" == -* ]] || paths+=("$word")
  done
  # The last path of a copy is where it writes, not what it reads.
  if [ "$copies_to_last_path" = true ] && [ ${#paths[@]} -gt 0 ]; then
    unset 'paths[${#paths[@]}-1]'
  fi

  directories=()
  for word in "${paths[@]}"; do
    word="${word/#\~/$HOME}"
    [[ "$word" == /* ]] || word="${working_dir:-.}/$word"
    [ -d "$word" ] && directories+=("$word")
  done
  if [ ${#directories[@]} -eq 0 ] && [ -n "$default_directory" ]; then
    directories=("${working_dir:-.}")
  fi

  for directory in "${directories[@]}"; do
    found="$(find_denied_entry "$directory" "$include_hidden" "$skip_gitignored")"
    [ -z "$found" ] || deny "my-term blocks '$program' here because it would read '$found'. Narrow the path so it leaves that out."
  done
done < <(tr ';|&(){}`' '\n' <<< "$unquoted_text")

exit 0
