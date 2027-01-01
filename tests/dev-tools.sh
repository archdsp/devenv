#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"
mkdir -p "$tmp/bin" "$tmp/.local/bin"
# Keep the host PATH, but hide a real origin/grok so the installer path is tested.
export PATH="$tmp/bin:/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin"
uname() {
  if [[ ${1:-} == -s ]]; then echo "$OS"; else echo "$ARCH"; fi
}
brew() { echo "brew $*" >> "$HOME/calls"; }
curl() {
  echo "curl $*" >> "$HOME/calls"
  local dest='' url='' arg
  while (( $# )); do
    arg=$1
    shift
    case $arg in
      -o) dest=$1; shift ;;
      -fsSL|-fL|-fsI|-fsS) ;;
      http*) url=$arg ;;
    esac
  done
  local out
  if [[ $url == *'/sand' ]]; then
    out='{"debUrl":"https://downloads.cursor.com/grokbot/stable/test/linux/x64/grok-bot.deb"}'
  elif [[ $url == *origin/install.sh ]]; then
    out=$'#!/bin/sh\necho origin >> "$HOME/installed"\n'
  elif [[ $url == *x.ai/cli/unified/install.sh ]]; then
    out=$'#!/bin/sh\nmkdir -p "$HOME/.local/bin" "$HOME/.grok/bin"\nln -sfn "$HOME/.grok/bin/agent" "$HOME/.local/bin/agent"\necho grok >> "$HOME/installed"\n'
  else
    out='deb'
  fi
  if [[ -n $dest ]]; then printf '%s\n' "$out" > "$dest"; else printf '%s\n' "$out"; fi
}
npm() { echo "npm $*" >> "$HOME/calls"; }
sudo() { echo "sudo $*" >> "$HOME/calls"; }
conda() { :; }
export OS ARCH
export -f uname brew curl npm sudo conda
run_tools() { printf '%s\n' "$@" | bash "$root/scripts/tools.sh" >"$tmp/out"; }

OS=Darwin ARCH=arm64
mkdir -p "$HOME/.local/bin" "$tmp/cursor-agent"
ln -sfn "$tmp/cursor-agent/cursor-agent" "$HOME/.local/bin/agent"
run_tools n
grep -Fq 'brew update' "$HOME/calls"
grep -Fq "brew bundle install --file=$root/devenv/Brewfile" "$HOME/calls"
if grep -Eq 'grok-bot|origin/install|x.ai/cli' "$HOME/calls"; then exit 1; fi

: > "$HOME/calls"
run_tools ''
[[ -d '/Applications/Grok Bot.app' ]] || grep -Fq 'brew install --cask grok-bot' "$HOME/calls"
[[ -d '/Applications/Grok Build.app' ]] || grep -Fq 'brew install --cask grok-build-app' "$HOME/calls"
grep -Fq 'tool_call_density' "$HOME/.grok/config.toml"
if [[ $(command uname -s) == Darwin ]]; then
  grep -Fq 'Grok Bot' "$HOME/.config/cmux/cmux.json"
  printf '%s\n' '{"commands":[{"name":"Custom","command":"pwd"}]}' > "$HOME/.config/cmux/cmux.json"
  node "$root/scripts/lib/configure-cmux.cjs"
  grep -q Custom "$HOME/.config/cmux/cmux.json"
fi
grep -Fq 'curl -fsSL https://downloads.cursor.com/origin/install.sh' "$HOME/calls"
grep -Fq 'curl -fsSL https://x.ai/cli/unified/install.sh' "$HOME/calls"
test "$(readlink "$HOME/.local/bin/agent")" = "$tmp/cursor-agent/cursor-agent"

: > "$HOME/calls"
cat > "$tmp/bin/origin" <<'EOF'
#!/bin/sh
echo "origin $*" >> "$HOME/calls"
EOF
cat > "$tmp/bin/grok" <<'EOF'
#!/bin/sh
echo "grok $*" >> "$HOME/calls"
if [ "${1:-}" = version ]; then echo 'grok 2.0.0'; fi
EOF
chmod +x "$tmp/bin/origin" "$tmp/bin/grok"
run_tools y
grep -Fq 'origin update' "$HOME/calls"
grep -Fq 'grok update' "$HOME/calls"
if grep -Eq 'origin/install|x.ai/cli' "$HOME/calls"; then exit 1; fi
