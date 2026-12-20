#!/usr/bin/env bash
set -euo pipefail
export FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null
if [[ ${1:-} == --detail ]]; then
  [[ ${2:-} =~ ^[a-f0-9]{40}([a-f0-9]{24})?$ ]] || exit 2
  git --no-pager show -s --no-notes --no-show-signature --format='commit %H%nAuthor  %an <%ae>%nDate    %aI%n%n%B' "$2" |
    LC_ALL=C tr -d '\000-\010\013-\037\177'
  exit
fi
self=$(cd "$(dirname "$0")" && pwd -P)/log.sh
cd -- "${1:-.}"
git rev-parse --git-dir >/dev/null
tree() {
  git --no-pager log --all HEAD --graph --date=short --no-show-signature --no-notes --no-color \
    --format='%x09%H%x09%h  %ad  %s  %d' |
    LC_ALL=C awk -F '\t' 'length($2)>=40 && $2~/^[a-f0-9]+$/ {
      gsub(/[[:cntrl:]]/," ",$3)
      print $2 "\t" $1 $3
    }'
}
if [[ ! -t 1 || ! -t 0 ]]; then tree | cut -f2-; exit; fi
command -v fzf >/dev/null || { echo 'fzf가 필요합니다.'; exit 1; }
viewer=$(dirname "$self")/graph-action.sh
export JISU_GRAPH_ACTION=$viewer
while :; do
  # fzf passes only the hidden object ID. Detail and preview return to the same node.
  # shellcheck disable=SC2016
  if ! result=$(tree | fzf --layout=reverse --border=rounded --no-sort --delimiter=$'\t' --with-nth=2.. \
    --prompt='Git › ' --header=$'↑↓ 이동  Enter 상세  Esc 뒤로\nCtrl-E HEAD 수정  Ctrl-P 체리픽  Ctrl-R rebase 예시' \
    --expect=ctrl-e,ctrl-p \
    --bind='enter:execute(bash "$JISU_GRAPH_ACTION" detail {1}),ctrl-r:execute(bash "$JISU_GRAPH_ACTION" preview {1})'); then exit 0; fi
  key=${result%%$'\n'*}
  row=${result#*$'\n'}
  oid=${row%%$'\t'*}
  case $key in ctrl-e) action=amend ;; ctrl-p) action=pick ;; *) continue ;; esac
  if ! bash "$viewer" "$action" "$oid"; then
    read -rp 'Enter · 트리로 돌아가기 ' _ || exit 0
  fi
done
