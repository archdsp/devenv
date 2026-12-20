#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" TERM=xterm-256color
unset DIRENV_DIFF DIRENV_DIR DIRENV_WATCHES DIRENV_FILE
mkdir -p "$HOME/project" "$HOME/untrusted"
cd "$HOME"
export HOME="$PWD"
printf 'export JISU_HOME_SHOULD_NOT_RUN=1\n' > .envrc
printf 'export JISU_PROJECT=1\n' > project/.envrc
printf 'export JISU_BAD=1\n' > untrusted/.envrc
direnv allow "$HOME/project/.envrc"
bash "$root/scripts/terminal.sh" apply
for shell in bash zsh; do
  opts=(--norc -ic)
  if [[ $shell == zsh ]]; then opts=(-fic); fi
  # shellcheck disable=SC2016
  "$shell" "${opts[@]}" '
    source "$HOME/.config/devenv/interactive.sh"
    _direnv_hook
    test -z "$JISU_HOME_SHOULD_NOT_RUN" || exit 1
    cd project
    _direnv_hook
    test "$JISU_PROJECT" = 1 || exit 2
    cd ..
    _direnv_hook
    test -z "$JISU_PROJECT" || exit 3
    cd untrusted
    _direnv_hook
    test -z "$JISU_BAD"
  ' 2>"$tmp/log" || { cat "$tmp/log"; exit 1; }
  if grep -Fq '/home/.envrc is blocked' "$tmp/log"; then exit 1; fi
  grep -Fq 'untrusted/.envrc is blocked' "$tmp/log"
done
