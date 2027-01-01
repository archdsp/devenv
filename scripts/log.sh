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
  local head branch
  head=$(git rev-parse HEAD)
  branch=$(git symbolic-ref -q --short HEAD || :)
  {
    git remote | while IFS= read -r r; do
      case $(git remote get-url -- "$r") in
        https://origin.cursor.com/*|git@origin.cursor.com:*) printf 'forge\t%s\tOrigin\n' "$r" ;;
        https://github.com/*|git@github.com:*) printf 'forge\t%s\tGitHub\n' "$r" ;;
      esac
    done
    git for-each-ref --format='ref%09%(objectname)%09%(refname)%09%(symref)%09%(*objectname)' refs/heads refs/remotes refs/tags
    git --no-pager -c log.graphColors=cyan,magenta,yellow,green,blue,red log '--exclude=refs/jgit/*' --all HEAD --graph --date=short --no-show-signature --no-notes --no-decorate --color="$color" \
      --format='%x09%H%x09%h  %ad%x09%s'
  } | LC_ALL=C awk -F '\t' -v compact="$compact" -v head="$head" -v branch="$branch" -v color="$color" '
    function paint(text,c) {return color=="always" ? "\033[" c "m" text "\033[0m" : text}
    $1=="forge" {forge[$2]=$3; next}
    $1=="ref" {
      id=$2; name=$3; target=$4
      if (sub(/^refs\/heads\//,"",name)) label=paint("[LOCAL " name "]", "32")
      else if (sub(/^refs\/remotes\//,"",name)) {
        sub(/^refs\/remotes\//,"",target)
        label=target ? paint("[REMOTE HEAD " name " → " target "]","1;35") : paint("[REMOTE " name "]","35")
        split(name,parts,"/")
        if (forge[parts[1]]) label=label paint("[" forge[parts[1]] "]","36")
      } else {
        sub(/^refs\/tags\//,"",name)
        if ($5!="") id=$5
        label=paint("[TAG " name "]","33")
      }
      if ($3 ~ /^refs\/heads\//) localref[id]=name
      if ($3 ~ /^refs\/remotes\//) {
        remote[id]=name
        if ($4!="") remotehead[id]=1
      }
      refs[id]=refs[id] label " "
      next
    }
    length($2)>=40 && $2~/^[a-f0-9]+$/ {
      prefix=$1
      plain=prefix
      gsub(/\033\[[0-9;]*m/,"",plain)
      lane=int((index(plain,"*")-1)/2)
      sub(/\*/,paint("●", 31+((lane+4)%6)),prefix)
      label=($2==head ? paint("[HEAD → " (branch?branch:"detached") "]","1;36") " " : "") refs[$2]
      gsub(/[[:cntrl:]]/," ",$4)
      if (compact && label!="") {
        short=($2==head ? paint("[HEAD]","1;36") : "")
        if (localref[$2]) short=short paint("[L:" localref[$2] "]","32")
        if (remotehead[$2]) short=short paint("[R:HEAD]","1;35")
        else if (remote[$2]) short=short paint("[R:" remote[$2] "]","35")
        if (short!="") label=short " "
      }
      print $2 "\t" prefix $3 "  " label $4
      next
    }
    NF==1 && length($1) {
      print "edge\t" $1
    }'
}
color=never compact=0
if [[ ! -t 1 || ! -t 0 ]]; then tree | cut -f2-; exit; fi
if [[ -z ${NO_COLOR:-} && ${TERM:-} != dumb ]]; then color=always; fi
if (( $(tput cols 2>/dev/null || echo 80) < 120 )); then compact=1; fi
command -v fzf >/dev/null || { echo 'fzf가 필요합니다.'; exit 1; }
viewer=$(dirname "$self")/graph-action.sh
export JISU_GRAPH_ACTION=$viewer
while :; do
  # fzf passes only the hidden object ID. Detail and preview return to the same node.
  # shellcheck disable=SC2016
  if ! result=$(tree | fzf --ansi --layout=reverse --border=rounded --no-sort --delimiter=$'\t' --with-nth=2.. \
    --prompt='Git › ' --header=$'↑↓ 이동  Enter 상세  Esc 뒤로\nCtrl-E HEAD 수정  Ctrl-P 체리픽  Ctrl-R 전후  Ctrl-N 번호\nCtrl-T rebase  Ctrl-B 충돌  Ctrl-U 복원' \
    --expect=ctrl-e,ctrl-p,ctrl-t,ctrl-b,ctrl-u \
    --bind='enter:execute(bash "$JISU_GRAPH_ACTION" detail {1}),ctrl-r:execute(bash "$JISU_GRAPH_ACTION" preview {1}),ctrl-n:execute(bash "$JISU_GRAPH_ACTION" numbers {1})'); then exit 0; fi
  key=${result%%$'\n'*}
  row=${result#*$'\n'}
  oid=${row%%$'\t'*}
  if [[ $oid == edge && $key != ctrl-b && $key != ctrl-u ]]; then continue; fi
  case $key in
    ctrl-t|ctrl-b|ctrl-u)
      case $key in ctrl-t) op=start ;; ctrl-b) op=resume ;; ctrl-u) op=undo ;; esac
      bash "$(dirname "$self")/rebase.sh" "$op" "$oid" || echo '작업을 완료하지 못했습니다.'
      read -rp 'Enter · 트리로 돌아가기 ' _ || exit 0
      continue ;;
    ctrl-e) action=amend ;; ctrl-p) action=pick ;; *) continue ;; esac
  if ! bash "$viewer" "$action" "$oid"; then
    read -rp 'Enter · 트리로 돌아가기 ' _ || exit 0
  fi
done
