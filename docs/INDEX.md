---
layout: manual
permalink: /docs/
title: 사용 매뉴얼
---

# jisu 사용 매뉴얼

<a id="gpg-ssh"></a>
## v0.19.6 사용자 설치 업그레이드와 SSH 전환

`~/.local/share/archdsp-devenv`에 설치한 경우 `jisu upgrade`가 sudo 없이 최신 릴리스를 받습니다. `jisu apply`는 `~/.local/bin/ssh`를 두어 이미 열린 셸에서도 GitHub SSH 키를 바꿉니다.

## v0.19.5 회사 경로 GitHub SSH

회사 워크스페이스에서 `ssh -T git@github.com`은 회사 GPG 인증 키로 붙습니다. 그 밖에서는 개인 키를 씁니다. 해당 SSH 공개키는 각 GitHub 계정에 등록되어 있어야 합니다. 새 셸을 열거나 설정 파일을 다시 읽으세요.

## v0.19.4 GPG 키 파일과 bash 프롬프트

`jisu setup`에서 개인·회사 GPG 지문 대신 미리 받아 둔 키 파일 경로를 넣을 수 있습니다. 경로를 넣으면 비밀 키를 가져와 서명에 연결합니다. `jisu apply`는 Starship이 없으면 사용자 경로에 설치하고, bash 프롬프트가 기본값으로 남지 않게 합니다. 설치 로그는 표준 오류로 보내 백업 ID와 섞이지 않습니다. 스크립트에서 `jisu apply` 결과는 백업 ID입니다. `work-root` 앞뒤 공백은 무시합니다. 회사 워크스페이스 안의 GitHub SSH는 회사 GPG 인증 키를 사용합니다. 이미 열린 셸은 `hash -r` 하거나 새 터미널을 여세요.

## v0.19.3 회사 워크스페이스 지정

`jisu setup`에서 회사 워크스페이스 디렉터리를 지정합니다. 홈에서도 `work`를 선택할 수 있습니다. 지정한 경로에 회사 Git 이름·이메일·GitHub 로그인·GPG 서명을 적용합니다. `~/.config/devenv/work-root` 앞뒤 공백은 무시합니다. 개인·회사 GPG 입력란에는 지문 또는 미리 받아 둔 키 파일 경로를 넣을 수 있습니다. 경로를 넣으면 키를 가져와 서명에 연결합니다. 회사 GPG 공개키는 해당 GitHub 계정에 등록해야 합니다. `jisu apply`는 Starship이 없으면 사용자 경로에 설치합니다. macOS `gpg-agent`는 Touch ID pinentry를 사용합니다.

## v0.19.2 Cursor Remote SSH GPG 포워딩

`jisu apply`는 Cursor 사용자 설정에 `remote.SSH.enableGPGAgentForwarding`을 추가합니다. 이미 지정한 값은 유지합니다. Cursor가 없으면 건너뜁니다.

## v0.19.1 Origin 원본과 공개 배포

이 프로젝트는 Origin main에 푸시합니다. origin.ci.ts는 `GITHUB_MIRROR` 시크릿을 사용해 서명과 커밋 ID를 유지한 채 GitHub main만 갱신합니다. PR에는 시크릿을 제공하지 마세요. CI의 Git 푸시 명령만 `/workspace`를 신뢰하며 전역 설정은 변경하지 않습니다. GitHub가 갈라지면 강제 푸시하지 않고 양쪽 이력을 확인합니다.

GitHub Actions에서 테스트 후 새 VERSION과 Formula 체크섬이 일치하면 Brew·APT 패키지와 Pages를 배포합니다. 릴리스 태그는 GitHub에서 생성하며 Origin으로 역동기화하지 않습니다.

## v0.19.0 Cursor Origin

macOS와 Ubuntu에서 `jisu origin setup`으로 CLI와 로그인을 준비하고 `jisu origin status`로 프로필, 서명 설정과 SSH 키 수를 확인합니다. 이미 로그인되어 있어도 현재 저장소에 `origin auth setup-git --local`을 적용합니다. `jisu origin --tui`에서 저장소와 PR을 조회합니다.

```bash
jisu origin repo list
jisu git remote origin example/demo  # Origin remote 이름은 origin, 기존 GitHub remote 유지
jisu git provider origin             # 이 저장소의 jisu 기본값
jisu origin mirror status
jisu origin pr list
jisu origin ci 12 --log build
```

GitHub에서 가져오는 inbound 미러는 PR과 CI를 GitHub로 연결합니다. provider 설정은 Git의 push 대상을 바꾸지 않습니다. 이 프로젝트는 반대로 Origin에서 GitHub로 배포합니다. `jisu git provider auto`로 자동 선택을 복원합니다.

공유 전 `jisu origin review 12 codex`에서 diff 전송 대상을 확인하세요. grok, claude도 지원합니다. 전송에 동의하지 않으면 취소됩니다.

## v0.18.1 GPG SSH 자동 연결

기존 설치에서는 `jisu setup`의 셸 연결을 선택하세요. 셸 설정을 백업하고 갱신합니다.
새 Bash 또는 Zsh에서 `ssh-add -l`로 인증 키를 확인하세요. 사용자 지정 소켓과 일반 SSH 원격 포워딩은 변경하지 않습니다.
Cursor Remote SSH에서는 `jisu apply`가 `remote.SSH.enableGPGAgentForwarding`을 추가합니다. 이미 지정한 값은 유지합니다.
키가 없다면 `jisu gpg`로 인증 키와 공개키 등록 상태를 점검하세요.

## v0.18.0 cmux와 Grok

macOS에서는 `jisu tools`로 cmux를 설치하고 AI 도구 설치에 동의하면 Grok CLI, Grok Build, Grok Bot도 준비합니다. `jisu setup`의 전체 도구 설치에서도 같은 절차가 실행됩니다. 기존 Wave 앱과 데이터는 삭제하지 않습니다. Ubuntu는 tmux·Byobu와 Grok CLI를 사용합니다.

`jisu apply`는 cmux 명령 팔레트에 Grok TUI, Grok Login, Grok Build(현재 폴더), Grok Bot을 추가합니다. cmux 안에서 `cmux reload-config`를 실행한 뒤 새 패널을 열어 확인하세요. 기존 사용자 명령 배열이 있으면 자동 변경하지 않으므로 `~/.config/devenv/cmux-commands.json`의 commands를 참고하세요.

기존 Ghostty 설정이 없으면 14pt, Option을 Alt로 사용, 붙여넣기 보호를 설정합니다. Grok 기본 설정은 `~/.grok/config.toml`의 설치 채널을 보존하고 도구 호출을 묶어 표시합니다. 사용자 설정이 있으면 그대로 두며, 변경 전 백업은 `~/.local/share/devenv/backups/cmux-*`입니다. CLI는 `grok login`, 데스크톱 앱은 각 앱에서 로그인합니다.

