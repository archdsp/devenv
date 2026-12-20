#!/usr/bin/env bash
set -euo pipefail
umask 077
root=$(cd "$(dirname "$0")" && pwd -P)
cd "$(git rev-parse --show-toplevel)"
state=$(git rev-parse --git-path rebase-merge)
session=$(git rev-parse --git-path jgit-rebase)
action=$1
target=${2:-}
confirm() {
  local reply
  printf '  %s · %s 입력 / Enter 취소 › ' "$1" "$2"
  IFS= read -r reply && [[ $reply == "$2" ]]
}
clean() {
  local path changes
  [[ $(git symbolic-ref -q HEAD) == "$branch" && $(git rev-parse HEAD) == "$head" ]] || return 1
  for path in MERGE_HEAD REVERT_HEAD CHERRY_PICK_HEAD rebase-merge rebase-apply sequencer BISECT_START; do
    [[ ! -e $(git rev-parse --git-path "$path") ]] || return 1
  done
  changes=$(git status --porcelain --untracked-files=all --ignore-submodules=none) || return 1
  [[ -z $changes ]]
}
active() {
  [[ -f $state/head-name && -f $state/orig-head && -f $state/onto &&
     $(< "$state/head-name") == "$branch" && $(< "$state/orig-head") == "$head" &&
     $(< "$state/onto") == "$target" ]]
}
save_ref() {
  local id
  id=$(date -u +%Y%m%dT%H%M%SZ)-$$-$RANDOM
  backup="refs/jgit/backups/$key/$id"
  git update-ref "$backup" "$head" ''
  printf '백업  %s  %.12s\n' "$backup" "$head"
}
finish() {
  local result
  [[ $(git symbolic-ref -q HEAD) == "$branch" ]] || return 1
  result=$(git rev-parse HEAD)
  git merge-base --is-ancestor "$target" "$result" || return 1
  printf 'update %s %s\nupdate %s %s\n' "$last/before" "$head" "$last/after" "$result" | git update-ref --stdin
  rm -f "$session"
  echo 'Rebase 완료 · Ctrl-U로 최근 작업 복원 가능 · 자동 푸시 없음'
}
edit_conflict() {
  local file editor
  local -a cmd
  if ! file=$(git diff --name-only --diff-filter=U -z | fzf --read0 --layout=reverse --border --prompt='충돌 파일 › '); then return 0; fi
  [[ -n $file && $file != /* && $file != *$'\n'* && -f ./$file && ! -L ./$file ]] ||
    { echo '삭제·링크 충돌은 별도 터미널에서 해결 후 계속하세요.'; return 0; }
  editor=${VISUAL:-${EDITOR:-vi}}
  if [[ -s $HOME/.config/devenv/editor ]]; then IFS= read -r editor < "$HOME/.config/devenv/editor" || :; fi
  if [[ -x $editor && ! -d $editor ]]; then cmd=("$editor"); else read -ra cmd <<< "$editor"; fi
  "${cmd[@]}" "./$file" || return 0
  if grep -Eq '^(<{7}|={7}|>{7})( |$)' "./$file"; then echo '충돌 표시가 남았습니다.'; return 0; fi
  printf '%q\n' "$file"
  if active && confirm '이 파일만 해결 표시' add; then git --literal-pathspecs add -- "$file"; fi
}
resolve() {
  local choice
  while active; do
    git --no-pager status --short
    printf '\n  e 파일 편집   c 계속   a 중단   Enter 나중에 › '
    IFS= read -r choice || return 0
    case $choice in
      e) edit_conflict ;;
      c)
        if [[ -n $(git ls-files -u) ]] || ! git diff --quiet; then
          echo '충돌 해결 및 스테이징이 필요합니다.'; continue
        fi
        git diff --cached --stat
        if active && confirm '표시한 변경으로 계속' yes; then
          if GIT_EDITOR=true git -c rebase.updateRefs=false rebase --continue; then finish; return; fi
        fi ;;
      a)
        if active && confirm '해결 중인 변경을 버리고 작업 전으로 복귀' abort; then
          git rebase --abort
          rm -f "$session"
          echo 'Rebase를 중단했습니다.'
          return
        fi ;;
      *) echo '작업 보류 · jgit graph에서 Ctrl-B로 다시 열기'; return ;;
    esac
  done
  echo '일치하는 rebase 작업이 없습니다. git status를 확인하세요.'
  return 1
}
if [[ $action == resume ]]; then
  [[ -f $session ]] || { echo 'jgit에서 시작한 작업이 없습니다.'; exit 1; }
  { read -r branch; read -r head; read -r target; } < "$session"
else
  branch=$(git symbolic-ref -q HEAD) || { echo '브랜치에서만 가능합니다.'; exit 1; }
  head=$(git rev-parse HEAD)
fi
key=$(printf '%s' "$branch" | git hash-object --stdin)
last=refs/jgit/last/$key
if [[ $action == resume ]]; then resolve; exit; fi
clean || { echo '먼저 변경 파일과 진행 중인 Git 작업을 정리하세요.'; exit 1; }
if [[ $action == undo ]]; then
  after=$(git rev-parse --verify -q "$last/after") || { echo '이 브랜치의 복원 기록이 없습니다.'; exit 1; }
  before=$(git rev-parse --verify "$last/before")
  [[ $head == "$after" ]] || { echo '이후 커밋이 있어 복원을 차단했습니다.'; exit 1; }
  printf '복원  %s  %.12s → %.12s\n' "${branch#refs/heads/}" "$head" "$before"
  confirm '현재 상태도 백업하고 복원' undo || exit 0
  clean || exit 1
  save_ref
  git reset --keep "$before"
  git update-ref -d "$last/after" "$after"
  exit
fi
[[ $action == start && $target =~ ^[0-9a-f]{40}([0-9a-f]{24})?$ ]] || exit 2
git merge-base "$head" "$target" >/dev/null || { echo '공통 조상이 없습니다.'; exit 1; }
if git merge-base --is-ancestor "$target" "$head"; then echo '변경 없음'; exit 0; fi
merges=$(git rev-list --merges --max-count=1 "$target..$head")
[[ -z $merges ]] || { echo '병합 커밋이 포함된 이력은 자동으로 재작성하지 않습니다.'; exit 1; }
if ! bash "$root/graph-action.sh" review "$target"; then exit 0; fi
printf '\n대상 브랜치 %s  %.12s → %.12s\n' "${branch#refs/heads/}" "$head" "$target"
echo '커밋 ID와 기존 서명이 바뀔 수 있습니다. 원격에는 푸시하지 않습니다.'
confirm '백업 후 실제 rebase' rebase || exit 0
clean || { echo '작업 상태가 변경되었습니다.'; exit 1; }
save_ref
printf '%s\n%s\n%s\n' "$branch" "$head" "$target" > "$session"
if git -c rebase.updateRefs=false rebase --merge --no-autostash --no-fork-point "$target"; then
  finish
elif active; then
  resolve
else
  echo "실행 실패 · 백업 $backup"
  exit 1
fi
