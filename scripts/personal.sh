#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/menu.sh
source "$(dirname "$0")/menu.sh"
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
          if [[ ( -t 1 || ${JISU_RENDER:-0} == 1 ) && ${TERM:-} != dumb ]] && command -v perl >/dev/null; then
            perl "$(dirname "$0")/markdown.pl" "${JISU_COLS:-$(tput cols 2>/dev/null || echo 80)}" < "$file"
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
    echo '◆  공개 이슈 · archdsp/devenv  /  토큰·개인 정보는 제외하세요.'
    cancel() { echo '게시하지 않았습니다.'; exit 0; }
    trap cancel INT
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    draft="$tmp/ISSUE.md"
    if [[ ! -t 0 ]]; then
      read -r title || cancel
      read -r body || cancel
      printf '%s\n\n%s\n' "$title" "$body" > "$draft"
    else
      editor=${VISUAL:-${EDITOR:-vi}}
      if [[ -s $HOME/.config/devenv/editor ]]; then
        IFS= read -r editor < "$HOME/.config/devenv/editor" || :
      fi
      if [[ -x $editor && ! -d $editor ]]; then cmd=("$editor")
      else read -ra cmd <<< "$editor"; fi
      if [[ -z ${cmd[0]:-} ]] || ! command -v "${cmd[0]}" >/dev/null; then echo 'jisu setup에서 편집기를 확인하세요.'; exit 1; fi
      printf '\n\n<!-- 첫 줄: 제목, 다음 줄부터 본문. 빈 파일 또는 저장하지 않고 종료하면 취소됩니다. -->\n' > "$draft"
      printf '  %s   ·   Enter / Ctrl-E 작성   Esc 뒤로\n' "$editor"
      IFS= read -rsn1 reply || cancel
      [[ -z $reply || $reply == $'\005' ]] || cancel
    fi
    while :; do
      if [[ -t 0 ]]; then "${cmd[@]}" "$draft" || cancel; fi
      [[ -f $draft && ! -L $draft ]] || cancel
      title=$(head -1 "$draft")
      sed '1d; /^<!-- 첫 줄: 제목, 다음 줄부터 본문. 빈 파일 또는 저장하지 않고 종료하면 취소됩니다. -->$/d' "$draft" > "$tmp/body"
      [[ $title =~ [^[:space:]] ]] || cancel
      if ! grep -q '[^[:space:]]' "$tmp/body"; then
        echo '본문이 비어 있습니다.'
        [[ -t 0 ]] || cancel
      else
        printf '\n  archdsp/devenv  ·  공개 예정\n\n'
        { printf '%s\n' "$title"; cat "$tmp/body"; } | LC_ALL=C tr -d '\000-\010\013-\037\177'
      fi
      printf '\n  공개 등록 · archdsp/devenv'
      case $(menu_review) in
        edit) [[ -t 0 ]] || cancel ;;
        y|Y)
          grep -q '[^[:space:]]' "$tmp/body" || cancel
          gh issue create --repo archdsp/devenv --title "$title" --body-file "$tmp/body"
          break ;;
        *) cancel ;;
      esac
    done ;;
esac
