#!/usr/bin/env bash
# Import a downloaded OpenPGP key file. Print only the primary fingerprint.
set -euo pipefail
umask 077
file=${1:-}
[[ -n $file && $# -eq 1 ]] || {
  echo "Usage: $0 KEYFILE" >&2; exit 2
}
file=${file/#\~\//$HOME/}
if [[ $file != /* ]]; then file=$PWD/$file; fi
[[ -f $file && -r $file ]] || {
  echo '키 파일을 읽을 수 없습니다.' >&2; exit 1
}
command -v gpg >/dev/null || {
  echo 'gpg가 필요합니다.' >&2; exit 1
}
if [[ -t 0 ]]; then
  GPG_TTY=$(tty)
  export GPG_TTY
fi

shown=$(gpg --batch --with-colons --show-keys -- "$file") || {
  echo '키 파일을 해석하지 못했습니다.' >&2
  exit 1
}
fpr=$(awk -F: '$1=="fpr"{print $10; exit}' <<<"$shown")
[[ $fpr =~ ^[[:xdigit:]]{40}$ || $fpr =~ ^[[:xdigit:]]{64}$ ]] || {
  echo '키 파일에서 지문을 읽지 못했습니다.' >&2
  exit 1
}

if ! gpg --import -- "$file" >/dev/null; then
  echo '키를 가져오지 못했습니다. 비밀 키라면 터미널에서 패스프레이즈를 입력하세요.' >&2
  exit 1
fi
gpg --batch --list-secret-keys "$fpr" >/dev/null 2>&1 || {
  echo '비밀 키가 없습니다. 서명하려면 비밀 키 파일을 지정하세요.' >&2
  exit 1
}

agent_dir=${GNUPGHOME:-$HOME/.gnupg}
mkdir -p "$agent_dir"
chmod 700 "$agent_dir"
control=$agent_dir/sshcontrol
touch "$control"
chmod 600 "$control"
while IFS= read -r grip; do
  [[ $grip =~ ^[[:xdigit:]]{40}$ ]] || continue
  grep -qx "$grip" "$control" || printf '%s\n' "$grip" >>"$control"
done < <(gpg --batch --with-colons --with-keygrip --list-keys "$fpr" | awk -F: '
  $1=="pub" || $1=="sub" {auth=($12 ~ /a/); next}
  $1=="grp" && auth {print $10; auth=0}
')

printf '%s\n' "$fpr"
