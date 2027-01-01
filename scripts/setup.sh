#!/usr/bin/env bash
# Keep Git's literal ~/ includes and defer shell startup variables to login.
# shellcheck disable=SC2088,SC2016
# Personal setup. Never copy the repository owner's home directory.
set -euo pipefail
# shellcheck source=scripts/menu.sh
source "$(dirname "$0")/menu.sh"
# shellcheck source=scripts/work-scope.sh
source "$(dirname "$0")/work-scope.sh"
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
  if [[ -t 0 && -t 2 ]] && command -v fzf >/dev/null; then
    local title=$1
    shift
    printf '%s\n' "$@" | FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --height=50% --border --layout=reverse --no-sort --prompt="$title › " --header='Enter 선택  Esc 뒤로'
    return
  fi
  printf '%s\n' "$1" >&2
  shift
  select answer in "$@"; do
    if [[ -n $answer ]]; then printf '%s' "$answer"; return; fi
    echo '번호를 선택하세요.' >&2
  done
  exit 1
}
printf '\n=== jisu | %s ===\n' "$os"
profile="$dest/git/user.gitconfig"
company="$dest/git/work.gitconfig"
mode=full
setting() { git config -f "$1" --get "$2" 2>/dev/null || :; }
old_personal=$profile
if [[ ! -s $profile ]]; then old_personal="$dest/git/personal.gitconfig"; fi
author=$(setting "$old_personal" user.name)
email=$(setting "$old_personal" user.email)
work_author=$(setting "$company" user.name)
work_email=$(setting "$company" user.email)
editor=$(cat "$dest/editor" 2>/dev/null || echo '기본')
shell=$(cat "$dest/shell" 2>/dev/null || basename "${SHELL:-bash}")
alias_old=$(head -1 "$dest/aliases" 2>/dev/null || :)
key='' auth=skip packages=skip
company_cwd=
if company_cwd=$(devenv_company_root); then :; else company_cwd=; fi
if [[ -n ${1:-} && $1 != --full ]]; then echo 'Usage: jisu setup [--full]' >&2; exit 2; fi
if [[ ${1:-} != --full && ( -f $dest/interactive.sh || -s $old_personal ) ]]; then
  choices=("editor   편집기: $editor" "shell    셸 연결: $shell" "personal 개인 Git: $author $email" "work     회사 Git: $work_author $work_email" "alias    별칭: ${alias_old:-없음}" 'login    GitHub · Origin 로그인' 'packages 프로그램 선택' 'full     전체 설정' 'gpg      GPG 키 관리')
  if [[ -t 0 && -t 1 ]] && command -v fzf >/dev/null; then
    selected=$(printf '%s\n' "${choices[@]}" | FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --height=70% --layout=reverse --no-sort --border=rounded --bind='ctrl-e:accept' --prompt='설정 › ' --header='↑↓ 이동  Ctrl-E 수정  Enter 선택  Esc 뒤로') || exit 0
  else
    selected=$(choose '변경할 설정' "${choices[@]}" quit)
  fi
  mode=${selected%% *}
  case $mode in
    quit) exit 0 ;;
    gpg) exec bash "$root/scripts/gpg.sh" "$author" "$email" ;;
    work) [[ -n $company_cwd ]] || { echo '회사 Git은 ~/Workspaces/<회사명>에서 설정하세요.' >&2; exit 2; } ;;
    packages) exec bash "$root/scripts/packages.sh" ;;
    login) auth=login ;;
  esac
fi
editing() { [[ $mode == full || $mode == "$1" ]]; }
if editing editor; then
editor=$(choose '편집기' emacs nvim vim doomemacs)
if [[ $mode == editor && $editor == nvim ]]; then
  packages=$(choose 'Neovim + LSP + 플러그인 설치' install skip)
fi
fi
if editing shell; then
shell=$(choose '대화형 셸' zsh bash)
fi
if editing personal; then
read -rp "개인 Git 이름 [$author]: " value
author=${value:-$author}
read -rp "개인 Git 이메일 [$email]: " value
email=${value:-$email}
[[ -n $author && $email == ?*@?* && $email != *' '* ]] || { echo '이름과 이메일을 확인하세요.'; exit 1; }
if [[ -t 0 ]] && command -v gpg >/dev/null && ! gpg --with-colons --list-secret-keys | grep '^sec:' >/dev/null; then
  read -rp 'GPG 키가 없습니다. 지금 생성 도우미를 열까요? [y/N] ' create_key
  if [[ $create_key == [yY] ]]; then bash "$root/scripts/gpg.sh" "$author" "$email"; fi
