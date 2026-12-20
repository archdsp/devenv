#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.local/bin:$PATH"
work="$HOME/Workspaces/Work"
if [ -s "$HOME/.config/devenv/work-root" ]; then work=$(cat "$HOME/.config/devenv/work-root"); fi
tmp=$(mktemp -d "$work/.check.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
git init -q "$tmp"
test "$(git -C "$tmp" config user.email)" = "$(git config -f ~/.config/devenv/git/work.gitconfig user.email)"
test "$(git -C "$tmp" config commit.gpgsign)" = false
test "$(git -C "$tmp" config credential.https://github.com.username)" = "$(git config -f ~/.config/devenv/git/work.gitconfig credential.https://github.com.username)"
test "$(git -C "$tmp" config commit.template)" = '~/.config/devenv/git/work.gitmessage'
test "$(git -C "$HOME" config user.email)" = "$(git config -f ~/.config/devenv/git/personal.gitconfig user.email)"
test "$(git -C "$HOME" config credential.https://github.com.username)" = "$(git config -f ~/.config/devenv/git/personal.gitconfig credential.https://github.com.username)"
node <<'JS'
const dir=process.env.HOME+'/.config/waveterm/'
const s=require(dir+'settings.json'), m=require(dir+'waveai.json')[s['waveai:defaultmode']]
if(!s['term:macoptionismeta'] || m['ai:endpoint']!=='https://api.openai.com/v1/responses' || m['ai:model']!=='gpt-6.3-astra') process.exit(1)
JS
nvim --headless '+lua assert(vim.lsp.config.clangd and vim.lsp.config.basedpyright)' +qa
echo 'Git, Wave, Neovim OK'
