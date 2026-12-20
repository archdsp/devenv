#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp XDG_CURRENT_DESKTOP=ubuntu:GNOME BYOBU_PREFIX=$tmp
unset SSH_CONNECTION XDG_CONFIG_HOME BYOBU_CONFIG_DIR
mkdir -p "$tmp/share/byobu/keybindings"
echo 'bind-key -n F2 new-window' > "$tmp/share/byobu/keybindings/f-keys.tmux"
bash scripts/ubuntu-input.sh byobu
bash scripts/ubuntu-input.sh byobu
grep -qx 'BYOBU_BACKEND=tmux' "$tmp/.byobu/backend"
[[ $(grep -cx 'unbind-key -n F2' "$tmp/.byobu/keybindings.tmux") == 1 ]]
mkdir -p "$tmp/bin"
echo "\$BYOBU_CONFIG_DIR/backend" > "$tmp/bin/byobu"
HOME="$tmp/modern" bash scripts/ubuntu-input.sh byobu
[[ ! -d $tmp/modern/.byobu ]]
grep -qx 'BYOBU_BACKEND=tmux' "$tmp/modern/.config/byobu/backend"
gsettings() {
  if [[ $1 == set ]]; then printf '%s\n' "$4"; return; fi
  case $3 in
    sources) echo "[('xkb', 'us')]" ;;
    xkb-options) echo "['compose:menu', 'caps:escape']" ;;
    switch-keys) echo "'Shift+space'" ;;
  esac
}
export -f gsettings
out=$(bash scripts/ubuntu-input.sh hangul)
[[ $out == *"('xkb', 'us')"*"('ibus', 'hangul')"*"Hangul,Shift+space"* ]]
[[ $out == *"['compose:menu','caps:none','korean:ralt_hangul']"* ]]
