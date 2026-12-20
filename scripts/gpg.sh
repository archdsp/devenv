#!/usr/bin/env bash
set -euo pipefail
umask 077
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
  local -a ids parents
  rows=$(keys)
  if [[ -n $rows ]]; then
    while read -r parent id; do
      n=$((n+1))
      ids[n]=$id
      parents[n]=$parent
      printf '%d) %s  (기본 키 %s)\n' "$n" "$id" "$parent"
    done <<< "$rows"
    read -rp 'SSH 인증 키 번호 (새 기본 키: n, 취소: Enter): ' choice
    if [[ $choice != n ]]; then
      [[ -n $choice ]] || exit 0
      [[ $choice =~ ^[1-9][0-9]{0,5}$ ]] && (( choice <= n )) || exit 1
      primary=${parents[choice]}
      selected=${ids[choice]}
      return
    fi
  else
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

select_key "$@"
echo '회사 서브키도 기본 키의 공개 ID를 공유합니다. 별도 회사 이메일은 등록하지 않습니다.'
read -rp '회사 계정용 서브키를 새로 만들까요? (RSA3072 SEA, 2년) [y/N] ' answer
if [[ $answer == [yY] ]]; then
  work=$(created --quick-add-key "$primary" rsa3072 sign,encr,auth 2y)
  echo "회사 서브키: $work"
  read -rp '이번에 회사 서브키의 SSH 공개키를 저장할까요? [y/N] ' answer
  if [[ $answer == [yY] ]]; then selected=$work; fi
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
