#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" XDG_CONFIG_HOME="$tmp/.config" GIT_CONFIG_NOSYSTEM=1
unset GIT_CONFIG_GLOBAL GNUPGHOME CURSOR_API_KEY CURSOR_AUTH_TOKEN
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
if command -v zsh >/dev/null; then
  printf '3\n1\nTest User\ntest@example.invalid\n\n1\n2\n-\nn\ny\n' |
    bash "$root/scripts/setup.sh" --full >/dev/null
  grep -q 'interactive.sh' .zshrc
fi
# Exercise Linux detection without modifying the host OS release file.
cp "$root/scripts/menu.sh" "$tmp/menu.sh"
cp "$root/scripts/work-scope.sh" "$tmp/work-scope.sh"
sed -e 's|^    \. /etc/os-release$|    ID=ubuntu VERSION_ID=24.04|' -e 's/uname -s/echo Linux/' "$root/scripts/setup.sh" > "$tmp/linux.sh"
(
  printf '3\n2\nTest User\ntest@example.invalid\n\n1\n1\n-\nn\nn\n' |
    bash "$tmp/linux.sh" --full > "$tmp/output"
  grep -q 'jisu | ubuntu' "$tmp/output"
)
export PATH="$HOME/.local/bin:$root/bin:$PATH"
mkdir -p "$HOME/Workspaces/Acme"
(
  cd "$HOME/Workspaces/Acme"
  printf '3\n2\ncha suyeon\nme@example.invalid\n\n1\n2\n\ny\n\nWork User\nwork@example.invalid\nwork\n\ny\n' |
    bash "$root/scripts/setup.sh" --full >/dev/null
)
test "$(suyeon version)" = "$(jisu version)"
suyeon-status >/dev/null
scat "$root/VERSION" | cmp - "$root/VERSION"
git init -q 'Workspaces/Acme/project'
git init -q 'Workspaces/Beta/project'
git init -q 'Work space'
git init -q 'Work'
test "$(git -C 'Workspaces/Acme/project' config author.email)" = work@example.invalid
test "$(git -C 'Workspaces/Acme/project' config commit.gpgsign)" = false
test "$(git -C 'Workspaces/Acme/project' config credential.https://github.com.username)" = work
test "$(git -C 'Workspaces/Beta/project' config author.email)" = me@example.invalid
test "$(git -C 'Work space' config user.email)" = me@example.invalid
test "$(git -C 'Work' config user.email)" = me@example.invalid
test "$(cat "$HOME/.config/devenv/work-root")" = "$(cd "$HOME/Workspaces/Acme" && pwd -P)"
rm "$HOME/.local/bin/suyeon-status"
sed -i.bak '/^suyeon-status$/d' "$HOME/.config/devenv/aliases"
printf '3\n2\ncha suyeon\nme@example.invalid\n\n1\n2\nn\ny\n' |
  bash "$root/scripts/setup.sh" --full >/dev/null
