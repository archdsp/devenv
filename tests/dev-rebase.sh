#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
export HOME="$tmp" GIT_CONFIG_NOSYSTEM=1 JISU_UPDATE_CHECK=0
cd "$tmp"
git init -q -b main
git config user.name Example
git config user.email test@example.invalid
git config commit.gpgsign false
git config rebase.updateRefs true
run() { bash "$root/scripts/rebase.sh" "$@"; }
commit() { echo "$1" > "$2"; git add "$2"; git commit -qm "$1"; }
commit base common
git switch -qc target
commit target common
onto=$(git rev-parse HEAD)
git switch -q main
commit work local
original=$(git rev-parse HEAD)
git branch saved
printf '\n' | run start "$onto"
[[ $(git rev-parse HEAD) == "$original" ]]
touch dirty
if printf 'rebase\n' | run start "$onto"; then exit 1; fi
rm dirty
printf 'rebase\n' | run start "$onto"
[[ $(git rev-parse HEAD^) == "$onto" && $(git rev-parse saved) == "$original" ]]
[[ $(git for-each-ref --format='%(objectname)' refs/jgit/backups) == "$original" ]]
echo pending >> local
if printf 'undo\n' | run undo; then exit 1; fi
git restore local
printf 'undo\n' | run undo
[[ $(git rev-parse HEAD) == "$original" && $(cat common) == base ]]
commit conflict common
before=$(git rev-parse HEAD)
printf 'rebase\n\n' | run start "$onto"
[[ -n $(git ls-files -u) ]]
printf 'a\nabort\n' | run resume
[[ $(git rev-parse HEAD) == "$before" && $(cat common) == conflict ]]
fzf() { cat >/dev/null; echo common; }
edit_test() { echo resolved > "$1"; }
export -f fzf edit_test
export VISUAL=edit_test
printf 'rebase\ne\nadd\nc\nyes\n' | run start "$onto"
[[ $(git branch --show-current) == main && $(cat common) == resolved ]]
git merge-base --is-ancestor "$onto" HEAD
commit later later
if printf 'undo\n' | run undo; then exit 1; fi
git switch -qc side
commit side side
git switch -q main
commit extra extra
git merge -qm merge side
tree=$("$root/bin/jgit" graph)
[[ $tree == *'|\'* && $tree == *'|/'* ]]
if printf 'rebase\n' | run start "$(git rev-parse saved)"; then exit 1; fi
