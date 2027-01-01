#!/usr/bin/env bash
set -euo pipefail
umask 077
# shellcheck source=scripts/work-scope.sh
source "$(dirname "$0")/work-scope.sh"
section() {
  if [[ -t 1 && -z ${NO_COLOR:-} ]]; then printf '\n\033[1;36m◆  %s\033[0m\n' "$1"
  else printf '\n◆  %s\n' "$1"; fi
}
pick() {
  local title=$1 i=0 line number
  shift
  if [[ ${JISU_GPG_TUI:-0} == 1 && -t 0 && -t 1 ]] && command -v fzf >/dev/null; then
    local -a extra
    extra=(--header='↑↓ 이동   Enter 선택   Esc 뒤로 / 취소')
    if [[ $title == '키 관리' ]]; then extra=(--expect=ctrl-e --header='↑↓ 이동   Ctrl-E ID 수정   Enter 선택   Esc 뒤로'); fi
    picked=$(printf '%s\n' "$@" | FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --height=55% --layout=reverse --border=rounded --pointer=▸ --color=hl:cyan,hl+:yellow,pointer:green --no-sort --prompt="$title › " "${extra[@]}") || exit 0
    if [[ $title == '키 관리' ]]; then
      if [[ $picked == ctrl-e* ]]; then picked=edit; else picked=${picked#*$'\n'}; fi
    fi
  else
    section "$title"
    for line in "$@"; do i=$((i+1)); printf '  %2d   %s\n' "$i" "$line"; done
    while read -rp '  번호 › ' number; do
      [[ -n $number ]] || exit 0
      if [[ $number =~ ^[1-9][0-9]{0,4}$ ]] && (( number <= $# )); then picked=${!number}; return; fi
    done
    exit 0
  fi
}
confirm() {
  local reply
  if [[ ${JISU_GPG_TUI:-0} == 1 && -t 0 && -t 1 ]] && command -v fzf >/dev/null; then
    pick "$1" '아니요' '예'
    [[ $picked == 예 ]]
  else
    read -rp "$1? [y/N] " reply && [[ $reply == [yY] ]]
  fi
}
edit=no
section 'jisu  /  GPG + SSH'
case ${1:-} in
  list) gpg --list-secret-keys --with-subkey-fingerprint; exit ;;
  edit) edit=yes; shift ;;
  --tui) export JISU_GPG_TUI=1; shift ;;
esac
if [[ -t 0 ]]; then GPG_TTY=$(tty); export GPG_TTY; fi

keys() {
  gpg --with-colons --fixed-list-mode --list-secret-keys | awk -F: '
    $1=="sec" {primary=""; usable=($2 !~ /^[reid]$/ && $12 !~ /D/)}
    $1=="sec" || $1=="ssb" {kind=$1; caps=$12; available=($15!="#" && $2 !~ /^[reid]$/); next}
    $1=="fpr" && kind {
      if(kind=="sec") primary=$10
      if(usable && available && caps ~ /a/) print primary, $10
      kind=""
    }'
}

created() {
  gpg --status-fd 1 "$@" | awk '$2=="KEY_CREATED" {print $4; ok=1} END {exit !ok}'
}

