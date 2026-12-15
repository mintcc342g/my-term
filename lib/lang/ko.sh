#!/bin/bash
# Korean message catalog.
# Keep the keys and functions in sync across catalogs. Verify with the catalog parity check.
# Use UI_* colors from ui.sh, which defines them before loading this file.
# Use natural Korean and preserve existing wording where possible.

# Common messages
L_YES="예"
L_NO="아니요"
L_NO_SKIP="아니요 (건너뛰기)"
L_NO_EXIT="아니요 (종료)"
L_NO_DONE="아니요 (완료)"
L_UI_HINT="↑↓ 이동 │ Enter 선택"
L_UI_HINT_ADJUST="↑↓ 이동 │ ←→ · Space 변경 │ Enter 저장"
L_EXIT_ABORTED="설치를 중단하고 종료합니다."

# Main menu (install.sh)
L_MENU_TITLE="my-term 설치 도구"
L_MENU_INSTALL="설치"
L_MENU_UPDATE="업데이트"
L_UPDATE_REVIEW_TITLE="업데이트 전 확인"
L_UPDATE_WARNING="  ${UI_YELLOW_BOLD}⚠ 진행하면 설치된 앱의 설정을 다음과 같이 바꿉니다.${UI_RESET}\n\n  Herdr · Ghostty       설정 파일이 다르면 백업한 뒤 교체합니다.\n  LazyVim               바뀐 설정이 있으면 기존 디렉토리를 백업하고 반영합니다.\n  Claude Code · Codex   설치된 도구의 설정을 갱신합니다.\n  my-term Claude HUD    기존 HUD 설정을 갱신합니다.\n  my-term wk            보관함 경로가 설정돼 있으면 훅과 스킬을 갱신합니다.\n  newro prompt          테마 파일에서 git 상태 구역의 배경색 지정을 지웁니다.\n\n  ${UI_DIM}Codex 설정은 codex 를 실행해서 씁니다. Codex 를 업데이트한 뒤 처음 실행하는 것이라면\n  macOS 가 실행 확인 창을 띄울 수 있습니다. Open 을 눌러야 설정이 반영됩니다.${UI_RESET}"
L_MENU_BACK="↩ 뒤로"
L_UPDATE_PROCEED="✓ 설정 업데이트"
L_MENU_HUD_CONFIG="HUD 설정"
L_HUD_SAVED="HUD 설정을 저장했습니다."
L_MENU_THEME="테마"
L_THEME_TITLE="테마 선택"
# Each line within 60 cells: the theme menu cuts a longer one at the window edge instead of wrapping it.
L_THEME_GHOSTTY_NOTE="  ${UI_YELLOW_BOLD}⚠ 지금 Ghostty 설정은 색을 직접 정하고 있습니다.\n    테마를 고르면 그 파일을 config.bak.* 로 백업한 뒤\n    my-term 설정으로 교체합니다.${UI_RESET}"
L_MENU_DELETE="삭제 (my-term 설정 제거)"
L_MENU_EXIT="✗ 종료"

# Step labels (install.sh and ai-tools.sh)
L_STEP_CONVENIENCE="각종 도구"
L_STEP_GIT_SSH="Git SSH 키 (멀티 계정)"
L_STEP_OMZ="Oh-my-zsh + newro 테마 + zsh 플러그인"
L_STEP_LANGUAGE_TOOLS="언어 관리 도구"

# Optional tool checkboxes
L_CONVENIENCE_CLI="CLI 도구"
L_CONVENIENCE_APPS="macOS 앱"
L_CONVENIENCE_DEVOPS="DevOps 도구"
L_CONVENIENCE_MANAGERS="패키지 매니저"
L_CONVENIENCE_EDITORS="IDE·편집기"
L_CHECKLIST_HINT="↑↓ 이동 │ ←→ 하단 메뉴 │ Enter 체크 / 실행"
L_CHECKLIST_SKIP="건너뛰기"
L_CHECKLIST_ALL="전부 설치"
L_CHECKLIST_EMPTY="도구를 하나 이상 선택하거나 건너뛰기를 선택하세요."

