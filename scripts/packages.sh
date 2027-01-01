#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/menu.sh
source "$(dirname "$0")/menu.sh"
os=$(uname -s)
command -v fzf >/dev/null || { echo 'fzf가 필요합니다.'; exit 1; }
pick() {
  FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --layout=reverse --height=80% --border --no-sort "$@"
}
mode=$(printf '설치\n삭제\n' | pick --header='Enter 선택  Esc 뒤로' --prompt='프로그램 > ') || exit 0
case $mode in 설치) action=install ;; 삭제) action=remove ;; *) exit 0 ;; esac
catalog=(tmux btop duf hyperfine direnv zoxide eza lazygit atuin neovim vim emacs ripgrep cmake)
if [[ $os == Darwin ]]; then
  catalog+=(dust git-delta)
  installed=$(brew list --formula -1)
  casks=$(brew list --cask -1)
else
  catalog+=(du-dust git-delta byobu)
  installed=$(dpkg-query -W -f='${db:Status-Status} ${Package}\n' | awk '$1=="installed"{print $2}')
fi
options=()
offer() {
  local pkg=$1 kind=$2 list=$3
  if grep -Fxq "$pkg" <<< "$list"; then
    [[ $action == remove ]] || return 0
  else
    [[ $action == install ]] || return 0
    if [[ $os != Darwin ]]; then
      grep -Eq 'Candidate: [^ (]' <<< "$(LC_ALL=C apt-cache policy "$pkg" 2>/dev/null)" || return 0
    fi
  fi
  options+=("$kind $pkg")
}
for pkg in "${catalog[@]}"; do offer "$pkg" CLI "$installed"; done
if [[ $os == Darwin ]]; then
  for pkg in cmux chatgpt claude cursor grok-bot grok-build-app codex claude-code cursor-cli grok-build; do offer "$pkg" Cask "$casks"; done
fi
(( ${#options[@]} )) || { echo "$mode 가능한 프로그램이 없습니다."; exit 0; }
count=${#options[@]}
cursor=0
checked=()
height=$(tput lines 2>/dev/null || echo 20)
page=$((height>8 ? height-6 : 3))
while :; do
while :; do
  printf '\033[H\033[2J\033[1;36mJISU / %s\033[0m   %d / %d\n' "$mode" "$((cursor+1))" "$count"
  printf '↑↓ 이동  Space 선택·수정  Enter 검토  Esc 뒤로  q 종료\n\n'
  start=$((cursor/page*page))
  for ((i=start; i<count && i<start+page; i++)); do
    if (( i == cursor )); then printf '\033[7m > '; else printf '   '; fi
    printf '[%s] %-24s\033[0m\n' "${checked[i]:- }" "${options[i]}"
  done
  IFS= read -rsn1 key || exit 0
  if [[ $key == $'\033' ]]; then
    IFS= read -rsn1 -t 1 prefix || exec bash "$0"
    [[ $prefix == '[' || $prefix == O ]] || exit 0
    IFS= read -rsn1 arrow || exit 0
    case $arrow in A|D) key=k ;; B|C) key=j ;; *) continue ;; esac
  fi
  case $key in
    k) cursor=$(((cursor+count-1)%count)) ;;
    j) cursor=$(((cursor+1)%count)) ;;
    ' ') if [[ ${checked[cursor]:-} == x ]]; then checked[cursor]=''; else checked[cursor]=x; fi ;;
    '') break ;;
    q|Q) exit 0 ;;
  esac
done
cli=() gui=()
for ((i=0;i<count;i++)); do
  [[ ${checked[i]:-} == x ]] || continue
  row=${options[i]}
  case $row in CLI*) cli+=("${row#* }") ;; Cask*) gui+=("${row#* }") ;; esac
  printf '%s 예정: %s\n' "$mode" "$row"
done
(( ${#cli[@]} + ${#gui[@]} )) || { echo '선택한 프로그램이 없습니다.'; exit 0; }
if [[ $os != Darwin ]]; then
  apt-get -s "$action" "${cli[@]}"
  if [[ $action == install ]]; then apt_action=--no-remove; else apt_action=; fi
fi
reply=$(menu_review)
if [[ $reply == edit ]]; then continue; fi
break
done
[[ $reply == [yY] ]] || exit 0
if [[ $os == Darwin ]]; then
  export HOMEBREW_NO_AUTOREMOVE=1
  [[ $action != remove ]] || action=uninstall
  if (( ${#cli[@]} )); then brew "$action" --formula "${cli[@]}"; fi
  if (( ${#gui[@]} )); then brew "$action" --cask "${gui[@]}"; fi
else
  sudo apt-get ${apt_action:+"$apt_action"} "$action" "${cli[@]}"
  if [[ $action == install && " ${cli[*]} " == *" byobu "* ]]; then
    bash "$(dirname "$0")/ubuntu-input.sh" byobu
  fi
fi
