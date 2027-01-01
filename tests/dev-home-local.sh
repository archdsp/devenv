#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home dir"
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE
mkdir -p "$HOME"
cd "$HOME"
bash "$root/scripts/home-local.sh"
[[ ! -e .git ]]
git init -q
mkdir -p .claude .codex .agents/skills/local
printf '!WIP.md\n!.agents/skills/\n' > .gitignore
printf '{}\n' > .claude/settings.json
touch .codex/config.toml .gitconfig
git add .gitignore .claude/settings.json .codex/config.toml .gitconfig
git -c user.name=test -c user.email=test@example.invalid -c commit.gpgsign=false commit -qm baseline
printf '{"autoMode":{"environment":["private"]}}\n' > .claude/settings.json
printf '[projects."/private"]\n' > .codex/config.toml
printf '[user]\n name = private\n' > .gitconfig
touch WIP.md .agents/skills/local/SKILL.md
printf '/.gitconfig filter=existing\n' > .git/info/attributes
bash "$root/scripts/terminal.sh" apply >/dev/null
[[ $(git check-attr filter -- .gitconfig) == *existing ]]
sed '/filter=existing/d' .git/info/attributes > .git/info/new
mv .git/info/new .git/info/attributes
printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$*" >> "$HOME/origin-calls"' 'exit 0' > "$tmp/origin"
chmod +x "$tmp/origin"
PATH="$tmp:$PATH" bash "$root/scripts/home-local.sh"
git check-ignore -q WIP.md
git check-ignore -q .agents/skills/local/SKILL.md
[[ $(grep -c '^# jisu: home-only' .gitignore) == 1 ]]
printf 'new-rule\n' >> .gitignore
git add .gitignore .claude/settings.json .codex/config.toml .gitconfig
git diff --cached --exit-code -- .claude/settings.json .codex/config.toml .gitconfig
rules=$(git show :.gitignore)
[[ $rules == *new-rule* && $rules != *home-only* ]]
for file in .claude/settings.json .codex/config.toml .gitconfig; do
  grep -q private "$file"
  git cat-file --filters ":$file" | cmp - "$file"
done
test "$(git remote get-url origin)" = "https://origin.cursor.com/dsparch/home-dir.git"
test "$(git remote get-url github)" = "https://github.com/archdsp/home-dir.git"
! git remote get-url cursor >/dev/null 2>&1
grep -qx 'auth setup-git --local' "$HOME/origin-calls"

