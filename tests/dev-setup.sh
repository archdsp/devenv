#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/.config" GIT_CONFIG_NOSYSTEM=1
unset GIT_CONFIG_GLOBAL
cd "$tmp"
run() {
  printf '3\n2\nTest User\ntest@example.invalid\n\n1\n1\n%s\n' "$1" |
    bash "$root/scripts/setup.sh" >/dev/null
}
run n
test ! -e "$HOME/.gitconfig"
echo '# keep' > .bashrc
run y
run y
test "$(git config --global --includes user.name)" = 'Test User'
test "$(git config --global --includes core.editor)" = vim
test "$(grep -c 'interactive.sh' .bashrc)" = 1
grep -qx '# keep' .bashrc
test ! -e .ssh
test ! -e .zshrc
test "$(git config --global --get-all include.path | wc -l | tr -d ' ')" = 2
printf '3\n1\nTest User\ntest@example.invalid\n\n1\n1\ny\n' |
  bash "$root/scripts/setup.sh" >/dev/null
grep -q 'interactive.sh' .zshrc
# Exercise Linux detection without modifying the host OS release file.
sed -e 's|^    \. /etc/os-release$|    ID=ubuntu VERSION_ID=24.04|' -e 's/uname -s/echo Linux/' "$root/scripts/setup.sh" > "$tmp/linux.sh"
(
  printf '3\n2\nTest User\ntest@example.invalid\n\n1\n1\nn\n' |
    bash "$tmp/linux.sh" > "$tmp/output"
  grep -q 'devenv | ubuntu' "$tmp/output"
)