select_key() {
  local rows n=0 choice
  local -a ids parents labels
  rows=$(keys)
  if [[ -n $rows ]]; then
    while read -r parent id; do
      n=$((n+1))
      ids[n]=$id
      parents[n]=$parent
      labels[n]="$n  ${id: -16}  · 기본 ${parent: -16}"
    done <<< "$rows"
    gpg --list-secret-keys --with-subkey-fingerprint
    if [[ ${JISU_GPG_TUI:-0} == 1 ]]; then
      pick '인증 키' "${labels[@]}" 'n  새 기본 키'
      choice=${picked%% *}
    else
      printf '  %s\n' "${labels[@]}"
      read -rp 'SSH 인증 키 번호 (새 기본 키: n, 취소: Enter): ' choice
    fi
    if [[ $edit == yes && $choice == n ]]; then exit 1; fi
    if [[ $choice != n ]]; then
      [[ -n $choice ]] || exit 0
      [[ $choice =~ ^[1-9][0-9]{0,5}$ ]] && (( choice <= n )) || exit 1
      primary=${parents[choice]}
      selected=${ids[choice]}
      return
    fi
  else
    if [[ $edit == yes ]]; then echo '수정 가능한 인증 키가 없습니다.'; exit 1; fi
    echo '사용 가능한 SSH 인증 키가 없습니다. 기존 키는 그대로 둡니다.'
  fi
  read -rp "이름 [${1:-}]: " name
  name=${name:-${1:-}}
  read -rp "GitHub 이메일 [${2:-}]: " email
  email=${email:-${2:-}}
  [[ $name =~ [^[:space:]] && $name != -* && ! $name =~ [[:cntrl:]\<\>] &&
     $email =~ ^[^[:space:]\<\>@]+@[^[:space:]\<\>@]+$ ]] || { echo '이름과 이메일을 확인하세요.'; exit 1; }
  echo "공개 ID: $name <$email> · RSA3072 SCEA · 2년. 암호는 GPG 창에서 설정하세요."
  read -rp '기본 키를 생성할까요? [y/N] ' answer
  [[ $answer == [yY] ]] || exit 0
  primary=$(created --quick-gen-key "$name <$email>" rsa3072 cert,sign,encr,auth 2y)
  selected=$primary
  echo "기본 키: $primary"
}

if [[ ${1:-} == github ]]; then
  # shellcheck source=scripts/gpg-github.sh
  source "$(dirname "$0")/gpg-github.sh" github ''
  exit
fi
if [[ ${JISU_GPG_TUI:-0} == 1 && -t 0 && -t 1 ]]; then
  pick '키 관리' 'local   로컬 키 · 생성 / 등록' 'github  GitHub · 조회 / 교체 / 삭제' 'list    로컬 키 목록' 'edit    이름 · 이메일 수정'
  case ${picked%% *} in
    github)
      # shellcheck source=scripts/gpg-github.sh
      source "$(dirname "$0")/gpg-github.sh" github ''; exit ;;
    list) gpg --list-secret-keys --with-subkey-fingerprint; exit ;;
    edit) edit=yes ;;
  esac
fi
select_key "$@"
if [[ ${edit:-no} == yes ]] || { [[ ${JISU_GPG_TUI:-0} == 1 ]] && confirm '이름·이메일 수정'; }; then
  gpg --list-keys "$primary"
  read -rp '새 이름 › ' name
  read -rp '새 GitHub 이메일 › ' email
  [[ $name =~ [^[:space:]] && $name != -* && ! $name =~ [[:cntrl:]\<\>] &&
     $email =~ ^[^[:space:]\<\>@]+@[^[:space:]\<\>@]+$ ]] || exit 1
  uid="$name <$email>"
  confirm "$uid 를 기본 ID로 추가 (기존 ID도 공개됨)" || exit 0
  gpg --quick-add-uid "$primary" "$uid"
  gpg --quick-set-primary-uid "$primary" "$uid"
  echo '로컬 기본 ID를 변경했습니다. 이미 등록된 GitHub 키는 변경되지 않습니다.'
  gpg --list-keys "$primary"
  exit 0
fi
section 'SSH  /  공개키'
echo '회사 서브키도 기본 키의 공개 ID를 공유합니다. 별도 회사 이메일은 등록하지 않습니다.'
primary_subkeys() {
  gpg --with-colons --fixed-list-mode --list-secret-keys "$1" | awk -F: '
    $1=="ssb" {want=1; next}
    $1=="fpr" && want {print $10; want=0}'
}
match_subkey() {
  local primary=$1 want=$2 fpr upper
  want=$(printf '%s' "$want" | tr '[:lower:]' '[:upper:]')
  [[ -n $want ]] || return 1
  while read -r fpr; do
    [[ -n $fpr ]] || continue
    upper=$(printf '%s' "$fpr" | tr '[:lower:]' '[:upper:]')
    [[ $upper == "$want" || $upper == *"$want" ]] && { printf '%s\n' "$fpr"; return 0; }
  done <<EOF
$(primary_subkeys "$primary")
EOF
  return 1
}
company_sub=
if signing=$(git config -f "$HOME/.config/devenv/git/work.gitconfig" --get user.signingkey 2>/dev/null); then
  company_sub=$(match_subkey "$primary" "$signing" || :)
fi
if [[ -z $company_sub ]]; then
  subkeys=()
  while read -r fpr; do
    [[ -n $fpr ]] && subkeys+=("$fpr")
  done <<EOF
