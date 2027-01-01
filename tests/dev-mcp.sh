#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp
cli="$PWD/bin/jisu"
base="$tmp/.local/share/devenv/mcp"
unset CLAUDE_CONFIG_DIR
if bin/jisu mcp add demo 'https://example.org/mcp?token=private'; then exit 1; fi
[[ ! -e $base/personal/servers.json ]]
bin/jisu mcp add demo https://example.org/mcp
mkdir "$base/personal/.cursor"
config=$base/personal/.cursor/mcp.json
echo '{"mcpServers":{"demo":{"url":"https://other.example/mcp"}}}' > "$config"
cp "$config" "$tmp/original"
if bin/jisu mcp login demo cursor; then exit 1; fi
cmp "$tmp/original" "$config"
bin/jisu mcp add other https://example.org/other
bin/jisu mcp apply other cursor
export PATH="$tmp:$PATH"
# shellcheck disable=SC2016
printf '%s\n' '#!/bin/sh' 'echo "$*" >> "$HOME/login"' > "$tmp/cursor-agent"
chmod +x "$tmp/cursor-agent"
bin/jisu mcp login other cursor
grep -qx 'mcp login other' "$base/personal/login"
node -e 'const s=require(process.argv[1]).mcpServers;
  if(s.demo.url!=="https://other.example/mcp" || s.other.url!=="https://example.org/other") process.exit(1)' "$config"
mkdir -p "$tmp/Workspaces/Acme/sub" "$tmp/Workspaces/Beta" "$tmp/Work"
ln -s "$tmp/Workspaces/Acme/sub" "$tmp/link"
if "$cli" mcp workspace "$tmp/Work"; then exit 1; fi
"$cli" mcp workspace "$tmp/Workspaces/Acme"
cd "$tmp/link"
"$cli" mcp add other https://work.example.org/mcp
"$cli" mcp apply other cursor
grep -q work.example.org "$base/work/.cursor/mcp.json"
cd "$tmp/Workspaces/Beta"
[[ $("$cli" mcp workspace) == work* ]]
cd "$tmp/Work"
[[ $("$cli" mcp workspace) == personal* ]]
mkdir -p "$tmp/.config/devenv" "$tmp/Workspaces/MotifDrive"
printf '%s\n' "$tmp/Workspaces/MotifDrive" > "$tmp/.config/devenv/work-root"
cd "$tmp/Workspaces/MotifDrive"
[[ $("$cli" mcp workspace) == work* ]]
cd "$tmp/Workspaces/Acme"
[[ $("$cli" mcp workspace) == personal* ]]
if grep -q work.example.org "$config"; then exit 1; fi
"$cli" mcp logout other cursor
grep -q work.example.org "$base/work/.cursor/mcp.json"
