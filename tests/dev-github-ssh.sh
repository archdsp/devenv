#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"
mkdir -p "$HOME/.config/devenv/ssh" "$HOME/Workspaces/MotifDrive/project" "$HOME/Workspaces/Suyeon"
printf '%s\n' "$HOME/Workspaces/MotifDrive" >"$HOME/.config/devenv/work-root"
printf 'ssh-rsa AAAPersonal\n' >"$HOME/.config/devenv/ssh/personal.pub"
printf 'ssh-rsa AAAWork\n' >"$HOME/.config/devenv/ssh/work.pub"
cp "$root/scripts/work-scope.sh" "$HOME/.config/devenv/work-scope.sh"
mock="$tmp/ssh-mock"
cat >"$mock" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$HOME/ssh-args"
EOF
chmod 755 "$mock"
export JISU_SSH_BIN="$mock"

(
  cd "$HOME/Workspaces/MotifDrive/project"
  bash "$root/scripts/github-ssh.sh" -T git@github.com
)
grep -qx IdentitiesOnly=yes "$HOME/ssh-args"
grep -qx "IdentityFile=$HOME/.config/devenv/ssh/work.pub" "$HOME/ssh-args"
grep -qx git@github.com "$HOME/ssh-args"

(
  cd "$HOME/Workspaces/MotifDrive"
  bash "$root/scripts/github-ssh.sh" -T git@github.com
)
grep -qx "IdentityFile=$HOME/.config/devenv/ssh/work.pub" "$HOME/ssh-args"

(
  cd "$HOME/Workspaces/Suyeon"
  bash "$root/scripts/github-ssh.sh" -T git@github.com
)
grep -qx "IdentityFile=$HOME/.config/devenv/ssh/personal.pub" "$HOME/ssh-args"

(
  cd "$HOME"
  bash "$root/scripts/github-ssh.sh" -T git@github.com
)
grep -qx "IdentityFile=$HOME/.config/devenv/ssh/personal.pub" "$HOME/ssh-args"

(
  cd "$HOME/Workspaces/MotifDrive"
  bash "$root/scripts/github-ssh.sh" home
)
if grep -q IdentityFile= "$HOME/ssh-args"; then exit 1; fi
grep -qx home "$HOME/ssh-args"

(
  cd "$HOME/Workspaces/MotifDrive"
  bash "$root/scripts/github-ssh.sh" -i "$HOME/.ssh/other" -T git@github.com
)
if grep -q 'IdentityFile=.*/work.pub' "$HOME/ssh-args"; then exit 1; fi
grep -qx "$HOME/.ssh/other" "$HOME/ssh-args"

cp "$root/devenv/shell/interactive.sh" "$HOME/.config/devenv/"
cp "$root/scripts/github-ssh.sh" "$HOME/.config/devenv/"
chmod 755 "$HOME/.config/devenv/github-ssh.sh"
# The interactive wrapper must call the helper for GitHub from the company path.
PATH="$tmp:$PATH"
ln -s "$mock" "$tmp/ssh"
bash --noprofile --norc -ic '
  source "$HOME/.config/devenv/interactive.sh"
  cd "$HOME/Workspaces/MotifDrive"
  ssh -T git@github.com
'
grep -qx "IdentityFile=$HOME/.config/devenv/ssh/work.pub" "$HOME/ssh-args"
