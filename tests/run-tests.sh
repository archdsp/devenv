#!/usr/bin/env bash
#
# dotfiles 단위테스트
# ─────────────────────────────────────────────────────────────
# 설정 파일들이 "최소한 깨지지 않았는지" 검증한다:
#   - 셸 스크립트 문법 (bash / zsh / fish)
#   - .gitconfig 파싱 가능 여부
#   - JSON / TOML 유효성
#   - Emacs Lisp 괄호 균형
#
# 도구가 없는 환경에서는 해당 검사를 SKIP 처리하므로
# macOS / Linux / 최소 컨테이너 어디서든 안전하게 실행된다.
# 실패가 하나라도 있으면 종료코드 1.
# ─────────────────────────────────────────────────────────────
set -u

# 리포 루트로 이동 (이 스크립트는 tests/ 안에 있다)
cd "$(dirname "$0")/.." || exit 2

if [ -t 1 ]; then
  C_G=$'\033[32m'; C_R=$'\033[31m'; C_Y=$'\033[33m'; C_B=$'\033[1m'; C_0=$'\033[0m'
else
  C_G=''; C_R=''; C_Y=''; C_B=''; C_0=''
fi

pass=0 fail=0 skip=0

ok()   { pass=$((pass + 1)); printf '  [%sPASS%s] %s\n' "$C_G" "$C_0" "$1"; }
nok()  { fail=$((fail + 1)); printf '  [%sFAIL%s] %s\n' "$C_R" "$C_0" "$1"
         [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/         /'; return 0; }
skp()  { skip=$((skip + 1)); printf '  [%sSKIP%s] %s\n' "$C_Y" "$C_0" "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }
sec()  { printf '\n%s== %s ==%s\n' "$C_B" "$1" "$C_0"; }

# check <설명> <검사 명령...>  — 명령 성공 시 PASS, 실패 시 FAIL(에러출력 포함)
check() {
  local desc="$1"; shift
  local out
  if out=$("$@" 2>&1); then ok "$desc"; else nok "$desc" "$out"; fi
}

BASH_FILES=".bash_profile .bash_logout .profile \
devenv/shell/interactive.sh devenv/shell/prompt.sh scripts/setup-dev.sh scripts/github-ssh.sh scripts/github-ssh-sync.sh scripts/github-ssh-install.sh scripts/upgrade-user.sh tests/dev-prompt.sh tests/dev-github-ssh.sh tests/dev-upgrade-user.sh \
.config/bash/.bashrc .config/bash/bash_aliases \
.config/bash/bash_functions .config/bash/bash_variables .config/bash/config"

ZSH_FILES=".zshrc .config/zsh/aliases .config/zsh/config \
devenv/shell/interactive.sh devenv/shell/prompt.sh devenv/shell/cpu.zsh \
.config/zsh/functions .config/zsh/variables"

FISH_FILES=".config/fish/config.fish"
JSON_FILES=".claude/settings.json devenv/cursor/settings.json"
TOML_FILES=".codex/config.toml devenv/shell/starship.toml devenv/shell/atuin.toml"
ELISP_FILES=".emacs .emacs.d/init.el .emacs.d/cursor-like.el"

sec "셸 문법: bash"
if have bash; then
  for f in $BASH_FILES; do [ -f "$f" ] && check "bash -n $f" bash -n "$f"; done
else skp "bash 미설치"; fi

sec "셸 문법: zsh"
if have zsh; then
  for f in $ZSH_FILES; do [ -f "$f" ] && check "zsh -n $f" zsh -n "$f"; done
else skp "zsh 미설치"; fi

sec "셸 문법: fish"
if have fish; then
  for f in $FISH_FILES; do [ -f "$f" ] && check "fish -n $f" fish -n "$f"; done
else skp "fish 미설치 ($FISH_FILES)"; fi

sec "git 설정 파싱"
if have git; then
  [ -f .gitconfig ] && check ".gitconfig 파싱" git config -f .gitconfig --list
else skp "git 미설치"; fi

sec "셸 프롬프트"
if have gpg && have gpgconf && have ssh-keygen; then
  check "GPG 기본 키·서브키 생성 및 SSH 공개키 복사" bash tests/dev-gpg.sh
  check "내려받은 GPG 키 파일 import와 서명 설정" bash tests/dev-gpg-import.sh
else skp "GPG 또는 OpenSSH 미설치"; fi
check "회사 경로 GitHub SSH 키 전환" bash tests/dev-github-ssh.sh
check "사용자 로컬 설치 업그레이드" bash tests/dev-upgrade-user.sh
check "rebase 백업·충돌 해결·중단·복원·병합선" bash tests/dev-rebase.sh
check "Ubuntu Byobu 및 한영 전환" bash tests/dev-ubuntu-input.sh
check "홈 설정 로컬 보존 및 스테이징 차단" bash tests/dev-home-local.sh
check "Git 계정과 원격 인증정보 보호" bash tests/dev-env.sh
if have node; then check "MCP 인증정보 거부 및 동명 설정 보호" bash tests/dev-mcp.sh; fi
if have node; then check "Cursor SSH GPG 에이전트 포워딩 설정" bash tests/dev-cursor.sh; fi
check "Git 그래프·체리픽·HEAD 수정·rebase 예시" bash tests/dev-graph.sh
check "도움말·자동완성·Git 트리·정리 화면" bash tests/dev-interface.sh
check "선택 설치·삭제와 14일 업데이트 확인" bash tests/dev-menu.sh
check "Origin 미러와 계정 분리" bash tests/dev-origin.sh
check "회사 워크스페이스 경로 지정" bash tests/dev-work-scope.sh
check "도구 설치에 Origin·Grok 포함" bash tests/dev-tools.sh
if have git && have bash; then check "jisu 별칭·문서 훅·관리 메뉴" bash tests/dev-jisu.sh; fi
if have bash && have zsh; then
  check "셸 설치·복구 및 SSH 제외" bash tests/dev-terminal.sh
  if have direnv; then check "direnv 홈 차단과 프로젝트 전환" bash tests/dev-direnv.sh; fi
  if have vim; then check "개인 설정 취소·반복 실행" bash tests/dev-setup.sh; else skp "vim 미설치"; fi
  check "개인/회사 경로, 프로세스, CPU 시간" bash tests/dev-prompt.sh
  if have starship && have git; then
    check "Starship 실행 결과와 서명 표시" bash tests/dev-prompt.sh render
  else skp "Starship 또는 git 미설치"; fi
else skp "bash 또는 zsh 미설치"; fi

sec "JSON 유효성"
if have python3; then
  for f in $JSON_FILES; do
    [ -f "$f" ] && check "JSON $f" python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$f"
  done
else skp "python3 미설치 (JSON)"; fi

sec "TOML 유효성"
if have python3 && python3 -c 'import tomllib' 2>/dev/null; then
  for f in $TOML_FILES; do
    [ -f "$f" ] && check "TOML $f" python3 -c 'import tomllib,sys; tomllib.load(open(sys.argv[1],"rb"))' "$f"
  done
else skp "python3 tomllib 없음 (TOML, Python 3.11+ 필요)"; fi

sec "Emacs Lisp 괄호 균형"
if have emacs; then
  check "Doom inline completion" emacs -Q --batch -l tests/editor-inline.el
  for f in $ELISP_FILES; do
    [ -f "$f" ] || continue
    check "check-parens $f" emacs -Q --batch --eval \
      "(condition-case e (progn (find-file \"$f\") (check-parens)) (error (princ (error-message-string e)) (kill-emacs 1)))"
  done
else skp "emacs 미설치 (elisp)"; fi

sec "Claude 슬래시 명령 프론트매터"
if [ -d .claude/commands ]; then
  found=0
  for f in .claude/commands/*.md; do
    [ -f "$f" ] || continue
    found=1
    # YAML 프론트매터(--- 로 시작)와 description 키가 있는지 검사
    if [ "$(head -n 1 "$f")" = "---" ] && grep -q '^description:' "$f"; then
      ok "frontmatter $f"
    else
      nok "frontmatter $f" "YAML 프론트매터(--- 로 시작 + description: 키)가 필요합니다"
    fi
  done
  [ "$found" -eq 0 ] && skp ".claude/commands/*.md 없음"
else skp ".claude/commands 디렉터리 없음"; fi

printf '\n%s결과:%s %s%d passed%s, %s%d failed%s, %s%d skipped%s\n' \
  "$C_B" "$C_0" "$C_G" "$pass" "$C_0" "$C_R" "$fail" "$C_0" "$C_Y" "$skip" "$C_0"

[ "$fail" -eq 0 ]
