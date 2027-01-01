#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
work="$HOME/Workspaces/Work"
if [[ -s $HOME/.config/devenv/work-root ]]; then
  configured=$(head -1 "$HOME/.config/devenv/work-root" | tr -d '\r')
  configured="${configured#"${configured%%[![:space:]]*}"}"
  configured="${configured%"${configured##*[![:space:]]}"}"
  configured=${configured%/}
  if [[ -n $configured && $configured != "$HOME/Workspaces" && -d $configured ]]; then
    work=$configured
  fi
fi
mkdir -p "$work"
tmp=$(mktemp -d "$work/.check.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
git init -q "$tmp"
test "$(git -C "$tmp" config user.email)" = "$(git config -f ~/.config/devenv/git/work.gitconfig user.email)"
test "$(git -C "$tmp" config commit.gpgsign)" = false
test "$(git -C "$tmp" config credential.https://github.com.username)" = "$(git config -f ~/.config/devenv/git/work.gitconfig credential.https://github.com.username)"
# shellcheck disable=SC2088
test "$(git -C "$tmp" config commit.template)" = '~/.config/devenv/git/work.gitmessage'
test "$(git -C "$HOME" config user.email)" = "$(git config -f ~/.config/devenv/git/personal.gitconfig user.email)"
test "$(git -C "$HOME" config credential.https://github.com.username)" = "$(git config -f ~/.config/devenv/git/personal.gitconfig credential.https://github.com.username)"
if [[ $(uname -s) == Darwin ]]; then
  command -v cmux
  test -s "$HOME/.config/cmux/cmux.json"
fi
nvim --headless '+lua assert(vim.lsp.config.clangd and vim.lsp.config.basedpyright)' +qa
echo 'Git, terminal, Neovim OK'
