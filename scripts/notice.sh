#!/usr/bin/env bash
set -eu
umask 077
dir="${XDG_CACHE_HOME:-$HOME/.cache}/jisu"
mkdir -p "$dir"
now=$(date +%s)
last=0
if [[ -r $dir/release-check ]]; then read -r last < "$dir/release-check" || last=0; fi
if [[ $last =~ ^[1-9][0-9]{0,10}$ ]] && (( now >= last && now-last < 1209600 )); then exit 0; fi
# Concurrent shells share one check. Never send credentials or system details.
mkdir "$dir/check.lock" 2>/dev/null || exit 0
trap 'rmdir "$dir/check.lock"' EXIT
if [[ -r $dir/release-check ]]; then
  read -r current < "$dir/release-check" || current=0
  [[ $current == "$last" ]] || exit 0
fi
printf '%s\n' "$now" > "$dir/release-check"
url=$(curl -q -fsSLI --proto '=https' --max-time 3 -o /dev/null -w '%{url_effective}' \
  https://github.com/archdsp/devenv/releases/latest 2>/dev/null) || exit 0
[[ $url == https://github.com/archdsp/devenv/releases/tag/v* ]] || exit 0
latest=${url##*/v}
[[ $latest =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 0
if awk -v a="$latest" -v b="$1" 'BEGIN{
  split(a,x,"[.]"); split(b,y,"[.]")
  for(i=1;i<=3;i++) if(x[i]+0 != y[i]+0) exit !(x[i]+0 > y[i]+0)
  exit 1
}'; then
  printf '톡톡! jisu 새 버전(%s)이 도착했어요. 여유 있을 때 jisu upgrade로 살짝 업그레이드해 주세요 :)\n' "$latest"
fi
