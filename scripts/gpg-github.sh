#!/usr/bin/env bash
# Invoked with public key material only.
set -euo pipefail
set +x
primary=$1
pub=$2
unset GH_TOKEN GITHUB_TOKEN GH_DEBUG
export GH_HOST=github.com GH_PROMPT_DISABLED=1
cli=gh
if [[ -s $HOME/.config/devenv/gh-path ]]; then
  cli=$(cat "$HOME/.config/devenv/gh-path")
  [[ $cli == /* && -x $cli ]] || exit 1
fi

accounts=$("$cli" auth status --hostname github.com --json hosts \
  --jq '.hosts["github.com"][] | select(.state=="success") | .login') ||
  { echo '최신 gh와 gh auth login -h github.com 설정을 확인하세요.'; exit 1; }
[[ -n $accounts ]] || { echo 'gh auth login -h github.com 으로 먼저 로그인하세요.'; exit 1; }
options=()
while read -r login; do
  [[ $login =~ ^[a-zA-Z0-9_-]+$ ]] || continue
  label='GitHub'
  for profile in personal work; do
    configured=$(git config -f "$HOME/.config/devenv/git/$profile.gitconfig" credential.https://github.com.username || :)
    if [[ $configured == "$login" ]]; then
      if [[ $profile == work ]]; then label='회사'; else label='개인'; fi
    fi
  done
  options+=("$login   · $label")
done <<< "$accounts"
(( ${#options[@]} )) || exit 1
picked=
pick 'GitHub 계정' "${options[@]}"
account=${picked%% *}
GH_TOKEN=$("$cli" auth token --hostname github.com --user "$account")
[[ -n $GH_TOKEN ]] || exit 1
export GH_TOKEN
api() { "$cli" api --hostname github.com "$@"; }
actual=$(api user --jq .login)
[[ $actual == "$account" ]] || { echo '계정 불일치: 등록을 중단합니다.'; exit 1; }

section "github.com / @$account"
trap 'echo "GitHub 요청 실패: 계정과 gh auth refresh -h github.com -s admin:public_key,write:gpg_key 권한을 확인하세요." >&2' ERR
remote_gpg=$(api --paginate user/gpg_keys --jq '.[].key_id')
remote_ssh=$(api --paginate user/keys --jq '.[].key')
printf '등록된 GPG 키 ID\n%s\n등록된 SSH 지문\n' "${remote_gpg:-  없음}"
if [[ -n $remote_ssh ]]; then
  printf '%s\n' "$remote_ssh" | awk '{print $1,$2}' | ssh-keygen -lf -
else echo '  없음'; fi
trap - ERR
gpg --list-keys "$primary"
echo 'GPG 등록은 기존 이름·이메일과 서브키도 공개합니다. SSH는 선택한 공개키만 등록합니다.'
send_gpg=no
send_ssh=no
if grep -Fxiq "${primary: -16}" <<< "$remote_gpg"; then
  echo 'GPG  ✓ 이미 등록됨 · 로컬 ID 변경은 GitHub에 동기화되지 않습니다.'
elif confirm "@$account 에 GPG 공개키 등록"; then send_gpg=yes; fi
if awk '{print $1,$2}' <<< "$remote_ssh" | grep -Fx -f "$pub" >/dev/null; then
  echo 'SSH  ✓ 이미 등록됨'
elif confirm "@$account 에 SSH 공개키 등록"; then send_ssh=yes; fi
[[ $send_gpg == yes || $send_ssh == yes ]] || exit 0
printf '  @%s   GPG %s   SSH %s\n' "$account" "$send_gpg" "$send_ssh"
confirm '위 선택을 적용' || exit 0
if [[ $send_gpg == yes ]]; then
  armored=$(gpg --armor --export "$primary")
  [[ $armored == '-----BEGIN PGP PUBLIC KEY BLOCK-----'* ]] || exit 1
  api user/gpg_keys -f "armored_public_key=$armored" -f 'name=jisu GPG' --silent
  echo 'GPG  ✓ 등록 완료'
fi
if [[ $send_ssh == yes ]]; then
  api user/keys -f "key=$(cat "$pub")" -f 'title=jisu SSH' --silent
  echo 'SSH  ✓ 등록 완료'
fi
