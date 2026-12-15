**[한국어](#korean) | [English](#english) | [日本語](#japanese)**

<a id="korean"></a>

# my-term

애플 실리콘 맥에서 터미널과 개발 환경을 한 번에 세팅하는 인스톨러입니다. Homebrew 패키지, zsh 테마, 다중 계정 Git SSH, Claude Code·Codex 설정까지 메뉴를 따라가며 필요한 것만 골라 설치할 수 있습니다.

## 사전 작업

- **macOS Command Line Tools** (`curl`, `git`): 설치돼 있어야 합니다. 없으면 인스톨러가 `xcode-select --install` 을 안내하고 종료합니다.
- **Nerd Fonts v3.0.0 이상**: HUD 가 Material Design Icons codepoint(`U+F062C` 등)를 쓰기 때문에 v3+ 버전이 필요합니다. 구버전 폰트는 아이콘이 깨집니다.

## 설치

```bash
git clone https://github.com/mintcc342g/my-term.git
cd my-term
./install.sh
```

인스톨러를 실행하면 가장 먼저 **표시 언어(한국어 / English / 日本語)** 를 고릅니다. 이후 모든 메뉴와 안내가 그 언어로 나옵니다. 메뉴는 화살표(↑↓)로 움직이고 Enter 로 선택하며, 단계마다 건너뛰기와 종료가 따로 있어 원하는 항목만 설치할 수 있습니다.

각종 도구 단계에서는 CLI 도구·macOS 앱·DevOps 도구·패키지 매니저·IDE 및 편집기를 카테고리별 체크박스로 고릅니다. 처음에는 모두 미선택이며, ↑↓로 이동하고 Enter로 체크합니다. 각 카테고리의 `전부 설치`로 전체 선택·해제할 수 있습니다(`[-]`는 일부 선택). 목록 아래의 **설치 / 건너뛰기 / 종료** 행에서는 ←→로 이동하고 Enter로 실행합니다. 선택한 도구만 설치하며, television shell 연동도 television을 선택했을 때만 설정합니다.

설치 후 새 터미널을 열거나, 현재 zsh 세션에서 아래 명령을 실행해 설정을 반영하세요.

```zsh
source "${HOME}/.zprofile" && source "${HOME}/.zshrc"
```

## 업데이트

프로젝트 코드가 바뀌었을 때 실행합니다. 업데이트는 brew 설치와 alias 설정을 건너뛰고 설치된 Claude Code·Codex 설정, Claude HUD, LazyVim 설정을 동기화합니다. LazyVim 설정에 변경이 있으면 기존 설정 디렉터리를 백업한 뒤 프로젝트의 설정 파일을 덮어씁니다.

> ⚠️ `~/.claude/` 안의 `my-hooks/`, `my-collab/` 는 `cp -f` 로 덮어쓰기 때문에 직접 고친 내용은 사라집니다. `agents/my-term/` 은 동기화할 때마다 지우고 새로 만들기 때문에, 그 안에 직접 추가한 파일도 사라집니다. `CLAUDE.md` 는 인스톨러가 관리하는 블록(`MYTERM:OPTIONAL:...`)만 갱신하고, 그 밖에 직접 쓴 내용은 보존합니다. (HUD `config.json` 과 Claude `settings.json` 은 사용자 변경분을 병합·보존합니다.)

**하는 법**

1. `git pull origin main` 으로 최신 코드를 받습니다.
2. `./install.sh` 실행 후 **Update** 를 선택합니다.
3. 새 Claude Code 또는 Codex 세션을 시작합니다. Codex에서 @wk 방식을 처음 쓸 때는 `/hooks`에서 검토하고 신뢰합니다.

## 테마

`./install.sh` 의 **테마** 메뉴에서 고른 테마 하나가 Claude HUD, Ghostty, Herdr, Neovim 의 색을 함께 바꿉니다. 설치된 것만 바꾸고, 처음에는 aemeath 입니다. 메뉴에서 ↑↓ 로 옮기면 그 테마의 터미널·HUD·Neovim 색을 미리 보여 줍니다.

| 테마 | Ghostty | Neovim |
|---|---|---|
| aemeath, mygo | nord(newro ver.) | onenord |
| ave-mujica | Tomorrow Night Burns | ashen |
| millsage | Catppuccin Macchiato | catppuccin-macchiato |

- Herdr 는 모든 테마에서 `terminal` 테마를 써서 Ghostty 의 색을 그대로 따릅니다. 테마마다 바뀌는 것은 사이드바의 pane 이름 색뿐입니다.
- 고른 테마는 `~/.config/my-term/theme.json` 에 저장되고, 업데이트할 때와 나중에 설치하는 도구에도 그 테마가 적용됩니다.
- Ghostty 와 Herdr 는 테마를 고르면 바로 바뀌고, Neovim 은 다시 열어야 바뀝니다. Ghostty 가 바뀌지 않으면 메뉴의 **Ghostty → Reload Configuration** 으로 설정을 다시 불러옵니다. (`⌘⇧,` 는 my-term 설정에서 Herdr 단축키로 쓰고 있어 Ghostty 설정을 다시 불러오지 않습니다.)
- Ghostty 를 켜 둔 채로 다른 터미널에서 테마를 바꾸면 macOS 가 그 터미널이 Ghostty 를 제어해도 되는지 물을 수 있습니다. Ghostty 에 설정을 다시 불러오게 하려는 것이고, 거부하면 위 메뉴로 직접 다시 불러오면 됩니다.
- 쉘 prompt 는 모든 테마에서 newro 이고, 색은 Ghostty 테마를 따릅니다.
- 테마 목록과 앱별 값은 `themes/themes.json` 에 있습니다.

## 설치 항목

### 필수

필수 툴 설치를 거절하면 인스톨러가 곧바로 종료됩니다.

- Homebrew, jq

### 선택

각 단계는 필요한 의존성 툴이 없으면 설치하지 않고 자동으로 건너뜁니다.

- **oh-my-zsh + newro theme + zsh plugins** — newro prompt 테마, syntax-highlighting, autosuggestions
- **각종 도구** — ripgrep, fd, bat, television, tmux, maccy, rectangle, postman, stats, fork, k9s, bun 등
  Antigravity와 LazyVim을 체크박스로 선택. Antigravity는 짧은 실행 명령(symlink)을 등록합니다. LazyVim은 기존 Neovim 설정, 데이터, 상태, 캐시를 고유한 `.bak.*` 경로에 백업하고 공식 스타터를 설치한 뒤 프로젝트의 `app-configs/nvim/lua/` 설정을 적용합니다. 실행 명령은 `nvim`입니다. 이 설정은 입력 모드를 나오면 macOS 입력기를 영문 자판으로 바꾸고, 다시 들어가면 쓰던 입력기로 되돌려서 한글을 쓰다가도 Neovim 명령이 먹히게 합니다.
- **Git SSH keys (multi-account)** — 디렉토리별로 GitHub 계정 키를 자동 분기 ([자세히](#git-ssh-키-다중-계정))
- **언어 관리 도구** — asdf의 Golang·Java 플러그인과 pyenv + pyenv-virtualenv를 체크박스로 선택합니다. asdf로 언어를 설치한 뒤에는 해당 언어의 `.zprofile` 환경 설정 주석을 해제하세요.
- **AI tools** — AI 코딩 에이전트(Claude Code, Codex, OpenCode), 터미널 멀티플렉서(Herdr), 지식 관리(Obsidian + 위키 도구)를 체크박스로 선택합니다.

## Git SSH 키 (다중 계정)

GitHub 계정을 여러 개 쓸 때, 계정별 키를 디렉토리 단위로 자동 분기해주는 설정입니다. remote URL 은 표준 `git@github.com:...` 그대로 두고, `~/.ssh/config` 에 `Match exec` 블록을 넣어 현재 작업 디렉토리에 맞는 키를 골라줍니다. SourceTree 처럼 `~/.ssh/config` 를 따르는 git 클라이언트에서도 똑같이 동작합니다.

### 동작 방식

- 키를 만들 때 호스트 이름을 입력합니다. 비워 두면 `github.com`을 사용합니다.
- **호스트별로 처음 만든 키가 default 키가 됩니다.** 디렉토리 매칭 없이 fallback 으로 동작하며, 어떤 매칭 규칙에도 걸리지 않는 경로에서는 이 키가 쓰입니다.
- **같은 호스트의 두 번째 키부터는 디렉토리를 지정합니다.** 입력한 경로(및 그 하위)에서 작업할 때만 해당 키가 자동으로 선택됩니다. 지정한 디렉토리가 없으면 함께 만들어줍니다.
- 키 파일명은 입력한 nickname 으로 정해집니다(`~/.ssh/id_<nickname>`). 같은 이름의 키가 이미 있으면 거절하니 다른 nickname 으로 다시 입력해주세요. nickname 을 비우고 Enter 를 누르면 키 생성을 멈추고 다음 단계로 넘어갑니다.
- 키를 만들면 public key 가 클립보드에 자동 복사됩니다. [GitHub Settings → SSH keys](https://github.com/settings/ssh/new) 에 바로 붙여넣으면 됩니다.
- GitHub 등록을 마치고 Enter 를 누르면 "키를 더 만들지" 를 묻습니다. 필요한 만큼 반복하세요.

### 키 추가

키를 더 만들고 싶으면 **인스톨러를 다시 실행**해서 Git SSH 단계에서 Yes 를 고르세요. `~/.ssh/config` 에 default 키가 있으면 자동으로 감지해서, 첫 등록 단계를 건너뛰고 디렉토리 매칭 키 등록으로 바로 넘어갑니다 (기존 default 키는 덮어쓰지 않습니다).

자동 감지는 두 경우 모두 동작합니다.

- 이전에 인스톨러로 등록한 default 키 (매니지드 블록 안의 `Host github.com`)
- 사용자가 `~/.ssh/config` 에 직접 쓴 `Host github.com`

후자라면, 새로 추가하는 디렉토리 매칭 키가 기존 설정에 가려지지 않도록 인스톨러 매니지드 블록을 `~/.ssh/config` 맨 위로 옮깁니다. 옮기기 전에 안내 화면에서 확인을 받습니다.

매니지드 블록 안과 밖에 `Host github.com` 이 둘 다 있는 충돌 상태가 감지되면, 인스톨러는 정리 안내만 하고 종료합니다. ssh 의 first-match 규칙 때문에 한쪽이 가려진 상태라 직접 정리가 필요합니다.

### 검증

```bash
cd <등록한 디렉토리>
ssh -T git@github.com
```

`Hi <github-username>!` 가 나오면 그 디렉토리에 매칭된 키로 인증이 잘 된 것입니다.

### 제약

- 디렉토리 매칭은 키를 만들 때 입력한 경로(및 하위)에서만 동작합니다. 그 밖의 경로에서는 default 키로 폴백됩니다.
- 같은 디렉토리를 두 번 등록하면 더 나중에 등록한 키가 우선합니다. 이전 등록은 `~/.ssh/config` 에 남지만 무시되니 정리는 직접 해주세요.

## AI 어시스턴트 (Claude Code & Codex)

`my-claude/` 의 설정을 `~/.claude` 로 동기화해서 씁니다.

### 설치 시 자동 처리

- hooks·collab 스크립트 배포 (`~/.claude/my-hooks/`, `~/.claude/my-collab/`)
- 서브에이전트 정의 배포 (`~/.claude/agents/my-term/`)
- `settings.json` 의 hooks·permissions 병합
- 예전에 등록한 `codex mcp-server` MCP 항목과 그 사용량 갱신 훅 정리 (Codex CLI 0.154.0 에서 `mcp-server` 가 없어졌습니다)

### 주요 기능

- **답변·코드 스타일**은 `my-ai/instructions/`에서 관리합니다. 선택한 언어의 응답 스타일과 공통 코딩 규칙을 `~/.claude/CLAUDE.md`와 `$CODEX_HOME/AGENTS.md`(기본 `~/.codex/AGENTS.md`)에 배포합니다.
- **멀티 에이전트 협업 (`@co`)**: 프롬프트에 `@co` 를 붙이면 에이전트 명령을 Bash 로 병렬 실행한 뒤 답변을 종합합니다(토론 루프 지원). Codex 는 `codex-exec.sh` 가 `codex exec` 를 read-only sandbox 로 실행하고, 세션 id 와 마지막 답변만 Claude 에게 넘깁니다. 에이전트는 `~/.claude/my-collab/co-agents.json` 에서 추가합니다. 명령은 stdin 으로 프롬프트를 받고, `--resume <session_id>` 로 이어서 답할 수 있어야 하며, 첫 줄에 `session_id: <id>` 를 출력해야 합니다.
  ```json
  [
    { "name": "Codex", "command": "bash $HOME/.claude/my-collab/codex-exec.sh", "timeout": 300000 },
    { "name": "AnotherAgent", "command": "bash $HOME/.claude/my-collab/another-agent.sh" }
  ]
  ```
- **scout 서브에이전트**: 코드·문서·설정 등 여러 파일에서 특정 내용이 어디에 있는지 찾는 일은 사용량을 줄이기 위한 일환으로 Haiku 에게 맡깁니다. 서브에이전트 정의 파일은 `my-claude/agents/scout.md` 이고, 설치하면 `~/.claude/agents/my-term/` 에 복사합니다. my-term 전용 디렉터리라서 `~/.claude/agents/` 에 직접 만들어 둔 서브에이전트 파일은 건드리지 않습니다.
  > ⚠️ 서브에이전트를 직접 만들 때는 정의 파일 맨 위의 `name` 항목에 `scout` 말고 다른 이름을 적어주세요. Claude Code 는 파일 이름이 아니라 이 `name` 항목으로 서브에이전트를 구분합니다. `name` 이 같은 정의 파일이 두 개 있으면 그중 한 파일만 읽어서, 나머지 한 파일의 서브에이전트는 쓸 수 없습니다.
- **SessionStart 훅**: asdf 언어 환경변수(GOROOT, JAVA_HOME 등)를 Claude Code 세션에 자동 주입합니다.
- **언어별 자동 포맷팅 훅 (PostToolUse)**: Claude 가 파일을 고치면 해당 언어 표준 포매터를 자동 실행합니다. 현재는 Go(`gofmt`)만 지원하며 다른 언어도 추가할 수 있습니다.
- 상태줄 보호 훅과 캐시 자동 정리 스크립트가 포함돼 있습니다.

### Obsidian 위키 호출

설치 메뉴에서 **Obsidian**을 선택해 위키를 등록합니다. 위키마다 이름, 위키 디렉토리, 대상 디렉토리를 입력하며 여러 개를 등록할 수 있습니다. 위키를 이미 설정했다면 **Update**가 등록된 위키를 사용해 설치된 CLI에 `wk` 스킬과 훅을 배포합니다.

| 호출 방식 | 입력 예 |
|---|---|
| 두 CLI에서 훅 사용 | `지난 회의 기록을 @wk에서 찾아줘` |
| Claude Code 스킬 | `/wk 지난 회의 기록을 찾아줘` |
| Codex 스킬 | `지난 회의 기록을 찾아줘. $wk` |

위키는 다음 순서로 고릅니다.

- 요청에서 위키를 이름이나 경로로 지정하면 그 위키를 씁니다. 예) `이 내용을 works 위키에 저장해줘 @wk`
- 지정하지 않으면 현재 작업 디렉토리를 포함하는 대상 디렉토리의 위키를 씁니다.
- 맞는 위키가 없으면 검색은 모든 위키에서 하고, 저장은 어느 위키에 할지 되묻습니다.

등록한 위키는 `~/.config/my-term/wikis`에 `이름<Tab>위키 디렉토리<Tab>대상 디렉토리` 형식으로 한 줄씩 저장됩니다. 위키를 빼려면 **Obsidian** 단계의 위키 관리 메뉴에서 삭제합니다. 목록에서만 빠지고 로컬 저장소는 그대로 남습니다.

세 방식은 같은 위키 목록과 각 위키의 `schema.md`를 사용합니다. Codex의 `/hooks`에서 `my-term wk`를 검토하고 신뢰한 뒤 `@wk`를 사용합니다. `$wk` 스킬은 훅 신뢰 절차 없이 사용할 수 있습니다.

### HUD Statusline

- 색은 my-term [테마](#테마)를 따릅니다 (mygo, ave-mujica, aemeath, millsage)
- workspace·claude·codex 상자를 옆으로 나란히 놓습니다
- 터미널 폭에 따라 full / compact 자동 전환. 상자들이 한 줄에 안 들어가면 codex, workspace 순으로 상자를 빼고, claude 상자도 안 들어가면 compact 로 넘어갑니다
- Mode 를 `compact` 로 두면 폭과 상관없이 항상 compact 로 표시

**HUD 설정 변경**

1. `./install.sh` 실행
2. **HUD configure** 선택 (HUD 가 설치돼 있을 때만 메뉴에 보입니다)
3. 표시 모드 변경: Mode 에서 `auto` / `compact` 전환
4. 섹션 on/off: Workspace, Claude, Codex 를 각각 토글
5. Save 로 저장 (저장하면 시작 메뉴로 돌아갑니다)

### 민감 파일·명령어 접근 차단

에이전트가 `.env`, `.ssh`, `*.pem`, `*.key` 같은 민감 파일을 직접 열거나 `aws`, `kubectl`을 직접 실행하지 못하게 막습니다. Claude와 Codex에 같은 목록을 씁니다.

- 차단 목록은 `my-ai/permissions/permissions.json` 하나입니다. 고친 뒤 Update를 돌리면 양쪽에 반영됩니다.
- shell 명령은 두 에이전트가 함께 쓰는 훅이 실행 직전에 검사합니다. 명령에 목록의 이름이 나오면 거부하고, `grep -r`이나 `tar`처럼 디렉토리를 통째로 읽는 명령은 그 디렉토리에 민감 파일이 있으면 거부합니다.
- 파일 도구도 같은 목록으로 막습니다. Claude는 `permissions.deny` 규칙을, Codex는 같은 훅을 씁니다.
- Codex 훅은 `/hooks`에서 승인해야 켜집니다. Update로 훅 등록이 바뀌면 다시 승인합니다.
- Codex에 기본 샌드박스나 권한 프로필을 따로 두었다면 그 설정은 그대로 두고 훅과 명령 규칙만 넣습니다.

#### 막지 않는 것

에이전트가 무심코 비밀을 여는 일을 막는 정도의 장치입니다. 작업이 끊기지 않도록 아래 두 가지는 막지 않습니다.

- 에이전트가 실행한 프로그램이 파일을 읽는 것. 테스트가 `.env`를 읽거나 `curl`이 인증서를 읽는 일은 그대로 됩니다.
- 이름이 드러나지 않는 접근. 경로를 변수로 조립하거나 스크립트 안에서 파일을 열면 훅이 알아채지 못합니다. `cat .en{v,}` 같은 중괄호 확장이나 `find . -exec cat {} +`도 여기에 듭니다.

이것까지 막으려면 OS 차원에서 차단해야 하고, 그러면 테스트나 `curl`도 같이 막힙니다. 필요하면 직접 설정을 더하세요.

- Claude: `/sandbox`로 샌드박스를 켭니다. `curl`이 읽는 인증서 경로는 `sandbox.filesystem.allowRead`에, `@co`가 쓰는 `codex-exec.sh`는 `sandbox.excludedCommands`에 넣어야 합니다.
- Codex: `config.toml`에 `deny` 경로를 적은 권한 프로필을 만들어 `default_permissions`로 지정합니다.

## 각 프로그램 설정값

### iTerm2 사용시

- **한글 자소분리 해결**: Settings → Profiles → 프로필 선택 → Text → `Unicode normalization form` → HFS+
- **Nerd 폰트**: Settings → Profile → Text → Text Rendering → Use built-in Powerline glyphs 체크
- **커서 깜박임**: Settings → Profiles → 프로필 선택 → Text → Cursor → Blink 체크
- **tmux split spans**: Settings → General → Magic → Python API 활성화 후 재시작 → Claude Code 팀 모드 활성화 후 `c --teammate-mode tmux` 로 실행

### Ghostty 사용시

- 설정값은 자동으로 `~/.config/ghostty/config`에 셋팅되므로, 원하는 설정값으로 바꿔주세요.
- 색은 `theme = …` 줄이 정합니다. 기본 테마 `nord(newro ver.)` 의 색은 `~/.config/ghostty/themes/` 에 있고, 설정 파일에 색을 직접 적으면 테마보다 우선합니다.
- 아이콘은 `Symbols Nerd Font`에서 가져오도록 설정돼 있습니다. Ghostty 는 Mono 글꼴에 든 아이콘을 키워 주지 않아서, Ghostty 가 있으면 인스톨러가 HUD 설치 뒤에 이 글꼴(`font-symbols-only-nerd-font`)을 설치할지 묻습니다. 직접 설치하려면 `brew install --cask font-symbols-only-nerd-font`. 글꼴이 없으면 이 설정은 무시되고 아이콘이 작게 나옵니다.

### 단축키

`Ctrl+O` → `t`는 `Ctrl+O`를 눌렀다 뗀 뒤 `t`를 누릅니다. Herdr에서 `Cmd`(`⌘`)를 쓰는 단축키는 Ghostty가 접두 키를 대신 보냅니다. 기호가 나오는 조합은 미국식 배열에서 실제로 누르는 키를 적었습니다.

| 앱 | 키 | 동작 |
| --- | --- | --- |
| Herdr | `Ctrl+O` | 접두 키 |
| Herdr | `Ctrl+O` → `b` | 사이드바 열기·닫기 |
| Herdr | `Ctrl+O` → `t` | 새 탭 열기 |
| Herdr | `Cmd+Shift+[` / `Cmd+Shift+]` | 이전 / 다음 탭 |
| Herdr | `Ctrl+O` → `v` / `Ctrl+O` → `h` | 오른쪽 / 아래로 분할 |
| Herdr | `Cmd+방향키` | 해당 방향의 pane 선택 |
| Herdr | `Cmd+[` / `Cmd+]` | 이전 / 다음 pane 선택 |
| Herdr | `Cmd+Shift+방향키` | 해당 방향의 pane과 자리 바꾸기 |
| Herdr | `Ctrl+Cmd+방향키` | 해당 방향으로 pane 크기 조절 |
| Herdr | `Ctrl+O` → `x` | 선택한 pane 닫기 |
| Herdr | `Cmd+W` | 워크스페이스 탐색 열기 |
| Herdr | `Ctrl+O` → `Shift+W` / `Shift+N` | 워크스페이스 만들기 / 이름 바꾸기 |
| Herdr | `Ctrl+O` → `Space` | 에이전트·터미널 이동 목록 열기 |
| Herdr | `Cmd+Shift+9` / `Cmd+Shift+0` | 이전 / 다음 워크스페이스 |
| Herdr | `Cmd+Shift+,` / `Cmd+Shift+.` | 이전 / 다음 에이전트 |
| Herdr | `Cmd+Shift+6` 또는 `Ctrl+O` → `[` | 복사 모드 열기 |
| Herdr | `v` / `y` / `q` | 복사 모드에서 선택 시작 / 복사 / 나가기 |
| Herdr | `Ctrl+O` → `s` | 설정창 열기 |
| Ghostty | `Option+D` / `Option+Shift+D` | 오른쪽 / 아래로 분할 |
| Ghostty | `Option+Cmd+K` / `Option+Cmd+J` | 위 / 아래 pane 선택 |
| Ghostty | `Option+W` | 현재 터미널 닫기 |
| Ghostty | `Option+F` / `Esc` | 터미널 출력 검색 열기 / 닫기 |
| Ghostty | ``Option+` `` | 한글 자판에서 백틱(`` ` ``) 입력 |
| Neovim | `Cmd+B` | 파일 트리 열기·닫기 |
| Neovim | `Ctrl+↑` / `Ctrl+↓` 또는 `Option+Shift+↑` / `Option+Shift+↓` | 현재 줄을 위 / 아래에 복사 |
| Neovim | `Ctrl+-` / `Ctrl+Shift+-` | 이전 / 다음 커서 위치로 이동 |
| Neovim | `Cmd+Z` / `Cmd+Shift+Z` | 실행 취소 / 다시 실행 |
| Neovim | `Cmd+C` | 선택한 내용 복사 |
| Neovim | `Cmd+D` | 커서 아래 단어 선택, 다시 누르면 다음 일치 항목 추가 |
| Neovim | `/` / `n` / `N` | 현재 파일에서 검색 / 다음 / 이전 결과 |
| Neovim | `Space` → `/` | Git 저장소 전체에서 파일 내용 검색 |
| Neovim | `Tab` / `Shift+Tab` | 일반·선택 모드에서 들여쓰기 늘리기 / 줄이기 |
| Claude Code | `Fn+↑` / `Fn+↓` | 대화 기록을 반 화면씩 위 / 아래로 스크롤 |

Ghostty는 Herdr에 `Ctrl+O`를 보낸 뒤 다음 키를 보냅니다. 예를 들어 `Cmd+W`는 `Ctrl+O` 다음에 `w`를 [Kitty 키보드 프로토콜](https://sw.kovidgoyal.net/kitty/keyboard-protocol/)의 CSI-u 형식으로 보냅니다. Herdr 안의 Neovim으로 보내는 `⌘B`도 CSI-u를 쓰며, 접두 키는 붙이지 않습니다. Kitty 터미널 앱을 따로 설치할 필요는 없습니다.

### 앱 설정

Rectangle, AltTab, Stats는 설치 후 각 앱의 설정에서 아래 파일을 직접 가져와 주세요.

- [Rectangle](app-configs/rectangle/RectangleConfig.json)은 Settings → App Settings → Import에서 가져올 수 있습니다.
- [AltTab](app-configs/alt-tab/preferences.plist)은 Settings → General → Import…에서 가져올 수 있습니다.
- [Stats](app-configs/stats/preferences.plist)는 Settings → General → Import settings에서 가져올 수 있습니다.

### Maccy

Maccy를 열고 `⌘+,`를 누른 뒤, 아래 표대로 맞춰 주세요. 항목 이름은 Maccy 2.8.0 한국어 화면 기준입니다. macOS가 터미널의 설정 쓰기를 제한할 수 있어, 설치와 업데이트에서는 이 값을 자동으로 적용하지 않습니다.

#### 일반

| 화면에 보이는 항목 | 설정할 값 |
| --- | --- |
| 자동으로 업데이트 확인 | 끄기 |
| 열기 | `⌥⌘V` |
| 핀 | `⌥P` |
| 삭제 | `⌥⌫` |
| 미리보기 | `⌃Space` |
| 검색 | 퍼지 |
| 자동으로 붙여넣기 | 켜기 |
| 서식없이 붙여넣기 | 끄기 |

#### 보관

| 화면에 보이는 항목 | 설정할 값 |
| --- | --- |
| 저장 | 파일 · 이미지 · 텍스트 모두 체크 |
| 크기 | 200 |
| 정렬 기준 | 마지막 복사한 시간 |

#### 모양

| 화면에 보이는 항목 | 설정할 값 |
| --- | --- |
| 팝업 위치 | 메뉴 아이콘 |
| 고정 위치 | 상단 |
| 이미지 세로 높이 | 40 |
| 미리보기를 자동으로 열기 | 켜기 |
| 미리보기 지연 | 1500 ms |
| 매칭된 항목 하이라이트 | 굵게 |
| 특수 기호 표시 | 켜기 |
| 메뉴 아이콘 표시 | 켜고 옆에서 Maccy 아이콘 선택 |
| 메뉴 아이콘 옆에 최근 복사 표시 | 끄기 |
| 검색 필드 표시 | 켜고 옆에서 **항상** 선택 |
| 검색 필드 앞에 타이틀 표시 | 켜기 |
| 애플리케이션 아이콘 표시 | 끄기 |
| 16진수 색상 견본 표시 | 켜기 |
| 푸터 표시 | 켜기 |

#### 고급

| 화면에 보이는 항목 | 설정할 값 |
| --- | --- |
| 끄기 | 체크 해제해 복사 기록을 켜 둡니다 |
| 종료시 기록 지우기 | 켜기 |
| 시스템 클립보드도 지우기 | 켜기 |

Mac에 로그인할 때 Maccy도 실행하려면 **일반 → 로그인 시 실행**을 켜세요.

**종료시 기록 지우기**를 켜면 Maccy를 종료할 때 고정하지 않은 기록을 지웁니다. **시스템 클립보드도 지우기**를 켜면 기록을 지울 때 현재 클립보드도 비웁니다.

[저장소의 설정값 원본](app-configs/maccy/preferences.json)

<br>

---

<a id="english"></a>

**[한국어](#korean) | [English](#english) | [日本語](#japanese)**

# my-term

A one-shot installer for setting up your terminal and dev environment on Apple Silicon Macs. From Homebrew packages and a zsh theme to multi-account Git SSH and Claude Code / Codex configuration — follow the menu and install only what you need.

## Prerequisites

- **macOS Command Line Tools** (`curl`, `git`): must be installed. If missing, the installer points you to `xcode-select --install` and exits.
- **Nerd Fonts v3.0.0+**: the HUD uses Material Design Icons codepoints (e.g. `U+F062C`), which require the v3 mapping. Older fonts render broken glyphs.

## Install

```bash
git clone https://github.com/mintcc342g/my-term.git
cd my-term
./install.sh
```

The first thing the installer asks is your **display language (한국어 / English / 日本語)**. Every menu and prompt afterward appears in that language. Navigate menus with the arrow keys (↑↓) and select with Enter; each step has its own Skip and Exit, so you can install only the items you want.

The Utilities step groups checkboxes into CLI tools, macOS apps, DevOps tools, package managers, and IDEs and editors. Everything starts unchecked: move with ↑↓ and toggle with Enter. Each category's `Install all` selects or clears its tools (`[-]` means partially selected). Below the list, use ←→ to choose **Install / Skip / Exit**, then press Enter. Only selected tools are installed, and television shell integration is configured only when television is selected.

After installation, open a new terminal or run the following command in your current zsh session to apply the settings.

```zsh
source "${HOME}/.zprofile" && source "${HOME}/.zshrc"
```

## Update

Update syncs the installed Claude Code and Codex settings, Claude HUD, and LazyVim settings. When LazyVim configuration changes, Update backs up the configuration directory before replacing the files managed by the project. It skips package installation and alias setup.

> ⚠️ Inside `~/.claude/`, `my-hooks/` and `my-collab/` are overwritten with `cp -f`, so any manual edits there are lost. `agents/my-term/` is deleted and recreated on every sync, so files you added there are lost too. For `CLAUDE.md`, only the installer-managed blocks (`MYTERM:OPTIONAL:...`) are refreshed — anything you wrote outside them is preserved. (The HUD `config.json` and Claude `settings.json` merge and preserve your changes.)

**How to**

1. Pull the latest code with `git pull origin main`.
2. Run `./install.sh` and choose **Update**.
3. Start a new Claude Code or Codex session. Before first using the Codex @wk hook, review and trust it with `/hooks`.

## Themes

One theme, picked in the **Theme** menu of `./install.sh`, sets the colors of the Claude HUD, Ghostty, Herdr, and Neovim together. Only installed apps are changed, and the first theme is aemeath. Moving through the menu with ↑↓ previews that theme's terminal, HUD, and Neovim colors.

| Theme | Ghostty | Neovim |
|---|---|---|
| aemeath, mygo | nord(newro ver.) | onenord |
| ave-mujica | Tomorrow Night Burns | ashen |
| millsage | Catppuccin Macchiato | catppuccin-macchiato |

- Herdr uses its `terminal` theme in every theme, so it takes Ghostty's colors. Only the color of the pane name in the sidebar changes per theme.
- The chosen theme is saved to `~/.config/my-term/theme.json`. Update re-applies it, and so does installing another of these apps later.
- Ghostty and Herdr change as soon as you pick a theme; reopen Neovim to see it there. If Ghostty does not change, reload its config from the menu (**Ghostty → Reload Configuration**). (`⌘⇧,` is a Herdr shortcut in the my-term config, so it does not reload Ghostty.)
- If you change the theme from another terminal while Ghostty is running, macOS may ask whether that terminal may control Ghostty. The installer is asking Ghostty to reload its config; if you decline, reload it from the menu above.
- The shell prompt is newro in every theme; its colors follow the Ghostty theme.
- The theme list and each app's values live in `themes/themes.json`.

## What gets installed

### Required

Declining the required tools exits the installer immediately.

- Homebrew, jq

### Optional

Each step auto-skips when its dependency isn't present.

- **oh-my-zsh + newro theme + zsh plugins** — the newro prompt theme, syntax-highlighting, autosuggestions
- **Utilities** — ripgrep, fd, bat, television, tmux, maccy, rectangle, postman, stats, fork, k9s, bun, and more
  choose Antigravity or LazyVim with checkboxes. Antigravity registers a short launch command (symlink). LazyVim backs up existing Neovim config, data, state, and cache to unique `.bak.*` paths and installs the official starter, then applies the Lua configuration from `app-configs/nvim/lua/`. Launch it with `nvim`. The configuration switches macOS to the English layout when you leave Insert mode and restores your previous input source when you return, so Normal-mode keys work after typing Korean, Japanese, or Chinese.
- **Git SSH keys (multi-account)** — auto-routes GitHub account keys per directory ([details](#git-ssh-keys-multi-account))
- **Language version managers** — select asdf’s Golang and Java plugins and pyenv + pyenv-virtualenv with checkboxes. After installing a language with asdf, uncomment its environment setup in `.zprofile`.
- **AI tools** — choose AI coding agents (Claude Code, Codex, OpenCode), a terminal multiplexer (Herdr), and knowledge management tools (Obsidian + wiki tooling) with checkboxes.

## Git SSH keys (multi-account)

When you use multiple GitHub accounts, this routes each account's key per directory. The remote URL stays the standard `git@github.com:...`, and a `Match exec` block in `~/.ssh/config` picks the right key based on your current working directory. It behaves the same in git clients that honor `~/.ssh/config`, such as SourceTree.

### How it works

- Enter a hostname when creating a key, or press Enter to use `github.com`.
- **The first key you create for each host becomes the default key.** It works as a fallback with no directory matching, and is used in any path that doesn't hit a matching rule.
- **From the second key for the same host on, you specify a directory.** That key is selected automatically only when you work in the given path (and below). If the directory doesn't exist, it's created for you.
- The key filename comes from the nickname you enter (`~/.ssh/id_<nickname>`). If a key with the same name already exists, it's rejected — enter a different nickname. Pressing Enter with an empty nickname stops key creation and moves on to the next step.
- After a key is created, the public key is copied to your clipboard automatically. Paste it straight into [GitHub Settings → SSH keys](https://github.com/settings/ssh/new).
- Once you finish registering on GitHub and press Enter, you're asked whether to create another key. Repeat as many times as you need.

### Adding more keys

To create more keys, **run the installer again** and choose Yes at the Git SSH step. If a default key already exists in `~/.ssh/config`, it's detected automatically — the installer skips the first-registration step and goes straight to directory-matched key registration (your existing default key is never overwritten).

Auto-detection works in both cases:

- A default key previously registered by the installer (`Host github.com` inside the managed block)
- A `Host github.com` you wrote yourself in `~/.ssh/config`

In the latter case, the installer moves its managed block to the top of `~/.ssh/config` so the newly added directory-matched keys aren't shadowed by your existing config. It asks for confirmation before moving anything.

If it detects a conflict — `Host github.com` both inside and outside the managed block — the installer only shows cleanup guidance and exits. Because of ssh's first-match rule one of them is shadowed, so you need to clean it up yourself.

### Verify

```bash
cd <a registered directory>
ssh -T git@github.com
```

If you see `Hi <github-username>!`, authentication succeeded with the key matched to that directory.

### Limitations

- Directory matching only works in the path (and below) you entered when creating the key. Elsewhere it falls back to the default key.
- If you register the same directory twice, the more recently registered key wins. The older entry stays in `~/.ssh/config` but is ignored — clean it up yourself.

## AI assistant (Claude Code & Codex)

Syncs the config in `my-claude/` into `~/.claude`.

### Handled automatically on install

- Deploys hooks and collab scripts (`~/.claude/my-hooks/`, `~/.claude/my-collab/`)
- Deploys subagent definitions (`~/.claude/agents/my-term/`)
- Merges hooks and permissions into `settings.json`
- Removes the `codex mcp-server` MCP entry and its usage-refresh hook that older versions registered (Codex CLI 0.154.0 removed `mcp-server`)

### Key features

- **Response and code style** comes from `my-ai/instructions/`. The installer deploys the selected response style and shared coding rules to `~/.claude/CLAUDE.md` and `$CODEX_HOME/AGENTS.md` (default `~/.codex/AGENTS.md`).
- **Multi-agent collaboration (`@co`)**: prefix a prompt with `@co` to run the agent commands in parallel through Bash, then synthesize the answers (discussion loop supported). For Codex, `codex-exec.sh` runs `codex exec` in a read-only sandbox and hands Claude only the session id and the final answer. Add agents in `~/.claude/my-collab/co-agents.json`. A command must read the prompt on stdin, accept `--resume <session_id>` to continue, and print `session_id: <id>` on its first line:
  ```json
  [
    { "name": "Codex", "command": "bash $HOME/.claude/my-collab/codex-exec.sh", "timeout": 300000 },
    { "name": "AnotherAgent", "command": "bash $HOME/.claude/my-collab/another-agent.sh" }
  ]
  ```
- **scout subagent**: hands the job of finding where specific content lives across many files (code, docs, config) to Haiku as one way to cut usage. Its definition file is `my-claude/agents/scout.md`, which the installer copies to `~/.claude/agents/my-term/`. That folder belongs to my-term, so subagent files you created yourself in `~/.claude/agents/` are never touched.
  > ⚠️ When you write your own subagent, set the `name` field at the top of its definition file to something other than `scout`. Claude Code tells subagents apart by that `name` field, not by the filename. If two definition files have the same `name`, it reads only one of the files, and the subagent in the other file is unavailable.
- **SessionStart hook**: injects asdf language environment variables (GOROOT, JAVA_HOME, etc.) into the Claude Code session.
- **Per-language auto-formatting hook (PostToolUse)**: when Claude edits a file, the language's standard formatter runs automatically. Currently only Go (`gofmt`) is supported; more languages can be added.
- Includes a statusline-protection hook and a cache auto-cleanup script.

### Use the Obsidian wiki

Select **Obsidian** in the installer and register your vaults. Each vault takes a name, a vault directory, and a target directory, and you can register several. If you already configured vaults, **Update** uses them to deploy the `wk` skill and hook to the installed CLIs.

| Invocation | Example |
|---|---|
| Hook in either CLI | `Find the last meeting notes with @wk` |
| Claude Code skill | `/wk Find the last meeting notes` |
| Codex skill | `Use $wk to find the last meeting notes` |

The vault is chosen in this order.

- If the request names a vault by name or path, that vault is used. e.g. `Save this to the works vault @wk`
- Otherwise the vault whose target directory contains the current working directory is used.
- If no vault matches, searches cover every vault and the agent asks which vault to write to.

Registered vaults are stored in `~/.config/my-term/wikis`, one `name<Tab>vault directory<Tab>target directory` line each. To drop a vault, remove it from the manage menu in the **Obsidian** step. It is only unregistered; the local repository is kept.

All three forms use the same vault list and each vault's `schema.md`. Review and trust `my-term wk` in Codex’s `/hooks` before using `@wk`. The `$wk` skill is available without hook approval.

### HUD statusline

- Colors follow the my-term [theme](#themes) (mygo, ave-mujica, aemeath, millsage)
- Shows the workspace, claude, and codex boxes side by side
- Auto-switches between full / compact based on terminal width. When the boxes no longer fit on one row, it drops the codex box, then the workspace box, and falls back to compact once the claude box does not fit either
- Set Mode to `compact` to always show the compact form

**Changing HUD settings**

1. Run `./install.sh`
2. Choose **HUD configure** (shown only when the HUD is installed)
3. Change display mode: switch Mode between `auto` and `compact`
4. Toggle sections: Workspace, Claude, Codex individually
5. Save with Save, which returns to the start menu

### Blocking sensitive files and commands

my-term stops the agents from reading sensitive files (`.env`, `.ssh`, `*.pem`, `*.key`, and similar) and from running `aws` or `kubectl`. Claude and Codex use the same deny list.

- The list lives in `my-ai/permissions/permissions.json`. Edit it, run Update, and both agents pick up the change.
- Shell commands go through a hook that both agents share. It rejects any command that names a listed item, as well as commands that read a whole directory (`grep -r`, `tar`) if a sensitive file is inside.
- File tools are covered too: Claude through `permissions.deny` rules, Codex through the same hook.
- Codex won't run the hook until you approve it under `/hooks`. Approve it again if an Update changes its registration.
- If you already have a default sandbox or permission profile in Codex, my-term leaves it alone and only adds the hook and the command rules.

#### Limitations

This is a safety net for accidental reads, not a hard boundary. Two things get through by design, so that normal work isn't interrupted:

- Programs the agent runs can still read these files. Your tests can load `.env`, and `curl` can read its CA certificates.
- Indirect access isn't detected. The hook only sees the command line, so a path built from variables or a file opened inside a script goes unnoticed. Brace expansion such as `cat .en{v,}` and `find . -exec cat {} +` fall here too.

Closing these gaps requires OS-level blocking, which also breaks tests and `curl`. If you need it:

- **Claude**: enable the sandbox with `/sandbox`. Add the CA certificate paths `curl` needs to `sandbox.filesystem.allowRead`, and the `codex-exec.sh` command used by `@co` to `sandbox.excludedCommands`.
- **Codex**: create a permission profile in `config.toml` that marks the paths as `deny`, and set it as `default_permissions`.

## Per-app settings

### When using iTerm2

- **Fix Korean jamo decomposition**: Settings → Profiles → select profile → Text → `Unicode normalization form` → HFS+
- **Nerd font**: Settings → Profile → Text → Text Rendering → check Use built-in Powerline glyphs
- **Cursor blink**: Settings → Profiles → select profile → Text → Cursor → check Blink
- **tmux split spans**: Settings → General → Magic → enable Python API and restart → enable Claude Code team mode, then run `c --teammate-mode tmux`

### When using Ghostty

- Settings are installed automatically at `~/.config/ghostty/config`. Change them as needed.
- The `theme = …` line sets the colors. The default theme, `nord(newro ver.)`, keeps its colors in `~/.config/ghostty/themes/`, and a color set in the config itself overrides the theme.
- Icons are mapped to `Symbols Nerd Font`. Ghostty does not enlarge the icons a Mono font carries, so when Ghostty is present the installer asks, right after the HUD install, whether to install that font (`font-symbols-only-nerd-font`). To install it yourself: `brew install --cask font-symbols-only-nerd-font`. Without the font the mapping is ignored and icons render small.

### Keyboard shortcuts

For `Ctrl+O` → `t`, press and release `Ctrl+O`, then press `t`. Ghostty sends the prefix for Herdr shortcuts that use `Cmd` (`⌘`). Punctuation shortcuts show the keys to press on a US keyboard layout.

| App | Shortcut | Action |
| --- | --- | --- |
| Herdr | `Ctrl+O` | Prefix |
| Herdr | `Ctrl+O` → `b` | Toggle sidebar |
| Herdr | `Ctrl+O` → `t` | Open a new tab |
| Herdr | `Cmd+Shift+[` / `Cmd+Shift+]` | Previous / next tab |
| Herdr | `Ctrl+O` → `v` / `Ctrl+O` → `h` | Split right / down |
| Herdr | `Cmd+Arrow` | Focus the pane in that direction |
| Herdr | `Cmd+[` / `Cmd+]` | Previous / next pane |
| Herdr | `Cmd+Shift+Arrow` | Swap with the pane in that direction |
| Herdr | `Ctrl+Cmd+Arrow` | Resize the pane in that direction |
| Herdr | `Cmd+W` | Open workspace navigation |
| Herdr | `Ctrl+O` → `Shift+W` / `Shift+N` | Create / rename a workspace |
| Herdr | `Ctrl+O` → `Space` | Open the agent and terminal switcher |
| Herdr | `Cmd+Shift+9` / `Cmd+Shift+0` | Previous / next workspace |
| Herdr | `Cmd+Shift+,` / `Cmd+Shift+.` | Previous / next agent |
| Herdr | `Cmd+Shift+6` or `Ctrl+O` → `[` | Enter copy mode |
| Herdr | `v` / `y` / `q` | In copy mode, start selection / copy / exit |
| Ghostty | `Option+D` / `Option+Shift+D` | Split right / down |
| Ghostty | `Option+Cmd+K` / `Option+Cmd+J` | Focus the pane above / below |
| Ghostty | `Option+W` | Close the current terminal surface |
| Ghostty | `Option+F` / `Esc` | Open / close terminal output search |
| Ghostty | ``Option+` `` | Type a backtick (`` ` ``) on Korean layouts |
| Neovim | `Cmd+B` | Toggle the file explorer |
| Neovim | `Ctrl+↑` / `Ctrl+↓` or `Option+Shift+↑` / `Option+Shift+↓` | Duplicate the current line above / below |
| Neovim | `Ctrl+-` / `Ctrl+Shift+-` | Jump to the previous / next cursor location |
| Neovim | `Cmd+Z` / `Cmd+Shift+Z` | Undo / redo |
| Neovim | `Cmd+C` | Copy the selection |
| Neovim | `Cmd+D` | Select the word under the cursor, then add the next match on repeat |
| Neovim | `/` / `n` / `N` | Search the current file / next / previous match |
| Neovim | `Space` → `/` | Search file contents across the Git repository |
| Neovim | `Tab` / `Shift+Tab` | Indent / outdent in Normal and selection modes |
| Claude Code | `Fn+↑` / `Fn+↓` | Scroll the conversation up / down by half a screen |

Ghostty sends Herdr `Ctrl+O` followed by the command key. For example, `Cmd+W` sends `Ctrl+O` and then `w` encoded as CSI-u using the [Kitty keyboard protocol](https://sw.kovidgoyal.net/kitty/keyboard-protocol/). Ghostty also sends `⌘B` to Neovim inside Herdr as CSI-u, without a prefix. The Kitty terminal app is not required.

### App settings

After installing Rectangle, AltTab, or Stats, import the corresponding file below from the app’s settings.

- Import [Rectangle settings](app-configs/rectangle/RectangleConfig.json) via Settings → App Settings → Import.
- Import [AltTab settings](app-configs/alt-tab/preferences.plist) via Settings → General → Import….
- Import [Stats settings](app-configs/stats/preferences.plist) via Settings → General → Import settings.

### Maccy

Open Maccy, press `⌘+,`, and use the tables below. The labels match the English settings in Maccy 2.8.0. macOS can restrict preference writes from the terminal, so the installer leaves these values for you to set.

#### General

| Setting | Value |
| --- | --- |
| Check for updates automatically | Off |
| Open | `⌥⌘V` |
| Pin | `⌥P` |
| Delete | `⌥⌫` |
| Preview | `⌃Space` |
| Search | Fuzzy |
| Paste automatically | On |
| Paste without formatting | Off |

#### Storage

| Setting | Value |
| --- | --- |
| Save | Files · Images · Text (check all three) |
| Size | 200 |
| Sort by | Time of last copy |

#### Appearance

| Setting | Value |
| --- | --- |
| Popup at | Menu icon |
| Pin to | Top |
| Image height | 40 |
| Open Preview automatically | On |
| Preview delay | 1500 ms |
| Highlight matches | Bold |
| Show special symbols | On |
| Show menu icon | On, then select the Maccy icon next to the checkbox |
| Show recent copy next to menu icon | Off |
| Show search field | On, then select **Always** next to the checkbox |
| Show title before search field | On |
| Show application icons | Off |
| Show hex color swatch | On |
| Show footer | On |

#### Advanced

| Setting | Value |
| --- | --- |
| Turn off | Uncheck to keep recording copies |
| Clear history on quit | On |
| Clear the system clipboard too | On |

To start Maccy when you sign in, turn on **General → Launch at login**.

**Clear history on quit** removes unpinned items when Maccy quits. **Clear the system clipboard too** also empties the current clipboard when you clear history.

[Saved values in this repository](app-configs/maccy/preferences.json)

<br>

---

<a id="japanese"></a>

**[한국어](#korean) | [English](#english) | [日本語](#japanese)**

# my-term

Apple Silicon の Mac で、ターミナルと開発環境をまとめてセットアップするインストーラーです。Homebrew パッケージ、zsh テーマ、複数アカウントの Git SSH、Claude Code・Codex の設定まで、メニューをたどりながら必要なものだけ選んで入れられます。

## 事前準備

- **macOS Command Line Tools**（`curl`、`git`）: 入っている必要があります。無ければインストーラーが `xcode-select --install` を案内して終了します。
- **Nerd Fonts v3.0.0 以上**: HUD が Material Design Icons のコードポイント（`U+F062C` など）を使うので、v3 のマッピングが要ります。古いフォントだとアイコンが化けます。

## インストール

```bash
git clone https://github.com/mintcc342g/my-term.git
cd my-term
./install.sh
```

インストーラーを起動すると、まず **表示言語（한국어 / English / 日本語）** を選びます。以降のメニューと案内はすべてその言語で出ます。メニューは矢印キー（↑↓）で動かして Enter で選びます。ステップごとにスキップと終了が別々にあるので、欲しい項目だけ入れられます。

各種ツールのステップでは、CLI ツール・macOS アプリ・DevOps ツール・パッケージマネージャー・IDE とエディターをカテゴリ別のチェックボックスで選びます。最初はすべて未選択です。↑↓で移動し、Enter でチェックを切り替えます。各カテゴリの `すべてインストール` で全選択・解除できます（`[-]` は一部選択）。一覧の下にある **インストール / スキップ / 終了** の行では、←→で移動して Enter で実行します。選んだツールだけをインストールし、television のシェル連携も television を選んだ場合にのみ設定します。

インストール後は、新しいターミナルを開くか、現在の zsh セッションで以下のコマンドを実行して設定を反映してください。

```zsh
source "${HOME}/.zprofile" && source "${HOME}/.zshrc"
```

## アップデート

プロジェクトのコードを更新したら実行します。パッケージのインストールとエイリアス設定を省略し、インストール済みの Claude Code・Codex の設定、Claude の HUD、LazyVim の設定を同期します。LazyVim の設定に変更がある場合は、既存の設定ディレクトリをバックアップしてからプロジェクトで管理するファイルを上書きします。

> ⚠️ `~/.claude/` の中の `my-hooks/`、`my-collab/` は `cp -f` で上書きするので、自分で直した内容は消えます。`agents/my-term/` は同期のたびに削除して作り直すので、自分で追加したファイルも消えます。`CLAUDE.md` はインストーラーが管理するブロック（`MYTERM:OPTIONAL:...`）だけを更新し、それ以外に自分で書いた内容はそのまま残します。（HUD の `config.json` と Claude の `settings.json` はユーザーの変更分をマージして残します。）

**やり方**

1. `git pull origin main` で最新のコードを取得します。
2. `./install.sh` を実行して **Update** を選びます。
3. Claude Code または Codex の新しいセッションを開始します。Codex で初めて @wk フックを使う前に `/hooks` を開き、wiki フックを確認して信頼します。

## テーマ

`./install.sh` の **テーマ** メニューで選んだテーマひとつで、Claude HUD、Ghostty、Herdr、Neovim の色をまとめて切り替えます。インストール済みのものだけを変更し、最初は aemeath です。メニューで ↑↓ を押すと、そのテーマのターミナル・HUD・Neovim の色をプレビューします。

| テーマ | Ghostty | Neovim |
|---|---|---|
| aemeath, mygo | nord(newro ver.) | onenord |
| ave-mujica | Tomorrow Night Burns | ashen |
| millsage | Catppuccin Macchiato | catppuccin-macchiato |

- Herdr はどのテーマでも `terminal` テーマを使い、Ghostty の色にそのまま従います。テーマごとに変わるのはサイドバーの pane 名の色だけです。
- 選んだテーマは `~/.config/my-term/theme.json` に保存され、アップデート時や、あとから入れたツールにも同じテーマが適用されます。
- Ghostty と Herdr はテーマを選ぶとすぐに切り替わり、Neovim は開き直すと反映されます。Ghostty が切り替わらないときは、メニューの **Ghostty → Reload Configuration** で設定を再読み込みします。（`⌘⇧,` は my-term の設定で Herdr のショートカットに使っているため、Ghostty の設定は再読み込みされません。）
- Ghostty を起動したまま別のターミナルでテーマを変えると、そのターミナルが Ghostty を制御してよいかを macOS が尋ねることがあります。Ghostty に設定を再読み込みさせるためのもので、拒否した場合は上のメニューから再読み込みします。
- シェルのプロンプトはどのテーマでも newro で、色は Ghostty のテーマに従います。
- テーマの一覧とアプリごとの値は `themes/themes.json` にあります。

## インストール項目

### 必須

必須ツールのインストールを断ると、インストーラーはその場で終了します。

- Homebrew、jq

### 任意

各ステップは、必要な依存ツールが無ければインストールせずに自動でスキップします。

- **oh-my-zsh + newro theme + zsh plugins** — newro プロンプトテーマ、syntax-highlighting, autosuggestions
- **各種ツール** — ripgrep, fd, bat, television, tmux, maccy, rectangle, postman, stats, fork, k9s, bun など
  Antigravity と LazyVim をチェックボックスで選択できます。Antigravity は短い起動コマンド（symlink）を登録します。LazyVim は既存の Neovim の設定、データ、状態、キャッシュをそれぞれ固有の `.bak.*` パスにバックアップしてから公式スターターをインストールした後、プロジェクトの `app-configs/nvim/lua/` にある設定を適用します。`nvim` で起動します。この設定は、挿入モードを抜けると macOS の入力ソースを英字に切り替え、戻ると直前の入力ソースに戻すので、日本語を入力したあとでも Neovim のコマンドが効きます。
- **Git SSH keys (multi-account)** — ディレクトリごとに GitHub アカウントのキーを自動で振り分け（[詳しく](#ja-git-ssh-keys)）
- **言語バージョン管理ツール** — asdf の Golang・Java プラグインと pyenv + pyenv-virtualenv をチェックボックスで選択します。asdf で言語をインストールしたあと、`.zprofile` でその言語の環境設定のコメントを外してください。
- **AI tools** — AI コーディングエージェント（Claude Code、Codex、OpenCode）、ターミナルマルチプレクサ（Herdr）、ナレッジ管理（Obsidian と Wiki ツール）をチェックボックスで選択できます。

<a id="ja-git-ssh-keys"></a>

## Git SSH キー（複数アカウント）

GitHub アカウントを複数使うとき、アカウントごとのキーをディレクトリ単位で自動的に振り分ける設定です。リモート URL は標準の `git@github.com:...` のままにして、`~/.ssh/config` に `Match exec` ブロックを入れ、今の作業ディレクトリに合ったキーを選ばせます。SourceTree のように `~/.ssh/config` に従う git クライアントでも同じように動きます。

### 仕組み

- キーを作るときにホスト名を入力します。空欄のまま Enter を押すと `github.com` を使います。
- **ホストごとに最初に作ったキーが default キーになります。** ディレクトリのマッチングなしに fallback として動き、どのマッチング規則にも当たらないパスではこのキーが使われます。
- **同じホストの 2 つめ以降はディレクトリを指定します。** 入力したパス（とその配下）で作業するときだけ、そのキーが自動的に選ばれます。指定したディレクトリが無ければ一緒に作ります。
- キーのファイル名は入力した nickname で決まります（`~/.ssh/id_<nickname>`）。同じ名前のキーがすでにあると断られるので、別の nickname で入力し直してください。nickname を空のまま Enter を押すと、キーの作成をやめて次のステップに進みます。
- キーを作ると public key が自動でクリップボードにコピーされます。[GitHub Settings → SSH keys](https://github.com/settings/ssh/new) にそのまま貼り付ければ大丈夫です。
- GitHub への登録を終えて Enter を押すと、「キーをもう 1 つ作るか」を聞かれます。必要なだけ繰り返してください。

### キーの追加

キーをもっと作りたいときは、**インストーラーをもう一度実行** して Git SSH のステップで Yes を選んでください。`~/.ssh/config` に default キーがあれば自動で検出し、最初の登録ステップを飛ばしてディレクトリマッチのキー登録へそのまま進みます（既存の default キーは上書きしません）。

自動検出は次のどちらの場合でも動きます。

- 以前インストーラーで登録した default キー（管理ブロック内の `Host github.com`）
- ユーザーが `~/.ssh/config` に直接書いた `Host github.com`

後者の場合は、新しく追加するディレクトリマッチのキーが既存の設定に隠れないよう、インストーラーの管理ブロックを `~/.ssh/config` の一番上へ移します。移す前に案内画面で確認を取ります。

管理ブロックの内と外に `Host github.com` が両方ある競合状態を検出すると、インストーラーは整理の案内だけして終了します。ssh の first-match 規則のせいで片方が隠れている状態なので、手作業での整理が要ります。

### 検証

```bash
cd <登録したディレクトリ>
ssh -T git@github.com
```

`Hi <github-username>!` が出れば、そのディレクトリにマッチしたキーで認証できています。

### 制約

- ディレクトリマッチは、キーを作るときに入力したパス（とその配下）でだけ動きます。それ以外のパスでは default キーにフォールバックします。
- 同じディレクトリを 2 回登録すると、あとから登録したキーが優先されます。前の登録は `~/.ssh/config` に残りますが無視されるので、整理は自分でしてください。

## AI アシスタント（Claude Code & Codex）

`my-claude/` の設定を `~/.claude` に同期して使います。

### インストール時に自動でやること

- hooks・collab スクリプトの配置（`~/.claude/my-hooks/`、`~/.claude/my-collab/`）
- サブエージェント定義の配置（`~/.claude/agents/my-term/`）
- `settings.json` の hooks・permissions のマージ
- 以前に登録した `codex mcp-server` の MCP 項目と、その使用量更新フックを整理（Codex CLI 0.154.0 で `mcp-server` がなくなりました）

### 主な機能

- **応答とコードのスタイル**は `my-ai/instructions/` で管理します。選択した応答言語と共通のコーディングルールを `~/.claude/CLAUDE.md` と `$CODEX_HOME/AGENTS.md`（既定は `~/.codex/AGENTS.md`）に配布します。
- **マルチエージェント協調（`@co`）**: プロンプトに `@co` を付けると、エージェントのコマンドを Bash で並列に実行したうえで回答をまとめます（議論ループに対応）。Codex は `codex-exec.sh` が `codex exec` を read-only sandbox で実行し、セッション id と最後の回答だけを Claude に渡します。エージェントは `~/.claude/my-collab/co-agents.json` で追加します。コマンドは stdin でプロンプトを受け取り、`--resume <session_id>` で続きを答えられ、1 行目に `session_id: <id>` を出力する必要があります。
  ```json
  [
    { "name": "Codex", "command": "bash $HOME/.claude/my-collab/codex-exec.sh", "timeout": 300000 },
    { "name": "AnotherAgent", "command": "bash $HOME/.claude/my-collab/another-agent.sh" }
  ]
  ```
- **scout サブエージェント**: コード・ドキュメント・設定など、複数のファイルから特定の内容がどこにあるかを探す作業は、使用量を減らすための工夫のひとつとして Haiku に任せます。サブエージェントの定義ファイルは `my-claude/agents/scout.md` で、インストールすると `~/.claude/agents/my-term/` にコピーします。my-term 専用のディレクトリなので、`~/.claude/agents/` に自分で作ったサブエージェントのファイルには触れません。
  > ⚠️ 自分でサブエージェントを作るときは、定義ファイルの先頭にある `name` 項目を `scout` 以外にしてください。Claude Code はファイル名ではなく、この `name` 項目でサブエージェントを見分けます。`name` が同じ定義ファイルが二つあると、そのうち一つのファイルしか読み込まないので、もう一方のファイルのサブエージェントは使えません。
- **SessionStart フック**: asdf の言語環境変数（GOROOT、JAVA_HOME など）を Claude Code のセッションに自動で注入します。
- **言語別の自動フォーマットフック（PostToolUse）**: Claude がファイルを直すと、その言語の標準フォーマッターが自動で走ります。今は Go（`gofmt`）だけ対応していて、他の言語も追加できます。
- ステータスラインの保護フックと、キャッシュの自動整理スクリプトが含まれています。

### Obsidian の保管庫を使う

インストーラーで **Obsidian** を選び、保管庫を登録します。保管庫ごとに名前、保管庫のディレクトリ、対象ディレクトリを入力し、複数登録できます。設定済みの場合は **Update** が登録済みの保管庫を使い、インストール済みの CLI に `wk` スキルとフックを配置します。

| 呼び出し方法 | 入力例 |
|---|---|
| 両方の CLI で使えるフック | `@wkで前回の議事録を探して` |
| Claude Code のスキル | `/wk 前回の議事録を探して` |
| Codex のスキル | `$wk で前回の議事録を探して` |

保管庫は次の順で選ばれます。

- 依頼の中で保管庫を名前かパスで指定すると、その保管庫を使います。例) `この内容を works の保管庫に保存して @wk`
- 指定がなければ、現在の作業ディレクトリを含む対象ディレクトリの保管庫を使います。
- 該当する保管庫がなければ、検索はすべての保管庫で行い、保存はどの保管庫にするか確認します。

登録した保管庫は `~/.config/my-term/wikis` に `名前<Tab>保管庫ディレクトリ<Tab>対象ディレクトリ` の形式で 1 行ずつ保存されます。保管庫を外すには、**Obsidian** ステップの管理メニューで削除します。一覧から外れるだけで、ローカルリポジトリは残ります。

どの方法でも同じ保管庫の一覧と、各保管庫の `schema.md` を使います。Codex で `@wk` を使う前に、`/hooks` で `my-term wk` を確認して信頼します。`$wk` スキルはフックの承認なしで使えます。

### HUD ステータスライン

- 色は my-term のテーマに従います（mygo, ave-mujica, aemeath, millsage）
- workspace・claude・codex の枠を横に並べて表示
- ターミナルの幅に応じて full / compact を自動で切り替え。枠が 1 行に収まらなくなると codex、workspace の順に枠を外し、claude の枠も収まらなくなると compact に切り替わります
- Mode を `compact` にすると幅に関係なく常に compact で表示

**HUD 設定の変更**

1. `./install.sh` を実行
2. **HUD configure** を選択（HUD が入っているときだけメニューに出ます）
3. 表示モード変更: Mode で `auto` / `compact` を切り替え
4. セクションの on/off: Workspace, Claude, Codex をそれぞれトグル
5. Save で保存（保存すると最初のメニューに戻ります）

### 機密ファイル・コマンドへのアクセス制限

エージェントが `.env`、`.ssh`、`*.pem`、`*.key` などの機密ファイルを読んだり、`aws` や `kubectl` を実行したりするのを防ぎます。リストは Claude と Codex で共通です。

- リストは `my-ai/permissions/permissions.json` にあります。書き換えて Update を実行すれば、両方に反映されます。
- シェルコマンドは、共通のフックが実行前に確認します。リストにある名前を含むコマンドは通しません。`grep -r` や `tar` のようにディレクトリごと読むコマンドも、中に機密ファイルがあれば止めます。
- ファイル操作ツールも同じリストで防ぎます。Claude は `permissions.deny` ルール、Codex は同じフックです。
- Codex のフックは `/hooks` で承認するまで動きません。Update で登録内容が変わったら、もう一度承認してください。
- Codex にサンドボックスや権限プロファイルをすでに設定している場合、そちらには手を付けず、フックとコマンドルールだけを追加します。

#### 制限事項

うっかり機密情報を読んでしまう事故を防ぐための仕組みで、完全な防御ではありません。作業を止めないために、次の 2 つは防いでいません。

- エージェントが実行したプログラムからの読み取り。テストは `.env` を読めますし、`curl` も証明書を読めます。
- 名前が出てこないアクセス。フックが見るのはコマンドの文字列だけなので、変数で組み立てたパスや、スクリプトの中で開くファイルには気づけません。`cat .en{v,}` のようなブレース展開や `find . -exec cat {} +` もここに入ります。

ここまで防ぐには OS レベルの制限が必要ですが、そうするとテストや `curl` も動かなくなります。それでも必要なら、次の設定を足してください。

- Claude は `/sandbox` でサンドボックスを有効にします。`curl` が読む証明書のパスを `sandbox.filesystem.allowRead` に、`@co` が使う `codex-exec.sh` を `sandbox.excludedCommands` に追加してください。
- Codex は `config.toml` に、対象のパスを `deny` にした権限プロファイルを作り、`default_permissions` に指定します。

## 各プログラムの設定値

### iTerm2 を使う場合

- **ハングルの字母分離を解決**: Settings → Profiles → プロファイル選択 → Text → `Unicode normalization form` → HFS+
- **Nerd フォント**: Settings → Profile → Text → Text Rendering → Use built-in Powerline glyphs にチェック
- **カーソルの点滅**: Settings → Profiles → プロファイル選択 → Text → Cursor → Blink にチェック
- **tmux split spans**: Settings → General → Magic → Python API を有効化して再起動 → Claude Code のチームモードを有効化して `c --teammate-mode tmux` で実行

### Ghostty を使う場合

- 設定は `~/.config/ghostty/config` に自動で配置されます。必要に応じて変更してください。
- 色は `theme = …` の行で決まります。既定のテーマ `nord(newro ver.)` の色は `~/.config/ghostty/themes/` にあり、設定ファイルに色を直接書くとテーマより優先されます。
- アイコンは `Symbols Nerd Font` から取るように設定してあります。Ghostty は Mono フォントに入っているアイコンを大きくしないので、Ghostty がある場合は、HUD のインストール後にインストーラーがこのフォント（`font-symbols-only-nerd-font`）を入れるか尋ねます。自分で入れる場合は `brew install --cask font-symbols-only-nerd-font`。フォントがないとこの設定は無視され、アイコンは小さく表示されます。

### キーボードショートカット

`Ctrl+O` → `t` は、`Ctrl+O` を押して離してから `t` を押します。Herdr で `Cmd`（`⌘`）を使うショートカットでは、Ghostty がプレフィックスを送ります。記号のショートカットは米国配列で実際に押すキーを記載しています。

| アプリ | キー | 操作 |
| --- | --- | --- |
| Herdr | `Ctrl+O` | プレフィックス |
| Herdr | `Ctrl+O` → `b` | サイドバーの表示切替 |
| Herdr | `Ctrl+O` → `t` | 新しいタブを開く |
| Herdr | `Cmd+Shift+[` / `Cmd+Shift+]` | 前 / 次のタブ |
| Herdr | `Ctrl+O` → `v` / `Ctrl+O` → `h` | 右 / 下に分割 |
| Herdr | `Cmd+矢印キー` | 指定方向のペインへ移動 |
| Herdr | `Cmd+[` / `Cmd+]` | 前 / 次のペイン |
| Herdr | `Cmd+Shift+矢印キー` | 指定方向のペインと入れ替える |
| Herdr | `Ctrl+Cmd+矢印キー` | 指定方向にペインのサイズを変える |
| Herdr | `Cmd+W` | ワークスペースのナビゲーションを開く |
| Herdr | `Ctrl+O` → `Shift+W` / `Shift+N` | ワークスペースを作成 / 名前を変更 |
| Herdr | `Ctrl+O` → `Space` | エージェント・ターミナルの切替一覧を開く |
| Herdr | `Cmd+Shift+9` / `Cmd+Shift+0` | 前 / 次のワークスペース |
| Herdr | `Cmd+Shift+,` / `Cmd+Shift+.` | 前 / 次のエージェント |
| Herdr | `Cmd+Shift+6` または `Ctrl+O` → `[` | コピーモードを開く |
| Herdr | `v` / `y` / `q` | コピーモードで選択開始 / コピー / 終了 |
| Ghostty | `Option+D` / `Option+Shift+D` | 右 / 下に分割 |
| Ghostty | `Option+Cmd+K` / `Option+Cmd+J` | 上 / 下のペインへ移動 |
| Ghostty | `Option+W` | 現在のターミナルを閉じる |
| Ghostty | `Option+F` / `Esc` | ターミナル出力の検索を開く / 閉じる |
| Ghostty | ``Option+` `` | 韓国語配列でバッククォート（`` ` ``）を入力 |
| Neovim | `Cmd+B` | ファイルツリーの表示切替 |
| Neovim | `Ctrl+↑` / `Ctrl+↓` または `Option+Shift+↑` / `Option+Shift+↓` | 現在の行を上 / 下に複製 |
| Neovim | `Ctrl+-` / `Ctrl+Shift+-` | 前 / 次のカーソル位置へ移動 |
| Neovim | `Cmd+Z` / `Cmd+Shift+Z` | 元に戻す / やり直す |
| Neovim | `Cmd+C` | 選択範囲をコピー |
| Neovim | `Cmd+D` | カーソル位置の単語を選択し、再度押すと次の一致箇所を追加 |
| Neovim | `/` / `n` / `N` | 現在のファイルを検索 / 次 / 前の一致箇所 |
| Neovim | `Space` → `/` | Git リポジトリ全体のファイル内容を検索 |
| Neovim | `Tab` / `Shift+Tab` | ノーマル・選択モードでインデントを増やす / 減らす |
| Claude Code | `Fn+↑` / `Fn+↓` | 会話履歴を半画面ずつ上 / 下にスクロール |

Ghostty は Herdr に `Ctrl+O` と続くキーを送ります。たとえば `Cmd+W` では、`Ctrl+O` に続けて `w` を [Kitty キーボードプロトコル](https://sw.kovidgoyal.net/kitty/keyboard-protocol/)の CSI-u 形式で送ります。Herdr 内の Neovim に渡す `⌘B` も CSI-u 形式で送り、プレフィックスは付きません。Kitty ターミナルアプリのインストールは不要です。

### アプリ設定

Rectangle、AltTab、Stats は、インストール後に各アプリの設定から以下のファイルを読み込んでください。

- [Rectangle の設定](app-configs/rectangle/RectangleConfig.json)は Settings → App Settings → Import から読み込めます。
- [AltTab の設定](app-configs/alt-tab/preferences.plist)は Settings → General → Import… から読み込めます。
- [Stats の設定](app-configs/stats/preferences.plist)は Settings → General → Import settings から読み込めます。

### Maccy

Maccy を開き、`⌘+,` を押して、以下の表に沿って設定します。項目名は Maccy 2.8.0 の日本語表示に合わせています。macOS がターミナルからの書き込みを制限することがあるため、インストール時やアップデート時には自動適用しません。

#### 一般

| 画面の項目 | 設定値 |
| --- | --- |
| 自動的にアップデートを確認 | オフ |
| 開く | `⌥⌘V` |
| ピン | `⌥P` |
| デリート | `⌥⌫` |
| プレビュー | `⌃Space` |
| 検索 | あいまい |
| 自動的に貼り付け | オン |
| 書式なしで貼り付け | オフ |

#### 保管

| 画面の項目 | 設定値 |
| --- | --- |
| 保存 | ファイル · 画像 · テキスト (すべてオン) |
| サイズ | 200 |
| 並び替え | 最後にコピーした日時 |

#### 外見

| 画面の項目 | 設定値 |
| --- | --- |
| ポップアップ場所 | メニューアイコン |
| ピン留め場所 | 上段 |
| 画像の高さ | 40 |
| プレビューを自動的に開く | オン |
| プレビューの遅延 | 1500 ms |
| 一致を強調表示する | 太字 |
| 特殊な記号を表示する | オン |
| メニューアイコン表示 | オンにして、横の一覧から Maccy アイコンを選択 |
| メニューアイコンの隣に最近のコピーを表示 | オフ |
| 検索フィールド表示 | オンにして、横の一覧から **常に** を選択 |
| 検索フィールドの前にタイトル表示 | オン |
| アプリケーションのアイコンを表示する | オフ |
| 16進カラースウォッチを表示 | オン |
| フッター表示 | オン |

#### 詳細

| 画面の項目 | 設定値 |
| --- | --- |
| オフにする | チェックを外してコピー履歴の記録を続ける |
| 終了時、履歴をクリアする | オン |
| システムのクリップボードもクリア | オン |

ログイン時に Maccy を起動するには、**一般 → ログイン時に実行**をオンにします。

**終了時、履歴をクリアする**をオンにすると、終了時にピン留めしていない履歴が消去されます。**システムのクリップボードもクリア**をオンにすると、履歴の消去時にクリップボードも空になります。

[リポジトリの設定値](app-configs/maccy/preferences.json)