fi
read -rp 'GPG 서명 키 지문 (Enter: 기존 설정 유지): ' key
if [[ -n $key ]]; then
  [[ $key =~ ^[[:xdigit:]]{40}$ || $key =~ ^[[:xdigit:]]{64}$ ]] || exit 1
  gpg --list-secret-keys "$key" >/dev/null
fi
fi
if [[ $mode == full ]]; then
auth=$(choose 'GitHub · Origin HTTPS 인증' skip login)
packages=$(choose '시스템 도구 설치 (기본: 개발 도구 + AI 앱 + Anaconda)' install skip)
fi
alias_name=
existing_alias=
if [[ $mode == alias && -n $alias_old ]]; then
  read -rp "새 별칭 [$alias_old] (-: 삭제): " alias_name
  [[ -n $alias_name && $alias_name != "$alias_old" ]] || exit 0
  if [[ $alias_name != - ]]; then bash "$root/scripts/personal.sh" alias "$alias_name" --replace-check; fi
elif ! editing alias; then :
elif [[ -s $dest/aliases ]]; then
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
use_work=n
if [[ $mode == work ]]; then
  [[ -n $company_cwd ]] || { echo '회사 Git은 ~/Workspaces/<회사명>에서 설정하세요.' >&2; exit 2; }
  use_work=y
elif [[ $mode == full && -n $company_cwd ]]; then
  read -rp '회사 Git 프로필 추가·수정? (Enter: 기존 설정 유지) [y/N] ' use_work
elif [[ $mode == full ]]; then
  echo '회사 Git·GPG는 ~/Workspaces/<회사명>에서 설정합니다.'
