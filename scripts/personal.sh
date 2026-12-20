#!/usr/bin/env bash
set -euo pipefail
umask 077
action=$1
shift
case $action in
  cat)
    viewer=$(command -v bat || command -v batcat || :)
    if [[ -z $viewer ]]; then exec cat -- "$@"; fi
    if [[ $# == 0 ]]; then exec "$viewer" --paging=never --style=plain; fi
    for file in "$@"; do
      lang=
      case $file in
        */.ssh/config|*/.ssh/config.d/*|ssh_config) lang='SSH Config' ;;
        */sshd_config) lang='SSHD Config' ;;
        */nginx/*|*nginx.conf) lang=nginx ;;
        *.bashrc|*.zshrc|*.profile|*/etc/profile) lang=bash ;;
        *.env|*.env.*) lang=DotENV ;;
        *.conf|*.service|*.timer|*.socket|*/etc/hosts|*/etc/fstab) lang=INI ;;
      esac
      if [[ -n $lang ]]; then
        "$viewer" --paging=never --style=plain --language "$lang" -- "$file"
      else "$viewer" --paging=never --style=plain -- "$file"; fi
    done ;;
  alias)
    name=${1:-}
    dir="$HOME/.local/bin"
    state="$HOME/.config/devenv/aliases"
    mkdir -p "$dir" "$HOME/.config/devenv"
    if [[ $name == --remove ]]; then
      [[ -f $state ]] || exit 0
      while read -r link; do
        [[ $link =~ ^[a-z][a-z0-9_-]*$ && -f $dir/$link ]] || continue
        if grep -Fxq '# jisu managed alias' "$dir/$link"; then rm "$dir/$link"; fi
      done < "$state"
      rm "$state"
      exit
    fi
    [[ $name =~ ^[a-z][a-z0-9_-]{0,30}$ ]] || { echo 'jisu alias NAME | --remove'; exit 2; }
    if ! command -v jisu >/dev/null || ! command -v jcat >/dev/null; then echo 'Install jisu and jcat on PATH first'; exit 2; fi
    [[ ! -e $state ]] || { echo 'Run jisu alias --remove first'; exit 2; }
    short="${name:0:1}cat"
    [[ $short != "$name" && $name != jisu && $name != jcat ]] || exit 2
    for link in "$name" "$short"; do
      if [[ $link == jcat && $name != jcat ]]; then continue; fi
      if [[ -e $dir/$link || -L $dir/$link ]] || command -v "$link" >/dev/null; then
        echo "Command already exists: $link" >&2; exit 2
      fi
    done
    set -C
    for link in "$name" "$short"; do
      [[ $link != jcat ]] || continue
      target=jisu
      if [[ $link == "$short" ]]; then target=jcat; fi
      printf '#!/bin/sh\n# jisu managed alias\nexec %s "$@"\n' "$target" > "$dir/$link"
      chmod 700 "$dir/$link"
      echo "$link" >> "$state"
    done
    printf '%s / %s  (PATH: ~/.local/bin)\n' "$name" "$short" ;;
  issue)
    echo 'Public GitHub issue: archdsp/devenv. Do not include secrets or private addresses.'
    read -rp '제목: ' title
    read -rp '내용: ' body
    [[ -n $title && -n $body ]] || exit 2
    printf '%s\n%s\n' "$title" "$body"
    read -rp '공개 등록? [y/N] ' reply
    if [[ $reply == [yY] ]]; then gh issue create --repo archdsp/devenv --title "$title" --body "$body"; fi ;;
esac
