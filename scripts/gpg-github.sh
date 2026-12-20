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
export -n GH_TOKEN
api() { GH_TOKEN="$GH_TOKEN" "$cli" api --hostname github.com "$@"; }
actual=$(api user --jq .login)
[[ $actual == "$account" ]] || { echo '계정 불일치: 등록을 중단합니다.'; exit 1; }

section "github.com / @$account"

inventory() {
  api --paginate "$endpoint" --jq "$query"
}
manage_remote() {
  local endpoint query rows rid value detail old_id old_value new_value payload field
  local -a entries
  new_value=
  pick '키 종류' 'SSH  연결 인증' 'GPG  커밋 서명'
  kind=${picked%% *}
  if [[ $kind == SSH ]]; then
    endpoint=user/keys
    query='.[] | [.id, .key] | @tsv'
  else
    endpoint=user/gpg_keys
    query='.[] | [.id, .key_id] | @tsv'
  fi
  rows=$(inventory)
  [[ -n $rows ]] || { echo '등록된 키가 없습니다.'; return 0; }
  entries=()
  while IFS=$'\t' read -r rid value; do
    [[ $rid =~ ^[0-9]+$ && -n $value ]] || exit 1
    if [[ $kind == SSH ]]; then
      detail=$(awk '{print $1,$2}' <<< "$value" | ssh-keygen -lf -)
    else
      [[ $value =~ ^[a-fA-F0-9]+$ ]] || exit 1
      detail=$value
    fi
    entries+=("$rid  $kind  $detail")
  done <<< "$rows"
  pick "@$account · 등록된 $kind" "${entries[@]}"
  old_id=${picked%% *}
  old_value=$(awk -F '\t' -v id="$old_id" '$1==id {print $2}' <<< "$rows")
  section "@$account / $picked"
  pick '작업' 'back     변경 없이 종료' 'replace  새 키로 교체' 'delete   등록 삭제'
  case ${picked%% *} in
    back) exit 0 ;;
    replace)
      echo '교체할 로컬 키를 선택하세요. 기존 키는 새 키를 확인할 때까지 유지합니다.'
      if [[ $kind == SSH ]]; then
        local selected
        select_key
        payload=$(gpg --export-ssh-key "$selected!" | awk 'NF>=2 {print $1,$2}')
        ssh-keygen -lf - <<< "$payload"
        field=key
        new_value=$payload
        rows=$(awk '{print $2,$3}' <<< "$rows")
      else
        local candidates
        candidates=$(gpg --with-colons --list-keys | awk -F: '
          $1=="pub" {ok=($2 !~ /^[redi]$/ && $12 ~ /S/)}
          $1=="fpr" && ok {print $10; ok=0}')
        [[ -n $candidates ]] || { echo '서명 키가 없습니다.'; exit 1; }
        gpg --list-keys
        local -a ids
        ids=()
        while read -r rid; do ids+=("$rid"); done <<< "$candidates"
        pick '서명 키 지문' "${ids[@]}"
        gpg --list-keys "$picked"
        echo '기존 이메일과 서브키도 공개됩니다.'
        payload=$(gpg --armor --export "$picked")
        [[ $payload == '-----BEGIN PGP PUBLIC KEY BLOCK-----'* ]] || exit 1
        field=armored_public_key
        new_value=${picked: -16}
        rows=$(cut -f2 <<< "$rows")
      fi
      if grep -Fxq "$new_value" <<< "$rows"; then echo '이미 등록된 키입니다. 변경하지 않았습니다.'; exit 0; fi
      confirm "@$account 에 새 $kind 키 등록" || exit 0
      if [[ $kind == SSH ]]; then
        api "$endpoint" -f "$field=$payload" -f 'title=jisu SSH' --silent
      else
        api "$endpoint" -f "$field=$payload" -f 'name=jisu GPG' --silent
      fi
      rows=$(inventory)
      if [[ $kind == SSH ]]; then rows=$(awk '{print $2,$3}' <<< "$rows")
      else rows=$(cut -f2 <<< "$rows"); fi
      grep -Fxq "$new_value" <<< "$rows" || { echo '새 키 확인 실패. 기존 키를 유지합니다.'; exit 1; }
      echo '새 키 등록 확인 완료. 삭제를 취소하면 두 키가 유지됩니다.' ;;
  esac
  section "삭제 대상  @$account  ·  $kind  #$old_id"
  if [[ $kind == SSH ]]; then
    awk '{print $1,$2}' <<< "$old_value" | ssh-keygen -lf -
    echo '이 키로 SSH 접속할 수 없게 됩니다. 다른 인증 수단을 먼저 확인하세요.'
  else echo "GPG ID: $old_value"; fi
  confirm 'GitHub에서 이 키 삭제' || exit 0
  confirm "최종 확인 · @$account $kind #$old_id 삭제" || exit 0
  [[ $(api user --jq .login) == "$account" ]] || exit 1
  rows=$(inventory)
  grep -Fxq "$old_id"$'\t'"$old_value" <<< "$rows" || { echo '목록이 변경되어 중단했습니다.'; exit 1; }
  if [[ -n $new_value ]]; then
    if [[ $kind == SSH ]]; then rows=$(awk '{print $2,$3}' <<< "$rows")
    else rows=$(cut -f2 <<< "$rows"); fi
    grep -Fxq "$new_value" <<< "$rows" || { echo '교체 키가 없어 기존 키를 유지합니다.'; exit 1; }
  fi
  api -X DELETE "$endpoint/$old_id" --silent
  echo 'GitHub 등록 삭제 완료 · 로컬 키는 유지됩니다.'
}
if [[ $primary == github ]]; then
  manage_remote
  exit 0
fi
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