fi
if [[ $use_work == [yY] ]]; then
  [[ -n $company_cwd ]] || { echo '회사 Git은 ~/Workspaces/<회사명>에서 설정하세요.' >&2; exit 2; }
  default_work=$company_cwd
  read -rp "회사 폴더 [$default_work]: " work
  work=${work:-$default_work}
  work=${work/#\~\//$HOME/}
  work=${work%/}
  devenv_valid_company_path "$work" >/dev/null || { echo '회사 경로는 ~/Workspaces/<회사명> 아래여야 합니다.' >&2; exit 2; }
  case "/$work/" in */../*|*/./*|*'*'*|*'?'*|*'['*|*\\*) echo '올바른 경로가 아닙니다.' >&2; exit 2 ;; esac
  read -rp "회사 Git 이름 [$work_author]: " value
  work_author=${value:-$work_author}
  read -rp "회사 Git 이메일 [$work_email]: " value
  work_email=${value:-$work_email}
  [[ -n $work_author && $work_email == ?*@?* && $work_email != *' '* ]] || exit 2
  read -rp '회사 GPG 지문 (Enter: 기존 유지, 신규는 끔 / -: 끄기): ' work_key
  sign=''
  if [[ $work_key == - ]]; then work_key=; sign=false
  elif [[ -z $(setting "$company" commit.gpgsign) ]]; then sign=false; fi
  if [[ -n $work_key ]]; then
    [[ $work_key =~ ^[[:xdigit:]]{40}$ || $work_key =~ ^[[:xdigit:]]{64}$ ]] || exit 2
    gpg --list-secret-keys "$work_key" >/dev/null
  fi
  printf '회사: %s <%s> · %s\n' "$work_author" "$work_email" "$work"
  if [[ -t 0 ]]; then
    read -rp '회사 GPG 서브키 갱신과 UID 이메일을 지금 수정할까요? [y/N] ' company_gpg
    if [[ $company_gpg == [yY] ]]; then bash "$root/scripts/gpg.sh" "$work_author" "$work_email"; fi
  fi
fi
printf '\n%s | %s | %s | GitHub: %s | packages: %s\n' "$os" "$editor" "$shell" "$auth" "$packages"
if [[ $mode == personal ]]; then printf '개인: %s <%s>\n' "$author" "$email"; fi
if [[ $mode == alias ]]; then printf '별칭: %s → %s\n' "${alias_old:-없음}" "${alias_name:-유지}"; fi
confirm=$(menu_review)
if [[ $confirm == edit ]]; then exec bash "$0" "$@"; fi
[[ $confirm == [yY] ]] || { echo '취소했습니다.'; exit 0; }
if editing editor; then
case $editor in
  emacs) cmd='emacs -nw'; pkg=emacs ;;
  doomemacs) cmd='emacs -nw'; pkg=emacs ;;
  nvim) cmd=nvim; pkg=neovim ;;
  vim) cmd=vim; pkg=vim ;;
esac
fi
if [[ $packages == install ]]; then
  if [[ $mode == full ]]; then bash "$root/scripts/tools.sh"; fi
  if [[ -x $HOME/anaconda3/bin/conda ]]; then export PATH="$HOME/anaconda3/bin:$PATH"; fi
  if [[ $editor == nvim ]]; then
    bash "$root/scripts/setup-editors.sh" --nvim
  elif [[ $os == macos ]]; then
    brew install "$pkg"
  else
    sudo apt-get install -y "$pkg"
  fi
  if [[ $editor == doomemacs ]]; then bash "$root/scripts/setup-editors.sh"; fi
fi
required=(git)
if editing shell; then required+=("$shell"); fi
if editing editor; then required+=("${cmd%% *}"); fi
for tool in "${required[@]}"; do
  command -v "$tool" >/dev/null || { echo "Missing: $tool"; exit 1; }
done
if editing editor && [[ $editor == doomemacs ]]; then command -v doom >/dev/null || { echo 'Doom CLI required'; exit 1; }; fi
mkdir -p "$dest/git" "$HOME/.local/share/devenv"
save=$(mktemp -d "$HOME/.local/share/devenv/profile.XXXXXXXX")
rc="$HOME/.${shell}rc"
for file in "$HOME/.gitconfig" "$profile" "$rc" "$HOME/.bash_profile" "$dest/editor" "$dest/shell" "$dest/work-root" "$dest/git/"{scope,work}.gitconfig; do
  if [[ -f $file ]]; then cp -p "$file" "$save/"; fi
done
if [[ -n $work ]]; then
  mkdir -p "$work" "$(devenv_workspaces_root)"
  work=$(cd "$work" && pwd -P)
  devenv_valid_company_path "$work" >/dev/null || { echo '회사 경로는 ~/Workspaces/<회사명> 아래여야 합니다.' >&2; exit 2; }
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
  fi
  if [[ -n $sign ]]; then
    git config -f "$company" commit.gpgsign "$sign"
    git config -f "$company" tag.gpgsign "$sign"
  fi
  workspaces=$(cd "$(devenv_workspaces_root)" && pwd -P)
  scope=$(mktemp "$dest/git/scope.XXXXXXXX")
  git config -f "$scope" "includeIf.gitdir:$workspaces/*/.path" '~/.config/devenv/git/work.gitconfig'
  mv "$scope" "$dest/git/scope.gitconfig"
  printf '%s\n' "$workspaces" > "$dest/work-root"
fi
if [[ $auth == login ]]; then
  gh auth login --hostname github.com --git-protocol https --web
  gh auth setup-git --hostname github.com
  if ! command -v origin >/dev/null; then
    curl -fsSL https://downloads.cursor.com/origin/install.sh | sh
    export PATH="$HOME/.local/bin:$PATH"
  fi
  if [[ -d $HOME/.git && ! -L $HOME/.git ]]; then
    if ! (cd "$HOME" && origin auth status) >/dev/null 2>&1; then
      (cd "$HOME" && origin auth login --local)
    fi
    (cd "$HOME" && origin auth setup-git --local)
  else
    if ! origin auth status >/dev/null 2>&1; then origin auth login --local; fi
    if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then origin auth setup-git --local; fi
  fi
fi
if [[ $mode == full || ( $mode == shell && ! -f $dest/interactive.sh ) ]]; then
  bash "$root/scripts/terminal.sh" apply
elif [[ $mode == shell ]]; then
  bash "$root/scripts/terminal.sh" refresh-shell
fi
if editing personal; then
for section in user author committer; do
  git config -f "$profile" "$section.name" "$author"
  git config -f "$profile" "$section.email" "$email"
done
if [[ -n $key ]]; then
  git config -f "$profile" user.signingkey "$key"
  git config -f "$profile" gpg.format openpgp
  git config -f "$profile" commit.gpgsign true
fi
fi
if editing editor; then
  git config -f "$profile" core.editor "$cmd"
  printf '%s\n' "$cmd" > "$dest/editor"
fi
if editing personal || editing work || editing editor; then
for part in common user; do
  if [[ $mode != full && ! -s $dest/git/$part.gitconfig ]]; then continue; fi
  inc="~/.config/devenv/git/$part.gitconfig"
  if ! git config --global --fixed-value --get-all include.path "$inc" >/dev/null; then
    git config --global --add include.path "$inc"
  fi
done
if [[ -f $dest/git/scope.gitconfig ]]; then
  git config --global --fixed-value --unset-all include.path '~/.config/devenv/git/scope.gitconfig' || [ "$?" = 5 ]
  git config --global --add include.path '~/.config/devenv/git/scope.gitconfig'
fi
fi
if editing shell; then
printf '%s\n' "$shell" > "$dest/shell"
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
fi
if [[ -n $alias_name ]]; then
  if [[ -n $alias_old ]]; then bash "$root/scripts/personal.sh" alias --remove; fi
  if [[ $alias_name != - ]]; then
    if ! bash "$root/scripts/personal.sh" alias "$alias_name"; then
      if [[ -n $alias_old ]]; then bash "$root/scripts/personal.sh" alias "$alias_old"; fi
      exit 1
    fi
  fi
fi
bash "$root/scripts/home-local.sh" >&2
# Home-only GitHub → Origin mirror. Never create for company workspace repos.
home_remote_slug() {
  local url=$1
  url=${url%.git}
  url=${url%/}
  case $url in
    https://github.com/*) url=${url#https://github.com/} ;;
    https://origin.cursor.com/*) url=${url#https://origin.cursor.com/} ;;
    git@github.com:*) url=${url#git@github.com:} ;;
    git@origin.cursor.com:*) url=${url#git@origin.cursor.com:} ;;
    *) return 1 ;;
  esac
  [[ $url == [A-Za-z0-9]*/[A-Za-z0-9]* ]] || return 1
  printf '%s\n' "$url"
}
json_string() {
  printf '%s' "$1" | sed -n "s/.*\"$2\"[[:space:]]*:[[:space:]]*\"\\([^\"]*\\)\".*/\\1/p"
}
setup_home_mirror() {
  local origin_slug github_slug view_json status_json mirror_status answer
  devenv_in_company && return 0
  [[ -d $HOME/.git && ! -L $HOME/.git ]] || return 0
  command -v origin >/dev/null || return 0
  command -v node >/dev/null || { echo '홈 미러 확인에는 node가 필요합니다.' >&2; return 0; }
  origin_slug=$(git -C "$HOME" remote get-url origin 2>/dev/null) || return 0
  github_slug=$(git -C "$HOME" remote get-url github 2>/dev/null) || return 0
  origin_slug=$(home_remote_slug "$origin_slug") || return 0
  github_slug=$(home_remote_slug "$github_slug") || return 0
  view_json=$(cd "$HOME" && origin repo view "$origin_slug" --json mirrorStatus 2>/dev/null) || {
    echo '홈 미러 상태를 확인하지 못했습니다. Origin 로그인을 확인하세요.' >&2
    return 0
  }
  status_json=$(cd "$HOME" && origin repo mirror status -R "$origin_slug" --json mirrorStatus 2>/dev/null) || status_json=
  mirror_status=$(json_string "$view_json" mirrorStatus)
  [[ -n $mirror_status ]] || mirror_status=$(json_string "$status_json" mirrorStatus)
  (cd "$HOME" && origin repo mirror status -R "$origin_slug") || true
  if [[ -n $mirror_status && $mirror_status != no-mirror ]]; then
    echo "홈 미러가 이미 있습니다 ($mirror_status). 다시 만들지 않습니다."
    return 0
  fi
  echo "미러 생성은 GitHub 저장소 $github_slug 를 원본으로 받습니다. Origin $origin_slug 와 연결합니다."
  echo '이 프로젝트의 공개 배포 방향은 Origin에서 GitHub입니다. create-mirrored는 GitHub → Origin inbound 미러입니다.'
  answer=n
  read -rp "홈 GitHub → Origin 미러를 만들까요? ($github_slug) [y/N] " answer || answer=n
  [[ $answer == [yY] ]] || { echo '홈 미러를 만들지 않았습니다.'; return 0; }
  if ! node "$root/scripts/lib/origin.cjs" origin mirror create "$github_slug" --confirm; then
    echo "홈 미러 생성을 확인하세요: jisu origin mirror create $github_slug --confirm" >&2
  fi
}
setup_home_mirror
if [[ -n $existing_alias ]]; then
  bash "$root/scripts/personal.sh" alias "$existing_alias" || echo '기존 별칭을 유지했습니다. 상태 명령 충돌을 확인하세요.' >&2
fi
printf '백업: %s\n시작: exec %s -l\n' "$save" "$shell"
