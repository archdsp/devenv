#!/usr/bin/env bash
set -euo pipefail
umask 077
action=$1
oid=$2
[[ $oid != edge ]] || exit 0
[[ $oid =~ ^[a-f0-9]{40}([a-f0-9]{24})?$ ]] || exit 2
git cat-file -e "$oid^{commit}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
branch=$(git symbolic-ref --quiet --short HEAD || :)
head=$(git rev-parse HEAD)
safe_text() { LC_ALL=C tr -d '\000-\010\013-\037\177'; }
modal() {
  if [[ ! -t 1 ]]; then cat; return; fi
  if [[ $action == review ]]; then
    fzf --ansi --disabled --no-sort --layout=reverse --border=rounded --margin=5%,6% \
      --header='Rebase · Enter 실행 검토  Esc 취소' --prompt=' ' --no-info >/dev/null
    return
  fi
  fzf --ansi --disabled --no-sort --layout=reverse --border=rounded --margin=5%,6% \
    --header="$1 · ↑↓ 본문  Esc 닫기" --prompt=' ' --bind='enter:abort' \
    --no-info >/dev/null || [[ $? == 130 ]]
}
summary() {
  git --no-pager show --no-show-signature --no-notes -s --format='%h  %s' "$1" | safe_text
}
if [[ $action == detail ]]; then
  {
    git for-each-ref --points-at="$oid" --format='%(refname) %(symref)' refs/heads refs/remotes
    bash "$(dirname "$0")/log.sh" --detail "$oid"
  } |
    fold -s -w "$(( $(tput cols 2>/dev/null || echo 80)*8/10 + 1 ))" |
    modal "커밋  ${oid:0:10}"
  exit
fi
if [[ $action == preview || $action == review || $action == numbers ]]; then
  base=$(git merge-base "$head" "$oid") || { echo '공통 조상이 없습니다.'; exit 1; }
  git --no-pager log --reverse --topo-order --no-merges --no-show-signature --no-notes --format='%H%x09%h%x09%s' "$oid..$head" |
    LC_ALL=C tr -d '\000-\010\013-\037\177' > "$tmp/replay"
  if [[ $action != numbers ]]; then
    moved=$(awk 'END {print NR+0}' "$tmp/replay")
    ahead=$(git rev-list --count "$base..$oid")
    cyan='' gold='' reset=''
    if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-} != dumb ]]; then
      cyan=$'\033[1;36m'; gold=$'\033[1;33m'; reset=$'\033[0m'
    fi
    # A bounded sketch, not a simulation of patch application.
    chain() {
      case $1 in
        0) printf '─' ;;
        1) printf '─%s' "$2" ;;
        2) printf '─%s─%s' "$2" "$2" ;;
        *) printf '─%s┄%s─%s' "$2" "$2" "$2" ;;
      esac
    }
    target=$(chain "$ahead" '●')
    old=$(chain "$moved" '○')
    new=$(chain "$moved" '○′')
    {
      printf '  %s @ %.7s  →  %.7s\n\n' "${branch:-HEAD}" "$head" "$oid"
      if [[ $base == "$oid" ]]; then
        printf '  ●%s%s%s HEAD   →   ●%s%s%s HEAD\n\n  변경 없음 · 이미 포함된 대상입니다.\n' "$gold" "$old" "$reset" "$gold" "$old" "$reset"
      elif [[ $base == "$head" ]]; then
        printf '  적용 전 → 적용 후\n'
        printf '  HEAD●%s%s%s   →   ●%s%s%s HEAD\n\n  Fast-forward · HEAD만 이동합니다.\n' "$cyan" "$target" "$reset" "$cyan" "$target" "$reset"
      elif (( moved == 0 )); then
        echo '  재적용할 일반 커밋이 없습니다. 병합 이력을 확인하세요.'
      else
        printf '  적용 전                 적용 후\n\n'
        printf '  %s╭%s%s HEAD\n' "$gold" "$old" "$reset"
        printf '  ◆                 →     ◆%s%s%s%s%s%s HEAD\n' "$cyan" "$target" "$reset" "$gold" "$new" "$reset"
        printf '  %s╰%s%s 대상\n\n' "$cyan" "$target" "$reset"
        printf '  ◆ 공통 조상   %s● 대상 %d개%s   %s○ 이동 %d개%s\n' "$cyan" "$ahead" "$reset" "$gold" "$moved" "$reset"
        echo '  ○′ 재작성 예상   ┄ 중간 생략'
      fi
      if [[ $action == review ]]; then
        printf '\n  Enter로 진행 · 다음 단계에서 rebase 입력 필요\n'
      else
        printf '\n  미리보기 · Esc 후 Ctrl-T로 실행 검토\n'
      fi
    } | modal 'Rebase 예상'
    exit
  fi
  {
    printf '현재  %s\n' "${branch:-HEAD}"
    if [[ $base == "$oid" ]]; then
      echo '현재 브랜치가 이미 선택한 커밋을 포함합니다. 변경 없음.'
      summary "$head"
    elif [[ $base == "$head" ]]; then
      echo 'Fast-forward · 새 커밋을 만들지 않고 HEAD만 이동합니다.'
      printf 'HEAD  %.10s → %.10s\n' "$head" "$oid"
    else
      printf '공통 조상 %.10s   대상 %.10s\n' "$base" "$oid"
      offset=$(git rev-list --count "$base..$oid")
      printf '\nBEFORE · 공통 조상 이후 적용 순번과 기존 해시\n'
      git --no-pager log --graph --no-color --no-show-signature --no-notes --format='%x09%H%x09%h %s' --boundary "$head" "$oid" "^$base" |
        LC_ALL=C tr -d '\000-\010\013-\037\177' |
        awk -F '\t' 'FILENAME==ARGV[1] {num[$1]=FNR; next}
          {print $1 (($2 in num)?sprintf("#%02d ",num[$2]):"") $3}' "$tmp/replay" -
      printf '\nAFTER · 현재 브랜치 재적용 예시 (위쪽이 새 HEAD)\n'
      awk -F '\t' -v offset="$offset" '{row[NR]=$2 "  " $3}
        END {for(i=NR;i>0;i--) printf "○ #%02d → #%02d′  %s%s\n│\n",i,i+offset,row[i],(i==NR?"  [HEAD]":"")}' "$tmp/replay"
      printf '● #%02d  ' "$offset"; summary "$oid"
      printf '\n번호 뒤 ′는 새 커밋입니다. 해시는 기존 값이며 새 해시는 실행 후 정해집니다.\n'
    fi
    printf '\n○ 새 커밋 예시 · 충돌, 중복 패치, 병합에 따라 달라집니다.\n실제 rebase는 실행하지 않습니다.\n'
  } | modal 'Rebase · 미리보기'
  exit
