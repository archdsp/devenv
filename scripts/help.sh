#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mode=$1
shift
if [[ ${1:-} == help ]]; then shift; fi
if [[ $mode == help ]]; then
  case ${1:-} in
    storage|log|repo|cat|restore) set -- "$1" ;;
    alias) if [[ ${2:-} != --remove ]]; then set -- alias; fi ;;
    backup) if (( $# > 2 )); then set -- "$1" "$2"; fi ;;
  esac
fi
path="$*"
case $path in --version|-V) path=version ;; esac
if [[ $mode == complete && $path == restore ]]; then
  for f in "$HOME"/.local/share/devenv/terminal/backup.*/complete; do
    [[ -f $f ]] || continue
    f=${f%/*}
    printf '%s\n' "${f##*/}"
  done
fi
color=0
if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-} != dumb ]]; then color=1; fi
JISU_PATH="$path" awk -F '[|]' -v mode="$mode" -v color="$color" -v version="$(cat ../VERSION)" '
function heading(t) {printf "\n%s%s%s\n", start,t,endc}
function details() {
  if ($8) printf "  %s\n\n",$8
  printf "  %s\n\n  Usage     jisu %s %s\n  실행 예   jisu %s\n  출력 예   %s\n  경로      %s\n",$4,$2,$3,$5,$6,$7
}
BEGIN {
  p=ENVIRON["JISU_PATH"]
  if (mode=="man") {
    print ".TH JISU 1\n.SH NAME\njisu \\- development environment manager\n.SH SYNOPSIS\n.B jisu\nCOMMAND [OPTIONS]\n.SH DESCRIPTION"
    print "jisu help COMMAND, jisu COMMAND -h, jisu COMMAND --help"
  } else if (mode=="complete") {
    print "-h\n--help"
    if (!p) print "-V\n--version"
  } else {
    if (color) {start="\033[1;36m"; endc="\033[0m"}
    printf "%sjisu %s%s\n",start,(p?p:version),endc
    if (!p) print "  Usage     jisu COMMAND [OPTIONS]\n  도움말    jisu help COMMAND · COMMAND -h · --help · man jisu"
  }
}
{
  gsub(/@VERSION@/,version,$6)
  parent=$2
  sub(/(^| )[^ ]+$/,"",parent)
  name=$2
  sub(/^.* /,"",name)
  if (mode=="man") {
    if ($8) $4=$4 "\n.PP\n" $8
    print ".SH \"jisu " $2 " " $3 "\"\n" $4 "\n.PP\n실행: jisu " $5 "\n.br\n출력: " $6 "\n.br\n경로: " $7
  } else if (mode=="complete") {
    if (parent==p) print name
  } else if ($2==p) {found=1; details()}
  else if (parent==p) {
    if (!p && group!=$1) {group=$1; heading(group)}
    if (p && !child++) heading("하위 명령 · 옵션")
    printf "  • %-22s %s\n",name ($3?" " $3:""),$4
  }
}
END {
  if (mode!="help") exit
  if (p && !found) {print "알 수 없는 명령입니다. jisu -h 로 목록을 확인하세요." > "/dev/stderr"; exit 2}
  if (!p) print "\n사용 예\n  jisu gpg github -h     계정별 키 관리 방법\n  jisu backup            출력 예: backup.ABCD1234\n  jisu help backup       저장 위치와 복원 대상 확인"
  else print "\n  -h, --help   이 도움말 표시 · jisu -h 전체 목록"
}' commands.tsv
