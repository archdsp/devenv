#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/menu.sh
source "$(dirname "$0")/menu.sh"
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
  for tool in git gh gpg emacs nvim vim doom tmux bash zsh conda python3 cc c++ make cmake codex claude agent cursor cmux grok origin grok-build; do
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
  for tool in codex claude agent cursor cmux grok origin grok-build conda python3 cc c++ make cmake bash zsh; do
    printf '%-10s %s\n' "$tool" "$(command -v "$tool" || echo missing)"
  done
}
case $1 in
  --tui)
    backup_menu() {
      local mode target
      if [[ -t 0 && -t 1 ]] && command -v fzf >/dev/null; then
        mode=$(printf '%s\n' '1  로컬 백업' '2  지정 폴더로 내보내기' '3  비공개 GitHub 암호화 백업' |
          FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --no-sort --layout=reverse --height=45% --border --prompt='백업 › ' --header='Enter 선택  Esc 뒤로') || return 0
        mode=${mode%% *}
      else
        read -rp '백업  1 로컬  2 폴더  3 비공개 GitHub  Enter 취소 › ' mode || return
      fi
      case $mode in
        1) "$root/bin/jisu" backup ;;
        2) read -rp '폴더 절대 경로 › ' target && [[ $target == /* ]] && "$root/bin/jisu" backup --dir "$target" ;;
        3) read -rp 'GitHub OWNER/NAME › ' target && "$root/bin/jisu" backup --repo "$target" ;;
      esac
    }
    export JISU_GPG_TUI=1
    markdown_menu() {
      local file
      command -v fzf >/dev/null || { echo 'fzf가 필요합니다.'; return 1; }
      while :; do
        file=$({
          if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
            git -c core.quotePath=false ls-files -- '*.md' '*.MD' '*.markdown'
          else
            find . -maxdepth 2 -type f -iname '*.md'
          fi
        } | FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --border --layout=reverse --prompt='Markdown › ' --header='Enter 열기  Esc 뒤로') || return 0
        [[ -f $file ]] || continue
        JISU_RENDER=1 JISU_COLS=$(( $(tput cols 2>/dev/null || echo 80) - 9 )) "$root/bin/jcat" "./$file" |
          FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --ansi --disabled --no-sort --layout=reverse --border --header='↑↓ 스크롤  Esc 뒤로' --bind='enter:abort,q:abort' >/dev/null || :
      done
    }
    actions=(status setup doctor tools monitor profile storage clean dns apps security hostname touchid repo deps backup issue gpg packages log cat mcp nvim origin)
    menu_rows() {
      awk -F '[|]' -v keys="$*" '
        $8 {desc[$2]=$4}
        END {
          n=split(keys,items," ")
          for (i=1;i<=n;i++) printf "%-10s %s\n",items[i],desc[items[i]]
        }' "$root/scripts/commands.tsv"
    }
    export JISU_MENU_HELP="$root/scripts/help.sh"
    while :; do
      dashboard
      if [[ -t 0 && -t 1 ]] && command -v fzf >/dev/null; then
        preview='right,48%,wrap,border-left'
        if (( $(tput cols 2>/dev/null || echo 80) < 110 )); then preview='down,50%,wrap,border-top'; fi
        # shellcheck disable=SC2016
        choice=$(menu_rows packages setup nvim origin mcp gpg log cat status "${actions[@]:2:15}" |
          FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --height=80% --layout=reverse --border=rounded --pointer=▸ --color=hl:cyan,hl+:yellow,pointer:green --exact --expect=ctrl-e --prompt='jisu › ' \
            --preview='bash "$JISU_MENU_HELP" help {1}' --preview-window="$preview" \
            --bind='ctrl-/:toggle-preview,pgup:preview-page-up,pgdn:preview-page-down' \
            --header='↑↓ 이동  Enter 실행  Ctrl-E 설정  Ctrl-/ 설명  Esc 종료') || break
        if [[ $choice == ctrl-e* ]]; then choice=setup; else choice=${choice#*$'\n'}; fi
        if [[ ${choice%% *} == cat ]]; then markdown_menu
        elif [[ ${choice%% *} == nvim ]]; then "$root/bin/jisu" nvim config || menu_back
        elif [[ ${choice%% *} == mcp ]]; then "$root/bin/jisu" mcp setup
        elif [[ ${choice%% *} == backup ]]; then backup_menu
        else "$root/bin/jisu" "${choice%% *}"; fi || echo '작업을 완료하지 못했습니다.'
        case ${choice%% *} in log|cat|packages|setup|gpg|mcp|issue|nvim) continue ;; esac
        menu_back
        continue
      fi
      menu_rows "${actions[@]}" | awk '{printf "%2d  %s\n",NR,$0}'
      echo '  ?번호 상세 설명 · 번호 실행 · 0 종료'
      printf '\n 0  종료\n'
      read -rp '선택 > ' n || break
      if [[ $n =~ ^\?([1-9][0-9]?)$ ]]; then
        i=${BASH_REMATCH[1]}
        if (( i <= ${#actions[@]} )); then bash "$JISU_MENU_HELP" help "${actions[i-1]}"; fi
        continue
      fi
      [[ $n != 0 ]] || break
      [[ $n =~ ^[1-9][0-9]?$ ]] || continue
      (( n <= ${#actions[@]} )) || continue
      if [[ ${actions[n-1]} == cat ]]; then markdown_menu
      elif [[ ${actions[n-1]} == nvim ]]; then "$root/bin/jisu" nvim config
      elif [[ ${actions[n-1]} == mcp ]]; then "$root/bin/jisu" mcp setup
      elif [[ ${actions[n-1]} == backup ]]; then backup_menu
      else "$root/bin/jisu" "${actions[n-1]}"; fi || echo '작업을 완료하지 못했습니다.'
    done ;;
  status) status ;;
  monitor) if command -v btop >/dev/null; then exec btop; else exec top; fi ;;
  profile)
    status
    ps -A -o pid=,pcpu=,rss=,comm= | LC_ALL=C sort -k2,2nr | sed -n '1,12p'
    if [[ $os == Darwin ]]; then iostat -c 2 -w 1; else vmstat 1 2; fi ;;
  storage|clean|security) exec bash "$root/scripts/maintenance.sh" "$@" ;;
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
  apps)
    if [[ $os == Darwin ]]; then
      list=$(brew list --cask)
    else
      list=$(dpkg-query -W -f='${db:Status-Status} ${binary:Package}\n' | awk '$1=="installed"{print $2}')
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
