#!/usr/bin/env bash
# In the TUI, keep single-key controls separate from editable text.
menu_review() {
  local key
  if [[ ! -t 0 || ! -t 2 ]]; then
    read -rp '진행할까요? [y/N] ' key || key=n
  else
    printf '\n  Ctrl-E 수정   Esc 뒤로   y 실행 › ' >&2
    IFS= read -rsn1 key || key=n
    echo >&2
  fi
  case $key in
    y|Y) printf y ;;
    e|E|$'\005') printf edit ;;
    *) printf back ;;
  esac
}
menu_back() {
  local key
  if [[ -t 0 && -t 1 ]]; then
    printf '\n  Esc / Enter 뒤로 › '
    while IFS= read -rsn1 key; do
      [[ -z $key || $key == $'\033' ]] && break
    done
    echo
  fi
}
