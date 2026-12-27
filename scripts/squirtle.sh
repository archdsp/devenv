#!/usr/bin/env bash
# Static terminal sprites. Never mix decoration with command output.
[[ ${JISU_ART:-1} != 0 && -z ${CI:-} ]] || exit 0
if [[ ${1:-} != brew ]]; then
  [[ -t 1 && ${TERM:-} != dumb ]] || exit 0
  width=$(stty size 2>/dev/null | awk '{print $2}' || echo 80)
  [[ $width -ge 30 ]] || exit 0
fi
case ${1:-} in
  setup|install|brew) face=1 ;;
  upgrade) face=2 ;;
  *) face=0 ;;
esac
eyes=('BWKBBBBBKWB' 'BKKBBBBBKKB' 'BWKBBBBBKKB')
mouth=('BBBBKKBBBB' 'BBBKRRKBBB' 'BBBBKKBBBB')
sprite=(
  '      KKKKKKK'
  '    KBBBBBBBBBK'
  '   KBBWWBBBBBBBK'
  '   KBBBBBBBBBBBK'
  "   K${eyes[face]}K"
  '   KBKKBBBBBKKBK'
  "    K${mouth[face]}K"
  '     KBBBBBBBBK'
  '  KK  KKKKKKKKWOK'
  ' KBBKKYYYYYYYWKOOK   KKK'
  '  KBBKYYYKYYYKBBKOK KBBBK'
  '   KKKOOOOOOOKBBKOKKBBKBK'
  '     KYYYKYYYKWKOKKBBKKK'
  '     KBKKYYYKKBBKKKKK'
  '    KBBBK KBBBBK'
  '    KKKK   KKKK'
)
if [[ $face == 1 ]]; then sprite[5]='   KBBBBBBBBBBBK'; fi
if [[ $face == 2 ]]; then
  sprite[5]='   KBKKBBBBBBBBK'
  sprite[8]='     KKKKKKKKKWOK   B'
  sprite[9]='    KKYYYYYYYWKOOK  BB'
fi
if [[ -n ${NO_COLOR:-} || $1 == brew ]]; then
  looks=('o   o' '^   ^' 'o   -')
  printf '%s\n' '      .-"""-.' "     / ${looks[face]} \\ " '     \  \_/  /' '   _ /~-..-~\_  __' '  (_|   +   |_)@_)' '    (_/---\_)'
else
  awk 'BEGIN {
    c["K"]=60;c["B"]=81;c["W"]=231;c["Y"]=229;c["O"]=166;c["R"]=211
  }
  NR%2 {top=$0; next}
  {
    for (i=1;i<=length(top)||i<=length($0);i++) {
      a=substr(top,i,1); b=substr($0,i,1)
      if (a in c && b in c) printf "\033[38;5;%d;48;5;%dm▀",c[a],c[b]
      else if (a in c) printf "\033[0;38;5;%dm▀",c[a]
      else if (b in c) printf "\033[0;38;5;%dm▄",c[b]
      else printf "\033[0m "
    }
    print "\033[0m"
  }' < <(printf '%s\n' "${sprite[@]}")
fi
printf '     jisu · 꼬부기\n'
