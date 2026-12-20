#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
os=$(uname -s)
confirm() {
  local reply
  read -rp "$1 [y/N] " reply || return 1
  [[ $reply == [yY] ]]
}
meter() {
  LC_ALL=C awk -v label="$1" -v used="$2" -v total="$3" -v color="$accent" -v end="$reset" '
    BEGIN {
      if (total <= 0) {print label ": n/a"; exit}
      if (used > total) used=total
      if (used < 0) used=0
      pct=100*used/total
      printf "%-8s %s[",label,color
      for (i=0;i<18;i++) printf "%s", (i<int(pct*18/100+0.5)?"#":"-")
      printf "]%s %3.0f%%  %.1f / %.1f GiB\n",end,pct,used/1048576,total/1048576
    }'
}
dashboard() {
  local accent='' reset='' tool mark used total free_kb i=0
  if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-} != dumb ]]; then
    accent=$'\033[1;36m'; reset=$'\033[0m'
  fi
  printf '\n%s╭─ JISU%s  ·  %s  /  %s\n' "$accent" "$reset" "$os" "$(hostname)"
  read -r used total < <(LC_ALL=C df -Pk "$HOME" | awk 'END{print $3,$2}') || return 1
  meter 'Disk' "$used" "$total"
  if [[ $os == Darwin ]]; then
    total=$(( $(sysctl -n hw.memsize) / 1024 ))
    used=$(LC_ALL=C vm_stat | awk '/page size of/{size=$(NF-1)}
      /^Pages active:|^Pages wired down:|^Pages occupied by compressor:/{pages+=$NF}
      END {printf "%.0f",pages*size/1024}')
    meter 'RAM est.' "$used" "$total"
  else
    read -r total free_kb < <(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{print t,a}' /proc/meminfo)
    meter 'RAM' "$((total-free_kb))" "$total"
  fi
  printf '\n%sTOOLS%s  [x] 사용 가능   [ ] 찾지 못함\n' "$accent" "$reset"
  for tool in git gh gpg emacs nvim vim doom tmux bash zsh conda python3 cc c++ make cmake codex claude agent cursor; do
    mark='[ ]'
    if command -v "$tool" >/dev/null; then mark="${accent}[x]${reset}"; fi
    printf '%s %-9s' "$mark" "$tool"
    i=$((i+1))
    if (( i % 4 == 0 )); then echo; fi
  done
  echo
}
status() {
  printf '\nJISU   %s   %s / %s\n' "$(hostname)" "$os" "$(uname -m)"
  uptime
  df -h /
  if [[ $os == Darwin ]]; then
    sysctl hw.memsize
    vm_stat | sed -n '1,5p'
    if bash "$root/scripts/setup-touchid.sh" --check; then echo 'sudo Touch ID: configured'
    else echo 'sudo Touch ID: not configured or ordered after password (jisu touchid)'; fi
  else free -h; fi
  ps -U "$UID" -o rss=,pcpu= | awk '{n++;r+=$1;c+=$2}END{printf "User: %d processes | CPU %.1f%% | RSS %.1f GiB\n",n,c,r/1048576}'
  for tool in codex claude agent cursor conda python3 cc c++ make cmake bash zsh; do
    printf '%-10s %s\n' "$tool" "$(command -v "$tool" || echo missing)"
  done
}
case $1 in
  --tui)
    backup_menu() {
      local mode target
      read -rp '백업  1 로컬  2 폴더  3 비공개 GitHub  Enter 취소 › ' mode || return
      case $mode in
        1) "$root/bin/jisu" backup ;;
        2) read -rp '폴더 절대 경로 › ' target && [[ $target == /* ]] && "$root/bin/jisu" backup --dir "$target" ;;
        3) read -rp 'GitHub OWNER/NAME › ' target && "$root/bin/jisu" backup --repo "$target" ;;
      esac
    }
    export JISU_GPG_TUI=1
    actions=(status setup doctor tools monitor profile storage clean dns apps security hostname touchid repo deps backup issue gpg packages)
    while :; do
      dashboard
      if [[ -t 0 && -t 1 ]] && command -v fzf >/dev/null; then
        choice=$(printf '%s\n' 'packages   프로그램 선택 설치·삭제' 'setup      개인 설정 변경' 'gpg        GitHub 키 · 등록 / 교체 / 삭제' 'status     시스템 상태' "${actions[@]:2:15}" |
          FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --height=55% --layout=reverse --border=rounded --pointer=▸ --color=hl:cyan,hl+:yellow,pointer:green --no-sort --prompt='jisu › ' --header='↑↓ 이동  Enter 실행  Esc 종료') || break
        if [[ ${choice%% *} == backup ]]; then backup_menu
        else "$root/bin/jisu" "${choice%% *}"; fi || echo '작업을 완료하지 못했습니다.'
        read -rp 'Enter: 메뉴로 돌아가기 ' _ || break
        continue
      fi
      for i in "${!actions[@]}"; do
        printf '%2d  %-13s' "$((i+1))" "${actions[i]}"
        if (( (i+1)%3 == 0 )); then echo; fi
      done
      printf '\n 0  종료\n'
      read -rp '선택 > ' n || break
      [[ $n != 0 ]] || break
      [[ $n =~ ^[1-9][0-9]?$ ]] || continue
      (( n <= ${#actions[@]} )) || continue
      if [[ ${actions[n-1]} == backup ]]; then backup_menu
      else "$root/bin/jisu" "${actions[n-1]}"; fi || echo '작업을 완료하지 못했습니다.'
    done ;;
  status) status ;;
  monitor) if command -v btop >/dev/null; then exec btop; else exec top; fi ;;
  profile)
    status
    ps -A -o pid=,pcpu=,rss=,comm= | LC_ALL=C sort -k2,2nr | sed -n '1,12p'
    if [[ $os == Darwin ]]; then iostat -c 2 -w 1; else vmstat 1 2; fi ;;
  storage)
    dir=$(cd -- "${2:-$HOME}" && pwd -P)
    du -kx -d 1 "$dir" | sort -rn | sed -n '1,20p' | awk '{printf "%8.2f GiB ",$1/1048576; $1="";print}' ;;
  clean)
    if [[ $os == Darwin ]]; then
      brew cleanup -n
      if confirm 'Homebrew 이전 버전 및 캐시 정리?'; then brew cleanup; fi
    else
      du -sh /var/cache/apt/archives
      if confirm 'APT 다운로드 캐시 정리?'; then sudo apt-get clean; fi
    fi
    if command -v conda >/dev/null; then
      conda clean --tarballs --dry-run
      if confirm 'conda 다운로드 압축 파일 정리?'; then conda clean --tarballs -y; fi
    fi ;;
  dns)
    if confirm 'DNS 캐시를 비울까요?'; then
      if [[ $os == Darwin ]]; then sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
      else sudo resolvectl flush-caches; fi
    fi ;;
  repo)
    cd -- "${2:-.}"
    git status -sb --untracked-files=no
    git count-objects -vH
    git branch --merged
    if confirm 'Git 객체를 압축할까요? 작업 파일은 유지합니다.'; then git gc --no-prune; fi ;;
  apps|security)
    pattern='.'
    if [[ $1 == security ]]; then pattern='touchen|crossex|raonsecure|keysharp|ahnlab|veraport|ipinside|anysign|inisafe|nprotect|wizvera|delfino|nxkey|nosguard|kingsign|astx|tek_'; fi
    if [[ $os == Darwin ]]; then
      pkgutil --pkgs | grep -Ei "$pattern" || :
      if [[ $1 == security ]]; then
        find /Applications /Library/Application\ Support /Library/LaunchDaemons /Library/LaunchAgents -maxdepth 4 -iname '*' 2>/dev/null | grep -Ei "$pattern" || :
        if confirm 'Finder에서 응용 프로그램을 열까요? 제품별 공식 제거 도구를 사용하세요.'; then open /Applications; fi
      fi
      list=$(brew list --cask | grep -Ei "$pattern" || :)
    else
      list=$(dpkg-query -W -f='${db:Status-Status} ${binary:Package}\n' | awk '$1=="installed"{print $2}' | grep -Ei "$pattern" || :)
    fi
    [[ -n $list ]] || { echo '패키지 관리자로 제거 가능한 항목 없음'; exit 0; }
    printf '%s\n' "$list"
    read -rp '제거할 패키지 이름 (Enter: 취소): ' pkg
    [[ -n $pkg ]] || exit 0
    [[ $pkg != -* ]] && grep -Fxq -- "$pkg" <<< "$list" || exit 2
    if [[ $os == Darwin ]]; then
      if confirm "$pkg 제거?"; then brew uninstall --cask "$pkg"; fi
    else
      apt-get -s remove "$pkg"
      if confirm "$pkg 및 표시된 의존 패키지 제거?"; then sudo apt-get remove "$pkg"; fi
    fi ;;
  hostname)
    hostname
    read -rp '새 호스트명 (Enter: 취소): ' name
    [[ -n $name ]] || exit 0
    [[ $name =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]] || exit 2
    if confirm "$name 적용?"; then
      if [[ $os == Darwin ]]; then
        for k in ComputerName LocalHostName HostName; do sudo scutil --set "$k" "$name"; done
      else sudo hostnamectl set-hostname "$name"; fi
    fi ;;
  touchid)
    [[ $os == Darwin ]] || { echo 'macOS only'; exit 2; }
    if [[ -n ${SSH_CONNECTION:-} ]]; then echo 'Mac의 로컬 터미널에서 실행하세요.'; exit 2; fi
    if bash "$root/scripts/setup-touchid.sh" --check; then
      echo 'Touch ID already configured'
    elif confirm '로컬 sudo에서 암호보다 먼저 Touch ID를 사용하도록 설정할까요?'; then
      sudo /bin/bash "$root/scripts/setup-touchid.sh"
      bash "$root/scripts/setup-touchid.sh" --check
    else exit 0; fi
    echo '인증 확인: sudo -k && sudo -v (Touch ID를 사용할 수 없으면 암호 사용)' ;;
  *) exit 2 ;;
esac
