#!/usr/bin/env bash
set -euo pipefail
umask 077
action=$1
shift
case $action in
  cat)
    viewer=$(command -v bat || command -v batcat || :)
    if [[ -z $viewer && $# == 0 ]]; then exec cat; fi
    if [[ $# == 0 ]]; then exec "$viewer" --paging=never --style=plain; fi
    for file in "$@"; do
      case $file in
        *.md|*.MD|*.markdown)
          if [[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-} != dumb ]]; then
            awk '
              BEGIN {split("39 42 221 177 81 246", color)}
              {gsub(/\033/, ""); sub(/\r$/, "")}
              /^ *(```|~~~)/ {
                marker=($0 ~ /^ *~~~/ ? "~" : "`")
                if (!block) block=marker; else if (block==marker) block=""
                printf "\033[2;37m%s\033[0m\n",$0; next
              }
              block {printf "\033[38;5;110m  %s\033[0m\n",$0; next}
              match($0,/^#+[ \t]/) && RLENGTH<=7 {
                n=RLENGTH-1
                printf "\n%*s\033[1;38;5;%dm%s  %s\033[0m\n",(n-1)*2,"",color[n],substr($0,1,n),substr($0,n+2)
                next
              }
              {print}' < "$file"
          else cat -- "$file"; fi
          continue ;;
      esac
      if [[ -z $viewer ]]; then cat -- "$file"; continue; fi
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
    short="${name:0:1}cat"
    [[ $short != "$name" && $name != jisu && $name != jcat && $name != jisu-status && $name != devenv ]] || exit 2
    links=("$name" "$name-status" "$short")
    if [[ -e $state && ${2:-} != --replace-check ]]; then
      if [[ $(head -1 "$state") != "$name" ]]; then
        bash "$0" alias "$name" --replace-check
        [[ ${2:-} != --check ]] || exit 0
        old=$(head -1 "$state")
        bash "$0" alias --remove
        if ! bash "$0" alias "$name"; then
          bash "$0" alias "$old"
          exit 1
        fi
        exit 0
      fi
      if grep -Fxq "$name-status" "$state" && [[ -x $dir/$name-status ]]; then exit 0; fi
      links=("$name-status")
    fi
    for link in "${links[@]}"; do
      if [[ $link == jcat && $name != jcat ]]; then continue; fi
      if [[ ${2:-} == --replace-check && -f $dir/$link ]] && grep -Fxq "$link" "$state" && grep -Fxq '# jisu managed alias' "$dir/$link"; then continue; fi
      if [[ -e $dir/$link || -L $dir/$link ]] || command -v "$link" >/dev/null; then
        echo "Command already exists: $link" >&2; exit 2
      fi
    done
    if [[ ${2:-} == --check || ${2:-} == --replace-check ]]; then exit 0; fi
    mkdir -p "$dir" "$HOME/.config/devenv"
    bindir=$(cd "$(dirname "$0")/../bin" && pwd -P)
    set -C
    for link in "${links[@]}"; do
      [[ $link != jcat ]] || continue
      target=jisu
      if [[ $link == "$name-status" ]]; then target=jisu-status; fi
      if [[ $link == "$short" ]]; then target=jcat; fi
      if ! command -v "$target" >/dev/null; then target="$bindir/$target"; fi
      printf '#!/bin/bash\n# jisu managed alias\nexec %q "$@"\n' "$target" > "$dir/$link"
      chmod 700 "$dir/$link"
      echo "$link" >> "$state"
    done
    printf '%s / %s-status / %s  (PATH: ~/.local/bin)\n' "$name" "$name" "$short" ;;
  issue)
    echo 'Public GitHub issue: archdsp/devenv. Do not include secrets or private addresses.'
    read -rp '제목: ' title
    read -rp '내용: ' body
    [[ -n $title && -n $body ]] || exit 2
    printf '%s\n%s\n' "$title" "$body"
    read -rp '공개 등록? [y/N] ' reply
    if [[ $reply == [yY] ]]; then gh issue create --repo archdsp/devenv --title "$title" --body "$body"; fi ;;
esac
