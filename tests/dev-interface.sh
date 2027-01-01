#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" PATH="$root/bin:$PATH" JISU_UPDATE_CHECK=0
cd "$tmp"
while IFS='|' read -r _ path _; do
  read -ra args <<< "$path"
  jisu "${args[@]}" --help > a
  jisu "${args[@]}" -h > b
  cmp a b
  grep -q 'Usage' a
done < "$root/scripts/commands.tsv"
[[ ! -e .config && ! -e .local ]]
jisu help gpg github | grep '출력 예'
printf '?1\n0\n' | jisu --tui > menu
grep -F 'Usage     jisu status' menu
awk -F '[|]' '$8 {n++} END {exit n!=24}' "$root/scripts/commands.tsv"
grep -F 'origin     Cursor Origin' menu
grep -F 'nvim       Neovim' menu
jisu __complete nvim | grep -x config
jisu upgrade --help > a
jisu update --help | cmp a -
grep -F 'mcp        Workspace' menu
grep -F 'security   보안 프로그램' menu
jisu __complete help gpg github | grep -x -- --tui
mkdir -p .local/share/devenv/terminal/backup.1234
touch .local/share/devenv/terminal/backup.1234/complete
jisu __complete restore | grep -x backup.1234
/bin/bash -c 'eval "$(jisu completion bash)"; COMP_WORDS=(jisu gpg github --t); COMP_CWORD=3; _jisu_complete; [[ ${COMPREPLY[0]} == --tui ]]'
if command -v zsh >/dev/null; then
  zsh -fc 'compdef(){ :; }; compadd(){ print -l -- "$@"; }; source <(jisu completion zsh); words=(jisu gpg github ""); CURRENT=4; _jisu_complete' | grep -x -- --tui
fi
bash "$root/scripts/help.sh" man | grep 'jisu gpg github'
printf '%s\n' '| 이름 | 값 |' '| :--- | ---: |' '| 한글 | 2 |' '| a\|b | 22 |' > table.md
NO_COLOR=1 perl "$root/scripts/markdown.pl" 40 < table.md > rendered
grep -F '│ 한글 │  2 │' rendered
grep -F '│ a|b  │ 22 │' rendered
{ echo '~~~'; cat table.md; echo '~~~'; } > fenced.md
NO_COLOR=1 perl "$root/scripts/markdown.pl" 40 < fenced.md | cmp fenced.md -
jcat table.md | cmp table.md -
git init -q
git -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false commit -qm subject -m detail --allow-empty
jisu log . > tree
grep subject tree
if grep -q detail tree; then exit 1; fi
bash "$root/scripts/log.sh" --detail "$(git rev-parse HEAD)" | grep detail
gh() { touch "$HOME/post"; }
du() { printf '2048\t/tmp/child\n2048\t/tmp\n'; echo 'du: Permission denied' >&2; return 1; }
uname() { echo Darwin; }
find() { echo '/Library/LaunchAgents/test-raonsecure.plist'; echo 'Permission denied' >&2; return 1; }
sudo() { touch "$HOME/admin"; return 1; }
brew() { echo sample; }
pkgutil() { echo sample; }
launchctl() { echo sample; }
export -f gh du find sudo brew pkgutil launchctl uname
printf 'title\nbody\nn\n' | jisu issue
[[ ! -e post ]]
if jisu storage . > summary; then exit 1; fi
grep '접근 제한' summary
grep 'child' summary
printf 'n\n' | jisu security > summary
grep '검사 오류' summary
[[ ! -e admin ]]
