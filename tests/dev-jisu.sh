#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" PATH="$tmp/.local/bin:$root/bin:$PATH"
cd "$tmp"
check_touchid() { bash "$root/scripts/setup-touchid.sh" --check "$tmp"; }
printf 'auth include sudo_local\nauth required pam_opendirectory.so\nauth sufficient pam_tid.so\n' > sudo
if check_touchid; then exit 1; fi
printf '#auth sufficient pam_tid.so\n' > sudo_local
if check_touchid; then exit 1; fi
printf 'auth sufficient pam_tid.so\n' > sudo_local
check_touchid
printf 'auth required pam_opendirectory.so\nauth include sudo_local\n' > sudo
if check_touchid; then exit 1; fi
printf 'auth sufficient pam_tid.so\n' > sudo
check_touchid
mkdir -p docs/sub
git init -q
echo one > README.md
echo two > docs/sub/TEST.md
git add README.md docs
bash "$root/scripts/check-docs.sh"
git -c user.name=Test -c user.email=test@example.invalid -c commit.gpgsign=false commit -qm initial
echo three >> README.md
git add README.md
if bash "$root/scripts/check-docs.sh"; then exit 1; fi
echo four >> docs/sub/TEST.md
git add docs
bash "$root/scripts/check-docs.sh"
echo lowercase > lowercase.md
git add lowercase.md
if bash "$root/scripts/check-docs.sh"; then exit 1; fi
if jisu alias bash; then exit 1; fi
jisu alias minji
jisu alias suyeon
test ! -e "$HOME/.local/bin/minji"
suyeon version
scat README.md > actual
cmp README.md actual
for name in .env .bashrc settings.json config.yaml tools.toml app.sh ssh.conf; do
  echo 'X=1' > "$name"
  jcat "$name" > actual
  cmp "$name" actual
done
jisu alias --remove
test ! -e "$tmp/.local/bin/scat"
printf 'test\nbody\nn\n' | jisu issue
printf '1\n0\n' | jisu-status --tui
if printf 'bad name\n' | jisu hostname; then exit 1; fi
printf 'n\n' | jisu repo