test "$(git -C 'Workspaces/Acme/project' config committer.email)" = work@example.invalid
test -x "$HOME/.local/bin/suyeon-status"
echo '# custom' >> .config/devenv/interactive.sh
cp .config/devenv/git/work.gitconfig saved
printf '3\n\nnew@example.invalid\n\ny\n' | bash "$root/scripts/setup.sh"
test "$(git -C 'Work space' config user.email)" = new@example.invalid
cmp saved .config/devenv/git/work.gitconfig
grep -q '^# custom' .config/devenv/interactive.sh
(
  cd "$HOME/Workspaces/Acme"
  printf '4\n\n\nchanged@work.invalid\n\n\ny\n' | bash "$root/scripts/setup.sh"
)
test "$(git -C 'Workspaces/Acme/project' config user.email)" = changed@work.invalid
test "$(git -C 'Workspaces/Beta/project' config user.email)" = new@example.invalid
test "$(git -C 'Work space' config user.email)" = new@example.invalid
# Home can specify the company workspace directory.
printf '4\nWorkspaces/Acme\n\n\n\n\ny\n' | bash "$root/scripts/setup.sh" >/dev/null
test "$(git -C 'Workspaces/Acme/project' config user.email)" = changed@work.invalid
printf '5\nsunny\ny\n' | bash "$root/scripts/setup.sh"
test -x "$HOME/.local/bin/sunny-status"
test ! -e "$HOME/.local/bin/suyeon"
printf '5\nother\nn\n' | bash "$root/scripts/setup.sh"
test -x "$HOME/.local/bin/sunny"
jisu alias --remove
test ! -e "$HOME/.local/bin/suyeon-status"
# Home remotes and Origin local helper. Interactive browser login is mocked.
git init -q "$HOME"
mkdir -p "$HOME/.local/bin"
printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$*" >> "$HOME/origin-calls"' \
  'if [ "$1 $2" = "auth status" ]; then [ -f "$HOME/origin-logged-in" ]; exit; fi' \
  'if [ "$1 $2" = "auth login" ]; then touch "$HOME/origin-logged-in"; fi' \
  'if [ "$1 $2" = "repo view" ]; then printf "{\"mirrorStatus\":\"%s\"}\n" "${MODE:-no-mirror}"; exit 0; fi' \
  'if [ "$1 $2" = "repo mirror" ] && [ "$3" = "status" ]; then printf "{\"mirrorStatus\":\"%s\"}\n" "${MODE:-no-mirror}"; exit 0; fi' \
  'if [ "$1 $2" = "repo create-mirrored" ]; then printf "%s\n" "$*" >> "$HOME/origin-creates"; exit 0; fi' \
  'exit 0' > "$HOME/.local/bin/origin"
printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$*" >> "$HOME/gh-calls"' 'exit 0' > "$HOME/.local/bin/gh"
chmod +x "$HOME/.local/bin/origin" "$HOME/.local/bin/gh"
export MODE=no-mirror
: > "$HOME/origin-creates"
printf '3\n2\nTest User\ntest@example.invalid\n\n2\n2\n-\nn\ny\nn\n' |
  PATH="$HOME/.local/bin:$PATH" bash "$root/scripts/setup.sh" --full >/dev/null
test "$(git -C "$HOME" remote get-url origin)" = "https://origin.cursor.com/dsparch/devenv.git"
test "$(git -C "$HOME" remote get-url github)" = "https://github.com/archdsp/devenv.git"
! git -C "$HOME" remote get-url cursor >/dev/null 2>&1
grep -q 'auth login --local' "$HOME/origin-calls"
grep -q 'auth setup-git --local' "$HOME/origin-calls"
grep -q 'repo view dsparch/devenv --json mirrorStatus' "$HOME/origin-calls"
grep -q 'repo mirror status -R dsparch/devenv' "$HOME/origin-calls"
grep -q 'auth login --hostname github.com --git-protocol https --web' "$HOME/gh-calls"
grep -q 'auth setup-git --hostname github.com' "$HOME/gh-calls"
test ! -s "$HOME/origin-creates"
# Confirm prints the inbound create command and does not run it.
confirm_out=$(printf '3\n2\nTest User\ntest@example.invalid\n\n2\n2\n-\nn\ny\ny\n' |
  PATH="$HOME/.local/bin:$PATH" bash "$root/scripts/setup.sh" --full)
printf '%s\n' "$confirm_out" | grep -F 'jisu origin mirror create archdsp/devenv --confirm'
printf '%s\n' "$confirm_out" | grep -F 'origin repo create-mirrored archdsp/devenv --github-repo archdsp/devenv'
printf '%s\n' "$confirm_out" | grep -F 'inbound GitHub → Origin'
test ! -s "$HOME/origin-creates"
! grep -q 'repo create-mirrored' "$HOME/origin-calls"
# Existing mirror is left alone even if the user confirms.
: > "$HOME/origin-creates"
export MODE=inbound
printf '3\n2\nTest User\ntest@example.invalid\n\n2\n2\n-\nn\ny\ny\n' |
  PATH="$HOME/.local/bin:$PATH" bash "$root/scripts/setup.sh" --full >/dev/null
test ! -s "$HOME/origin-creates"
! grep -q 'repo create-mirrored' "$HOME/origin-calls"
# Company workspace setup must not create a home or company mirror.
export MODE=no-mirror
: > "$HOME/origin-creates"
(
  cd "$HOME/Workspaces/Acme"
  printf '3\n2\ncha suyeon\nme@example.invalid\n\n1\n2\n\ny\n\nWork User\nwork@example.invalid\nwork\n\ny\n' |
    PATH="$HOME/.local/bin:$PATH" bash "$root/scripts/setup.sh" --full >/dev/null
)
test ! -s "$HOME/origin-creates"
# Existing host remotes stay; the missing remote is added. Company repos stay untouched.
git -C "$HOME" remote set-url origin https://origin.cursor.com/dsparch/kept.git
git -C "$HOME" remote remove github
bash "$root/scripts/home-local.sh"
test "$(git -C "$HOME" remote get-url origin)" = https://origin.cursor.com/dsparch/kept.git
test "$(git -C "$HOME" remote get-url github)" = https://github.com/archdsp/kept.git
test -z "$(git -C 'Workspaces/Acme/project' remote)"
