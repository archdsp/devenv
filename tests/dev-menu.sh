#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" XDG_CACHE_HOME="$tmp/cache" TERM=xterm
cd "$tmp"
export MODE=설치 OS=Darwin
uname() { echo "$OS"; }
fzf() { cat >/dev/null; echo "$MODE"; }
brew() {
  if [[ $1 == list ]]; then
    if [[ $2 == --formula ]]; then echo tmux; fi
  else echo "$*" >> calls; fi
}
curl() { echo call >> requests; printf 'https://github.com/archdsp/devenv/releases/tag/v0.10.0'; }
dpkg-query() { echo 'installed tmux'; }
apt-cache() { echo 'Candidate: 1'; }
apt-get() { echo "preview $*" >> calls; }
sudo() { echo "sudo $*" >> calls; }
export -f uname fzf brew curl dpkg-query apt-cache apt-get sudo
select_packages() { printf '%b' "$1" | bash "$root/scripts/packages.sh" >/dev/null; }
select_packages '\ny\n'
select_packages ' \nn\n'
select_packages '  \ny\n'
test ! -e calls
select_packages ' \033[B \ny\n'
grep -Fxq 'install --formula btop duf' calls
MODE=삭제
select_packages ' \ny\n'
grep -Fxq 'uninstall --formula tmux' calls
OS=Linux
select_packages ' \ny\n'
grep -Fxq 'preview -s remove tmux' calls
grep -Fxq 'sudo apt-get remove tmux' calls
grep -Fq '0.10.0' <<< "$(bash "$root/scripts/notice.sh" 0.9.9)"
bash "$root/scripts/notice.sh" 0.9.9
test "$(wc -l < requests)" -eq 1
echo 1 > "$XDG_CACHE_HOME/jisu/release-check"
test -z "$(bash "$root/scripts/notice.sh" 1.0.0)"
test "$(wc -l < requests)" -eq 2