$(primary_subkeys "$primary")
EOF
  if (( ${#subkeys[@]} == 1 )); then
    company_sub=${subkeys[0]}
  elif (( ${#subkeys[@]} > 1 )); then
    echo '회사 서브키를 선택하세요. 마지막 서브키를 자동으로 쓰지 않습니다.'
    pick '회사 서브키' "${subkeys[@]}"
    company_sub=$picked
    match_subkey "$primary" "$company_sub" >/dev/null || company_sub=
  fi
fi
if devenv_in_company; then
  if [[ -n $company_sub ]]; then
    echo '현재 회사 서브키:'
    gpg --list-secret-keys --with-subkey-fingerprint "$company_sub"
    if confirm '기존 회사 서브키 만료를 갱신할까요? (만료 없음)'; then
      gpg --quick-set-expire "$primary" 0 "$company_sub"
      echo "회사 서브키 만료를 해제했습니다: $company_sub"
    fi
    read -rp '이번에 회사 서브키의 SSH 공개키를 저장할까요? [y/N] ' answer
    if [[ $answer == [yY] ]]; then selected=$company_sub; fi
  else
    echo '회사 서브키가 없습니다. 갱신할 기존 서브키가 필요합니다.'
    answer=n
    if confirm '회사 계정용 서브키 새로 만들기 (RSA3072 SEA, 2년)'; then answer=y; fi
    if [[ $answer == [yY] ]]; then
      work=$(created --quick-add-key "$primary" rsa3072 sign,encr,auth 2y)
      echo "회사 서브키: $work"
      read -rp '이번에 회사 서브키의 SSH 공개키를 저장할까요? [y/N] ' answer
      if [[ $answer == [yY] ]]; then selected=$work; fi
    fi
  fi
  if confirm '회사 GPG UID 이름·이메일 수정'; then
    gpg --list-keys "$primary"
    read -rp '새 이름 › ' name
    read -rp '새 GitHub 이메일 › ' email
    [[ $name =~ [^[:space:]] && $name != -* && ! $name =~ [[:cntrl:]\<\>] &&
       $email =~ ^[^[:space:]\<\>@]+@[^[:space:]\<\>@]+$ ]] || exit 1
    uid="$name <$email>"
    if confirm "$uid 를 기본 ID로 추가 (기존 ID도 공개됨)"; then
      gpg --quick-add-uid "$primary" "$uid"
      gpg --quick-set-primary-uid "$primary" "$uid"
      echo '로컬 기본 ID를 변경했습니다. 회사 서브키도 같은 UID를 공유합니다.'
    fi
  fi
else
  echo '회사 서브키 갱신과 UID 수정은 ~/Workspaces/<회사명>에서 실행하세요.'
fi

mkdir -p "$HOME/.ssh"
file="$HOME/.ssh/jisu-$selected.pub"
tmp=$(mktemp "$HOME/.ssh/.jisu-XXXXXXXX")
trap 'rm -f "$tmp"' EXIT
gpg --export-ssh-key "$selected!" | awk 'NF>=2 {print $1, $2}' > "$tmp"
ssh-keygen -lf "$tmp"
if [[ -e $file || -L $file ]]; then
  if [[ ! -f $file || -L $file ]] || ! cmp -s "$file" "$tmp"; then echo '기존 파일을 보존합니다.'; exit 1; fi
else
  ln "$tmp" "$file"
fi
echo "SSH 공개키: $file"
copy_key() {
  if command -v pbcopy >/dev/null; then pbcopy
  elif [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v wl-copy >/dev/null; then wl-copy
  elif [[ -n ${DISPLAY:-} ]] && command -v xclip >/dev/null; then xclip -selection clipboard
  elif [[ -n ${DISPLAY:-} ]] && command -v xsel >/dev/null; then xsel --clipboard --input
  else return 1; fi
}
if copy_key < "$tmp"; then echo 'SSH 공개키를 클립보드에 복사했어요.'
else echo '클립보드를 사용할 수 없어 파일만 저장했습니다.'; fi

if confirm 'GitHub 계정별 키 조회·등록 열기'; then
  # shellcheck source=scripts/gpg-github.sh
  source "$(dirname "$0")/gpg-github.sh" "$primary" "$tmp"
fi
