#!/usr/bin/env bash
set -euo pipefail
umask 077
root=$(cd "$(dirname "$0")/.." && pwd)
dest="$HOME/.config/devenv"
state="$HOME/.local/share/devenv/terminal"
files=(prompt.sh cpu.zsh interactive.sh starship.toml atuin/config.toml git/common.gitconfig git/pager.gitconfig)
mkdir -p "$state" "$dest/atuin" "$dest/git" "$HOME/.cache/devenv"
backup() {
  local dir file
  dir=$(mktemp -d "$state/backup.XXXXXXXX")
  mkdir "$dir/git" "$dir/atuin"
  for file in "${files[@]}"; do
    if [ -f "$dest/$file" ]; then cp -p "$dest/$file" "$dir/$file"; fi
  done
  touch "$dir/complete"
  echo "${dir##*/}"
}
case ${1:-check} in
  backup) backup ;;
  refresh)
    shift
    backup
    for file in "$@"; do
      case $file in interactive.sh|starship.toml|prompt.sh|cpu.zsh) ;; *) exit 2 ;; esac
      [[ -f $dest/$file && ! -L $dest/$file ]] || continue
      cp "$root/devenv/shell/$file" "$dest/$file"
    done ;;
  apply)
    backup
    cp "$root"/devenv/shell/{prompt.sh,cpu.zsh,starship.toml,interactive.sh} "$dest/"
    cp "$root/devenv/shell/atuin.toml" "$dest/atuin/config.toml"
    cp "$root/devenv/git/common.gitconfig" "$dest/git/"
    if command -v delta >/dev/null 2>&1; then
      git config -f "$dest/git/pager.gitconfig" core.pager delta
    elif [ -f "$dest/git/pager.gitconfig" ]; then
      git config -f "$dest/git/pager.gitconfig" --unset-all core.pager '^delta$' || [ "$?" = 5 ]
    fi
    ;;
  restore)
    [[ ${2:-} =~ ^backup\.[a-zA-Z0-9]+$ && -f "$state/$2/complete" ]] || exit 2
    backup
    for file in "${files[@]}"; do
      if [ -f "$state/$2/$file" ]; then
        cp -p "$state/$2/$file" "$dest/$file"
      else
        rm -f "$dest/$file"
      fi
    done
    ;;
  check)
    for file in prompt.sh cpu.zsh starship.toml interactive.sh; do
      cmp "$root/devenv/shell/$file" "$dest/$file"
    done
    cmp "$root/devenv/shell/atuin.toml" "$dest/atuin/config.toml"
    cmp "$root/devenv/git/common.gitconfig" "$dest/git/common.gitconfig"
    git config -f "$dest/git/common.gitconfig" --list >/dev/null
    if command -v delta >/dev/null 2>&1; then
      test "$(git config -f "$dest/git/pager.gitconfig" core.pager)" = delta
    fi
    ;;
  *) echo "Usage: $0 apply|backup|restore BACKUP_ID|check" >&2; exit 2 ;;
esac
