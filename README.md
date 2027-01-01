# jisu | macOS와 Ubuntu 개발 환경 관리

## 홈 저장소의 로컬 설정

macOS와 Ubuntu에서 홈 자체가 일반 Git 저장소일 때 `jisu setup` 저장 또는 `jisu apply`로 적용합니다. 다른 프로젝트나 기존 사용자 필터는 변경하지 않습니다. 미추적 `WIP.md`, `.agents/skills/`, 개인 Git 설정 경로를 제외하며 이미 추적하는 작업 기록·스킬은 유지합니다.

새 필터는 추적 중인 `.claude/settings.json`, `.codex/config.toml`, `.gitconfig` 전체를 로컬 전용으로 처리합니다. 공통 설정 변경도 스테이징되지 않습니다. 앱은 원래 파일을 읽고 Git은 기존 인덱스 내용을 유지합니다. 개인 설정 변경 후 브랜치를 전환하기 전 `jisu apply`로 `.git/jisu-home/`의 복사본을 갱신하세요. 이미 스테이징한 내용과 과거 이력은 제거하지 않습니다.

## 패키지 업그레이드와 Neovim 설정 TUI

`jisu upgrade`로 패키지를 갱신하세요. 0.15.x에서 처음 갱신할 때는 `jisu update`를 사용하세요. 기존 스크립트에서도 `update`가 계속 동작합니다.

