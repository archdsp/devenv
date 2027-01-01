#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/.config" GIT_CONFIG_NOSYSTEM=1
unset GIT_CONFIG_GLOBAL GNUPGHOME
cd "$tmp"
run() {
  printf '3\n2\nTest User\ntest@example.invalid\n\n1\n2\n-\nn\n%s\n' "$1" |
    bash "$root/scripts/setup.sh" --full >/dev/null
}
run n
test ! -e "$HOME/.gitconfig"
echo '# keep' > .bashrc
run y
run y
if command -v gpgconf >/dev/null; then
  test "$(grep -c '^enable-ssh-support$' "$HOME/.gnupg/gpg-agent.conf")" = 1
fi
test "$(git config --global --includes user.name)" = 'Test User'
test "$(git config --global --includes core.editor)" = vim
test "$(grep -c 'interactive.sh' .bashrc)" = 1
grep -qx '# keep' .bashrc
test ! -e .ssh
test ! -e .zshrc
test "$(git config --global --get-all include.path | wc -l | tr -d ' ')" = 2
printf '3\n1\nTest User\ntest@example.invalid\n\n1\n2\n-\nn\ny\n' |
  bash "$root/scripts/setup.sh" --full >/dev/null
grep -q 'interactive.sh' .zshrc
# Exercise Linux detection without modifying the host OS release file.
cp "$root/scripts/menu.sh" "$tmp/menu.sh"
sed -e 's|^    \. /etc/os-release$|    ID=ubuntu VERSION_ID=24.04|' -e 's/uname -s/echo Linux/' "$root/scripts/setup.sh" > "$tmp/linux.sh"
(
  printf '3\n2\nTest User\ntest@example.invalid\n\n1\n1\n-\nn\nn\n' |
    bash "$tmp/linux.sh" --full > "$tmp/output"
  grep -q 'jisu | ubuntu' "$tmp/output"
)
export PATH="$HOME/.local/bin:$root/bin:$PATH"
printf '3\n2\ncha suyeon\nme@example.invalid\n\n1\n2\n\ny\n~/Work space\nWork User\nwork@example.invalid\n\ny\n' |
  bash "$root/scripts/setup.sh" --full >/dev/null
test "$(suyeon version)" = "$(jisu version)"
suyeon-status >/dev/null
scat "$root/VERSION" | cmp - "$root/VERSION"
git init -q 'Work space/project'
git init -q 'Work space-other'
test "$(git -C 'Work space/project' config author.email)" = work@example.invalid
test "$(git -C 'Work space/project' config commit.gpgsign)" = false
test "$(git -C 'Work space-other' config user.email)" = me@example.invalid
rm "$HOME/.local/bin/suyeon-status"
sed -i.bak '/^suyeon-status$/d' "$HOME/.config/devenv/aliases"
printf '3\n2\ncha suyeon\nme@example.invalid\n\n1\n2\nn\ny\n' |
  bash "$root/scripts/setup.sh" --full >/dev/null
test "$(git -C 'Work space/project' config committer.email)" = work@example.invalid
test -x "$HOME/.local/bin/suyeon-status"
echo '# custom' >> .config/devenv/interactive.sh
cp .config/devenv/git/work.gitconfig saved
printf '3\n\nnew@example.invalid\n\ny\n' | bash "$root/scripts/setup.sh"
test "$(git -C 'Work space-other' config user.email)" = new@example.invalid
cmp saved .config/devenv/git/work.gitconfig
grep -q '^# custom' .config/devenv/interactive.sh
printf '4\n\n\nchanged@work.invalid\n\ny\n' | bash "$root/scripts/setup.sh"
test "$(git -C 'Work space/project' config user.email)" = changed@work.invalid
test "$(git -C 'Work space-other' config user.email)" = new@example.invalid
printf '5\nsunny\ny\n' | bash "$root/scripts/setup.sh"
test -x "$HOME/.local/bin/sunny-status"
test ! -e "$HOME/.local/bin/suyeon"
printf '5\nother\nn\n' | bash "$root/scripts/setup.sh"
test -x "$HOME/.local/bin/sunny"
jisu alias --remove
test ! -e "$HOME/.local/bin/suyeon-status"