## 홈 저장소의 로컬 설정

macOS와 Ubuntu에서 홈 자체가 일반 Git 저장소일 때 `jisu setup` 저장 또는 `jisu apply`로 적용합니다. 다른 프로젝트나 기존 사용자 필터는 변경하지 않습니다. 미추적 `WIP.md`, `.agents/skills/`, 개인 Git 설정 경로를 제외하며 이미 추적하는 작업 기록·스킬은 유지합니다.

새 필터는 추적 중인 `.claude/settings.json`, `.codex/config.toml`, `.gitconfig` 전체를 로컬 전용으로 처리합니다. 공통 설정 변경도 스테이징되지 않습니다. 앱은 원래 파일을 읽고 Git은 기존 인덱스 내용을 유지합니다. 개인 설정 변경 후 브랜치를 전환하기 전 `jisu apply`로 `.git/jisu-home/`의 복사본을 갱신하세요. 이미 스테이징한 내용과 과거 이력은 제거하지 않습니다.


`jisu upgrade`로 패키지를 갱신하세요. 0.15.x에서 처음 갱신할 때는 `jisu update`를 사용하세요. 기존 스크립트에서도 `update`가 계속 동작합니다.

<a id="nvim"></a>

## Neovim 설치와 설정

`jisu --tui` → `nvim` 또는 `jisu nvim config`에서 설정합니다. ↑↓ 이동, Space 또는 ←→ 값 변경, r 선택 항목 초기화, s 저장 후 종료, q/Esc 취소. 새 Neovim 세션부터 적용됩니다. 기존 설치라면 먼저 `jisu nvim`으로 설정을 갱신하세요.

`~/.config.d/nvim/jisu.conf`에는 설명과 허용값이 주석으로 들어갑니다. 예를 들어 `# tabstop=4`를 `tabstop=2`로 바꾸면 탭 너비가 2칸입니다. 들여쓰기 폭은 `shiftwidth`로 별도 지정합니다. 재설치해도 이 파일은 유지됩니다. Neovim 전체 내장 옵션은 `:options`, 개별 설명은 `:help 'tabstop'`에서 확인하세요.

`jisu upgrade`는 관리 도구만 갱신합니다. Neovim을 설치하거나 설정을 갱신하려면 `jisu nvim`을 실행하세요. 기존 설정은 변경 시 `~/.local/share/devenv/backups/` 아래에 보관합니다. 복구할 때는 설치 시 표시된 백업 폴더에서 기존 설정을 확인하고 현재 설정을 따로 보관한 뒤 원래 위치로 되돌리세요.

macOS와 Ubuntu 24.04 이상에서 conda를 준비한 뒤 `jisu nvim`을 실행합니다. 기본 설정은 `~/.config.d/nvim/init.lua`이며 일반 Neovim 설정 경로가 이 폴더를 가리킵니다. Python, C/C++, 셸, Make, CMake에 언어 서버를 연결합니다. `:checkhealth vim.lsp`로 연결을 확인하세요.

`Space pf` 파일 검색, `Space pg` 본문 검색, `Space cf` 포맷, `Space dl` 진단 목록. Codex 설치 및 계정 로그인 후 `:ChatGPT`로 프로젝트 터미널을 엽니다. 설치 시에만 플러그인을 내려받습니다.

<a id="art"></a>

### 터미널 꼬부기

30열 이상 대화형 터미널에서는 첫 실행에 기본 표정, `jisu setup`에 웃음, `jisu upgrade`에 윙크를 표시합니다. Homebrew 설치 안내는 흑백입니다. 최초 실행 기록은 `~/.local/state/jisu/welcomed`에 남으며 XDG_STATE_HOME을 따릅니다. 파이프·자동완성·CI에서는 명령 결과에 그림을 넣지 않습니다.

<a id="completion"></a>
### Doom 자동완성과 Ubuntu 키보드

- Doom: Eglot과 Corfu로 Python, C/C++, CMake, JSON, YAML, TOML을 완성합니다. 설치된 서버가 필요합니다.
- `M-x gptel-menu`에서 인증된 백엔드를 확인하고 `C-c a t`로 현재 파일만 활성화합니다. 줄 끝에서 1초 쉬면 앞쪽 최대 1,200자를 전송합니다. 민감한 파일에서는 켜지 마세요. 회색 제안은 `C-c a y`로 수락하고 `C-c a n`으로 지웁니다.
- Ubuntu: `byobu`를 새로 시작하고 `Ctrl-]`를 누른 뒤 `c` 새 창, `n/p` 다음/이전 창, `v/s` 좌우/상하 분할, `h/j/k/l` 이동, `d` 분리. 기존 Byobu 설정은 변경 전 같은 경로에 백업합니다.
- GNOME 전체 설치에서 키보드 변경을 승인하면 IBus Hangul을 추가합니다. 다시 로그인하고 Super+Space로 한국어(Hangul)를 선택하세요. Caps Lock은 꺼지고 오른쪽 Alt가 한영 키가 됩니다. SSH 세션에서는 변경하지 않습니다.

<a id="git-env"></a>

### Git 환경 확인

`jisu env`는 현재 경로에 적용된 Git 설정과 환경 변수에서 작성자·커미터를 읽습니다. 저장소가 있으면 브랜치, 추적 대상, 원격 URL과 별도 푸시 주소를 표시합니다. URL의 사용자 정보와 쿼리는 숨기지만 저장소 경로는 표시됩니다. GitHub 인증 여부를 검사하지 않습니다.

<a id="mcp"></a>
### MCP 프로필과 계정 연결

`jisu mcp setup` 또는 `jisu mcp --tui`에서 방향키로 이동하고 Enter로 선택, Esc로 돌아갑니다. 상단의 personal / work를 먼저 확인하세요. 메인 TUI에서도 mcp를 선택할 수 있습니다.

1. `jisu mcp workspace`로 기준 경로를 확인합니다. 회사 MCP는 `~/Workspaces/<회사명>`에서만 work입니다. 별도 기준도 그 아래 폴더만 지정할 수 있고 `--reset`으로 기본값을 복원합니다.
2. `~/Workspaces/<회사명>`과 하위 경로는 work, 나머지는 personal입니다. 심볼릭 링크는 실제 경로로 판단합니다. 폴더를 바꾸면 새 명령부터 적용됩니다.
3. `catalog`에서 GitHub, Atlassian, Sentry를 선택하거나 신뢰하는 HTTPS 서버를 추가합니다. 토큰은 주소에 넣지 마세요.
4. `sync`는 Cursor와 Claude Code에 추가 등록하고 ChatGPT 연결 방법을 표시합니다. 이름 충돌은 유지합니다. 서버 인증은 앱마다 별도입니다.
5. `launch`로 해당 프로필의 앱을 엽니다. 일반 앱 아이콘이나 이미 열린 세션의 계정은 변경하지 않습니다.