`jisu nvim`으로 Neovim, 언어 서버와 플러그인을 설치합니다. 기본 편집기는 바뀌지 않습니다. [설치와 설정 복구](https://archdsp.github.io/devenv/docs/#nvim)

`jisu --tui` → `nvim` 또는 `jisu nvim config`에서 설정합니다. ↑↓ 이동, Space 또는 ←→ 값 변경, r 선택 항목 초기화, s 저장 후 종료, q/Esc 취소. 새 Neovim 세션부터 적용됩니다. 기존 설치라면 먼저 `jisu nvim`으로 설정을 갱신하세요.

`~/.config.d/nvim/jisu.conf`에는 설명과 허용값이 주석으로 들어갑니다. 예를 들어 `# tabstop=4`를 `tabstop=2`로 바꾸면 탭 너비가 2칸입니다. 들여쓰기 폭은 `shiftwidth`로 별도 지정합니다. 재설치해도 이 파일은 유지됩니다. Neovim 전체 내장 옵션은 `:options`, 개별 설명은 `:help 'tabstop'`에서 확인하세요.

## Workspace별 MCP

`jisu mcp setup`에서 현재 위치에 맞는 개인·회사 서버를 관리합니다. `jisu mcp workspace`로 경로를 확인하고 `jisu mcp launch cursor`처럼 앱을 열어 주세요. 기존 전역 설정은 자동 전환되지 않습니다. [프로필과 인증](docs/INDEX.md#mcp)

## 현재 Git 환경

`jisu env`로 현재 경로의 Git 작성자·커미터, 저장소 루트, 브랜치, 추적 대상과 원격 주소를 확인하세요. GitHub 로그인 계정은 별개입니다. [출력과 주의사항](https://archdsp.github.io/devenv/docs/#git-env)

## 터미널 꼬부기

첫 실행, 설치·설정, 업데이트에 서로 다른 표정이 표시됩니다. `JISU_ART=0`으로 끄거나 `NO_COLOR=1`로 흑백을 사용하세요. [사용 안내](docs/USAGE.md) · [터미널 설정](https://archdsp.github.io/devenv/docs/#art)

## MCP 계정 로그인

`jisu mcp login NAME cursor`로 등록과 인증을 시작합니다. `claude`는 Claude Code, `chatgpt`는 웹에서 직접 승인합니다. 비밀번호나 토큰은 jisu에 저장하지 않습니다.

## Doom Emacs와 Ubuntu

[자동완성과 단축키](https://archdsp.github.io/devenv/docs/#completion) · Doom에서 LSP 후보와 선택형 gptel 제안을 함께 사용합니다. Ubuntu는 tmux 기반 Byobu와 GNOME 한영 키 설정을 지원합니다.

### AI 공통 지침

Node.js 18 이상에서 `jisu mcp add NAME HTTPS_URL`로 신뢰하는 원격 서버를 저장하고
`jisu mcp apply NAME cursor` 또는 `jisu mcp apply NAME claude`로 등록합니다.
`chatgpt`는 웹 연결 안내를 출력합니다. [MCP 사용법](docs/INDEX.md#mcp)

`~/AGENTS.md`가 있으면 `jisu apply`가 Codex·Claude Code와 홈 Cursor 프로젝트에 참조를 추가합니다. 다른 Cursor 프로젝트는 `.cursor/rules/jisu.mdc`를 로컬 Git 제외 목록에 넣고 `JISU_CURSOR_PROJECT="$PWD" jisu apply`를 실행합니다. ChatGPT에는 `~/.config/devenv/chatgpt/INSTRUCTIONS.md`를 직접 입력하세요. [설정 범위](https://archdsp.github.io/devenv/docs/#agent-rules)

## Git 그래프

`jgit graph`에서 로컬과 원격 추적 브랜치, 각 HEAD를 확인합니다. Ctrl-R은 분기 전후를 간단한 그림으로 보여줍니다. Ctrl-N은 공통 조상 이후 커밋 순번의 예상 변화를 보여줍니다. 예: `#01 → #02′`. 미리보기는 이력을 변경하지 않습니다.

- `Ctrl-T`: 선택한 커밋 위로 현재 브랜치를 옮깁니다. 전후 그래프 확인 → Enter → `rebase` 입력 시 로컬 백업을 만든 뒤 실행합니다.
- `Ctrl-B`: 충돌 편집·계속·중단. `Ctrl-U`: 완료 직후 최근 백업으로 복원합니다. [충돌과 백업](https://archdsp.github.io/devenv/docs/#rebase)을 확인하세요.
- 커밋 사이의 병합·분기선을 유지합니다. 연결선 자체에는 커밋 작업을 할 수 없습니다.

## Zsh 프롬프트

Homebrew에서 Zsh를 업데이트한 뒤 이전 셸이 `zsh/rlimits`를 찾지 못해도 시스템 Bash로 프로세스 한도를 확인합니다. 기존 창에서는 `jisu upgrade` 후 `exec /opt/homebrew/bin/zsh -l`로 Apple Silicon용 셸을 새로 시작할 수 있습니다.

## 그래프 조작

`jgit graph [DIR]` 또는 `jisu --tui` → log에서 방향키로 커밋을 선택합니다. Enter로 상세 창, Ctrl-E로 HEAD 메시지 수정, Ctrl-P로 체리픽, Ctrl-R로 rebase 예시를 엽니다. 변경은 깨끗한 브랜치에서만 가능하며 `yes`가 필요합니다. 원격에 푸시하지 않습니다.

## 명령 찾기

`jisu --tui`의 21개 메뉴는 선택만 해도 실행 예, 변경 범위, 저장 위치를 보여줍니다. Ctrl-/로 설명을 접고 PgUp·PgDn으로 읽습니다. 번호 메뉴에서는 `?1`로 첫 항목을 실행하지 않고 확인합니다.

`jisu upgrade` 후 `jisu version`으로 버전을 확인하세요. 기존 셸에서 Tab 완성이 없다면 Zsh는 `source <(jisu completion zsh)`, Bash는 `eval "$(jisu completion bash)"`를 실행하세요.

- `jisu -h`로 기능별 목록을, `jisu gpg github --help`로 사용 예·출력·저장 위치를 확인합니다. 설치 후 `man jisu`로 전체 매뉴얼을 읽습니다.
- `jisu log`에서 Enter로 커밋 본문을 열고 Esc로 닫습니다. `jisu issue`는 편집기에서 초안을 쓰고 Ctrl-E로 수정, Esc로 취소합니다.
- `jisu storage`와 `jisu security`는 검사 결과와 권한 문제를 구분합니다. [관리 메뉴와 자동완성](https://archdsp.github.io/devenv/docs/#interface)

## 백업 내보내기

- `jisu backup --dir "$HOME/Backups"`는 지정한 폴더에 평문 설정 복사본을 만듭니다.
- `jisu backup --repo OWNER/NAME`은 본인 소유의 비공개 GitHub 저장소에 암호화된 공통 설정을 추가합니다. 복원용 암호를 별도로 보관하세요.

## 계정과 터미널

- `jisu gpg github` 또는 `jisu gpg github --tui`: 계정과 키 종류를 선택해 조회·교체·삭제합니다. 삭제는 두 번 확인하며 로컬 키는 남습니다.
- `jisu alias suyeon` 후 `suyeon status`, `scat README.md`를 실행하세요. 터미널에서는 Markdown 제목과 표를 화면 폭에 맞춰 표시합니다.
- 관리 셸은 사용자·호스트와 작업 위치를 구분해 표시합니다. 0.6 이하 사용자는 최초 업데이트 후 `jisu apply`로 백업·적용하고 새 셸을 한 번 여세요.

- `jisu gpg --tui`에서 방향키로 인증 키와 로그인된 GitHub 계정을 선택합니다. GPG·SSH 등록을 따로 선택하고 마지막으로 승인합니다. 이미 등록된 키는 건너뜁니다.
- `jisu gpg list`로 로컬 키와 ID를 조회하고 `jisu gpg edit`으로 새 기본 ID를 추가합니다. 기존 ID는 삭제되지 않습니다.

- `jisu gpg`로 SSH 인증 키를 선택하거나 새 GPG 키와 선택적 회사용 서브키를 만듭니다. SSH 공개키는 `~/.ssh/jisu-지문.pub`에 저장하고 클립보드에 복사합니다.
- 회사 서브키도 기본 키의 공개 ID를 공유합니다. 갱신은 `work.gitconfig`의 `user.signingkey`가 기본 키의 서브키이면 그 키를 쓰고, 아니면 서브키를 직접 고릅니다. [계정별 등록 방법과 주의사항](https://archdsp.github.io/devenv/docs/#gpg)을 먼저 확인하세요.

- `jisu --tui`에서 ↑↓로 이동하고 Enter로 메뉴를 엽니다. 프로그램 관리에서 설치 또는 삭제를 고른 뒤 Space로 여러 항목을 체크하세요. Enter는 검토, y는 실행, q는 취소입니다.
- `jisu packages`는 프로그램 관리로 바로 이동합니다. 선택한 패키지 외에 패키지 관리자가 처리할 의존성도 확인하세요.
- `jisu setup`은 기존 사용자의 설정을 읽어 선택한 항목만 수정합니다. 전체 과정을 다시 실행하려면 `jisu setup --full`을 사용하세요.
- 대화형 실행 시 14일마다 GitHub의 최신 버전을 확인합니다. 새 버전이 있을 때만 알리며 자동으로 설치하지 않습니다. `export JISU_UPDATE_CHECK=0`으로 끌 수 있습니다.

## 개인화

`jisu setup`에서 개인 Git 이름을 **cha suyeon**으로 입력하면 마지막 단어를 소문자로 바꾼
`suyeon`을 추천합니다. Enter로 수락하거나 다른 이름을 입력하세요. `-`는 생략입니다.
원래의 `jisu`, `jisu-status`, `jcat`도 계속 사용할 수 있습니다.

```bash
suyeon --tui
suyeon-status
scat README.md
```

macOS GPG는 Touch ID pinentry를 사용합니다. 회사 프로필은 `jisu setup`에서 회사 워크스페이스 디렉터리를 지정합니다. 홈에서도 `work`를 고를 수 있습니다. 지정한 폴더와 그 아래 Git 저장소에 별도의 이름·이메일·서명 정책과 GitHub 로그인을 적용합니다. `work-root` 앞뒤 공백은 무시합니다.
입력하지 않으면 기존 회사 설정을 보존합니다. 개인·회사 GPG는 지문 또는 미리 받아 둔 키 파일 경로를 넣습니다. 경로를 넣으면 키를 가져와 서명에 연결하고, 회사 키이면 GitHub 공개키 등록 여부를 묻습니다. 회사 워크스페이스 안에서 `ssh -T git@github.com`은 회사 GPG 인증 키를 쓰고, 그 밖에서는 개인 키를 씁니다. 이미 열린 셸은 `hash -r` 하거나 새 터미널을 여세요. `jisu apply`는 Starship이 없으면 사용자 경로에 설치합니다. 설치 로그는 백업 ID 출력과 섞이지 않습니다.
홈 Setup은 GitHub와 Origin 로그인을 함께 다루고, 홈이 Git 저장소이면 `origin`·`github` remote와 Origin 로컬 Git helper를 맞춥니다. remote가 없으면 Origin은 `dsparch/devenv`, GitHub는 `archdsp/devenv`입니다. 미러 상태를 확인한 뒤 사용자가 승인해도 inbound 생성 명령만 보여 주고 실행하지 않습니다. `jisu origin mirror create archdsp/devenv --confirm`은 GitHub → Origin inbound 미러이며, 이 프로젝트의 공개 배포는 Origin에서 GitHub입니다. 이미 미러가 있으면 건너뛰고, 회사 저장소에는 미러를 만들지 않습니다.
자세한 확인 방법은 [계정 분리 안내](https://archdsp.github.io/devenv/docs/#profiles)를 참고하세요.

`jisu --tui` 상단에서 홈 디스크와 메모리 사용량, 현재 PATH에서 실행 가능한 도구 23종을 확인합니다.
상단의 체크 표시는 실행 가능 여부입니다. 설치·삭제 선택은 프로그램 관리 화면에서 합니다.

`history`는 최근 50개, `history 20`은 최근 20개를 로컬 날짜·시각과 입력 계정으로 표시합니다.
Atuin의 사용자 정보가 없는 셸 기록에는 `?`가 표시됩니다. 기존 사용자는 `jisu upgrade` 후
`jisu apply`를 실행하고 셸을 다시 여세요. 별칭과 회사 프로필은 `jisu setup`에서 선택합니다.

[사용 매뉴얼](https://archdsp.github.io/devenv/docs/) · [설치 영상](https://archdsp.github.io/devenv/jisu-demo.mp4) · [문제 해결](https://archdsp.github.io/devenv/docs/#trouble) · [명령 요약](docs/USAGE.md) · [Wiki](https://github.com/archdsp/devenv/wiki)

`jisu --tui`로 메뉴를 열고 `status`에서 상태를 확인하세요. 신규 설치에는 `jisu setup`,
기존 환경의 도구 갱신에는 `jisu tools`를 사용합니다. 설치 스크립트는 일반 사용자로 실행합니다.

macOS에서 sudo가 계속 암호를 요구하면 [Touch ID 설정 순서](https://archdsp.github.io/devenv/docs/#touchid)를
확인하세요. 0.2.2부터 `jisu touchid`는 필수 암호 인증 뒤에 있는 지문 설정을 정상으로 간주하지 않습니다.

## 패키지 설치

### macOS · Homebrew

```bash
brew tap archdsp/devenv https://github.com/archdsp/devenv.git
# Homebrew에서 신뢰 확인을 요청하면 Formula 내용을 검토한 후 실행합니다.
brew trust --formula archdsp/devenv/jisu
brew install archdsp/devenv/jisu
jisu setup
```

### Ubuntu 24.04 이상 · APT

`curl`과 `gpg`가 필요합니다. 전용 공개키의 지문을 확인한 뒤 이 저장소에만 사용합니다.

```bash
(
  set -eu
  url=https://github.com/archdsp/devenv/releases/latest/download
  key=$(mktemp)
  trap 'rm -f "$key"' EXIT
  curl -fsSL "$url/devenv.gpg" -o "$key"
  test "$(gpg --show-keys --with-colons "$key" | awk -F: '$1=="fpr"{print $10}')" = 9180AF15A882E5EE17C45FCEA2793D5BB23BF1AD
  sudo install -Dm644 "$key" /etc/apt/keyrings/archdsp-devenv.gpg
  echo "deb [signed-by=/etc/apt/keyrings/archdsp-devenv.gpg] $url ./" | sudo tee /etc/apt/sources.list.d/archdsp-devenv.list
  sudo apt-get update
  sudo apt-get install jisu
)
jisu setup
```

다른 도구가 이미 `devenv` 명령을 제공한다면 설치 전에 충돌 여부를 확인하세요.
설치만으로 홈 설정은 변경되지 않습니다. `setup`은 일반 사용자로 실행하세요.

| 명령 | 동작 |
| --- | --- |
| `jisu version`, `jisu doctor` | 버전 및 도구 상태 확인 |
| `jisu setup`, `jisu --tui` | 초기 설정, 통합 관리 메뉴 |
| `jisu-status`, `jisu monitor`, `jisu profile` | 상태, 실시간 모니터, 프로세스 및 I/O |
| `jisu storage`, `jisu repo` | 디스크와 Git 저장소 분석 |
| `jisu clean`, `dns`, `apps`, `security` | 캐시·DNS·앱·보안 제품 관리 |
| `jisu hostname`, `jisu touchid` | 호스트명과 macOS sudo 인증 |
| `jcat README.md`, `jisu alias suyeon` | 파일 강조 및 suyeon / suyeon-status / scat 명령 생성 |
| `jisu issue`, `jisu deps` | 공개 이슈 등록, 선택형 주간 의존성 PR |
| `jisu backup`, `jisu restore ID` | 관리 대상 설정 백업 및 복원 |
| `jisu apply`, `jisu check` | 공통 설정 반영 및 비교 |
| `jisu upgrade`, `jisu uninstall` | 패키지 업데이트 및 제거. 사용자 설정은 유지. `~/.local` 설치는 sudo 없이 갱신 |

기존 Homebrew 사용자는 먼저 `brew uninstall archdsp/devenv/archdsp-devenv` 후
새 Formula를 설치합니다. 기존 설정은 유지됩니다. Ubuntu는 이전 패키지도 jisu로 연결합니다.

### 기여하기

이 저장소에서 `git config --local core.hooksPath .githooks`로 문서 검사를 활성화합니다.
마크다운 파일명은 확장자 앞까지 대문자입니다(예: `docs/INDEX.md`). 기존 훅이 있으면 먼저 통합하세요. 매 커밋마다 README와 docs 아래 모든 문서를 변경에 맞게
갱신하고 스테이징한 뒤 `bash scripts/check-docs.sh`를 실행합니다.

### 릴리스 관리

1. 새 패키지를 배포할 때는 `VERSION`을 올리고 배포 파일을 스테이징한 뒤 `bash scripts/package.sh dist "$(git write-tree)"`로 빌드합니다.
2. `Formula/jisu.rb`에 새 버전 URL과 `sha256sum dist/*.tar` 결과를 반영합니다.
3. 검증한 main 커밋에 서명 태그를 붙여 함께 푸시합니다. 예: `git tag -s v0.9.0 -m v0.9.0` 후 `git push --atomic <remote> main refs/tags/v0.9.0`. 태그 없이 main만 푸시하면 새 버전의 태그는 GitHub가 생성하며 GPG 서명되지 않습니다.
4. main 푸시마다 macOS·Ubuntu 테스트를 실행합니다. 새 버전이면 Homebrew 체크섬과 서명된 APT 설치를 확인한 뒤 [GitHub Releases](https://github.com/archdsp/devenv/releases)에 게시합니다.
5. 공개 Homebrew·APT 설치 검사 후 GitHub Pages를 배포합니다. 같은 버전이면 릴리스를 덮어쓰지 않고 설치 검사와 문서 배포만 이어갑니다.
   포크에서는 별도 APT 서명 키, `DEVENV_APT_SIGNING_KEY` 비밀값, 공개키 지문과 배포 URL을 설정해야 합니다.

## 개인용 빠른 설정

`main`은 macOS와 Ubuntu 24.04 이상을 자동 감지합니다. Arch Linux와
FreeBSD는 각각 `archlinux`, `freebsd` 브랜치입니다. 별도 macOS 브랜치는 없습니다.

```bash
git clone https://github.com/archdsp/devenv.git
cd devenv
bash scripts/setup.sh
```

Git과 Bash가 필요합니다. 번호로 편집기(Emacs, Neovim, Vim, Doom Emacs)와
셸(Zsh, Bash)을 선택합니다. 이름과 이메일은 로컬 Git 설정에 저장합니다.
GPG 서명은 기존 비밀키의 지문을 입력하고, GitHub는 선택 시 브라우저에서 로그인합니다.
암호·토큰·개인키를 입력란에 붙여 넣지 마세요. SSH 설정은 읽거나 복사하지 않습니다.

- 설치를 생략하면 선택한 프로그램이 이미 있어야 합니다. macOS 패키지 설치에는 Homebrew,
  Ubuntu에는 sudo가 필요합니다. Doom 설치는 기존 통합 편집기 설치기와 conda가 필요합니다.
- 확인 후 선택한 셸에만 초기화 코드를 연결합니다. 로그인 셸은 바꾸지 않습니다.
  적용하려면 마지막에 출력된 `exec zsh -l` 또는 `exec bash -l`을 실행합니다.
- 백업은 `~/.local/share/devenv/`에 저장됩니다. 기존 계정별 Git 설정이 있다면
  적용 전 확인하세요. 개인 정보는 전역 기본값이며 회사 정보는 Git 저장소 경로에 따라 적용됩니다.
- `bash scripts/terminal.sh check`와 `git config --show-origin --get user.email`로 확인합니다.

## 기존 통합 구성

주력 편집기는 **Doom Emacs (Evil 끔)**, 보조 편집기는 **Neovim**입니다.
C/C++, Python/Anaconda, CMake, Make, Markdown, YAML, TOML, JSON을 편집합니다.
설치와 평소 실행을 분리하여 에디터를 열 때 패키지 저장소에 접속하거나 설치하지 않습니다.

## 개발 환경 전체 설치

Git과 Anaconda 또는 Miniconda가 준비된 macOS 또는 Ubuntu 24.04 이상에서 실행합니다.
홈 자체가 저장소인 경우에는 아래 마지막 명령만 실행합니다.

```sh
git clone https://github.com/archdsp/devenv.git "$HOME/dotfiles"
bash "$HOME/dotfiles/scripts/setup-dev.sh"
# 이미 홈 자체가 저장소라면 위 두 줄 대신
bash "$HOME/scripts/setup-dev.sh"
```

전체 설치는 macOS의 cmux, 편집기 2종, Git·gh·GnuPG 2, 폰트, 셸을 함께 설정합니다.
macOS는 Homebrew와 zsh를 사용하고 마지막 sudo 인증으로 Touch ID를 설정합니다.
Ubuntu는 apt와 bash를 사용합니다. macOS에서 PAM 변경을 건너뛰려면
`--skip-touchid`, 시스템 패키지가 준비된 경우에는 `--skip-system`을 사용합니다.
새 컴퓨터에서는 gh에 두 계정을 각각 로그인하고 개인 서명 키를 준비합니다.

## v0.19.6 사용자 설치 업그레이드와 SSH 전환

`~/.local`에 설치한 jisu는 `jisu upgrade`로 sudo 없이 갱신합니다. 이미 열린 셸에서도 GitHub SSH 키 전환이 적용되게 `~/.local/bin/ssh`를 둡니다. 새 터미널을 열거나 `hash -r` 하세요.

## v0.19.5 회사 경로 GitHub SSH

회사 워크스페이스에서 `ssh -T git@github.com`은 회사 GPG 인증 키로 붙습니다. 그 밖에서는 개인 키를 씁니다. 새 셸을 열거나 `source ~/.zshrc` 또는 `source ~/.bashrc`로 다시 연결하세요.

## v0.19.4 GPG 키 파일과 bash 프롬프트

`jisu setup`에서 개인·회사 GPG 키 파일 경로를 넣으면 가져와 서명에 연결합니다. `jisu apply`는 Starship이 없으면 설치하고 bash 프롬프트를 연결합니다. 설치 로그는 백업 ID 출력과 섞이지 않습니다. 스크립트에서 `jisu apply` 결과는 백업 ID입니다.

## v0.19.3 회사 워크스페이스 지정

`jisu setup`에서 회사 워크스페이스 디렉터리를 지정합니다. 홈에서도 `work`를 고를 수 있습니다. 지정한 경로에 회사 Git 이름·이메일·GitHub 로그인·GPG 서명을 적용합니다.

## v0.19.2 Cursor Remote SSH GPG 포워딩

`jisu apply`는 Cursor 사용자 설정에 `remote.SSH.enableGPGAgentForwarding`을 추가합니다. 이미 지정한 값은 바꾸지 않습니다. [진단 방법](docs/USAGE.md#gpg-ssh)

## v0.19.1 Origin 원본과 공개 배포

이 프로젝트는 Origin main에 푸시합니다. origin.ci.ts는 `GITHUB_MIRROR` 시크릿을 사용해 서명과 커밋 ID를 유지한 채 GitHub main만 갱신합니다. PR에는 시크릿을 제공하지 마세요. CI의 Git 푸시 명령만 `/workspace`를 신뢰하며 전역 설정은 변경하지 않습니다. GitHub가 갈라지면 강제 푸시하지 않고 양쪽 이력을 확인합니다.

GitHub Actions에서 테스트 후 새 VERSION과 Formula 체크섬이 일치하면 Brew·APT 패키지와 Pages를 배포합니다. 릴리스 태그는 GitHub에서 생성하며 Origin으로 역동기화하지 않습니다.

## v0.19.0 Cursor Origin

macOS와 Ubuntu에서 `jisu origin setup`으로 CLI와 로그인을 준비하고 `jisu origin status`로 프로필, 서명 설정과 SSH 키 수를 확인합니다. `jisu origin --tui`에서 저장소와 PR을 조회합니다.

```bash
jisu origin repo list
jisu git remote origin example/demo  # Origin remote 이름은 origin, 기존 GitHub remote 유지
jisu git provider origin             # 이 저장소의 jisu 기본값
jisu origin mirror status
jisu origin pr list
jisu origin ci 12 --log build
```

GitHub에서 가져오는 inbound 미러는 PR과 CI를 GitHub로 연결합니다. provider 설정은 Git의 push 대상을 바꾸지 않습니다. 이 프로젝트는 반대로 Origin에서 GitHub로 배포합니다. `jisu git provider auto`로 자동 선택을 복원합니다.

## v0.18.1 GPG 키로 SSH 인증하기

`jisu setup`의 셸 설정 또는 `jisu apply` 후 새 터미널에서 `ssh-add -l`로 키를 확인합니다.
macOS 기본 소켓은 GPG 에이전트에 키가 있을 때만 교체합니다. SSH로 접속한 세션과 별도 지정한 소켓은 유지합니다.
기존 탭에서는 `source ~/.zshrc` 또는 `source ~/.bashrc`로 다시 연결합니다. [진단 방법](docs/USAGE.md#gpg-ssh)
Cursor Remote SSH에서는 `jisu apply`가 사용자 설정에 GPG 에이전트 포워딩을 추가합니다. 이미 지정한 값은 바꾸지 않습니다.

## v0.18.0 cmux와 Grok

macOS에서는 `jisu tools`로 cmux를 설치하고 AI 도구 설치에 동의하면 Grok CLI, Grok Build, Grok Bot도 준비합니다. `jisu setup`의 전체 도구 설치에서도 같은 절차가 실행됩니다. 기존 Wave 앱과 데이터는 삭제하지 않습니다. Ubuntu는 tmux·Byobu와 Grok CLI를 사용합니다.

`jisu apply`는 cmux 명령 팔레트에 Grok TUI, Grok Login, Grok Build(현재 폴더), Grok Bot을 추가합니다. cmux 안에서 `cmux reload-config`를 실행한 뒤 새 패널을 열어 확인하세요. 기존 사용자 명령 배열이 있으면 자동 변경하지 않으므로 `~/.config/devenv/cmux-commands.json`의 commands를 참고하세요.

기존 Ghostty 설정이 없으면 14pt, Option을 Alt로 사용, 붙여넣기 보호를 설정합니다. Grok 기본 설정은 `~/.grok/config.toml`의 설치 채널을 보존하고 도구 호출을 묶어 표시합니다. 사용자 설정이 있으면 그대로 두며, 변경 전 백업은 `~/.local/share/devenv/backups/cmux-*`입니다. CLI는 `grok login`, 데스크톱 앱은 각 앱에서 로그인합니다.

Starship은 날짜·요일·시각, 계정과 호스트, 경로, Git 변경, Python 환경을 표시합니다.
`~/.config/devenv/work-root`에 지정한 회사 워크스페이스와 그 하위이면 🏢 회사, 그 외에는 🏠 개인입니다. 아직 지정하지 않았으면 `~/Workspaces/<회사명>`을 회사로 봅니다. `~/Workspaces/Work`도 회사 이름으로 유효합니다.

```text
╭─ 🏠 개인 user@mac  2026-12-20 Sun 15:30:00
│  ~/project  main HEAD:GPG sign:on
╰─ ✓ exit:0 real 125ms CPU 0.04s │ proc 240/8000  CPU 113.2%  RSS 8.3GiB
❯
```

- `exit`는 직전 명령줄의 셸 종료 코드, `real`은 경과 시간입니다. 파이프라인은 한 번에 표시합니다.
- macOS zsh의 `CPU`는 셸과 종료한 자식 프로세스의 사용자·시스템 CPU 시간 증가분입니다.
  0.01초 단위 근삿값이며 백그라운드 작업이 동시에 끝나면 포함될 수 있습니다.
- `proc`은 현재 OS 계정의 프로세스 수와 이 셸의 사용자별 소프트 한도(`ulimit -Su`)입니다.
  `CPU %`는 해당 계정 프로세스의 `ps` CPU 사용률 합계로, 여러 코어를 쓰면 100%를 넘을 수 있습니다.
  `RSS`는 같은 프로세스들의 상주 메모리 합계로, 공유 메모리는 중복 집계될 수 있습니다.
- `HEAD:GPG`는 현재 커밋에 OpenPGP 서명이 있음을 나타냅니다. 서명이 없으면 `HEAD:unsigned`입니다.
  서명 검증은 `git verify-commit HEAD`로 실행합니다. `sign:on/off`는 현재 저장소의 `commit.gpgsign` 설정입니다.
  홈 저장소를 상속한 하위 디렉터리에는 `repo:~`가 표시됩니다.

셸 설정만 갱신할 때는 저장소 루트에서 아래 명령을 실행하고 새 터미널을 여세요.

```sh
cp devenv/shell/{prompt.sh,cpu.zsh,starship.toml,interactive.sh} ~/.config/devenv/
```

Ctrl-R로 명령 이력을 검색하고 z로 자주 가는 폴더로 이동합니다.
macOS zsh는 자동 제안과 구문 강조도 사용합니다.

### 기존 통합 설치기(setup-dev.sh)의 개인과 회사 계정

최초 설치 시 개인과 회사의 GitHub 로그인명, 이름, 이메일을 각각 입력합니다.
~/.config/devenv/git/ 아래 개인별 설정은 재설치 시 보존합니다.
지정한 회사 워크스페이스 아래는 회사 계정과 서명 정책을 적용하고 그 외에는 개인 계정과 GPG 서명을 사용합니다.

회사 폴더 안에서 HTTPS로 클론하세요. Git은 gitdir 조건으로 템플릿과 HTTPS 인증을,
~/.local/bin/gh는 현재 작업 경로로 계정을 선택합니다. SSH 원격, 별도 Git 디렉터리가
있는 worktree, 저장소 로컬 설정은 별도로 확인하세요. gh auth status는 전체 로그인
상태를 표시합니다. 실제 계정은 `gh api user --jq .login`으로 확인하세요.
`git lg`는 전체 그래프와 작성자·커미터·시간·부모를, `git lga`는 한 줄 요약을,
`git lgn`은 서명과 노트를, `git lgstat`은 파일별 통계를 표시합니다.

## 편집기만 설치

전제: macOS는 Homebrew와 Anaconda/Miniconda, Ubuntu는 **24.04 이상**과
Anaconda/Miniconda가 필요합니다. Git, 인터넷 연결, Ubuntu의 sudo 권한이 필요합니다.
Intel/AMD64와 ARM64를 지원합니다. AI 계정 로그인은 자동화하지 않습니다.

```sh
git clone https://github.com/archdsp/devenv.git "$HOME/devenv"
bash "$HOME/dotfiles/scripts/setup-editors.sh"
```

이미 홈 디렉터리 자체가 이 Git 저장소라면:

```sh
bash "$HOME/scripts/setup-editors.sh"
```

스크립트는 저장소 위치를 자동으로 찾습니다. 다른 폴더에 클론했을 때는 해당 폴더를
계속 유지하세요. 설정을 그 폴더로 심볼릭 링크합니다. 전체 홈 파일을 덮어쓰거나
`git reset --hard`를 실행하지 않으며, 클론 방식 설치는 **편집기만 배치**합니다.
셸/GPG/SSH/AI 개인 설정을 새 컴퓨터로 자동 복사하지 않습니다.

설치 후 새 터미널을 열거나 다음을 실행합니다. 별도 폴더 클론 사용자는 이 PATH를
자신의 `.zshrc` 또는 `.bashrc`에도 추가하세요.

```sh
export PATH="$HOME/.local/bin:$PATH"
emacs -nw
nvim
bash "$HOME/dotfiles/scripts/setup-editors.sh" --check  # 홈 저장소면 ~/scripts/...
```

설치 스크립트는 다음을 수행합니다.

1. Homebrew 또는 apt로 Emacs, 빌드 도구, ripgrep, clangd, Node 등을 설치합니다.
2. 공식 Neovim **v0.11.5** 바이너리를 운영체제/CPU별 SHA-256 검증 후 설치합니다.
3. `~/.local/share/devenv/conda-tools`에 편집기 전용 conda 환경을 생성합니다.
   **base 및 기존 프로젝트 환경에는 패키지를 설치하지 않습니다.**
4. 고정된 npm 잠금 파일로 YAML/JSON/TOML 서버를 설치합니다.
5. 고정된 Doom 커밋과 그 커밋의 모듈·패키지 핀을 설치하고 `doom sync`를 수행합니다.
6. 설정과 실행 파일을 링크합니다. 충돌하는 기존 파일/링크는
   `~/.local/share/devenv/backups/<날짜-PID>/`에 상대 경로를 유지하여 이동합니다.

재실행할 수 있습니다. 도구가 이미 준비되어 있으면 `--skip-system`으로
Homebrew/apt 단계를 생략할 수 있습니다. 중단된 설치는 같은 명령으로 다시 진행합니다.
설치 중에는 에디터를 닫아 두세요. 전원 종료로 잠금 디렉터리가 남았다면 실행 중인
설치가 없는지 확인하고 `~/.local/share/devenv/setup.lock`을 제거하세요.

## 설정 위치와 버전 관리

| 경로 | 역할 |
|---|---|
| `editors/doom/{init,config,packages}.el` | Doom 모듈, 기존 키, 언어/AI 설정 |
| `editors/nvim/init.lua` | Neovim 내장 LSP, mini.nvim 및 conform.nvim 설정 |
| `editors/versions.env` | Doom 커밋, Neovim 버전 및 체크섬 |
| `editors/environment.yml` | 편집기 전용 Python 도구의 직접 의존성 버전 |
| `editors/node/package-lock.json` | npm 직접/간접 의존성 잠금 |
| `.emacs.d/early-init.el` | 별도 Doom 런타임을 초기 단계에서 불러오는 진입점 |
| `editors/legacy/` | 전환 전 순정 Emacs 설정 원본 |
| `~/.local/share/devenv/doom` | Git에서 제외되는 실제 Doom 런타임/패키지 |
| `~/.config/doom`, `~/.config/nvim` | Doom은 저장소, Neovim은 `~/.config.d/nvim`으로 연결 |
| `~/.local/bin` | nvim, doom, 언어 서버 실행 링크; Python 실행 파일은 넣지 않음 |

Doom/Neovim 및 npm은 버전을 고정합니다. OS 패키지, conda의 간접 의존성,
Python 휠의 플랫폼 차이까지 동일한 바이너리로 고정하는 것은 아닙니다.
MELPA 아카이브 갱신은 시작 경로에서 제거했지만 최초 설치에는 GitHub 등의 접속이 필요합니다.

`doom upgrade`는 검증된 핀을 벗어날 수 있으므로 일상적으로 실행하지 마세요.
업데이트는 버전 파일/잠금 파일을 수정하고 두 OS에서 검증하는 별도 작업으로 진행합니다.
개인 설정만 바꾸면 `doom sync`; 모듈/패키지 핀을 바꾸면 설치 스크립트를 재실행합니다.

## Emacs — 기존 키 유지

Evil과 Doom 기본 키바인딩 모듈을 켜지 않습니다. 기존 키는 편집 버퍼에서 우선합니다.
미니버퍼와 터미널/REPL은 각 모드의 입력을 보존합니다.

| 키 | 기능 |
|---|---|
| `F10`, `F12` | 함수 설명, 키 설명 |
| `M-9`, `M-0` | 위아래 분할, 좌우 분할 |
| `M-p` | 현재 창 닫기 |
| `M-_`, `M-+` | 창 너비 줄이기/늘리기 |
| `M--`, `M-=` | 창 높이 줄이기/늘리기 |
| `C-c` + 방향키 | 창 이동 |
| `C-s`, `C-x b`, `M-g g` | 버퍼 검색, 버퍼 선택, 줄 이동 |
| `C-c s`, `C-c b`, `C-c f` | 프로젝트 검색, 버퍼 선택, 파일 검색 |
| `C-c p` | 기존 Projectile 명령 접두어 |
| `C-x g` | Magit |
| `C-c a a`, `C-c a s` | gptel 대화, 선택 내용 전송 |
| `C-c a t`, `C-c a y`, `C-c a n` | 현재 버퍼 AI 완성 켜기/끄기, 수락, 취소. 활성화하면 입력 후 커서 앞 최대 1,200자를 gptel로 전송 |
| `C-c a c`, `C-c a i` | Codex, Aider 터미널 |
| `C-c a l`, `C-c c c` | Claude Code 터미널 |
| `C-c e` | 현재 프로젝트의 conda 환경 디렉터리 선택 |

`C-c c` 접두어는 유지하지만 기존 claude-code.el 전용 하위 명령 전체를 복제하지는
않습니다. 이제 `C-c c c`가 CLI를 실행합니다. Copilot은 설치/활성화하지 않으며,
기존 선택적 Copilot TAB 바인딩 대신 Corfu 완성을 사용합니다.

macOS GUI에서는 Option=Meta, Command=Super로 설정합니다. 터미널에서는
Option/Alt를 Meta로 보내도록 터미널 설정이 필요합니다. OS가 가로채는 F키는
Fn 조합 또는 시스템 기능 키 설정을 확인하세요.

기존 셸의 `emacs`/`e` 별칭은 터미널 모드를 유지합니다. GUI 지원 Emacs 빌드를
사용한다면 `command emacs`로 별칭을 우회할 수 있습니다. 기본 Homebrew Emacs가
GUI/네이티브 컴파일을 제공한다고 가정하지 않습니다.

## 언어 서버 / Anaconda

- C/C++: clangd, 백그라운드 인덱싱 작업 수 2개. Python: basedpyright.
- Emacs에서 C/C++·Python LSP는 자동 시작합니다. CMake/YAML/JSON/TOML은
  로컬 파일에서 서버가 설치되어 있으면 자동 시작합니다. Corfu는 두 글자부터 후보를 표시합니다.
- Neovim은 해당 파일을 열 때 설치된 언어 서버를 자동 시작합니다.
- Markdown은 기본 편집/문법 강조, Make는 편집과 `M-x compile` / `:make`를 사용합니다.
- Ruff는 설치하지만 별도 LSP로 중복 실행하지 않습니다. 원하는 프로젝트 환경에서
  `ruff check .`, `ruff format .`을 명시적으로 실행하세요.

프로젝트 환경을 활성화한 **새 에디터 프로세스**로 시작하는 것이 기본입니다.

```sh
conda activate my-project
cd /path/to/project
emacs -nw  # 또는 nvim
```

GUI 또는 기존 세션에서는 Emacs `C-c e`로 conda 환경 디렉터리를 선택하고,
Neovim에서는 `:CondaEnv /path/to/anaconda3/envs/my-project`를 실행하세요.
이 선택은 세션 내 프로젝트별 설정입니다. 재시작 후에는 다시 선택하거나 위처럼
활성화한 셸에서 시작하세요. Neovim의 CondaEnv는 분석기 Python만 바꾸므로
`:terminal`에서 실행/테스트할 때는 해당 터미널에서도 `conda activate`가 필요합니다.
기존 Python REPL은 두 에디터 모두 환경 변경 후 재시작하세요.

Emacs 데몬은 처음 시작한 환경을 유지합니다. 환경을 바꾼 셸에서 `emacsclient`를
열어도 자동으로 바뀌지 않습니다. 여러 프로젝트는 각각 환경을 선택하세요.

CMake 프로젝트는 사용하는 프리셋/크로스 툴체인을 유지하면서 다음 옵션을 추가합니다.

```sh
cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
```

clangd가 build의 DB를 못 찾으면 프로젝트 `.clangd`에 아래 설정을 추가합니다.

```yaml
CompileFlags:
  CompilationDatabase: build
```

Make 기반은 Bear 등으로 compile_commands.json을 생성할 수 있습니다.
임베디드 타깃의 include, define, sysroot, target이 DB에 반영되어야 하며,
필요한 `--query-driver`는 신뢰하는 크로스 컴파일러의 경로만 지정하세요.
홈 자체가 Git 저장소이므로 홈 전체를 LSP 프로젝트로 인덱싱하지 않도록 설정합니다.
개발 프로젝트에는 자체 Git 저장소나 CMakeLists.txt/pyproject.toml을 두세요.

## Neovim 키

`jisu nvim`은 Emacs나 기본 편집기 선택을 바꾸지 않고 Neovim만 설치합니다. 소스에서는 `./bin/jisu nvim`을 실행하세요. conda가 필요합니다. `jisu setup`에서도 nvim과 설치를 선택할 수 있습니다. 초기 설치 시 Rust로 Makefile 서버를 빌드합니다. 기존 설정은 `~/.local/share/devenv/backups/`에 백업합니다.

Python은 basedpyright, C/C++은 clangd, Shell은 bash-language-server와 ShellCheck, Make는 makefile-lsp, CMake는 cmake-language-server를 사용합니다. CMake 프로젝트에서는 `cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`으로 컴파일 정보를 생성하세요. Makefile의 레시피 탭은 유지합니다.

`codex login`으로 ChatGPT 계정에 로그인한 뒤 `:ChatGPT`로 Codex 터미널을 엽니다. 코드 자동 전송이나 AI 인라인 완성이 아닙니다.

Vim 기본 편집은 유지합니다. 리더 키는 Space입니다.

| 키 / 명령 | 기능 |
|---|---|
| `M-9`, `M-0`, `M-p`, `C-c` + 방향키 | Emacs와 유사한 창 조작 (Normal 모드) |
| `Space w`, `Space b`, `Space e` | 저장, 버퍼 선택, 파일 탐색 |
| `Space s` 또는 `:Search 검색어` | ripgrep 검색 → quickfix |
| `gd`, `gr`, `K` | 정의, 참조, 설명 (LSP 연결 시) |
| `Space rn`, `Space ca`, `Space d` | 이름 변경, 코드 액션, 진단 |
| `Ctrl-x Ctrl-o` | 수동 완성; 입력 시 mini.completion이 후보 표시 |
| `Space pf`, `Space pg` | 파일 검색, 본문 검색 |
| `Space cf` | 수동 포맷 (Ruff, clang-format, shfmt 또는 지원 LSP) |
| `Space ds`, `Space dl`, `gi` | 문서 심볼, 진단 목록, 구현 이동 |
| `Ctrl-n / Ctrl-p`, `Ctrl-y` | 완성 후보 이동, 확정 |
| `Space ac`, `Space al`, `Space ai` | Codex, Claude Code, Aider |
| 터미널에서 `Esc Esc` | 터미널 입력에서 Normal 모드로 이동 |

## AI 도구

Claude Code/Codex/Aider는 실행 파일이 PATH에 있을 때 동작합니다.
설치 스크립트가 계정 로그인이나 API 키를 변경하지 않습니다.
CLI는 프로젝트 루트에서 실행하며 Emacs는 같은 프로젝트의 실행 중 세션을 재사용합니다.
Neovim은 호출마다 새 터미널을 엽니다. 두 편집기 모두 저장되지 않은 버퍼/선택 영역을
기본으로 자동 전송하지 않습니다. Doom AI 완성은 명시적으로 켠 버퍼에서만 작동합니다.

Ubuntu 추가 패키지에서 Byobu를 선택하면 tmux 기반으로 설정됩니다. `Ctrl-]` 다음
`c`는 새 창, `v/s`는 좌우/상하 분할입니다. Ubuntu GNOME 전체 설치에서 키보드 설정을
승인하면 Caps Lock을 끄고 오른쪽 Alt를 한영 키로 사용합니다.

- Claude Code: <https://code.claude.com/docs/en/overview>
- Codex CLI: <https://developers.openai.com/codex/cli/>
- gptel: `M-x gptel-menu`에서 모델/백엔드를 선택합니다.
  인증은 gptel 문서에 따라 auth-source 등 로컬 비밀 저장소에 설정하세요.
  ChatGPT 로그인과 API 인증은 별개입니다. 키를 Git에 기록하지 마세요.

## 검증 / 문제 해결 / 복구

```sh
bash scripts/setup-editors.sh --check
bash tests/dev-check.sh  # 전체 설치 후
doom doctor
```

`doom doctor`의 선택 기능 경고와 실제 시작 오류는 구분하세요.
Emacs에서 F12를 누르고 원하는 키를 입력하면 실제 바인딩을 확인할 수 있습니다.
전체 기존 테스트는 conda 환경을 활성화한 뒤 `bash tests/run-tests.sh`로 실행합니다.

느림을 비교할 때 `command emacs -Q`와 평소 실행을 비교하세요.
`M-x emacs-init-time`은 초기화 시간이며 LSP 준비 시간이나 GUI 전체 응답 시간을
뜻하지 않습니다. 설치/컴파일 직후와 캐시가 준비된 다음 실행도 구분해야 합니다.

설정을 복구하려면 실행 중인 에디터를 닫고 백업 폴더에서 해당 파일만 원래 위치로
되돌리세요. 기존 순정 Emacs로 돌아가려면 현재 `.emacs.d/early-init.el`을 별도
이름으로 보존해 비활성화한 다음 `editors/legacy/dot-emacs.el`을 `~/.emacs`로,
나머지 legacy 두 파일을 `~/.emacs.d/`에 복사합니다. 기존 elpa 디렉터리는 삭제하지 않습니다.

## 기존 셸 / Git / GPG 설정

홈 저장소 사용자는 기존 도우미를 필요에 따라 실행할 수 있습니다.
편집기 설치와 별개이며 SSH/GPG/Touch ID를 자동 변경하지 않습니다.

```sh
source ~/.config/bash/bash_functions
set_packages
gpg_set_pinentry
set_git
# macOS에서 Touch ID를 설정하려는 경우에만:
set_touchid
```

- zsh: `.zshrc` → `.config/zsh/{config,variables,functions,aliases}`
- bash: `.config/bash/` 아래 설정, 로그인 환경은 `.bash_profile`
- 비밀값: 미추적 `~/.config/zsh/secrets`, API 키/토큰은 커밋하지 않음
- Git: `.gitconfig`, `.gitmessage`, `.git-templates/`
- Claude: `.claude/CLAUDE.md`, `.claude/commands/COMMIT.md`
- Codex: `.codex/AGENTS.md`; 개인 AI 설정 파일은 변경 전 비밀값을 확인

### 터미널 설정 관리

- macOS는 `devenv/Brewfile`, Ubuntu 24.04 이상은 `devenv/ubuntu.list`를 사용한다.
  Ubuntu의 `?` 항목은 apt 후보가 없으면 설치된 Linuxbrew로 보완하며, 둘 다 없으면 설치 명령을 출력한다.
- 회사 작업 경로의 상위 폴더는 `~/Workspaces`이며 `~/.config/devenv/work-root`에 그 절대 물리 경로를 저장하고
  `bash scripts/setup-git.sh`를 실행한다. 회사 기능은 `~/Workspaces/<회사명>`에서만 동작한다.
  SSH 설정과 작업 계정, 실제 경로는 저장소에 추가하지 않는다.
- Zsh와 Bash 4 이상은 Atuin을 자동 동기화 없이 사용한다. 기존 Ctrl+R은 유지하고
  `ah`로 기록을 검색한다. Bash 3.2는 기본 기록을 사용한다. 신뢰하는 프로젝트에서만
  `.envrc`를 검토하고 `direnv allow`를 실행한다. 0.2.1부터 `jisu setup`은 홈의
  미승인 `~/.envrc` 차단 안내만 숨긴다. 기존 사용자는 `jisu apply` 후 새 셸을 연다.
- Ctrl+X Ctrl+E는 Emacs 편집, tmux 접두 키 다음 E는 현재 경로에서 Emacs 열기다.
- `bash scripts/terminal.sh apply`는 관리하는 셸·Atuin·Git 공통 설정을 먼저 백업한다.
  `backup`은 백업 ID를 출력하고 `restore 백업ID`는 복구 전에도 백업한다.
  `check`로 설치본을 검사한다. 백업은 `~/.local/share/devenv/terminal`에만 저장하며
  SSH, 개인키, 셸 기록과 개인 계정 설정은 포함하지 않는다.
