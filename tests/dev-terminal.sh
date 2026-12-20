#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" TERM=xterm-256color
tool="$root/scripts/terminal.sh"
mkdir -p "$HOME/.config/devenv"
echo original > "$HOME/.config/devenv/prompt.sh"
id=$(bash "$tool" apply)
bash "$tool" check
bash "$tool" apply >/dev/null
bash "$tool" restore "$id" >/dev/null
grep -qx original "$HOME/.config/devenv/prompt.sh"
test ! -e "$HOME/.config/devenv/interactive.sh"
if bash "$tool" restore ../bad; then exit 1; fi
bash "$tool" apply >/dev/null
export SSH_AUTH_SOCK="$tmp/forwarded"
bash --noprofile --norc -ic '. "$HOME/.config/devenv/interactive.sh"; shopt -q histverify && test "$SSH_AUTH_SOCK" = "$HOME/forwarded"'
zsh -fic '. "$HOME/.config/devenv/interactive.sh"; [[ -o histverify && -o autopushd && $SSH_AUTH_SOCK = "$HOME/forwarded" ]]'
test -z "$(git -C "$root" ls-files -- .ssh)"
(
  apt-cache() { echo 'Candidate: (none)'; }
  sudo() { [[ "$*" == 'apt-get install -y git '* && "$*" == *' tmux '* ]]; }
  brew() { [[ "$*" == 'install git-delta dust atuin lazygit' ]]; }
  # shellcheck source=../scripts/ubuntu-tools.sh
  source "$root/scripts/ubuntu-tools.sh"
)
for file in .ssh/config .ssh/config.d/00-personal.conf .ssh/config.d/10-comapany.conf; do
  git -C "$root" check-ignore -q "$file"
done
