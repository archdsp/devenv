#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"
script="$root/scripts/lib/configure-cursor.cjs"

if [[ $(uname -s) == Darwin ]]; then
  settings="$HOME/Library/Application Support/Cursor/User/settings.json"
else
  settings="$HOME/.config/Cursor/User/settings.json"
fi

node "$script"
[[ ! -e $settings ]]

mkdir -p "$(dirname "$settings")"
printf '%s\n' '{' '    "editor.fontSize": 14' '}' > "$settings"
node "$script"
grep -Fq '"editor.fontSize": 14' "$settings"
grep -Fq '"remote.SSH.enableGPGAgentForwarding": true' "$settings"
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$settings"

printf '%s\n' '{' '    "remote.SSH.enableGPGAgentForwarding": false,' '    "editor.fontSize": 16' '}' > "$settings"
node "$script"
grep -Fq '"remote.SSH.enableGPGAgentForwarding": false' "$settings"
grep -Fq '"editor.fontSize": 16' "$settings"

rm -f "$settings"
node "$script"
grep -Fq '"remote.SSH.enableGPGAgentForwarding": true' "$settings"
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$settings"

rm -f "$settings"
ln -s "$tmp/missing.json" "$settings"
node "$script"
[[ -L $settings ]]
