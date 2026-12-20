#!/usr/bin/env bash
set -euo pipefail
umask 077
if [[ $1 == byobu ]]; then
  dir=$HOME/.byobu
  if [[ -d ${BYOBU_CONFIG_DIR:-} ]]; then dir=$BYOBU_CONFIG_DIR
  elif [[ -d ${XDG_CONFIG_HOME:-} ]]; then dir=$XDG_CONFIG_HOME/byobu
  elif [[ -d $HOME/.config/byobu ]]; then dir=$HOME/.config/byobu
  elif [[ -d $HOME/.local/share/byobu ]]; then dir=$HOME/.local/share/byobu
  fi
  prefix=${BYOBU_PREFIX:-/usr}
  if grep -Fq "\$BYOBU_CONFIG_DIR/backend" "$prefix/bin/byobu" 2>/dev/null; then
    if [[ -n ${BYOBU_CONFIG_DIR:-} ]]; then dir=$BYOBU_CONFIG_DIR
    elif [[ -d $HOME/.byobu ]]; then dir=$HOME/.byobu
    else dir=${XDG_CONFIG_HOME:-$HOME/.config}/byobu
    fi
    backend=$dir/backend
  else
    mkdir -p "$HOME/.byobu"
    backend=$HOME/.byobu/backend
  fi
  mkdir -p "$dir"

  if ! grep -qx 'BYOBU_BACKEND=tmux' "$backend" 2>/dev/null; then
    if [[ -s $backend ]]; then cp -p "$backend" "$backend.before-jisu-$(date +%s)"; fi
    printf '\nBYOBU_BACKEND=tmux\n' >> "$backend"
  fi
  keys=$dir/keybindings.tmux
  if ! grep -qx '# jisu prefix' "$keys" 2>/dev/null; then
    [[ ! -s $keys ]] || cp -p "$keys" "$keys.before-jisu-$(date +%s)"
    [[ -r ${BYOBU_PREFIX:-/usr}/share/byobu/keybindings/f-keys.tmux ]] || exit 1
    {
      printf '\n# jisu prefix\n'
      # Release the installed Byobu version's global keys, not user bindings.
      awk '$1=="bind-key" && $2=="-n" && $3 ~ /^[A-Za-z0-9-]+$/ {print "unbind-key -n " $3}' \
        "${BYOBU_PREFIX:-/usr}/share/byobu/keybindings/f-keys.tmux"
      printf '%s\n' 'set -g prefix C-]' 'set -g prefix2 None' 'bind C-] send-prefix' \
        'bind c new-window' 'bind n next-window' 'bind p previous-window' \
        'bind v split-window -h' 'bind s split-window -v' 'bind d detach-client' \
        'bind h select-pane -L' 'bind j select-pane -D' 'bind k select-pane -U' 'bind l select-pane -R'
    } >> "$keys"
  fi
  exit 0
fi
[[ $1 == hangul && ${XDG_CURRENT_DESKTOP:-} == *GNOME* && -z ${SSH_CONNECTION:-} ]] || exit 2
schema=org.gnome.desktop.input-sources
engine=org.freedesktop.ibus.engine.hangul
options=$(gsettings get "$schema" xkb-options)
sources=$(gsettings get "$schema" sources)
switch=$(gsettings get "$engine" switch-keys)
mkdir -p "$HOME/.local/share/devenv"
backup=$(mktemp "$HOME/.local/share/devenv/keyboard.XXXXXXXX")
printf '%s\n' "$options" "$sources" "$switch" > "$backup"
echo "입력 설정 백업: $backup"
# Only accept simple XKB identifiers; preserve unrelated options.
next=()
if [[ $options != '@as []' && $options != '[]' ]]; then
  IFS=, read -ra items <<< "${options:1:${#options}-2}"
  for item in "${items[@]}"; do
    item=${item// /}
    [[ $item =~ ^\'[a-zA-Z0-9_:+.-]+\'$ ]] || exit 1
    case $item in \'caps:*|*caps*|*ralt*) continue ;; esac
    next+=("$item")
  done
fi
next+=("'caps:none'" "'korean:ralt_hangul'")
if [[ $sources != *"('ibus', 'hangul')"* ]]; then
  case $sources in
    *'[]') sources="[('ibus', 'hangul')]" ;;
    *) sources="${sources%]} , ('ibus', 'hangul')]" ;;
  esac
  gsettings set "$schema" sources "$sources"
fi
switch=${switch:1:${#switch}-2}
if [[ ,$switch, != *,Hangul,* ]]; then
  gsettings set "$engine" switch-keys "Hangul${switch:+,$switch}"
fi
IFS=,
gsettings set "$schema" xkb-options "[${next[*]}]"
echo '다시 로그인 후 Super+Space로 한국어(Hangul)를 선택하세요.'