```bash
jisu mcp catalog
jisu mcp add github
jisu mcp sync
jisu mcp login github cursor
jisu mcp login github claude
jisu mcp login github chatgpt
jisu mcp launch cursor
jisu mcp status
jisu mcp doctor
jisu mcp logout github claude
```

| 앱 | 계정과 연결 해제 |
|---|---|
| cursor | Cursor CLI로 OAuth 진행. logout은 프로필의 등록만 제거합니다. 공급자에서 권한을 별도로 해제하세요. |
| claude | Claude Code CLI의 mcp login/logout 사용. Claude Desktop 설정은 변경하지 않습니다. |
| chatgpt | Chrome/Chromium의 별도 프로필에서 직접 로그인하고 설정 → 앱에서 연결하거나 해제합니다. SSH에서는 주소만 안내합니다. 계정 정책에 따라 제한됩니다. |

설정은 `~/.local/share/devenv/mcp/{personal,work}/`에 분리합니다. 앱 로그인과 MCP 서버 인증은 다릅니다. 브라우저의 승인 계정을 확인하세요. OS 키체인, 조직 정책, 프로젝트 자체 설정까지 분리하는 보안 경계는 아닙니다.

`status`는 등록과 마지막 CLI 로그인 성공 이력입니다. 현재 토큰 유효성을 보장하지 않습니다. `doctor`는 도구 설치와 JSON을 점검합니다. `remove NAME`은 목록만 삭제하므로 먼저 연결을 해제하세요.

이전 버전의 `~/.config/devenv/mcp.json`은 그대로 둡니다. 개인 서버만 있는지 확인한 뒤 개인 경로에서 `jisu mcp import`로 복사하세요. 기존 전역 앱 설정은 자동 삭제하지 않습니다.

<a id="agent-rules"></a>
### AI 공통 지침

`jisu apply`는 비어 있지 않은 `~/AGENTS.md`가 있을 때만 동작하는 AI 설정 단계를 포함합니다. 기존 파일의 변경 전 사본은 `~/.local/share/devenv/agent-rules/backup.*`에 별도 보관합니다. 셸 복원에는 포함되지 않습니다.

- Codex: `$CODEX_HOME/AGENTS.md`(기본 ~/.codex) 또는 사용 중인 AGENTS.override.md에 홈 지침을 읽으라는 안내를 추가합니다. 홈 파일 접근 권한이 필요합니다.
- Claude Code: `~/.claude/CLAUDE.md`에서 홈 파일을 가져옵니다. 새 세션에서 외부 파일 승인이 필요할 수 있습니다.
- Cursor: 기본은 홈 프로젝트입니다. 다른 프로젝트는 `.cursor/rules/jisu.mdc`를 Git 로컬 제외 목록에 추가하고 `JISU_CURSOR_PROJECT="$PWD" jisu apply`를 실행합니다. 전역 User Rules를 변경하지 않습니다.
- ChatGPT: `~/.config/devenv/chatgpt/INSTRUCTIONS.md`를 검토한 뒤 설정 → 개인 맞춤 설정에 직접 입력하세요. 긴 지침은 같은 폴더에 1,500자 이내 SHORT.md를 작성하고 재실행합니다. 자동 업로드하지 않습니다.

macOS · Ubuntu 24.04 이상 · v0.19.6

