#!/usr/bin/env bash
# Keep Git's literal ~/ includes and defer shell startup variables to login.
# shellcheck disable=SC2088,SC2016
# Personal setup. Never copy the repository owner's home directory.
set -euo pipefail
umask 077
root=$(cd "$(dirname "$0")/.." && pwd)
dest="$HOME/.config/devenv"
export PATH="$HOME/.local/bin:$PATH"
case $(uname -s) in
  Darwin) os=macos ;;
  Linux)
    # shellcheck disable=SC1091
    . /etc/os-release
    [[ $ID == ubuntu && ${VERSION_ID%%.*} -ge 24 ]] || { echo "Ubuntu 24.04+ required"; exit 1; }
    os=ubuntu ;;
  *) echo "Use the matching OS branch"; exit 1 ;;
esac
choose() {
  local answer
  printf '%s\n' "$1" >&2
  shift
  select answer in "$@"; do
    if [[ -n $answer ]]; then printf '%s' "$answer"; return; fi
    echo '번호를 선택하세요.' >&2
  done
  exit 1
}
printf '\n=== jisu | %s ===\n' "$os"
editor=$(choose '편집기' emacs nvim vim doomemacs)
shell=$(choose '대화형 셸' zsh bash)
read -rp '개인 Git 이름: ' author
read -rp '개인 Git 이메일: ' email
[[ -n $author && $email == ?*@?* && $email != *' '* ]] || { echo '이름과 이메일을 확인하세요.'; exit 1; }
read -rp 'GPG 서명 키 지문 (Enter: 기존 설정 유지): ' key
if [[ -n $key ]]; then
  [[ $key =~ ^[[:xdigit:]]{40}$ || $key =~ ^[[:xdigit:]]{64}$ ]] || exit 1
  gpg --list-secret-keys "$key" >/dev/null
fi
auth=$(choose 'GitHub HTTPS 인증' skip login)
packages=$(choose '시스템 도구 설치 (기본: 개발 도구 + AI 앱 + Anaconda)' install skip)
alias_name=
existing_alias=
if [[ -s $dest/aliases ]]; then
  existing_alias=$(head -1 "$dest/aliases")
  printf '기존 별칭 유지: %s\n' "$existing_alias"
else
  suggestion=$(printf '%s\n' "$author" | LC_ALL=C awk '{print tolower($NF)}')
  if [[ ! $suggestion =~ ^[a-z][a-z0-9_-]{0,30}$ ]]; then suggestion=; fi
  while :; do
    read -rp "개인 명령어 [${suggestion:-건너뛰기}] (-: 생략): " alias_name
    alias_name=${alias_name:-$suggestion}
    if [[ -z $alias_name || $alias_name == - ]]; then alias_name=; break; fi
    if bash "$root/scripts/personal.sh" alias "$alias_name" --check; then
      printf '명령: %s · %s-status · %scat (jisu 유지)\n' "$alias_name" "$alias_name" "${alias_name:0:1}"
      break
    fi
    echo '사용할 수 없는 이름입니다. 영문 소문자로 시작하는 다른 이름 또는 -를 입력하세요.'
  done