# Completion banner (ui_print_completion in ui.sh)
L_DONE_INSTALL="설치 완료!"
L_DONE_UPDATE="업데이트 완료!"
L_DONE_THEME="테마를 바꿨습니다."
L_DONE_THEME_HINT="nvim 은 다시 열어야 바뀝니다."
L_DONE_THEME_HINT_GHOSTTY="Ghostty 는 메뉴의 Ghostty → Reload Configuration 으로 설정을 다시 불러오고, nvim 은 다시 열어야 바뀝니다."
L_DONE_DELETE="my-term 설정을 지웠습니다."
L_DONE_DELETE_HINT="다시 설정하려면 Install 을 실행하세요."
L_DELETE_CANCELLED="삭제를 취소했습니다."
L_DONE_RESTART_CC="적용하려면 Claude Code 세션을 다시 시작하세요."

# Escape the dollar sign to keep the HOME variable literal in colorized instructions.
lang_done_source_zshrc() {
  printf "  ${UI_YELLOW_BOLD}'source \${HOME}/.zprofile && source \${HOME}/.zshrc'${UI_RESET} 를 실행하거나 shell을 ${UI_YELLOW_BOLD}다시 시작${UI_RESET}하세요.\n\n"
}

# Delete confirmation (delete_ai_tools in ai-tools.sh)
L_DELETE_CONFIRM_TITLE="my-term 설정을 삭제할까요? 되돌릴 수 없습니다."

# List what the installer removes and preserves in the confirmation menu.
lang_delete_plan() {
  local s="\n"
  s+="   ${UI_RED_BOLD}삭제하는 것:${UI_RESET}\n"
  s+="     ~/.claude/my-hud, my-hooks, my-collab, my-wiki ${UI_DIM}(직접 바꾼 HUD 테마·collab 설정 포함)${UI_RESET}\n"
  s+="     ~/.claude/agents/my-term ${UI_DIM}(직접 만든 서브에이전트는 남김)${UI_RESET}\n"
  s+="     ~/.zshrc, ~/.zprofile, ~/.ssh/config 의 #-- my-term: 블록\n"
  s+="     ~/.claude/CLAUDE.md 의 OPTIONAL 지시문 블록\n"
  s+="     Codex AGENTS.md 의 관리 지침과 my-term @wk 훅·차단 훅 및 파일\n"
  s+="     설치된 에이전트의 my-term wk 스킬\n"
  s+="     ~/.claude/settings.json 의 statusLine + my-term 훅\n"
  s+="     ~/.claude.json 의 codex MCP 항목\n"
  s+="     ~/.config/my-term/theme.json ${UI_DIM}(저장한 테마. Ghostty·Herdr 설정은 그대로 둠)${UI_RESET}\n"
  s+="\n"
  s+="   ${UI_GREEN_BOLD}삭제하지 않는 것:${UI_RESET}\n"
  s+="     ~/.claude/memory ${UI_DIM}(저장해 둔 기억)${UI_RESET}\n"
  s+="     SSH 키 파일 ~/.ssh/id_* ${UI_DIM}(config 블록만 지움)${UI_RESET}\n"
  s+="     settings.json 의 permissions.deny 보안 규칙\n"
  s+="     Codex 전역 권한 프로필과 명령 차단 규칙\n"
  s+="     brew 패키지, oh-my-zsh, asdf/pyenv, CLI, IDE, Obsidian ${UI_DIM}(이 도구들이 쓰는 brew/asdf/pyenv PATH 블록도 남김)${UI_RESET}\n"
  printf '%s' "$s"
}

# Shared error messages
L_ERR_NO_BREW="Homebrew를 찾지 못했습니다. 먼저 Homebrew를 설치하세요."
L_ERR_NO_OMZ="oh-my-zsh 를 찾지 못했습니다. 먼저 oh-my-zsh 를 설치하세요."

# Required tools (required.sh)
L_REQ_TITLE="필수 도구를 설치할까요? (Homebrew + jq)"
L_REQ_NOTE="⚠ 필수 항목입니다 — 거절하면 설치 도구가 바로 종료됩니다."
L_REQ_ALREADY="필수 도구(Homebrew·jq)가 이미 설치돼 있어 이 단계를 건너뜁니다."

