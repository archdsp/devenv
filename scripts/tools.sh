#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
os=$(uname -s)
case "$os-$(uname -m)" in
  Darwin-arm64) target=MacOSX-arm64 ;;
  Darwin-x86_64) target=MacOSX-x86_64 ;;
  Linux-x86_64) target=Linux-x86_64; arch=x64 ;;
  Linux-aarch64) target=Linux-aarch64; arch=arm64 ;;
  *) echo 'Unsupported platform'; exit 2 ;;
esac
export PATH="$HOME/.local/bin:$PATH"
ask() {
  local answer
  read -rp "$1 [Y/n] " answer || return 1
  [[ -z $answer || $answer == [yY] ]]
}
install_origin() {
  if command -v origin >/dev/null; then
    origin update || curl -fsSL https://downloads.cursor.com/origin/install.sh | sh
  else
    curl -fsSL https://downloads.cursor.com/origin/install.sh | sh
  fi
}
install_grok() {
  local agent_backup=''
  if [[ -e $HOME/.local/bin/agent || -L $HOME/.local/bin/agent ]]; then
    agent_backup="$tmp/agent"
    cp -a "$HOME/.local/bin/agent" "$agent_backup"
  fi
  if command -v grok >/dev/null && grok version >/dev/null 2>&1; then
    grok update || curl -fsSL https://x.ai/cli/unified/install.sh | bash
  else
    curl -fsSL https://x.ai/cli/unified/install.sh | bash
  fi
  if [[ -n $agent_backup ]] && [[ -L $HOME/.local/bin/agent ]] &&
    [[ $(readlink "$HOME/.local/bin/agent") == *"/.grok/"* ]]; then
    rm -f "$HOME/.local/bin/agent"
    cp -a "$agent_backup" "$HOME/.local/bin/agent"
  fi
}
install_grok_bot_linux() {
  local feed deb
  feed=$(curl -fsSL "https://api2.cursor.sh/updates/api/download/stable/linux-$arch/sand")
  deb=$(printf '%s\n' "$feed" | sed -n 's/.*"debUrl":"\([^"]*\)".*/\1/p')
  [[ $deb == https://downloads.cursor.com/grokbot/* ]] || { echo 'Grok Bot 설치 주소를 확인하세요.' >&2; return 1; }
  curl -fsSL "$deb" -o "$tmp/grok-bot.deb"
  sudo apt-get install -y "$tmp/grok-bot.deb"
}
if [[ $os == Darwin ]]; then
  brew update
  if [[ ! -d /Applications/cmux.app ]]; then
    brew install --cask cmux
  fi
  brew bundle install --file="$root/devenv/Brewfile"
else
  # shellcheck disable=SC1091
  . /etc/os-release
  [[ $ID == ubuntu && ${VERSION_ID%%.*} -ge 24 ]] || exit 2
  sudo apt-get update
  bash "$root/scripts/ubuntu-tools.sh"
fi
grok_args=()
if ask 'ChatGPT/Codex, Claude, Cursor, Grok, Origin CLI 및 GUI 설치?'; then
  if [[ $os == Darwin ]]; then
    for app in codex claude-code cursor-cli chatgpt claude cursor grok-bot grok-build-app; do
      if [[ $app == chatgpt && $target == MacOSX-x86_64 ]]; then echo 'ChatGPT: https://chatgpt.com'; continue; fi
      case "$app" in
        grok-bot) [[ ! -d '/Applications/Grok Bot.app' ]] || continue ;;
        grok-build-app) [[ ! -d '/Applications/Grok Build.app' ]] || continue ;;
      esac
      brew install --cask "$app" || echo "확인 필요: $app" >&2
    done
  else
    npm install --prefix "$HOME/.local" -g @openai/codex@latest @anthropic-ai/claude-code@latest
    curl -fsSL https://cursor.com/install -o "$tmp/agent.sh"
    bash "$tmp/agent.sh"
    if [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]]; then
      curl -fsSL "https://api2.cursor.sh/updates/download/golden/linux-$arch-deb/cursor/latest" -o "$tmp/cursor.deb"
      sudo apt-get install -y "$tmp/cursor.deb"
      install_grok_bot_linux || echo '확인 필요: grok-bot' >&2
      mkdir -p "$HOME/.local/share/applications"
      for app in ChatGPT Claude; do
        url=https://chatgpt.com
        if [[ $app == Claude ]]; then url=https://claude.ai; fi
        printf '[Desktop Entry]\nType=Application\nName=%s (Web)\nExec=xdg-open %s\n' "$app" "$url" > "$HOME/.local/share/applications/jisu-$app.desktop"
      done
    fi
  fi
  install_origin || echo '확인 필요: origin' >&2
  grok_args=(--grok)
  install_grok || echo '확인 필요: grok' >&2
fi
node "$root/scripts/lib/configure-cmux.cjs" ${grok_args[@]+"${grok_args[@]}"}
if command -v conda >/dev/null || [[ -d $HOME/anaconda3 || -d /opt/anaconda3 ]]; then
  echo '기존 conda 보존. 업데이트할 환경에서 conda update anaconda를 별도로 검토하세요.'
elif ask 'Anaconda Distribution 최신 설치 프로그램 실행? (라이선스 확인 필요)'; then
  url=https://repo.anaconda.com/archive
  curl -fsSL "$url/" -o "$tmp/index"
  read -r file hash < <(awk -F'[<>"]' -v suffix="-$target.sh" '
    /href="Anaconda3-[0-9]/ && index($0,suffix "\"") {
      split($0, a, "\""); file=a[2]; getline; getline; getline
      print file,$3; exit
    }' "$tmp/index")
  [[ $file =~ ^Anaconda3-[0-9.-]+-[a-zA-Z0-9_-]+\.sh$ && $hash =~ ^[0-9a-f]{64}$ ]]
  curl -fL "$url/$file" -o "$tmp/install.sh"
  (cd "$tmp" && printf '%s  install.sh\n' "$hash" | shasum -a 256 -c -)
  bash "$tmp/install.sh"
fi
