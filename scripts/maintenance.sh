#!/usr/bin/env bash
set -euo pipefail
umask 077
os=$(uname -s)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
accent='' reset=''
if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-} != dumb ]]; then
  accent=$'\033[1;36m'; reset=$'\033[0m'
fi
title() { printf '\n%s◆  jisu  /  %s%s\n' "$accent" "$1" "$reset"; }
ask() { local a; read -rp "  $1 [y/N] " a && [[ $a == [yY] ]]; }
started=$SECONDS
progress() {
  [[ -t 2 && ${TERM:-} != dumb ]] || return 0
  local elapsed=$((SECONDS-started)) eta='계산 중' n=$1 total=$2 label=$3
  if (( n >= total && total > 0 )); then eta='마무리'; fi
  if (( n > 0 && elapsed > 0 && n < total )); then eta="약 $(( (elapsed*(total-n)+n-1)/n ))초"; fi
  if (( total > 0 )); then
    printf '\r\033[K  %s  %d/%d  %3d%%  · %ds  ETA %s' "$label" "$n" "$total" "$((100*n/total))" "$elapsed" "$eta" >&2
  else printf '\r\033[K  %s  · %ds' "$label" "$elapsed" >&2; fi
}
clear_line() { if [[ -t 2 && ${TERM:-} != dumb ]]; then printf '\r\033[K' >&2; fi; }
# Keep long package-manager output off screen. Never intercept interactive prompts.
run_quiet() {
  local label=$1 pid result=0
  shift
  : > "$tmp/out"
  "$@" > "$tmp/out" 2> "$tmp/errors" &
  pid=$!
  if [[ -t 2 && ${TERM:-} != dumb ]]; then
    while kill -0 "$pid" 2>/dev/null; do
      if [[ $label == '용량 집계 중' && ${total_steps:-0} -gt 0 ]]; then
        step=$(awk 'END {print NR}' "$tmp/out")
        if (( step > total_steps )); then step=$total_steps; fi
      fi
      progress "${step:-0}" "${total_steps:-0}" "$label"
      sleep 0.25
    done
  fi
  wait "$pid" || result=$?
  clear_line
  return "$result"
}
report() {
  local count
  count=$(grep -Eic 'permission denied|operation not permitted|access denied' "$tmp/errors" || :)
  if (( count )); then
    printf '  ! 접근 제한 %d건 · 일부 결과만 표시합니다.\n' "$count"
    if [[ $os == Darwin ]]; then echo '    macOS 개인정보 보호 및 보안 → 전체 디스크 접근 권한에서 터미널을 확인하세요.'; fi
  else
    printf '  ! %s 실패 · ' "$1"
    tail -1 "$tmp/errors" | tr -d '[:cntrl:]' | cut -c1-120
    echo
  fi
}
size() { awk -v kb="$1" 'BEGIN{if(kb>=1048576)printf "%.2f GiB",kb/1048576;else printf "%.1f MiB",kb/1024}'; }
storage() {
  local dir partial=0 step=0 total_steps=0
  dir=$(cd -- "${1:-$HOME}" && pwd -P) || return 1
  title "저장 공간 · $dir"
  if [[ -t 2 && ${TERM:-} != dumb ]]; then
    total_steps=$(find "$dir" -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null | LC_ALL=C tr -cd '\000' | wc -c || :)
  fi
  LC_ALL=C run_quiet '용량 집계 중' du -kx -d 1 "$dir" || { report '용량 조회'; partial=1; }
  [[ -s $tmp/out ]] || return 1
  # du emits the starting directory last, even when a child has the same size.
  { tail -1 "$tmp/out"; sed '$d' "$tmp/out" | LC_ALL=C sort -rn; } | awk -F '\t' '
    NR==1 {max=$1; printf "  집계 용량 %.2f %s   ·   상위 폴더 20개\n\n", (max<1048576?max/1024:max/1048576),(max<1048576?"MiB":"GiB");next}
    NR<=21 && NF>1 {
      n=max?int(16*$1/max+0.5):0
      for(i=0;i<16;i++)printf "%s",(i<n?"█":"·")
      path=$2; sub(/^.*\//,"",path);gsub(/[[:cntrl:]]/,"?",path)
      if($1>=1048576)printf " %8.2f GiB  %s\n",$1/1048576,path
      else printf " %8.1f MiB  %s\n",$1/1024,path
    }'
  printf '  %ds 소요\n' "$((SECONDS-started))"
  return "$partial"
}
clean() {
  local manager cache kb failures=0
  title '캐시 정리'
  if [[ $os == Darwin ]]; then
    manager=Homebrew
    cache=$(brew --cache)
  else manager=APT; cache=/var/cache/apt/archives; fi
  if LC_ALL=C run_quiet '캐시 집계' du -sk "$cache"; then
    read -r kb _ < "$tmp/out"
    printf '  %-10s 캐시 전체 %s · 실제 회수량과 다를 수 있습니다.\n' "$manager" "$(size "$kb")"
  else report "$manager"; fi
  if [[ $manager == Homebrew ]]; then
    if run_quiet '정리 대상 분석' brew cleanup -n; then
      printf '  정리 후보 %s건\n' "$(awk '/^Would remove:/{n++} END{print n+0}' "$tmp/out")"
      if ask '상세 보기?'; then cat "$tmp/out"; fi
      if ask '이전 버전 및 캐시 정리?'; then
        if run_quiet 'Homebrew 정리' brew cleanup; then echo '  ✓ Homebrew 완료'; else report Homebrew; failures=1; fi
      fi
    else report Homebrew; failures=1; fi
  elif ask '관리자 권한으로 APT 다운로드 캐시 정리?'; then
    if sudo -v && run_quiet 'APT 정리' sudo -n apt-get clean; then echo '  ✓ APT 완료'; else echo '  ! APT 정리 실패 · 관리자 권한 및 잠금 상태 확인'; failures=1; fi
  fi
  if command -v conda >/dev/null; then
    if run_quiet 'Conda 분석' conda clean --tarballs --dry-run; then
      tail -2 "$tmp/out"
      if ask 'Conda 다운로드 압축 파일 정리?'; then
        if run_quiet 'Conda 정리' conda clean --tarballs -y; then echo '  ✓ Conda 완료'; else report Conda; failures=1; fi
      fi
    else report Conda; failures=1; fi
  fi
  printf '  종료 · %ds\n' "$((SECONDS-started))"
  return "$failures"
}
security() {
  local pattern dir step=0 total_steps misses=0 pkg list='' count
  local -a dirs retry
  retry=()
  pattern='touchen|crossex|raonsecure|keysharp|ahnlab|veraport|ipinside|anysign|inisafe|nprotect|wizvera|delfino|nxkey|nosguard|kingsign|astx|tek_|kingsonline|softforum|inca.?internet|xecure|keycrypt|nosstarter|magicline|dreamsecurity|koscom|initech|vestcert|markany'
  title '보안 프로그램 · 설치 흔적 검사'
  : > "$tmp/hits"
  if [[ $os == Darwin ]]; then
    dirs=(/Applications /Library/{LaunchAgents,LaunchDaemons,PrivilegedHelperTools,Extensions,"Application Support"} "$HOME/Library/"{LaunchAgents,"Application Support",Caches,Preferences} "$HOME/Applications")
  else dirs=(/opt /etc/systemd/system /usr/lib/systemd/system /etc/xdg/autostart "$HOME/.config/autostart" "$HOME/.local/share/applications" "$HOME/.cache"); fi
  total_steps=${#dirs[@]}
  for dir in "${dirs[@]}"; do
    progress "$step" "$total_steps" '경로 검사'
    if [[ -d $dir ]]; then
      if ! LC_ALL=C run_quiet '경로 검사' find "$dir" -maxdepth 4 -print; then
        misses=$((misses+1))
        if [[ $dir == /Library/* || $dir == /Applications || $dir == /opt || $dir == /etc/* || $dir == /usr/lib/* ]]; then retry+=("$dir"); fi
      fi
      grep -Ei "$pattern" "$tmp/out" >> "$tmp/hits" || :
    fi
    step=$((step+1))
  done
  clear_line
  if (( ${#retry[@]} )); then
    printf '  시스템 경로 접근 제한 또는 오류: %s\n' "${retry[@]}"
    if ask '위 경로만 관리자 권한으로 다시 조회?' && sudo -v; then
      for dir in "${retry[@]}"; do
        if run_quiet '시스템 경로 재검사' sudo -n /usr/bin/find "$dir" -maxdepth 4 -print; then misses=$((misses-1)); fi
        grep -Ei "$pattern" "$tmp/out" >> "$tmp/hits" || :
      done
    fi
  fi
  if [[ $os == Darwin ]]; then
    for tool in pkgutil launchctl; do
      if [[ $tool == pkgutil ]]; then set -- pkgutil --pkgs; else set -- launchctl list; fi
      if ! run_quiet '등록 정보 조회' "$@"; then misses=$((misses+1)); fi
      grep -Ei "$pattern" "$tmp/out" >> "$tmp/hits" || :
    done
    if ! run_quiet '설치 앱 조회' brew list --cask; then misses=$((misses+1)); fi
  else
    # shellcheck disable=SC2016
    if ! run_quiet '설치 앱 조회' dpkg-query -W -f='${db:Status-Status} ${binary:Package}\n'; then misses=$((misses+1)); fi
    awk '$1=="installed"{print $2}' "$tmp/out" > "$tmp/packages"
    mv "$tmp/packages" "$tmp/out"
  fi
  list=$(grep -Ei "$pattern" "$tmp/out" || :)
  LC_ALL=C sort -u "$tmp/hits" | tr -d '\000-\011\013-\037\177' > "$tmp/summary"
  count=$(awk 'END{print NR}' "$tmp/summary")
  printf '  경로 %d/%d · 100%% · 흔적 %d건 · 검사 오류 %d건 · %ds\n' "$step" "$total_steps" "$count" "$misses" "$((SECONDS-started))"
  if (( misses )); then
    echo '  ! 일부 위치를 확인하지 못했습니다. 권한과 설치 도구를 확인하세요.'
    if [[ $os == Darwin ]]; then echo '    시스템 설정 → 개인정보 보호 및 보안 → 전체 디스크 접근 권한 → 터미널'; fi
  fi
  if (( count )); then
    head -8 "$tmp/summary"
    if (( count > 8 )) && ask '나머지 흔적 보기?'; then tail -n +9 "$tmp/summary"; fi
    echo '  이름 일치는 설치 증거가 아닙니다. 직접 설치한 앱은 공식 제거 도구를 사용하세요.'
  fi
  [[ -n $list ]] || { echo '  패키지 관리자로 제거 가능한 후보 없음'; return 0; }
  printf '\n  제거 후보\n%s\n' "$list"
  read -rp '  제거할 패키지 이름 (Enter 취소) › ' pkg || return 0
  [[ -n $pkg ]] || return 0
  [[ $pkg != -* ]] && grep -Fxq -- "$pkg" <<< "$list" || exit 2
  if [[ $os == Darwin ]]; then
    if ask "$pkg 제거?"; then brew uninstall --cask "$pkg"; fi
  else
    apt-get -s remove "$pkg" | awk '/^Remv /{print "  제거 예정: "$2}'
    if ask "$pkg 및 위 의존 패키지 제거?"; then sudo apt-get remove "$pkg"; fi
  fi
}
case $1 in
  storage) storage "${2:-}" ;;
  clean) clean ;;
  security) security ;;
esac
