#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" GIT_CONFIG_NOSYSTEM=1 JISU_UPDATE_CHECK=0
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
cd "$tmp"
git init -q -b main
git config user.name Example
git config user.email test@example.invalid
git config commit.gpgsign false
git commit -qm base --allow-empty
base=$(git rev-parse HEAD)
git switch -qc feature
echo add > item
git add item
git commit -qm feature
feature=$(git rev-parse HEAD)
git switch -q main
git commit -qm current --allow-empty
head=$(git rev-parse HEAD)
action() { bash "$root/scripts/graph-action.sh" "$@"; }
"$root/bin/jgit" graph | grep feature
git update-ref refs/remotes/origin/main "$head"
git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
tree=$("$root/bin/jgit" graph)
[[ $tree == *'[HEAD → main]'*'[LOCAL main]'*'[REMOTE HEAD origin/HEAD → origin/main]'*'[REMOTE origin/main]'* ]]
action preview "$feature" | grep -F '◆─●─○′ HEAD'
action numbers "$feature" | grep -F '#01 → #02′'
action preview "$base" | grep -F '변경 없음'
[[ $(git rev-parse HEAD) == "$head" ]]
if action amend "$base"; then exit 1; fi
touch untracked
if printf 'yes\n' | action pick "$feature"; then exit 1; fi
rm untracked
printf '\n' | action pick "$feature"
[[ $(git rev-parse HEAD) == "$head" ]]
printf 'yes\n' | action pick "$feature"
grep -qx add item
picked=$(git rev-parse HEAD)
git switch -qc old "$head"
action preview "$picked" | grep Fast-forward
git switch -q main
if printf 'yes\n' | action pick "$feature"; then exit 1; fi
edit_test() { printf 'edited\n\nBody\n' > "$1"; }
export -f edit_test
export VISUAL=edit_test
printf 'yes\n' | action amend "$(git rev-parse HEAD)"
[[ $(git log -1 --pretty=%s) == edited ]]
[[ $(git rev-parse HEAD^) == "$head" ]]