fi
work=
read -rp '회사 Git 프로필 추가·수정? (Enter: 기존 설정 유지) [y/N] ' use_work
if [[ $use_work == [yY] ]]; then
  default_work="$HOME/Workspaces/Work"
  if [[ -s $dest/work-root ]]; then default_work=$(cat "$dest/work-root"); fi
  read -rp "회사 저장소 상위 폴더 [$default_work]: " work
  work=${work:-$default_work}
  work=${work/#\~\//$HOME/}
  work=${work%/}
  [[ $work == "$HOME/"* && $work != "$HOME/" ]] || { echo '홈 아래 전용 폴더를 입력하세요.' >&2; exit 2; }
  case "/$work/" in */../*|*/./*|*'*'*|*'?'*|*'['*|*\\*) echo '올바른 경로가 아닙니다.' >&2; exit 2 ;; esac
  read -rp '회사 Git 이름: ' work_author
  read -rp '회사 Git 이메일: ' work_email
  [[ -n $work_author && $work_email == ?*@?* && $work_email != *' '* ]] || exit 2
  read -rp '회사 GPG 키 지문 (Enter: 회사 자동 서명 끄기): ' work_key
  if [[ -n $work_key ]]; then
    [[ $work_key =~ ^[[:xdigit:]]{40}$ || $work_key =~ ^[[:xdigit:]]{64}$ ]] || exit 2
    gpg --list-secret-keys "$work_key" >/dev/null
  fi
  printf '회사: %s <%s> · %s\n' "$work_author" "$work_email" "$work"
fi
printf '\n%s | %s | %s | GitHub: %s | packages: %s\n' "$os" "$editor" "$shell" "$auth" "$packages"
read -rp '사용자 Git 설정과 선택한 셸에 적용할까요? [y/N] ' confirm
[[ $confirm == [yY] ]] || { echo '취소했습니다.'; exit 0; }
case $editor in
  emacs) cmd='emacs -nw'; pkg=emacs ;;
  doomemacs) cmd='emacs -nw'; pkg=emacs ;;
  nvim) cmd=nvim; pkg=neovim ;;
  vim) cmd=vim; pkg=vim ;;
esac
if [[ $packages == install ]]; then
  bash "$root/scripts/tools.sh"
  if [[ -x $HOME/anaconda3/bin/conda ]]; then export PATH="$HOME/anaconda3/bin:$PATH"; fi
  if [[ $os == macos ]]; then
    brew install "$pkg"
  else
    sudo apt-get install -y "$pkg"
  fi
  if [[ $editor == doomemacs ]]; then bash "$root/scripts/setup-editors.sh"; fi
fi
for tool in "$shell" "${cmd%% *}" git; do
  command -v "$tool" >/dev/null || { echo "Missing: $tool"; exit 1; }
done
if [[ $editor == doomemacs ]]; then command -v doom >/dev/null || { echo 'Doom CLI required'; exit 1; }; fi
mkdir -p "$dest/git" "$HOME/.local/share/devenv"
save=$(mktemp -d "$HOME/.local/share/devenv/profile.XXXXXXXX")
rc="$HOME/.${shell}rc"
profile="$dest/git/user.gitconfig"
for file in "$HOME/.gitconfig" "$profile" "$rc" "$HOME/.bash_profile" "$dest/editor" "$dest/work-root" "$dest/git/"{scope,work}.gitconfig; do
  if [[ -f $file ]]; then cp -p "$file" "$save/"; fi
done
if [[ -n $work ]]; then
  mkdir -p "$work"
  work=$(cd "$work" && pwd -P)
  physical_home=$(cd "$HOME" && pwd -P)
  [[ $work == "$physical_home/"* ]] || { echo '홈 외부 경로는 사용할 수 없습니다.' >&2; exit 2; }
  case "$work" in *'*'*|*'?'*|*'['*|*\\*|*$'\n'*) exit 2 ;; esac
  company="$dest/git/work.gitconfig"
  for section in user author committer; do
    git config -f "$company" "$section.name" "$work_author"
    git config -f "$company" "$section.email" "$work_email"
  done
  if [[ -n $work_key ]]; then
    git config -f "$company" user.signingkey "$work_key"
    git config -f "$company" gpg.format openpgp
    sign=true
  else
    sign=false
  fi
  git config -f "$company" commit.gpgsign "$sign"
  git config -f "$company" tag.gpgsign "$sign"
  scope=$(mktemp "$dest/git/scope.XXXXXXXX")
  git config -f "$scope" "includeIf.gitdir:$work/.path" '~/.config/devenv/git/work.gitconfig'
  mv "$scope" "$dest/git/scope.gitconfig"
  printf '%s\n' "$work" > "$dest/work-root"
fi
if [[ $auth == login ]]; then
  gh auth login --hostname github.com --git-protocol https --web
  gh auth setup-git --hostname github.com
fi
bash "$root/scripts/terminal.sh" apply
for section in user author committer; do
  git config -f "$profile" "$section.name" "$author"
  git config -f "$profile" "$section.email" "$email"
done
git config -f "$profile" core.editor "$cmd"
if [[ -n $key ]]; then
  git config -f "$profile" user.signingkey "$key"
  git config -f "$profile" gpg.format openpgp
  git config -f "$profile" commit.gpgsign true
fi
for part in common user; do
  inc="~/.config/devenv/git/$part.gitconfig"
  if ! git config --global --fixed-value --get-all include.path "$inc" >/dev/null; then
    git config --global --add include.path "$inc"
  fi
done
if [[ -f $dest/git/scope.gitconfig ]]; then
  git config --global --fixed-value --unset-all include.path '~/.config/devenv/git/scope.gitconfig' || [ "$?" = 5 ]
  git config --global --add include.path '~/.config/devenv/git/scope.gitconfig'
fi
printf '%s\n' "$cmd" > "$dest/editor"
hook='[ ! -r "$HOME/.config/devenv/interactive.sh" ] || . "$HOME/.config/devenv/interactive.sh"'
grep -Fqx "$hook" "$rc" 2>/dev/null || printf '\n%s\n' "$hook" >> "$rc"
if [[ $shell == bash ]]; then
  login="$HOME/.bash_profile"
  for file in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
    if [[ -f $file ]]; then login=$file; break; fi
  done
  if ! grep -Fq '.bashrc' "$login" 2>/dev/null; then
    if [[ -f $login ]]; then cp -p "$login" "$save/"; fi
    printf '\n%s\n' 'if [ -n "${BASH_VERSION:-}" ]; then case $- in *i*) . "$HOME/.bashrc" ;; esac; fi' >> "$login"
  fi
fi
if [[ -n $alias_name ]]; then bash "$root/scripts/personal.sh" alias "$alias_name"; fi
if [[ -n $existing_alias ]]; then
  bash "$root/scripts/personal.sh" alias "$existing_alias" || echo '기존 별칭을 유지했습니다. 상태 명령 충돌을 확인하세요.' >&2
fi
printf '백업: %s\n시작: exec %s -l\n' "$save" "$shell"
