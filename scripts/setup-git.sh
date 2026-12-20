#!/usr/bin/env bash
# Git expands literal ~/ paths when reading the config, including after migration.
# shellcheck disable=SC2088
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
DEST="$HOME/.config/devenv"
work="$HOME/Workspaces/Work"
if [ -s "$DEST/work-root" ]; then work=$(cat "$DEST/work-root"); fi
[[ "$work" == /* && "$work" != */ && "$work" != "$HOME" ]] || exit 1
case "$work" in *'*'*|*'?'*|*'['*|*$'\n'*) echo "Invalid work-root" >&2; exit 1 ;; esac
mkdir -p "$DEST/git/work-templates" "$work" "$HOME/.local/bin"
[[ "$(cd "$work" && pwd -P)" == "$work" ]] || { echo "Use the physical work-root path" >&2; exit 1; }
# Keep arbitrary existing local includes intact, but apply scoped settings after them.
# Local identities survive upgrades and are never copied back to the repository.
umask 077
for profile in personal work; do
  target="$DEST/git/$profile.gitconfig"
  [ ! -s "$target" ] || continue
  read -rp "$profile GitHub login: " login
  read -rp "$profile Git name: " author
  read -rp "$profile Git email: " email
  [[ "$login" =~ ^[a-zA-Z0-9-]+$ && -n "$author" && "$email" == *@* ]] || exit 1
  sed "s/ACCOUNT/$login/g" "$ROOT/devenv/git/$profile.gitconfig" > "$target.tmp"
  for section in user author committer; do
    git config -f "$target.tmp" "$section.name" "$author"
    git config -f "$target.tmp" "$section.email" "$email"
  done
  git config -f "$target.tmp" user.signingkey "$email"
  mv "$target.tmp" "$target"
done
for file in common.gitconfig personal.gitmessage work.gitmessage; do
  cp "$ROOT/devenv/git/$file" "$DEST/git/$file"
done
# Resolve real gh before installing a wrapper in ~/.local/bin.
GH_REAL=$(command -v gh)
case "$GH_REAL" in
  "$HOME/.local/bin/gh") GH_REAL=$(cat "$DEST/gh-path") ;;
esac
[ -x "$GH_REAL" ] || { echo 'Install gh first' >&2; exit 1; }
printf '%s\n' "$GH_REAL" > "$DEST/gh-path"
install -m 755 "$ROOT/scripts/gh-scoped.sh" "$HOME/.local/bin/gh"
install -m 755 "$ROOT/scripts/git-credential-scoped.sh" "$HOME/.local/bin/devenv-git-credential"
# Back up before editing a tracked home Git configuration.
if [ -f "$HOME/.gitconfig" ]; then
  cp -p "$HOME/.gitconfig" "$DEST/gitconfig.before-setup-$(date +%Y%m%d-%H%M%S)"
fi
# Idempotently move only OUR include entries to the end. Existing settings are preserved.
git config --global --fixed-value --unset-all include.path '~/.config/devenv/git/common.gitconfig' || [ "$?" = 5 ]
git config --global --fixed-value --unset-all include.path '~/.config/devenv/git/personal.gitconfig' || [ "$?" = 5 ]
scope=$(mktemp "$DEST/git/scope.XXXXXXXX")
git config -f "$scope" "includeIf.gitdir:$work/.path" '~/.config/devenv/git/work.gitconfig'
mv "$scope" "$DEST/git/scope.gitconfig"
git config --global --fixed-value --unset-all include.path '~/.config/devenv/git/scope.gitconfig' || [ "$?" = 5 ]
cat >> "$HOME/.gitconfig" <<'CONFIG'
[include]
    path = ~/.config/devenv/git/common.gitconfig
    path = ~/.config/devenv/git/personal.gitconfig
    path = ~/.config/devenv/git/scope.gitconfig
CONFIG
echo 'Git identities and HTTPS credentials configured. SSH remotes keep their SSH identity.'