# ── IDE (ides.sh) ───────────────────────────────────────────────
L_IDE_CMD_HEADER="Antigravity 명령어 설정"
L_IDE_CMD_PROMPT="antigravity 의 짧은 명령어 이름을 입력하세요 (기본값: agy)"
L_IDE_INVALID_NAME="이름이 올바르지 않습니다. 기본값 agy 를 사용합니다."
L_IDE_BINDIR_NOTFOUND="Antigravity bin 디렉토리를 찾지 못했습니다. IDE 를 한 번 실행한 뒤 이 단계를 다시 진행하세요."
L_PROMPT_NAME="이름: "

# ── asdf (asdf-langs.sh) ────────────────────────────────────────
lang_asdf_note() {
  printf '%s' " ${UI_YELLOW_BOLD}[경고]${UI_RESET} ${UI_RED_BOLD}언어 설치 후${UI_RESET} .zprofile 에서 해당 언어의 환경 설정 ${UI_RED_BOLD}주석을 해제${UI_RESET}하세요."
}

# ── Git SSH (git-ssh.sh) ────────────────────────────────────────
L_GITSSH_INTRO_TITLE="Git SSH — 멀티 계정 설정"
L_GITSSH_CASEA_TITLE="이미 사용 중인 default 키가 있습니다"
L_GITSSH_CASEB_TITLE="기존 default 키가 감지됐습니다 — 진행할까요?"
L_GITSSH_ANOTHER_TITLE="키를 더 만들까요?"
L_GITSSH_ENTER_NEXT="Enter 로 다음 단계로…"
L_GITSSH_ENTER_DONE="등록을 마쳤으면 Enter…"
L_GITSSH_HOST_LABEL="호스트 [github.com]: "
L_GITSSH_INVALID_HOST="github.com과 같은 호스트 이름을 입력하세요."
L_GITSSH_REGISTER_HOST="%s 계정에 공개 키를 등록하세요."
L_GITSSH_NICK_LABEL="닉네임: "
L_GITSSH_INVALID_NICK="닉네임이 올바르지 않습니다 (a-z, 0-9, _, - 만 사용)."
L_GITSSH_KEY_EXISTS="%s 에 이미 키가 있습니다. 다른 닉네임을 입력하세요."
L_GITSSH_EMAIL_LABEL="email (키 주석): "
L_GITSSH_EMPTY_EMAIL="email 을 입력하세요."
L_GITSSH_PUBKEY_LABEL="공개 키:"
L_GITSSH_REGISTER_GH="GitHub Settings → SSH keys 에 등록하세요:"
L_GITSSH_DIR_LABEL="디렉토리: "
L_GITSSH_DIR_REQUIRED="디렉토리는 필수입니다."
L_GITSSH_DIR_INVALID='절대 경로여야 하고 따옴표, 백틱, $, %, 역슬래시는 쓸 수 없습니다.'
L_GITSSH_VERIFY="검증: cd <등록한 디렉토리> && ssh -T git@%s"

# Introductory menu note. Use literal \n for echo -e.
lang_gitssh_intro() {
  local s=""
  s+=" ─────────────────────\n"
  s+=" 키를 2개 이상 만들 거라면, 만들기 전에 어느\n"
  s+=" 디렉토리에서 어떤 키를 쓸지 먼저 정해두세요.\n"
  s+="\n"
  s+="   예)  ~/Documents/my    →  id_my    (개인)\n"
  s+="        ~/Documents/works →  id_work  (회사)\n"
  s+="\n"
  s+=" 키가 2개 이상이면 ssh 가 같은 호스트를 인증할 때\n"
  s+=" 어느 키를 쓸지 판단하지 못하므로, 디렉토리별로\n"
  s+=" 키를 지정해줘야 합니다.\n"
  s+="\n"
  s+=" Git SSH 키를 설정할까요?"
  printf '%s' "$s"
}

# Case A note for an existing managed default.
lang_gitssh_caseA_note() {
  local managed="$1"
  local s=""
  s+=" ─────────────────────\n"
  s+=" 아래 키를 default 로 이미 사용하고 있습니다.\n"
  s+="    ${managed}\n"
  s+="\n"
  s+=" 새로 만드는 키는 디렉토리별로 매칭해서 추가합니다.\n"
  s+="\n"
  s+=" 키를 새로 추가할까요?"
  printf '%s' "$s"
}

