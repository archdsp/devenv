---
permalink: /docs/usage.html
---

# jisu 사용 안내

`jisu nvim`으로 Neovim과 언어 서버를 설치합니다. `:CondaEnv /path/to/env`는 현재 프로젝트의 분석용 Python을 선택합니다. `:ChatGPT`는 별도 로그인한 Codex CLI를 실행합니다.

`jisu --tui` → `nvim` 또는 `jisu nvim config`에서 설정합니다. ↑↓ 이동, Space 또는 ←→ 값 변경, r 선택 항목 초기화, s 저장 후 종료, q/Esc 취소. 새 Neovim 세션부터 적용됩니다. 기존 설치라면 먼저 `jisu nvim`으로 설정을 갱신하세요.

`~/.config.d/nvim/jisu.conf`에는 설명과 허용값이 주석으로 들어갑니다. 예를 들어 `# tabstop=4`를 `tabstop=2`로 바꾸면 탭 너비가 2칸입니다. 들여쓰기 폭은 `shiftwidth`로 별도 지정합니다. 재설치해도 이 파일은 유지됩니다. Neovim 전체 내장 옵션은 `:options`, 개별 설명은 `:help 'tabstop'`에서 확인하세요.

`jisu mcp --help`로 [원격 MCP 관리](./#mcp)를 확인하세요. `jisu mcp list`는 앱의 실시간 연결 상태가 아니라 저장된 서버 목록입니다.

Doom: LSP 후보와 별도로 `C-c a t`로 버퍼별 gptel 자동 전송을 승인하고 `C-c a y/n`으로 제안을 수락/취소합니다.
Ubuntu: Byobu에서 기능키 대신 `Ctrl-]` 다음 `c`로 새 창을 엽니다. GNOME 한영 키 설정은 전체 설치에서 선택하며 기존 설정은 `~/.local/share/devenv/keyboard.*`에 보관합니다.

다른 프로젝트로 이동한 뒤 `jisu env`로 커밋 계정과 원격을 확인하세요. 추적 대상이 없어도 등록된 원격은 표시됩니다.

<a id="gpg-ssh"></a>
## v0.19.6 사용자 설치 업그레이드와 SSH 전환

`~/.local` 설치본은 `jisu upgrade`로 sudo 없이 갱신합니다. 이미 열린 셸은 `hash -r` 하거나 새 터미널을 여세요.

## v0.19.5 회사 경로 GitHub SSH

회사 워크스페이스에서 `ssh -T git@github.com`은 회사 GPG 인증 키로 붙습니다. 그 밖에서는 개인 키를 씁니다. 이미 열린 셸은 `hash -r` 후 다시 실행하거나 새 터미널을 여세요.

## v0.19.4 GPG 키 파일과 bash 프롬프트

`jisu setup`에서 개인·회사 GPG는 지문 또는 미리 받아 둔 키 파일 경로를 넣습니다. `jisu apply`는 Starship이 없으면 `~/.local/bin/starship`에 설치합니다. 설치 로그는 백업 ID 출력과 섞이지 않습니다. 스크립트에서 `jisu apply` 결과는 백업 ID입니다. 회사 워크스페이스에서 `ssh -T git@github.com`은 회사 GPG 인증 키로 붙습니다.

## v0.19.3 회사 워크스페이스 지정

`jisu setup`에서 회사 워크스페이스 디렉터리를 지정합니다. 홈에서도 `work`를 선택할 수 있습니다. 지정한 경로에 회사 Git·GitHub·GPG 서명을 적용합니다. `work-root` 앞뒤 공백은 무시합니다. 개인·회사 GPG는 지문 대신 미리 받아 둔 키 파일 경로를 넣으면 가져와서 서명에 연결합니다. `jisu apply`는 Starship이 없으면 `~/.local/bin/starship`에 설치합니다. macOS GPG는 Touch ID pinentry를 사용합니다.

## v0.19.2 Cursor Remote SSH GPG 포워딩

`jisu setup` 또는 `jisu apply`는 Cursor 사용자 설정에 `remote.SSH.enableGPGAgentForwarding`을 추가합니다. 이미 지정한 값은 바꾸지 않습니다. Cursor 설정 폴더가 없으면 건너뜁니다.

## v0.19.1 Origin 원본과 공개 배포

이 프로젝트는 Origin main에 푸시합니다. origin.ci.ts는 `GITHUB_MIRROR` 시크릿을 사용해 서명과 커밋 ID를 유지한 채 GitHub main만 갱신합니다. PR에는 시크릿을 제공하지 마세요. CI의 Git 푸시 명령만 `/workspace`를 신뢰하며 전역 설정은 변경하지 않습니다. GitHub가 갈라지면 강제 푸시하지 않고 양쪽 이력을 확인합니다.

GitHub Actions에서 테스트 후 새 VERSION과 Formula 체크섬이 일치하면 Brew·APT 패키지와 Pages를 배포합니다. 릴리스 태그는 GitHub에서 생성하며 Origin으로 역동기화하지 않습니다.

## v0.19.0 Cursor Origin

macOS와 Ubuntu에서 `jisu origin setup`으로 CLI와 로그인을 준비하고 `jisu origin status`로 프로필, 서명 설정과 SSH 키 수를 확인합니다. 로그인 여부와 관계없이 현재 저장소에 Origin Git helper를 로컬로 설정합니다. `jisu origin --tui`에서 저장소와 PR을 조회합니다.

```bash
jisu origin repo list
jisu git remote origin example/demo  # Origin remote 이름은 origin, 기존 GitHub remote 유지
jisu git provider origin             # 이 저장소의 jisu 기본값
jisu origin mirror status
jisu origin pr list
jisu origin ci 12 --log build
```

GitHub에서 가져오는 inbound 미러는 PR과 CI를 GitHub로 연결합니다. provider 설정은 Git의 push 대상을 바꾸지 않습니다. 이 프로젝트는 반대로 Origin에서 GitHub로 배포합니다. `jisu git provider auto`로 자동 선택을 복원합니다.

회사 경로는 지정한 회사 워크스페이스와 그 하위입니다. 지정 전에는 `~/Workspaces/<회사명>`과 그 하위입니다. `mcp-work-root`도 그 범위 밖을 가리킬 수 없습니다. 회사에서 Origin은 JISU_ORIGIN_WORK_API_KEY, GitHub 작업은 JISU_GITHUB_WORK_TOKEN이 필요합니다. 개인 프로필은 기존 로그인 또는 JISU_ORIGIN_PERSONAL_API_KEY, JISU_GITHUB_PERSONAL_TOKEN을 사용합니다. 비밀값은 저장소에 기록하지 마세요.

`jisu origin clone example/demo`는 새 복제본을 만듭니다. `jisu origin mirror create example/demo --confirm`은 지정한 GitHub 저장소를 원본으로 Origin inbound 미러를 만듭니다. 홈 Setup은 미러 상태를 확인한 뒤 사용자가 승인해도 그 명령을 실행하지 않고, inbound GitHub → Origin 방향이 홈 devenv와 맞지 않다고 알립니다. 이 프로젝트는 Origin `dsparch/devenv`에서 GitHub `archdsp/devenv`로 공개 배포합니다. 미러 방향을 먼저 확인한 후 `jisu origin mirror sync main --confirm`으로 동기화하세요.

## v0.18.1 SSH 인증 진단

`jisu setup` 또는 `jisu apply`는 GPG 설정 디렉터리(기본 `~/.gnupg`)의
`gpg-agent.conf`에 SSH 지원 설정이 없으면 `enable-ssh-support`를 추가합니다.
심볼릭 링크와 명시적인 비활성화 설정은 덮어쓰지 않습니다. 키 자체를 복사하지 않습니다.

```sh
echo "$SSH_AUTH_SOCK"
ssh-add -l
SSH_AUTH_SOCK="$(gpgconf --list-dirs agent-ssh-socket)" ssh-add -l
ssh -T git@github.com
```

두 키 목록이 다르면 로컬 셸에서 `source ~/.zshrc` 또는 `source ~/.bashrc`로 다시 불러오세요.
GitHub의 인증 성공 인사와 계정명을 확인하세요. 회사 워크스페이스에서는 회사 GitHub 계정 이름이 나와야 합니다. 일반 SSH 원격 포워딩은 별도입니다.
Cursor Remote SSH에서는 `jisu setup` 또는 `jisu apply`가 사용자 설정에 `remote.SSH.enableGPGAgentForwarding`을 추가합니다. 이미 지정한 값은 바꾸지 않습니다.

## v0.18.0 cmux와 Grok

macOS에서는 `jisu tools`로 cmux를 설치하고 AI 도구 설치에 동의하면 Grok CLI, Grok Build, Grok Bot도 준비합니다. `jisu setup`의 전체 도구 설치에서도 같은 절차가 실행됩니다. 기존 Wave 앱과 데이터는 삭제하지 않습니다. Ubuntu는 tmux·Byobu와 Grok CLI를 사용합니다.

`jisu apply`는 cmux 명령 팔레트에 Grok TUI, Grok Login, Grok Build(현재 폴더), Grok Bot을 추가합니다. cmux 안에서 `cmux reload-config`를 실행한 뒤 새 패널을 열어 확인하세요. 기존 사용자 명령 배열이 있으면 자동 변경하지 않으므로 `~/.config/devenv/cmux-commands.json`의 commands를 참고하세요.

기존 Ghostty 설정이 없으면 14pt, Option을 Alt로 사용, 붙여넣기 보호를 설정합니다. Grok 기본 설정은 `~/.grok/config.toml`의 설치 채널을 보존하고 도구 호출을 묶어 표시합니다. 사용자 설정이 있으면 그대로 두며, 변경 전 백업은 `~/.local/share/devenv/backups/cmux-*`입니다. CLI는 `grok login`, 데스크톱 앱은 각 앱에서 로그인합니다.

## 홈 저장소의 로컬 설정

macOS와 Ubuntu에서 홈 자체가 일반 Git 저장소일 때 `jisu setup` 저장 또는 `jisu apply`로 적용합니다. 다른 프로젝트나 기존 사용자 필터는 변경하지 않습니다. 미추적 `WIP.md`, `.agents/skills/`, 개인 Git 설정 경로를 제외하며 이미 추적하는 작업 기록·스킬은 유지합니다.

새 필터는 추적 중인 `.claude/settings.json`, `.codex/config.toml`, `.gitconfig` 전체를 로컬 전용으로 처리합니다. 공통 설정 변경도 스테이징되지 않습니다. 앱은 원래 파일을 읽고 Git은 기존 인덱스 내용을 유지합니다. 개인 설정 변경 후 브랜치를 전환하기 전 `jisu apply`로 `.git/jisu-home/`의 복사본을 갱신하세요. 이미 스테이징한 내용과 과거 이력은 제거하지 않습니다.

## v0.19.6 빠른 관리

`jisu upgrade`로 패키지를 갱신하세요. 0.15.x에서 처음 갱신할 때는 `jisu update`를 사용하세요. 기존 스크립트에서도 `update`가 계속 동작합니다. `~/.local`에 설치한 경우에는 sudo 없이 최신 릴리스로 갱신합니다.

`jisu nvim -h`에서 설치 경로를 확인하고, `nvim`으로 프로젝트 파일을 연 후 `:checkhealth vim.lsp`로 연결을 점검합니다.

`jisu mcp setup`에서 서버를 선택한 뒤 `sync`로 등록하고 앱별로 인증합니다. `jisu mcp launch APP`으로 현재 경로에 맞게 실행하세요. `status`는 등록 이력, `doctor`는 로컬 진단입니다. Cursor의 `logout`은 등록 제거이며 ChatGPT 연결 해제는 수동입니다.

`jisu env -h`로 사용법을 확인합니다. 저장소 밖에서도 작성자·커미터를 확인할 수 있습니다.

`JISU_ART=0 jisu -h`로 그림 없이 전체 Usage를, `jisu mcp login -h`로 `Usage  jisu mcp login NAME APP`을 확인합니다. `NO_COLOR=1`은 꼬부기를 흑백으로 표시합니다.

`jisu mcp login NAME APP`에서 APP은 `cursor`, `claude`, `chatgpt` 중 하나입니다. 로그인 승인과 로그아웃은 해당 앱에서 관리합니다.

`jisu apply`는 [홈 AI 지침](./#agent-rules)을 참조하도록 설정합니다. ChatGPT는 생성된 지침을 수동으로 등록합니다.

`jgit graph`의 연결선은 병합과 분기를 나타냅니다. 대상 커밋에서 Ctrl-T → Enter → `rebase`로 실행합니다. 충돌은 Ctrl-B로 다시 열 수 있고, 완료 후 새 변경이 없다면 Ctrl-U → `undo`로 복원합니다. 로컬 백업은 원격에 업로드되지 않습니다.

`jgit graph`는 HEAD·LOCAL·REMOTE·REMOTE HEAD를 구분합니다. Ctrl-R로 분기 모양을, Ctrl-N으로 전후 번호를 비교하세요. 새 번호의 ′는 실제 해시가 아닌 예상 위치입니다.

프롬프트에서 `rlimits.bundle` 경고가 반복되면 업데이트 후 `source ~/.config/devenv/prompt.sh`로 현재 창에 새 함수를 적용합니다. 프로세스 수와 CPU·메모리 표시는 그대로입니다.

`jgit graph`에서 Enter로 선택 커밋의 상세 창을 열고 Esc로 닫습니다. Ctrl-E는 HEAD 메시지, Ctrl-P는 체리픽, Ctrl-R은 rebase 예시입니다. [작업 전 주의사항](https://archdsp.github.io/devenv/docs/#graph)을 확인하세요. TUI의 cat에서는 Markdown 표를 읽을 수 있습니다.

`jisu --tui`에서 메뉴를 이동하며 상세 설명을 확인하세요. Ctrl-/는 설명 표시 전환, PgUp·PgDn은 본문 이동입니다. 번호 메뉴는 `?번호`로 상세 설명을 확인하고 번호만 입력하면 실행합니다.

macOS 기본 Bash 3.2에서도 자동완성을 사용할 수 있습니다. 직접 활성화하려면 `eval "$(jisu completion bash)"`로 등록한 뒤 `jisu gpg` 다음에 공백과 Tab을 입력하세요.

`jisu upgrade` 후 `jisu version`의 출력은 `jisu 0.19.6`입니다. 새 버전은 macOS·Ubuntu 테스트와 패키지 검증을 거쳐 공개되며 설치 검사가 끝나면 매뉴얼도 갱신됩니다.

- `jisu --help`, `jisu log -h`, `man jisu`로 사용법을 확인합니다. Zsh와 Bash에서 하위 명령을 Tab으로 탐색합니다.
- `jisu log`는 커밋을 한 줄씩 보여줍니다. Enter로 메시지 상세 창을 열고 Esc로 닫습니다.
- `jisu issue`는 설정한 편집기에서 작성합니다. Ctrl-E로 다시 편집하고 Esc로 취소하세요.
- `jcat README.md`는 한글 표와 단계별 제목을 표시합니다. `jisu security`에서 권한 오류가 표시되면 검사하지 못한 경로가 남아 있습니다.

- `jisu --tui` → backup에서 로컬, 지정 폴더, 개인 비공개 GitHub 저장소를 선택합니다. 폴더는 평문입니다.
- `jisu backup --repo OWNER/NAME`은 GPG 암호를 받아 암호화한 파일만 기본 브랜치에 올립니다. [복원 안내](https://archdsp.github.io/devenv/docs/#backup)

- `jisu gpg github --tui`에서 계정 → SSH 또는 GPG → 키 → 작업을 선택합니다. 교체 중 삭제를 취소하면 두 키가 남습니다. 원격 인증 수단을 먼저 확인하세요.
- `jisu alias suyeon`으로 별칭을 변경한 뒤 `scat README.md`로 헤더를 확인합니다. 파이프와 파일 출력은 원문입니다.
- 관리 셸에서 `jisu upgrade`는 변경되지 않은 배포 셸 파일을 백업한 뒤 갱신합니다. 사용자 수정본은 유지됩니다.

- `jisu gpg list`는 로컬 비밀 키의 지문과 공개 ID만 보여 줍니다. `jisu gpg edit`은 인증 키의 기본 이름과 이메일을 바꾸고 이전 ID를 보존합니다.
- `jisu gpg --tui`에서 계정과 등록 대상을 확인하세요. 등록 전 취소하면 GitHub에는 아무것도 쓰지 않습니다. 이미 등록된 GPG 키의 ID는 갱신되지 않습니다.

- `jisu setup`에서 GPG 키가 없으면 생성 도우미를 선택하세요. 나중에 `jisu gpg`로 다시 열어 번호로 인증 키를 고르거나 n으로 새로 만듭니다.
- SSH 공개키만 자동 복사합니다. 회사 계정 등록 전 [기본 키의 공개 ID와 GitHub 로그인 확인](https://archdsp.github.io/devenv/docs/#gpg)이 필요합니다.

- `jisu --tui`에서 방향키와 Enter로 프로그램 관리를 엽니다. `jisu packages`로 바로 시작할 수도 있습니다.
- 설치 또는 삭제 → Space로 체크·해제 → Enter로 목록 검토 → y로 실행합니다. q로 취소합니다. APT의 의존성 변경도 확인하세요.
- 기존 사용자는 `jisu setup`에서 한 항목씩 수정합니다. Git 입력에서 Enter는 기존 값을 유지합니다. 전체 설정은 `jisu setup --full`입니다.
- 14일마다 첫 대화형 사용 때 새 버전이 있으면 권장 안내만 표시합니다. `export JISU_UPDATE_CHECK=0`으로 끌 수 있습니다.

## cha suyeon으로 시작하기

1. `jisu setup`에서 개인 Git 이름으로 `cha suyeon`을 입력합니다. 명령어 추천은 마지막 단어인 `suyeon`입니다. Enter로 수락하거나 `-`로 건너뜁니다.
2. `jisu setup`에서 회사 워크스페이스 디렉터리를 지정하면 회사 폴더, 이름, 이메일, GitHub 로그인, GPG 지문을 받습니다. 홈에서도 지정할 수 있습니다. 회사 키에서 Enter는 기존 설정을 유지하며 신규 프로필은 자동 서명을 끕니다. 지문을 넣으면 서명을 켜고 GitHub 공개키 등록을 묻습니다. 기존 자동 서명을 끄려면 `-`를 입력합니다. 홈 Setup은 GitHub와 Origin 로그인, remote, 미러 상태를 함께 준비합니다. 홈 remote가 없으면 Origin `dsparch/devenv`, GitHub `archdsp/devenv`를 추가합니다. 미러 생성 명령은 승인 뒤에도 실행하지 않습니다.
3. 새 셸에서 `suyeon --tui`, `suyeon-status`, `scat README.md`를 실행합니다. 원래 명령도 유지됩니다.
4. TUI의 디스크·RAM 막대와 도구 20개의 체크 상태를 확인하세요. macOS RAM은 추정값이며 체크는 PATH에서 실행 파일을 찾았다는 뜻입니다.
5. `history 20`은 최근 명령과 로컬 날짜·시각·셸 사용자를 표시합니다. Atuin이 비활성화된 셸은 사용자 대신 `?`를 표시합니다. 셸 기본 기록은 `builtin history`입니다.

GitHub 인증과 Git 작성자 정보는 별개입니다. 개인·회사 저장소에서 각각 `git config --show-origin --get user.email`로 검증하세요.

[검색 가능한 전체 매뉴얼](https://archdsp.github.io/devenv/docs/) · [초기 설정](https://archdsp.github.io/devenv/docs/#setup) · [백업과 복원](https://archdsp.github.io/devenv/docs/#backup)

처음 설치하는 경우 `jisu version` → `jisu setup` → 새 셸 → `jisu doctor` 순서로 진행합니다.
이미 설정한 컴퓨터에서 상태만 확인하려면 `jisu-status`를 실행하세요. 다시 설치할 필요가 없습니다.

설치 후 `jisu version`과 `jisu-status`로 버전과 명령 연결을 확인하세요.
0.2.1부터 홈의 미승인 `~/.envrc`는 실행하지 않고 반복되는 차단 안내만 숨깁니다.
프로젝트별 경고와 실행 오류는 유지됩니다. 직접 `direnv status`로 승인 상태를 확인할 수 있습니다.

## 시작

[설치 절차](https://archdsp.github.io/devenv/docs/#install)에서 운영체제를 선택한 뒤 일반 사용자로 `jisu setup`을 실행하세요.
Git 이름과 이메일은 로컬에 저장됩니다. GPG 지문과 GitHub 로그인은 선택 사항입니다.
시스템 도구 설치를 선택하면 Python, GCC/G++, Clang, Make, CMake, Bash와 Zsh를
Homebrew 또는 Ubuntu 저장소에서 갱신합니다. 운영체제에 따라 최신 upstream 버전과 다를 수 있습니다.
macOS의 기본 컴파일러와 셸은 교체하지 않습니다. 기존 conda 환경은 보존하며 새 Anaconda
설치 프로그램은 공식 아카이브의 SHA256을 확인합니다. 설치 시 라이선스를 검토하세요.

AI 설치는 기본 예(Y)입니다. macOS에서는 ChatGPT·Claude·Cursor·Grok Bot·Grok Build 앱과
Codex·Claude Code·Cursor CLI·Origin·Grok TUI를 사용합니다. Intel Mac의 ChatGPT는 웹을 사용하세요.
Ubuntu 데스크톱에서는 ChatGPT·Claude 웹 바로가기와 Grok Build·Grok Bot 앱을 사용합니다.
로그인은 서비스별로 직접 합니다. 서버에서는 GUI를 건너뜁니다.

## 읽기와 관리

- `jisu --tui`는 번호로 선택하며 0으로 종료합니다. `jisu status`와 `jisu-status`는 같습니다.
- `jcat .bashrc settings.json`은 bat/batcat으로 Markdown, JSON, YAML, TOML, 소스와 설정을 강조합니다.
  미설치 시 cat으로 표시합니다. 출력에 비밀값이 포함될 수 있습니다.
- `jisu alias suyeon` 후 `suyeon status`, `scat README.md`를 사용합니다. PATH에 ~/.local/bin이 필요합니다.
  `jisu alias --remove`로 해제합니다. 기존 명령이나 파일과 충돌하면 중단합니다.
- `jisu storage ~/Downloads`로 큰 폴더를 찾습니다. `jisu repo .`는 Git 객체 사용량과 병합 브랜치를 보여주고
  확인 후 객체 정리를 수행합니다. 작업 파일을 지우지 않습니다.
- `jisu clean`은 패키지·conda 캐시, `jisu dns`는 DNS 캐시를 처리합니다. `apps`는 설치된 패키지를
  선택해 제거합니다. macOS에서는 Homebrew Cask만 직접 제거합니다.
- `jisu security`는 TouchEn, CrossEX, KeySharp, AhnLab, VeraPort 등 이름으로 후보를 찾습니다.
  검색 결과만으로 제품을 확정하지 마세요. 패키지 관리자 밖에서 설치한 제품은 공식 제거기를 사용합니다.
  전역 백그라운드 항목 초기화나 임의 경로 삭제는 하지 않습니다.
- `jisu hostname`은 새 이름을 확인한 뒤 적용합니다. `jisu touchid`는 macOS 로컬 sudo용입니다.
  필수 암호 인증보다 먼저 지문 인증이 실행되는지 검사합니다. 기존 사용자 인증 규칙이 있으면 자동 수정을 중단합니다.
  Mac 터미널에서 설정 후 `sudo -k && sudo -v`로 확인하세요. SSH·원격 세션은 Touch ID 대상이 아닙니다.

## 협업

`jisu issue`는 제목과 본문을 확인한 후 공개 저장소에 등록합니다. gh 인증이 필요합니다.
로그, 회사명, 비밀번호, 내부 주소를 포함하지 마세요.

`jisu deps`는 codex, claude, agent 중 하나를 선택해 macOS launchd 또는 Ubuntu cron에
월요일 오전 10시 작업을 등록합니다. npm, git, gh, AI CLI 로그인, GPG 서명, 푸시 권한이 필요합니다.
공개 저장소를 임시로 복제해 편집기 npm 도구 버전을 갱신하고, 변경 검토를 선택한 AI에 요청합니다.
AI 결과는 공개 초안 PR 본문에 사용됩니다. 외부 사용자는 포크가 생성될 수 있습니다. 자동 병합은 하지 않습니다.
수동 실행은 `jisu deps run`, 예약 해제는 `jisu deps off`입니다. 백그라운드 인증이 실패하면
~/.local/share/jisu/weekly.log를 확인하세요. 패키지를 제거하기 전에 예약과 별칭을 해제하세요.