[v0.19.6 릴리스](https://github.com/archdsp/devenv/releases/tag/v0.19.6) · [배포 상태](https://github.com/archdsp/devenv/actions/workflows/release.yml)

## Homebrew Zsh 업데이트 후 경고

이전 버전의 모듈 디렉터리가 삭제되어도 프로세스 한도는 시스템 Bash가 상속한 값으로 표시합니다. 한도와 시스템 설정은 바꾸지 않습니다. 이미 열려 있는 창에서는 `jisu upgrade` 후 `exec "$(brew --prefix)/bin/zsh" -l`로 설치된 Zsh를 시작하세요. 실행 중인 작업이 있다면 먼저 마친 뒤 새 창을 여세요.

## 명령 찾기와 메뉴
{: #interface}

21개 메뉴에서 커서를 옮기면 해당 작업의 사용 상황, 접근 권한과 변경 내용, 실행·출력 예시, 참조 경로가 표시됩니다. 110열 이상에서는 오른쪽, 좁은 화면에서는 아래쪽에 표시됩니다. PgUp·PgDn으로 설명을 읽고 Ctrl-/로 접거나 펼칩니다. Enter를 눌러야 실행됩니다. 번호 메뉴는 `?1`처럼 물음표 다음에 번호를 입력하면 설명만 표시합니다.

| 상황 | 명령 또는 키 |
| --- | --- |
| 사용법과 저장 위치 | `jisu -h`, `jisu help backup --dir`, `jisu gpg github -h` |
| 전체 매뉴얼 | 설치 후 `man jisu`, /로 검색, q로 종료 |
| 자동완성 | `jisu gpg` 다음 공백과 Tab, `github` 뒤에서도 Tab |
| 설정·키 수정 | 메인 메뉴 Ctrl-E로 설정, 설정 목록 Ctrl-E로 수정, 키 메뉴 Ctrl-E로 ID 수정 |
| 패키지 수정 | Space 체크, Enter 검토, Ctrl-E로 수정, Esc로 이전 선택 화면 |
| Git 이력 | `jisu log [DIR]`에서 방향키로 이동, Enter 상세, PgUp/PgDn 본문, Esc 닫기 |
| Markdown | `jcat README.md` 또는 개인 별칭으로 제목과 표 표시, 파이프는 원문 |

관리 셸이 아니라면 Zsh에서는 compinit 이후 `source <(jisu completion zsh)`, Bash에서는 `eval "$(jisu completion bash)"`를 실행합니다. `restore`는 로컬 백업 ID, `backup --dir`은 폴더를 제안합니다. Git 트리는 로컬 참조 기준이며 원격 이력이 필요하면 먼저 fetch하세요.

## Git 커밋 트리
{: #graph}

```text
적용 전                 적용 후
╭─○─○ HEAD
◆                 →     ◆─●─●─○′─○′ HEAD
╰─●─● 대상
```

◆는 공통 조상, ●는 대상 경로, ○는 옮길 커밋입니다. ○′는 재작성 예상, ┄는 생략 구간입니다.

120열 미만에서는 L은 로컬, R은 원격, R:HEAD는 원격 기본 브랜치입니다. Enter로 전체 참조를 확인합니다. 경로별 색은 그래프의 레인을 구분합니다. LOCAL은 로컬 브랜치, REMOTE는 최근 fetch한 원격 추적 브랜치, HEAD는 현재 체크아웃, REMOTE HEAD는 로컬에 기록된 원격 기본 브랜치입니다. 원격 HEAD가 없으면 `git remote set-head origin -a`로 동기화하세요. origin은 실제 리모트 이름으로 바꾸세요.

Ctrl-R은 분기 전후를 간단한 그림으로 보여줍니다. Ctrl-N은 공통 조상을 기준으로 재적용할 커밋을 오래된 순서대로 번호 매깁니다. 대상 쪽에 커밋이 두 개면 첫 번째 변경은 `#01 → #03′`입니다. 표시된 해시는 원래 커밋입니다. 병합, 충돌, 중복 패치에 따라 실제 결과가 달라질 수 있습니다. 변경 없음과 fast-forward는 별도 표시합니다.

`jgit graph`, `jisu log`, TUI의 log는 같은 로컬 그래프입니다. 원격 변경은 먼저 fetch하세요. 검색 후 방향키로 커밋을 고릅니다.

| 키 | 작업 |
| --- | --- |
| Enter / Esc | 메시지 상세 창 열기 / 닫기 |
| Ctrl-E | HEAD 메시지만 설정한 편집기로 수정합니다. 커밋 ID와 서명이 바뀌므로 공유한 커밋은 주의하세요. |
| Ctrl-P | 선택한 커밋의 변경 통계와 현재 브랜치를 확인하고 체리픽합니다. 병합 커밋은 제외합니다. |
| Ctrl-R | 선택한 커밋 위로 현재 브랜치를 옮긴 예시입니다. 실제 rebase는 실행하지 않습니다. |

수정과 체리픽은 작업 폴더가 깨끗해야 합니다. `yes`를 입력하기 전에는 Enter로 취소할 수 있습니다. 충돌하면 `git status`를 확인하고 해결 후 `git cherry-pick --continue` 또는 취소하려면 `git cherry-pick --abort`를 사용합니다. 자동 푸시는 없습니다.

TUI의 cat은 저장소 안의 추적된 Markdown 문서를 표시합니다. 표를 열고 Esc로 목록에 돌아갑니다. 편집기 안에서는 해당 편집기의 저장·종료 키를 사용하세요.

## Rebase와 복구
{: #rebase}

1. `jgit graph`에서 분기·병합선을 따라 대상 커밋을 선택합니다. 필터를 지워야 모든 선이 연결됩니다. Ctrl-R은 조회만 하며 Ctrl-T는 실행 검토입니다.
2. Ctrl-T로 예상 그래프를 보고 Enter를 누릅니다. 현재 브랜치와 대상 해시를 확인하고 `rebase`를 입력하면 로컬 백업을 만든 뒤 실행합니다. Esc 또는 빈 입력은 취소입니다. 작업 파일과 인덱스가 깨끗해야 하고 재작성 구간에 병합 커밋이 있으면 차단합니다.
3. 충돌 시 e로 파일을 골라 편집하고 저장·종료한 뒤 `add`로 해당 파일만 해결 표시합니다. 삭제·이름 변경 등은 별도 터미널에서 직접 해결할 수 있습니다. c로 스테이징 내용을 확인한 뒤 `yes`로 계속하거나 a → `abort`로 작업 중 편집을 버리고 원래 위치로 돌아갑니다.
4. Enter로 보류한 작업은 같은 저장소의 Ctrl-B에서 다시 엽니다. 직접 Git으로 마무리한 작업은 자동 복원 기록에 반영되지 않습니다.
5. 완료 직후 Ctrl-U에서 이전 해시를 확인하고 `undo`를 입력하면 현재 위치도 백업한 뒤 복원합니다. 이후 커밋이나 파일 변경이 있으면 차단합니다. 이전 백업은 `git for-each-ref refs/jgit/backups/`로 확인합니다.

백업은 로컬 커밋 참조이며 미추적 파일이나 외부 저장소 백업이 아닙니다. 재작성하면 커밋 ID와 서명이 달라질 수 있습니다. 공유 브랜치에서는 먼저 협의하세요. jgit은 자동 푸시하지 않습니다.

## GPG와 SSH 공개키
{: #gpg}

1. `jisu gpg` 또는 기존 설정 메뉴의 gpg를 여세요. 키가 없으면 이름(예: cha suyeon)과 GitHub에서 인증한 이메일을 입력하세요. 기존 인증 키가 있으면 번호를 고르거나 n으로 새로 만듭니다.
2. 공개 ID를 검토하고 y로 승인한 뒤 GPG 창에서 암호를 설정하세요. 기본 키는 RSA 3072비트, 2년, 서명·키 인증·암호화·인증(SCEA)용입니다. 개인 키와 폐기 인증서는 안전하게 백업하세요.
3. 회사 워크스페이스에서 기존 회사용 서브키를 확인하고 만료를 없애 갱신합니다. `~/.config/devenv/git/work.gitconfig`의 `user.signingkey`가 기본 키의 서브키이면 그 키를 갱신하고, 아니면 서브키를 직접 고릅니다. 마지막 서브키를 자동으로 고르지 않습니다. 새 서브키 발급은 갱신 경로가 아닙니다. UID 이메일 수정도 같은 기본 키에 적용되며 **회사 서브키와 공개 ID가 연결됩니다.** 회사와 개인 정보가 분리되어야 한다면 서브키 대신 별도 기본 키와 회사 이메일을 사용하세요.
4. 선택한 SSH 공개키는 `~/.ssh/jisu-지문.pub`에 저장합니다. macOS는 pbcopy, Linux는 wl-copy 또는 xclip/xsel을 사용합니다. 복사할 수 없어도 파일은 남습니다. SSH 설정과 에이전트는 변경하지 않습니다.

### GitHub 계정 선택과 자동 등록

최신 GitHub CLI에서 `gh auth login -h github.com`으로 사용할 계정을 각각 추가합니다. 로그인 상태는 `gh auth status`로 확인합니다.

1. `jisu gpg`는 번호로, `jisu gpg --tui`는 방향키와 Enter로 선택합니다. fzf가 없으면 번호 메뉴로 돌아갑니다.
2. SSH 공개키 저장 후 **GitHub 계정별 키 조회·등록**을 열고 로그인 이름을 선택합니다. 개인·회사 표시는 로컬 Git 프로필에 지정된 GitHub 사용자 이름이 일치할 때만 표시됩니다. 현재 활성 계정은 바뀌지 않습니다.
3. 등록된 GPG 키 ID와 SSH 지문을 확인합니다. GPG 기본 키 ID 또는 SSH 공개키가 일치하면 건너뜁니다. 나머지는 각각 등록 여부를 선택합니다. 마지막 계정명과 선택 요약에서 승인해야 전송됩니다.
4. 한 키만 성공했다면 권한을 확인한 뒤 다시 실행하세요. 일반 등록은 기존 키를 삭제하지 않습니다.

### 계정별 키 조회·교체·삭제

1. `jisu gpg github` 또는 `jisu gpg github --tui`를 실행합니다. 로컬 키가 없어도 조회할 수 있습니다.
2. 로그인 계정 → SSH 또는 GPG → 키를 선택합니다. GitHub 등록 번호와 SHA256 지문 또는 GPG ID를 대조하세요. 조회만 한다면 변경 없이 종료합니다.
3. 교체는 다른 키를 등록하고 서버에서 확인한 뒤 이전 키의 삭제를 묻습니다. 새 키가 이미 등록돼 있으면 중단합니다. SSH 접속이나 SSO 승인을 확인하려면 삭제를 취소하고 나중에 별도로 삭제하세요.
4. 삭제는 두 번 확인합니다. 로컬 비밀 키는 지우지 않습니다. 권한이 부족하면 대상 계정에서 `gh auth refresh -h github.com -s admin:public_key,admin:gpg_key`를 실행하세요.

### 잘못 입력했다면

- 계정 선택 오류: 최종 승인 전에 취소하고 다시 실행합니다. 취소해도 이미 생성한 로컬 키와 파일은 유지됩니다.
- `jisu gpg list`로 ID와 지문을 확인하고 `jisu gpg edit`으로 인증 키를 선택해 올바른 이름과 이메일을 새 기본 ID로 추가합니다. TUI에서도 키 선택 후 수정할 수 있습니다.
- 기존 ID도 공개키에 남으며 이미 등록한 GitHub 키는 자동 수정되지 않습니다. 공개하면 안 되는 이메일이 포함되었다면 등록을 취소하고 별도 키를 만드세요.

### GitHub CLI로 직접 등록

조직이 아니라 현재 로그인한 사용자에게 등록됩니다. 별도 회사 계정이 있다면 아래 예시 값을 바꾸세요. GH_TOKEN 또는 GITHUB_TOKEN이 설정되어 있으면 계정 전환보다 우선할 수 있습니다.

```bash
gh auth switch --hostname github.com --user WORK_LOGIN
gh api user --jq .login
```

출력이 원하는 계정일 때만 진행하세요. 권한이 부족하면 `gh auth refresh -h github.com -s admin:public_key,write:gpg_key`로 승인합니다. SSH에는 선택한 인증 키 지문을, GPG에는 기본 키 지문을 넣습니다. GPG 공개키에는 다른 사용자 ID와 서브키도 포함될 수 있습니다.

```bash
gh ssh-key add ~/.ssh/jisu-AUTH_FINGERPRINT.pub --title "Work SSH"
gpg --armor --export PRIMARY_FINGERPRINT | gh gpg-key add - --title "Work signing"
gh ssh-key list
gh gpg-key list
```

조직에서 SSO를 적용하면 GitHub 설정에서 SSH 키의 Configure SSO 승인도 확인하세요. 작업 후 원래 계정으로 전환하세요.

처음이라면 설치 → 초기 설정 → 상태 확인 순서로 진행하세요.
이미 설치했다면 [Touch ID](#touchid), [백업과 복원](#backup), [문제 해결](#trouble)로 바로 이동할 수 있습니다.

## 01. 설치 전 확인
{: #install}

터미널에서 운영체제와 기존 명령 위치를 확인합니다. Darwin은 macOS, Linux는 배포판 확인이 필요합니다.

```bash
uname -sm
command -v jisu
command -v devenv
```

이미 jisu가 있다면 다시 설치하지 말고 [업데이트](#update)를 확인하세요.
다른 제품의 `devenv`가 있다면 이름이 충돌할 수 있습니다. 경로를 확인하기 전에 삭제하지 마세요.
패키지 설치와 개인 설정은 별개입니다. `jisu setup`에는 sudo를 붙이지 마세요.

## 02. macOS 설치
{: #macos}

먼저 [Homebrew](https://brew.sh/)를 준비합니다. 이전 archdsp-devenv 패키지를 쓰는 경우에만
`brew unlink archdsp/devenv/archdsp-devenv`로 연결을 해제합니다. 기존 설정 파일은 남습니다.

```bash
brew tap archdsp/devenv https://github.com/archdsp/devenv.git
```

신뢰 확인을 요청하면 [Formula](https://github.com/archdsp/devenv/blob/main/Formula/jisu.rb)를 검토한 뒤
해당 패키지만 승인합니다. 이전 Homebrew에 trust 명령이 없으면 다음 설치 단계로 넘어갑니다.

```bash
brew trust --formula archdsp/devenv/jisu
```

```bash
brew install archdsp/devenv/jisu
jisu version
```

## 03. Ubuntu 설치
{: #ubuntu}

Ubuntu 버전을 확인하고 APT 서명 확인에 필요한 프로그램을 준비합니다.

```bash
cat /etc/os-release
sudo apt-get update
sudo apt-get install curl ca-certificates gnupg
```

아래 블록 전체를 실행하세요. 공개키 지문이 일치해야만 전용 키와 저장소를 등록합니다.
실패하면 검증을 해제하지 말고 [릴리스](https://github.com/archdsp/devenv/releases)와 지문을 확인하세요.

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
```

```bash
apt-cache policy jisu
jisu version
```

## 04. 초기 설정
{: #setup}

이미 설정했다면 `jisu setup`에서 현재 편집기·셸·개인 Git·회사 Git·별칭을 확인하고 수정할 항목만 선택합니다.
예를 들어 회사 이메일만 바꾸려면 회사 Git을 선택하고 경로와 이름은 Enter로 유지한 뒤 이메일만 입력하세요.
회사 키도 Enter로 유지합니다. 마지막 확인에서 n을 선택하면 저장하지 않습니다.
셸 연결은 선택한 시작 파일에 초기화 코드를 추가하며 기존 셸의 연결을 삭제하지 않습니다.
전체 설치 절차는 `jisu setup --full`입니다. 아래 영상은 최초 설치 예시입니다.

<video controls playsinline preload="metadata" src="../jisu-demo.mp4" aria-label="Vim, Zsh와 예시 계정을 선택하는 설정 영상"></video>

영상은 이미 도구가 설치된 Mac에서 로그인과 다운로드를 생략한 예시입니다.

```bash
jisu setup
```

1. **편집기**: Emacs, Neovim, Vim, Doom Emacs 중 하나를 번호로 고릅니다. Doom 설치는 conda와 통합 편집기 설치기를 사용합니다.
2. **셸**: Zsh 또는 Bash를 고릅니다. 선택한 셸의 시작 파일에 설정을 연결하며 로그인 셸 자체는 바꾸지 않습니다.
3. **Git**: 커밋에 표시할 이름과 이메일을 입력합니다. 공개 저장소라면 GitHub의 비공개 이메일 주소도 사용할 수 있습니다.
4. **서명**: 기존 비밀키의 지문 또는 미리 받아 둔 키 파일 경로를 입력합니다. Enter는 기존 설정 유지입니다. 키 파일 내용을 화면에 붙여 넣지는 않습니다.
5. **인증**: login은 브라우저를 통한 GitHub HTTPS 로그인과 Origin 로그인입니다. Origin Git helper는 홈 저장소에 로컬로 설정합니다. 기존 인증을 계속 쓸 경우 skip을 선택합니다. 홈이 Git 저장소이면 remote와 미러 상태도 같은 Setup에서 확인합니다. inbound 미러 생성 명령은 실행하지 않습니다.
6. **패키지**: install은 개발 도구를 설치합니다. skip은 선택한 편집기와 셸이 이미 있는 경우에만 사용합니다.
7. **개인 명령어**: 예시 이름 `cha suyeon`은 `suyeon`을 추천합니다. 마지막 단어를 소문자로 바꾸며, Enter로 수락하거나 원하는 영문 이름을 입력합니다. `-`는 생략합니다.
8. **회사 Git**: 홈에서도 회사 워크스페이스 디렉터리를 지정할 수 있습니다. 폴더, 이름, 이메일, GitHub 로그인, GPG 지문 또는 키 파일 경로를 받습니다. 지문이나 키 파일을 넣으면 그 경로에서 서명을 켜고 GitHub 공개키 등록을 묻습니다. Enter로 기존 구성을 유지합니다.
9. **확인**: 요약을 검토하고 y를 입력하세요. 마지막에 출력되는 백업 경로를 기록한 뒤 새 터미널을 엽니다.

선택한 셸에 맞게 `exec zsh -l` 또는 `exec bash -l`을 실행해도 됩니다. 이후 아래 명령으로 확인하세요.

```bash
jisu doctor
git config --show-origin --get user.email
git config --get core.editor
```

### 개인과 회사 Git 분리
{: #profiles}

예를 들어 개인 계정은 `cha suyeon` / `suyeon@example.invalid`, 회사 이메일은
`suyeon@work.invalid`, 회사 폴더는 `~/Workspaces/Work`로 입력합니다. 예시 이메일은 실제 주소로 바꾸세요.
회사 키 지문에서 Enter를 누르면 기존 설정을 유지하며 신규 프로필은 자동 서명을 끕니다. 기존 자동 서명을 끄려면 `-`를 입력합니다.
개인 키 입력 단계에서 Enter는 기존 설정 유지입니다.

아래 경로를 실제 Git 저장소 위치로 바꾸고 이메일이 다른지 비교합니다.

```bash
git -C ~/Personal/project config --show-origin --get user.email
git -C ~/Workspaces/Work/project config --show-origin --get user.email
git -C ~/Workspaces/Work/project config --get commit.gpgsign
```

회사 범위는 Git의 실제 저장소 디렉터리 기준입니다. 저장소 자체 설정이 우선할 수 있습니다.
설정은 로컬 `~/.config/devenv/git/` 및 `work-root`(지정한 회사 워크스페이스)에 저장됩니다. GitHub HTTPS는 회사 로그인으로 나뉘고, 회사 GPG 공개키는 해당 GitHub 계정에 등록해야 서명된 커밋이 확인됩니다. 대화형 셸에서 GitHub SSH는 회사 경로이면 회사 GPG 인증 키, 그 밖이면 개인 키를 씁니다. 해당 SSH 공개키는 각 GitHub 계정에 등록되어 있어야 합니다. 홈 저장소에는 Origin remote `origin`과 GitHub remote `github`를 둡니다. remote가 없으면 `https://origin.cursor.com/dsparch/devenv.git`와 `https://github.com/archdsp/devenv.git`를 추가하고, 이미 slug가 있으면 그 값을 유지합니다. 홈 Setup은 `jisu origin mirror status`와 `origin repo view --json mirrorStatus`로 미러를 확인합니다. 미러가 없고 사용자가 승인해도 `jisu origin mirror create archdsp/devenv --confirm`과 `origin repo create-mirrored archdsp/devenv --github-repo archdsp/devenv`만 출력하고 실행하지 않습니다. 이 명령은 GitHub 저장소를 원본으로 받는 inbound 미러입니다. 이 프로젝트의 공개 배포는 Origin `dsparch/devenv`에서 GitHub `archdsp/devenv`이며 `origin.ci.ts`와 `GITHUB_MIRROR`를 사용합니다. 이미 미러가 있으면 건너뛰고, 회사 저장소에는 미러를 만들지 않습니다.

## 05. 개발 도구와 AI
{: #tools}

`jisu tools`는 Git 사용자 정보를 다시 입력하지 않고 도구 설치를 진행합니다.
실행 직후 패키지 관리자 작업을 시작하므로 상태만 확인하려면 `jisu doctor`를 사용하세요.
Python, GCC/G++, Clang, Make, CMake, Bash, Zsh는 Homebrew 또는 Ubuntu 저장소에서 제공하는 버전을 사용합니다.
기존 conda 환경을 일괄 업그레이드하지 않습니다.

- AI 설치 질문의 기본값은 예입니다. CLI는 Codex, Claude Code, Cursor Agent, Origin, Grok TUI이며 각 서비스에 별도로 로그인합니다.
- macOS는 ChatGPT, Claude, Cursor, Grok Bot, Grok Build 데스크톱 앱을 설치합니다. Intel Mac에서는 ChatGPT 웹을 사용합니다.
- Ubuntu 그래픽 세션에서는 Grok Build(Cursor) 앱, Grok Bot, ChatGPT·Claude 웹 바로가기를 설치합니다. 서버에서는 그래픽 앱을 생략합니다.
- Anaconda가 없으면 설치 파일의 SHA256을 확인하고 설치기를 시작합니다. 사용 조건과 설치 위치를 검토하세요.

## 06. 상태와 모니터링
{: #status}

```bash
jisu --tui
```

방향키 ↑↓로 이동하고 Enter로 실행합니다. 검색어로 좁히거나 Esc로 종료합니다. fzf가 없거나 비대화형이면 번호 메뉴를 사용합니다.
상단 Disk는 홈이 있는 파일 시스템의 사용량입니다. Linux RAM은 전체에서 사용 가능한 메모리를 뺀 값이고,
macOS RAM est.는 활성·고정·압축기가 점유한 페이지 합계의 추정치입니다.
도구 23종의 `[x]`는 현재 명령을 찾았다는 뜻이며 `[ ]`이면 설치 또는 PATH를 확인하세요.
상태만 보고 싶으면 아래 명령 중 하나를 선택하세요.

- `jisu status` 또는 `jisu-status`: 호스트, 루트 디스크, 메모리, 현재 계정의 프로세스 수와 도구 경로를 표시합니다.
- `jisu profile`: CPU 사용률 상위 프로세스와 짧은 시스템 통계를 표시합니다. RSS 합계에는 공유 메모리가 중복될 수 있습니다.
- `jisu monitor`: btop이 있으면 btop, 아니면 top을 실행합니다. q로 종료합니다.
- `jisu doctor`: 필수 명령과 관리 파일을 확인합니다. optional 표시는 선택 도구가 없다는 뜻입니다.

### 프로그램 선택 설치와 삭제
{: #packages}

1. `jisu --tui`에서 packages를 열거나 `jisu packages`로 시작합니다.
2. 설치 또는 삭제를 선택합니다. 설치에는 미설치 후보만, 삭제에는 현재 관리 중인 패키지만 표시됩니다.
3. ↑↓로 이동하고 Space로 체크하거나 해제합니다. 여러 항목을 표시할 수 있습니다. q는 취소입니다.
4. Enter로 목록을 검토합니다. 체크가 없으면 변경 없이 종료합니다. Ubuntu에서는 APT의 모의 실행 결과에 나오는 의존성도 확인하세요.
5. y를 입력해야 실행됩니다. 관리자 암호나 패키지 관리자의 추가 확인이 필요할 수 있습니다.

개발 도구 중심의 선별 목록입니다. macOS에서는 ChatGPT, Claude, Cursor, Grok Bot, Grok Build와 각 CLI도 Cask로 관리합니다.
직접 설치한 프로그램과 OS 기본 구성 요소는 관리 대상이 아닙니다. 전체 개발 도구 설치는 `jisu tools`입니다.

## 07. Touch ID와 sudo
{: #touchid}

Mac의 시스템 설정에서 지문을 등록하고, SSH나 tmux가 아닌 Mac의 로컬 터미널에서 시작하세요.
0.2.1 이하는 필수 암호 인증 뒤에 있는 지문 설정도 완료로 표시할 수 있으므로 먼저 [업데이트](#update)합니다.

```bash
jisu version
jisu status
jisu touchid
```

1. 설정 질문에 y로 답합니다. 시스템 파일을 변경하려면 **처음 한 번은 관리자 암호**가 필요할 수 있습니다.
2. jisu는 필수 암호 인증보다 먼저 지문 인증이 실행되는지 검사합니다. 지원되는 구성에서만 macOS의 `/etc/pam.d/sudo_local`에 인증 규칙을 추가합니다.
3. 다음 명령은 이전 sudo 인증을 무효화한 뒤 다시 인증합니다. 지문 안내가 나타나면 센서에 손가락을 대세요.

```bash
sudo -k && sudo -v
```

**계속 암호를 묻는 경우**: 기본 터미널에서 먼저 확인하세요. 지문 사용 불가, 원격 접속, 관리 정책 등으로 암호가 필요할 수 있습니다.
기존 사용자 인증 규칙이 있거나 sudo_local을 먼저 불러오지 않는 시스템이면 자동 변경을 중단합니다.
아래 명령은 파일을 수정하지 않고 인증 순서만 표시합니다. 회사 관리 장비라면 관리자에게 정책 확인을 요청하세요.

```bash
grep -n '^auth' /etc/pam.d/sudo
if test -f /etc/pam.d/sudo_local; then grep -n '^auth' /etc/pam.d/sudo_local; fi
```

암호 인증은 비상 수단으로 유지됩니다. 인증을 생략하는 설정이 아닙니다.

### 명령 기록: history
{: #history}

```bash
history
history 20
builtin history
```

Atuin이 활성화된 Zsh와 Bash 4 이상에서 기본 50개 또는 지정 개수의 최근 검색 결과를 표시합니다.
예시: `2026-12-20 09:30:00  suyeon  git status`. 날짜는 로컬 시간이며 계정은
명령 입력 당시의 셸 사용자입니다. Git 작성자나 sudo로 전환한 대상 계정이 아닙니다.
Atuin이 없는 경우 셸 자체의 시각 정보를 사용하고 실행자는 `?`로 표시합니다.
셸의 원래 이벤트 번호가 필요하면 `builtin history`를 사용하세요.
관리 옵션은 셸 내장 명령으로 전달되며 Atuin 저장소는 별개입니다.

## 08. 디스크와 정리
{: #clean}

```bash
jisu storage "$HOME/Downloads"
```

진행률은 경로 수 기준입니다. 폴더 크기에 따라 ETA가 달라지며 전체 작업량이 불명확하면 경과 시간만 표시합니다. 권한 오류가 있으면 결과가 일부일 수 있습니다. 시스템 경로 재검사는 동의할 때만 진행합니다. macOS에서 접근이 계속 제한되면 터미널의 전체 디스크 접근 권한을 확인하세요.

같은 파일 시스템에서 사용량이 큰 디렉터리부터 최대 20개를 보여줍니다. 대상 폴더를 생략하면 홈 전체를 검사하므로 시간이 걸릴 수 있습니다.

- `jisu clean`: Homebrew 정리 후보 또는 APT 캐시 크기를 확인하고 정리합니다. conda 압축 캐시는 별도로 묻습니다.
- `jisu dns`: DNS 캐시만 비웁니다. 브라우저 기록이나 인증 쿠키를 삭제하지 않습니다.
- `jisu apps`: Homebrew Cask나 Ubuntu 설치 패키지를 조회합니다. 제거하지 않으려면 이름 입력에서 Enter를 누릅니다.
- `jisu security`: TouchEn, CrossEX, KeySharp, AhnLab 등의 후보를 찾습니다. 이름 일치만으로 제거하지 마세요. macOS의 별도 설치 제품은 공식 제거기를 이용합니다.
- `jisu repo .`: 현재 Git 저장소의 상태와 객체 크기, 병합된 브랜치를 확인합니다. 동의하면 객체를 압축합니다. 브랜치를 삭제하지 않습니다.
- `jisu hostname`: 새 컴퓨터 이름을 입력하고 확인합니다. 영문·숫자와 중간 하이픈만 사용하세요. 기존 네트워크 연결 이름이 달라질 수 있습니다.

## 09. 파일 강조와 별칭
{: #alias}

```bash
jcat README.md
jisu cat ~/.gitconfig
suyeon status
suyeon-status
scat README.md
```

bat 또는 batcat이 파일 종류를 인식합니다. 없으면 일반 텍스트로 표시합니다.
숨김 파일의 토큰이나 암호는 가려지지 않습니다. 화면을 공유할 때 주의하세요.
설정에서 생략했다면 먼저 `jisu alias suyeon`을 실행하세요. 별칭은 `~/.local/bin`에 생성됩니다.
이름은 영문 소문자로 시작하고 소문자, 숫자, 밑줄, 하이픈을 포함해 31자까지 허용합니다.
기존 명령과 이름이 겹치면 중단합니다. 기존 별칭은 재설치해도 유지됩니다.
다른 이름으로 바꾸려면 `jisu alias suyeon`을 실행하세요. 기존 관리 별칭을 바꾸고 `suyeon`, `suyeon-status`, `scat`을 바로 사용할 수 있습니다. `scat`은 Markdown의 #부터 ######까지 색과 들여쓰기를 구분하며 코드 블록은 제외합니다.

0.7 이상으로 설정한 셸은 업데이트 직후 명령 캐시를 비우고 프롬프트를 다시 연결합니다. 변경되지 않은 배포 셸 파일만 자동 갱신합니다. 이전 버전은 최초 1회 `jisu apply` 후 새 셸을 여세요. `jisu apply`는 Starship이 없으면 사용자 경로에 설치합니다. 설치 로그는 표준 오류로 보내 백업 ID와 섞이지 않습니다. Starship이 있으면 구분선, 날짜, Git, 경로, 계정과 실행 통계를 함께 표시합니다.

## 10. 백업과 복원
{: #backup}

`jisu --tui`의 backup 또는 다음 명령으로 내보냅니다.

```bash
jisu backup --dir "$HOME/Backups"
jisu backup --repo OWNER/NAME
```

폴더 내보내기는 평문입니다. 공개 저장소 밖의 개인 폴더를 사용하세요. GitHub는 현재 gh 로그인 사용자가 소유한 쓰기 가능한 비공개 저장소만 지원합니다. 승인 후 GPG 창에서 암호를 설정하세요. 로컬 백업은 유지되고 기본 브랜치의 `jisu/backup.ID.tar.gpg`에 암호문만 추가됩니다. 암호를 잃으면 복호화할 수 없습니다.

복원할 때는 본인이 만든 설정만 사용하세요. GitHub에서 파일을 내려받아 빈 개인 폴더에서 `gpg --decrypt backup.ID.tar.gpg | tar -xf -`로 풉니다. 폴더로 내보냈다면 이 단계는 생략합니다. 셸 파일 내용을 검토하고 같은 ID가 없을 때만 `backup.ID` 폴더를 `~/.local/share/devenv/terminal/` 아래로 복사한 뒤 `jisu restore backup.ID`를 실행합니다. ID는 실제 값으로 바꾸세요.

```bash
jisu backup
ls -lt ~/.local/share/devenv/terminal/
```

출력된 `backup.`으로 시작하는 ID를 기록하세요. 복구 시 `jisu restore` 뒤에 실제 ID를 붙입니다.
복원 직전에도 현재 상태를 백업합니다. 복원한 설정이 설치본과 다르면 `jisu check`에서 차이를 표시하는 것이 정상입니다.

대상은 공통 셸·프롬프트, Starship, Atuin, Git 공통 설정과 페이저입니다.
개인 Git 계정, SSH, GPG 개인키, 설치한 앱, 프로젝트 파일은 복구하지 않습니다.
초기 설정 시의 시작 파일 백업은 별도의 `~/.local/share/devenv/profile.*`에 있으며 restore ID와 다릅니다.

## 11. 이슈와 주간 PR
{: #deps}

자신의 편집기로 쓰려면 `jisu setup`에서 편집기를 선택하세요. `jisu issue` → Enter로 열고 첫 줄은 제목, 나머지는 본문으로 저장합니다. 검토 화면에서 e는 재편집, Esc 또는 Enter는 취소, y는 공개 게시입니다. 공백 제목과 빈 파일은 게시되지 않습니다. 초안은 임시 폴더에만 둡니다.
내부 주소, 회사 정보, 토큰은 입력하지 마세요.

`jisu deps`는 codex, claude, agent 중 하나를 선택하고 승인하면 월요일 오전 10시에 실행되도록 등록합니다.
macOS는 launchd, Ubuntu는 cron을 사용합니다. AI 이용 비용이 발생할 수 있습니다.
공개 편집기 npm 의존성 변경을 선택한 AI에 검토 요청하고 결과를 초안 PR 본문으로 사용합니다.
전체 시스템을 자동 업데이트하거나 자동 병합하지 않습니다.

- 준비: npm, Node.js, Git, gh, 인증된 AI CLI, GPG 서명 및 GitHub 푸시 권한.
- `jisu deps run`: 예약을 기다리지 않고 실행합니다. 변경이 없거나 기존 PR이 있으면 새 PR을 만들지 않습니다.
- `jisu deps off`: 예약을 해제합니다. 로그는 `~/.local/share/jisu/weekly.log`에서 확인합니다.

## 12. 업데이트와 제거
{: #update}

마지막 확인 후 14일이 지난 첫 대화형 실행에서 GitHub Releases의 최신 버전을 확인합니다.
셸을 열 때마다 실행하지 않으며, 예약 서비스나 자동 설치는 없습니다. 확인 실패 시에도 명령은 계속됩니다.
버전 조회와 파일 출력 등은 알림 대상에서 제외됩니다. 확인 시각은 `~/.cache/jisu/release-check`에 저장합니다(XDG_CACHE_HOME 지원).
알림을 끄려면 셸 설정에 `export JISU_UPDATE_CHECK=0`을 추가하세요. 다시 사용하려면 해당 줄을 지우고 새 셸을 여세요.

```bash
jisu upgrade
jisu version
jisu check
```

**update**는 설치된 프로그램을 갱신합니다. **apply**는 관리하는 공통 설정을 백업한 다음 패키지 버전으로 덮어씁니다.
직접 편집한 내용이 있다면 차이를 먼저 검토하세요. Touch ID 명령만 업데이트할 때는 apply가 필요 없습니다.
Git 복제본에서 실행한 경우 패키지 관리자가 아니라 Git으로 갱신합니다. `~/.local/share/archdsp-devenv`에 설치한 경우에는 sudo 없이 GitHub Releases에서 받아 갱신합니다.

제거하려면 등록한 경우에만 `jisu deps off`와 `jisu alias --remove`를 먼저 실행한 뒤
`jisu uninstall`을 사용하세요. 개인 설정과 별도 설치한 프로그램은 유지됩니다.

## 13. 문제 해결
{: #trouble}

### command not found: jisu

새 터미널을 열고 `command -v jisu`를 실행합니다. macOS는 `brew list --versions jisu`,
Ubuntu는 `apt-cache policy jisu`로 설치 여부를 확인합니다. 별칭만 없으면 PATH에 `~/.local/bin`이 있는지 확인합니다.

### direnv: .envrc is blocked

홈의 미승인 파일은 자동 실행하지 않습니다. 기존 사용자는 `jisu apply` 후 셸을 새로 열면 홈 차단 안내만 숨겨집니다.
프로젝트의 경고는 의도적으로 유지합니다. `direnv status`에서 대상 경로를 확인하고 내용을 검토한 후에만 승인하세요.

### Git 계정이나 서명이 예상과 다를 때

대상 저장소에서 아래 명령으로 설정의 출처를 확인하세요. 경로별 계정 설정이 전역값보다 우선할 수 있습니다.

```bash
git config --show-origin --get user.email
git config --show-origin --get commit.gpgsign
git log -1 --format='%h %G?'
```

해결되지 않으면 [이슈](https://github.com/archdsp/devenv/issues)에 OS, jisu 버전, 재현 순서를 남겨주세요. 개인 정보는 제외하세요.