# Case B note for an existing external default.
lang_gitssh_caseB_note() {
  local ext="$1" host="$2"
  local s=""
  s+=" ${UI_DIM}~/.ssh/config 에 이미 'Host ${host}' 설정이 있어요.${UI_RESET}\n"
  s+=" ${UI_DIM}이 키를 그대로 default 로 사용합니다:${UI_RESET}\n"
  s+="    ${ext}\n"
  s+="\n"
  s+=" ${UI_DIM}추가로 키를 등록하실 거라면 진행해주세요.${UI_RESET}"
  printf '%s' "$s"
}

# Case D conflict screen, displayed through /dev/tty.
lang_gitssh_conflict() {
  local ext="$1" managed="$2" host="$3"
  echo -e "${UI_BLUE_BOLD} 'Host ${host}' 설정이 둘 다 있습니다${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}~/.ssh/config 에 'Host ${host}' 이 매니지드 블록 안팎에 모두${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}존재합니다. ssh 는 둘 중 위쪽 값만 사용하므로 한 쪽이 가려진${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}상태예요.${UI_RESET}" > /dev/tty
  echo > /dev/tty
  echo -e " ${UI_DIM}  매니지드 외부 (직접 작성): ${ext}${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}  매니지드 내부 (installer): ${managed}${UI_RESET}" > /dev/tty
  echo > /dev/tty
  echo -e " ${UI_DIM}~/.ssh/config 를 직접 정리하신 뒤 다시 실행해주세요.${UI_RESET}\n" > /dev/tty
}

# Nickname prompt.
lang_gitssh_nick_help() {
  local has_default="$1"
  echo -e "${UI_BLUE_BOLD} SSH 키 — 닉네임${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}이 닉네임이 키 파일명에 사용됩니다 (~/.ssh/id_<nickname>).${UI_RESET}" > /dev/tty
  if [ "$has_default" = "false" ]; then
    echo -e " ${UI_DIM}최초 입력 키는 default 키로 등록되어 디렉토리를 지정하지 않습니다.${UI_RESET}" > /dev/tty
  else
    echo -e " ${UI_DIM}이미 default 키가 있어, 이 키는 특정 디렉토리 전용으로 만듭니다.${UI_RESET}" > /dev/tty
    echo -e " ${UI_DIM}이 단계에서 키를 생성한 후 다음 단계에서 디렉토리를 지정하게 됩니다.${UI_RESET}" > /dev/tty
  fi
  echo -e " ${UI_DIM}${UI_ITALIC}닉네임을 입력하지 않고 Enter 를 누르면 키 생성을 종료하고 다음 단계로 넘어갑니다.${UI_RESET}\n" > /dev/tty
}

# Directory prompt.
lang_gitssh_dir_help() {
  local nickname="${1:-}"
  echo -e "${UI_BLUE_BOLD} SSH 키 — 디렉토리${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}'${nickname}' 키를 사용할 디렉토리 경로 (Tab 자동완성).${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}   예) ~/Documents/works${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}해당 경로(및 하위)에서 git 작업 시 '${nickname}' 키가 자동 선택됩니다.${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}경로가 없으면 자동으로 생성됩니다.${UI_RESET}\n" > /dev/tty
}

# ── Obsidian (obsidian.sh) ──────────────────────────────────────
L_OBS_STORAGE_TITLE="위키 저장 방식"
L_OBS_STORAGE_LOCAL="로컬"
L_OBS_CANCELLED="Obsidian 위키 설정을 취소했습니다."
L_OBS_WIKIPATH_LABEL="위키 경로: "
L_OBS_NAME_LABEL="위키 이름: "
L_OBS_ROOT_LABEL="대상 디렉토리: "
L_OBS_MANAGE_TITLE="위키 관리"
L_OBS_ADD="위키 등록"
L_OBS_EDIT="위키 수정"
L_OBS_EDIT_NOTE="수정할 위키를 고르세요."
L_OBS_REMOVE="위키 삭제"
L_OBS_DONE="✓ 저장하고 계속"
L_OBS_REMOVE_TITLE="삭제할 위키"
L_OBS_REMOVE_NOTE="목록에서만 빼고, 로컬 저장소는 그대로 둡니다."
L_OBS_COL_NAME="위키 이름"
L_OBS_COL_PATH="위키 저장 경로"
L_OBS_COL_ROOT="대상 디렉토리"
L_OBS_PLUGIN_HINT="Claude Code 를 처음 실행한 뒤 obsidian-skills 플러그인을 직접 설치하세요:"

