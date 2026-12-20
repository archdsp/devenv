#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp
unset CLAUDE_CONFIG_DIR
if bin/jisu mcp add demo 'https://example.org/mcp?token=private'; then exit 1; fi
[[ ! -e $HOME/.config/devenv/mcp.json ]]
bin/jisu mcp add demo https://example.org/mcp
mkdir "$HOME/.cursor"
config=$HOME/.cursor/mcp.json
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
grep -qx 'mcp login other' "$tmp/login"
node -e 'const s=require(process.argv[1]).mcpServers;
  if(s.demo.url!=="https://other.example/mcp" || s.other.url!=="https://example.org/other") process.exit(1)' "$config"