fi
ready() {
  [[ -n $branch && $(git symbolic-ref --quiet --short HEAD) == "$branch" &&
    $(git rev-parse HEAD) == "$head" ]] || return 1
  local state changes
  for state in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply sequencer; do
    [[ ! -e $(git rev-parse --git-path "$state") ]] || return 1
  done
  changes=$(git status --porcelain --untracked-files=normal) || return 1
  [[ -z $changes ]]
}
ready || { echo '작업을 먼저 정리하세요. 깨끗한 브랜치에서만 실행할 수 있습니다.'; exit 1; }
printf '대상 브랜치  %s\n현재  ' "$branch"
summary "$head"
case $action in
  amend)
    [[ $oid == "$head" ]] || { echo 'HEAD 커밋만 수정할 수 있습니다.'; exit 1; }
    git --no-pager show --no-notes --no-show-signature -s --format=%B "$head" > "$tmp/original"
    cp "$tmp/original" "$tmp/MESSAGE.md"
    editor=${VISUAL:-${EDITOR:-vi}}
    if [[ -s $HOME/.config/devenv/editor ]]; then IFS= read -r editor < "$HOME/.config/devenv/editor" || :; fi
    if [[ -x $editor && ! -d $editor ]]; then cmd=("$editor"); else read -ra cmd <<< "$editor"; fi
    "${cmd[@]}" "$tmp/MESSAGE.md" || exit 0
    [[ -f $tmp/MESSAGE.md && ! -L $tmp/MESSAGE.md ]] || exit 1
    if cmp -s "$tmp/original" "$tmp/MESSAGE.md" || ! grep -q '[^[:space:]]' "$tmp/MESSAGE.md"; then exit 0; fi
    safe_text < "$tmp/MESSAGE.md"
    echo '커밋 ID와 기존 서명이 바뀝니다. 원격에는 푸시하지 않습니다.' ;;
  pick)
    [[ $(git rev-list --parents -n1 "$oid" | awk '{print NF}') -le 2 ]] || { echo '병합 커밋은 지원하지 않습니다.'; exit 1; }
    if git merge-base --is-ancestor "$oid" "$head"; then echo '현재 브랜치에 이미 포함되어 있습니다.'; exit 1; fi
    if git rev-parse --verify --quiet "$oid^" >/dev/null; then
      equivalent=$(git cherry "$head" "$oid" "$oid^")
      if [[ $equivalent == "- $oid" ]]; then echo '동일한 변경이 이미 적용됐습니다.'; exit 1; fi
    fi
    printf '선택  '; summary "$oid"
    git --no-pager show --stat --format= --no-ext-diff --no-textconv "$oid" | safe_text
    echo '선택한 변경을 현재 브랜치에 새 커밋으로 적용합니다.' ;;
  *) exit 2 ;;
esac
read -rp '실행하려면 yes 입력 · Enter 취소 › ' answer || exit 0
[[ $answer == yes ]] || exit 0
ready || { echo '작업 상태가 변경되어 중단했습니다.'; exit 1; }
if [[ $action == amend ]]; then
  git commit --amend --only -F "$tmp/MESSAGE.md"
elif ! git cherry-pick "$oid"; then
  echo '충돌 시 git status로 확인하고 git cherry-pick --continue 또는 --abort를 사용하세요.'
  exit 1
fi
