#!/usr/bin/env bash
# Publish personal/company GPG authentication keys for GitHub SSH.
set -euo pipefail
umask 077
agent_dir=${GNUPGHOME:-$HOME/.gnupg}
ssh_dir="$HOME/.config/devenv/ssh"
mkdir -p "$agent_dir" "$ssh_dir" "$HOME/.config/devenv/git"
chmod 700 "$agent_dir" "$ssh_dir"

signingkey() {
  local file=$1
  [[ -r $file ]] || return 0
  git config -f "$file" --get user.signingkey 2>/dev/null || :
}

personal=$(signingkey "$HOME/.config/devenv/git/personal.gitconfig")
[[ -n $personal ]] || personal=$(signingkey "$HOME/.config/devenv/git/user.gitconfig")
work=$(signingkey "$HOME/.config/devenv/git/work.gitconfig")

add_auth_grips() {
  local fpr=$1 control=$agent_dir/sshcontrol grip
  [[ $fpr =~ ^[[:xdigit:]]{40}$ || $fpr =~ ^[[:xdigit:]]{64}$ ]] || return 0
  command -v gpg >/dev/null || return 0
  gpg --batch --list-secret-keys "$fpr" >/dev/null 2>&1 || return 0
  touch "$control"
  chmod 600 "$control"
  while IFS= read -r grip; do
    [[ $grip =~ ^[[:xdigit:]]{40}$ ]] || continue
    grep -qx "$grip" "$control" || printf '%s\n' "$grip" >>"$control"
  done < <(gpg --batch --with-colons --with-keygrip --list-keys "$fpr" | awk -F: '
    $1=="pub" || $1=="sub" {auth=($12 ~ /a/); next}
    $1=="grp" && auth {print $10; auth=0}
  ')
}

export_ssh_pub() {
  local fpr=$1 dest=$2 tmp
  [[ $fpr =~ ^[[:xdigit:]]{40}$ || $fpr =~ ^[[:xdigit:]]{64}$ ]] || return 0
  command -v gpg >/dev/null || return 0
  gpg --batch --list-keys "$fpr" >/dev/null 2>&1 || return 0
  tmp=$(mktemp "$ssh_dir/.pub.XXXXXXXX")
  if gpg --batch --export-ssh-key "$fpr" 2>/dev/null | awk 'NF>=2 {print $1, $2}' >"$tmp" &&
    [[ -s $tmp ]]; then
    mv "$tmp" "$dest"
    chmod 644 "$dest"
  else
    rm -f "$tmp"
  fi
}

add_auth_grips "$personal"
add_auth_grips "$work"
export_ssh_pub "$personal" "$ssh_dir/personal.pub"
export_ssh_pub "$work" "$ssh_dir/work.pub"

if command -v gpgconf >/dev/null; then
  gpgconf --reload gpg-agent >/dev/null 2>&1 || :
fi