# Vault path instructions. Storage values are 0 for local, 1 for iCloud, and 2 for Git.
lang_obs_wikipath_help() {
  local storage="$1"
  echo -e "${UI_BLUE_BOLD} 위키 경로${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}위키로 쓸 로컬 디렉토리 경로를 입력하세요 (Tab 자동완성).${UI_RESET}" > /dev/tty
  case "$storage" in
    0)
      echo -e " ${UI_DIM}  로컬 — 아무 디렉토리나 됩니다.${UI_RESET}\n" > /dev/tty
      ;;
    1)
      echo -e " ${UI_DIM}  iCloud Drive — Obsidian 이 쓰는 표준 iCloud 보관함 경로:${UI_RESET}" > /dev/tty
      echo -e " ${UI_DIM}    ~/Library/Mobile Documents/iCloud~md~obsidian/Documents/<vault-name>${UI_RESET}\n" > /dev/tty
      ;;
    2)
      echo -e " ${UI_DIM}  Git — 사용할 로컬 git 저장소 디렉토리를 지정하세요.${UI_RESET}" > /dev/tty
      echo -e " ${UI_DIM}  아직 저장소가 없으면 경로만 지정해도 새 디렉토리를 만들어 줍니다.${UI_RESET}" > /dev/tty
      echo -e " ${UI_DIM}     예) ~/Documents/my-notes${UI_RESET}\n" > /dev/tty
      ;;
  esac
}

lang_obs_name_help() {
  echo -e "${UI_BLUE_BOLD} 위키 이름${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}대화에서 위키를 지정할 때 부를 이름을 입력하세요.${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}  예) works, my${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}이미 등록된 이름을 입력하면 그 위키의 설정을 바꿉니다.${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}비워 두고 Enter 를 누르면 돌아갑니다.${UI_RESET}\n" > /dev/tty
}

lang_obs_root_help() {
  local name="$1"
  echo -e "${UI_BLUE_BOLD} 대상 디렉토리${UI_RESET}" > /dev/tty
  echo -e " ─────────────────────" > /dev/tty
  echo -e " ${UI_DIM}'${name}' 위키가 맡을 프로젝트들의 상위 디렉토리 경로 (Tab 자동완성).${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}   예) ~/Documents/works${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}해당 경로(및 하위)에서 @wk 를 쓰면 '${name}' 위키가 자동 선택됩니다.${UI_RESET}" > /dev/tty
  echo -e " ${UI_DIM}비워 두면 이름으로 지정할 때만 사용합니다.${UI_RESET}\n" > /dev/tty
}

# AI tools (ai-tools.sh)
L_AI_MENU_TITLE="AI 도구"
L_AI_AGENTS_CATEGORY="AI 코딩 에이전트"
L_AI_DESKTOP_APP="데스크톱 앱"
L_AI_MULTIPLEXERS_CATEGORY="터미널 멀티플렉서"
L_AI_KNOWLEDGE_CATEGORY="지식 관리"
L_AI_METHOD_TITLE="Claude Code 설치 방식"
L_AI_METHOD_STABLE="Stable (안정 버전)"
L_AI_METHOD_LATEST="Latest (안정화 버전이 아닌 최신 버전)"
L_AI_ALIAS_HEADER="%s alias 설정"
L_AI_ALIAS_PROMPT="%s 명령어의 alias 를 입력하세요 (기본값: %s)"
L_AI_ALIAS_LABEL="alias: "
L_AI_INVALID_ALIAS="alias 이름이 올바르지 않습니다. 기본값 %s 를 사용합니다."
L_AI_HUD_TITLE="HUD 상태줄을 설치할까요?"
L_AI_HUD_FONT_TITLE="HUD 아이콘 글꼴(Symbols Nerd Font)을 설치할까요?"
L_AI_HUD_FONT_NOTE="  ${UI_DIM}이 글꼴을 설치하지 않고 mono 계열 폰트 등을 사용할 경우, HUD의 아이콘이 작게 표시됩니다.\n  설치는 brew install --cask font-symbols-only-nerd-font 로 진행합니다.${UI_RESET}"
L_AI_GOFMT_TITLE="Go 가 감지됐습니다 — gofmt 훅을 Claude 에 추가할까요?"
