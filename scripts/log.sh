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
export JISU_LOG_VIEWER="$self"
# Keep the commit subject out of the shell command. Only field 1 is an object ID.
# fzf expands the selected ID and preview environment in its child shell.
# shellcheck disable=SC2016
tree | fzf --layout=reverse --border=rounded --no-sort --delimiter=$'\t' --with-nth=2.. \
  --prompt='Git  › ' --header='↑↓ 이동   Enter 상세   PgUp/PgDn 본문   Esc 닫기 / 뒤로' \
  --preview='bash "$JISU_LOG_VIEWER" --detail {1}' \
  --preview-window='hidden,down,75%,wrap,border-rounded' \
  --bind='enter:toggle-preview,pgup:preview-page-up,pgdn:preview-page-down' \
  --bind='esc:transform:if [ -n "$FZF_PREVIEW_LINES" ]; then echo hide-preview; else echo abort; fi' \
  >/dev/null || { code=$?; [[ $code == 130 || $code == 1 ]] || exit "$code"; }
