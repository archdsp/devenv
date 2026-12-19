#!/usr/bin/env bash
# One entry point: system tools, editors, Wave, font, shell, scoped Git, macOS Touch ID.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
STATE="$HOME/.local/share/devenv"
export PATH="$HOME/.local/bin:$PATH"
# shellcheck source=../devenv/versions.env
source "$ROOT/devenv/versions.env"
SKIP_SYSTEM=0 SKIP_TOUCHID=0
for arg in "$@"; do
  case "$arg" in
    --skip-system) SKIP_SYSTEM=1 ;;
    --skip-touchid) SKIP_TOUCHID=1 ;;
    *) echo "Usage: $0 [--skip-system] [--skip-touchid]"; exit 2 ;;
  esac
done
case "$(uname -s)" in
  Darwin) PLATFORM=macos ;;
  Linux)
    # shellcheck disable=SC1091
    source /etc/os-release
    [ "$ID" = ubuntu ] && [ "${VERSION_ID%%.*}" -ge 24 ] || { echo 'Ubuntu 24.04+ required'; exit 1; }
    PLATFORM=linux ;;
  *) echo 'macOS or Ubuntu required'; exit 1 ;;
esac
mkdir -p "$STATE/downloads" "$HOME/.local/bin" "$HOME/.config/devenv" "$HOME/.cache/devenv"
if [ "$SKIP_SYSTEM" = 0 ]; then
  if [ "$PLATFORM" = macos ]; then
    if ! command -v brew >/dev/null 2>&1; then
      curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$STATE/downloads/install-homebrew.sh"
      /bin/bash "$STATE/downloads/install-homebrew.sh"
      if [ -x /opt/homebrew/bin/brew ]; then eval "$(/opt/homebrew/bin/brew shellenv)";
      else eval "$(/usr/local/bin/brew shellenv)"; fi
    fi
    brew install git gh gnupg pinentry-mac zsh fzf zoxide eza bat git-delta pam-reattach
    if [ ! -d /Applications/Wave.app ]; then brew install --cask wave; fi
  else
    sudo apt-get update
    sudo apt-get install -y git gh gnupg pinentry-curses bash-completion fzf zoxide bat eza curl unzip fontconfig
  fi
  bash "$ROOT/scripts/setup-editors.sh"
else
  bash "$ROOT/scripts/setup-editors.sh" --skip-system
fi
verify() {
  if command -v sha256sum >/dev/null 2>&1; then printf '%s  %s\n' "$2" "$1" | sha256sum -c -;
  else printf '%s  %s\n' "$2" "$1" | shasum -a 256 -c -; fi
}
fetch() {
  local url=$1 file=$2 sha=$3
  if [ ! -f "$file" ]; then curl -fL --retry 3 "$url" -o "$file"; fi
  verify "$file" "$sha"
}
if [ "$PLATFORM" = linux ]; then
  case "$(uname -m)" in
    x86_64) ARCH=amd64; WAVE_SHA=$WAVE_LINUX_AMD64_SHA ;;
    aarch64) ARCH=arm64; WAVE_SHA=$WAVE_LINUX_ARM64_SHA ;;
    *) echo 'Unsupported CPU'; exit 1 ;;
  esac
  DEB="$STATE/downloads/waveterm-$WAVE_VERSION-$ARCH.deb"
  fetch "https://github.com/wavetermdev/waveterm/releases/download/v$WAVE_VERSION/waveterm-linux-$ARCH-$WAVE_VERSION.deb" "$DEB" "$WAVE_SHA"
  if [ "$SKIP_SYSTEM" = 0 ]; then sudo apt-get install -y "$DEB"; fi
fi
FONT_ZIP="$STATE/downloads/D2Coding-$FONT_VERSION.zip"
fetch "https://github.com/ryanoasis/nerd-fonts/releases/download/$FONT_VERSION/D2Coding.zip" "$FONT_ZIP" "$FONT_SHA"
if [ "$PLATFORM" = macos ]; then FONTS="$HOME/Library/Fonts";
else FONTS="$HOME/.local/share/fonts"; fi
mkdir -p "$FONTS"
unzip -jo "$FONT_ZIP" 'D2KodingLigatureNerdFontMono-*.ttf' -d "$FONTS"
if command -v fc-cache >/dev/null 2>&1; then fc-cache -f "$FONTS"; fi
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) STAR_TARGET=aarch64-apple-darwin; STAR_SHA=$STARSHIP_MAC_ARM_SHA ;;
  Darwin-x86_64) STAR_TARGET=x86_64-apple-darwin; STAR_SHA=$STARSHIP_MAC_X64_SHA ;;
  Linux-aarch64) STAR_TARGET=aarch64-unknown-linux-musl; STAR_SHA=$STARSHIP_LINUX_ARM_SHA ;;
  Linux-x86_64) STAR_TARGET=x86_64-unknown-linux-musl; STAR_SHA=$STARSHIP_LINUX_X64_SHA ;;
esac
STAR_TAR="$STATE/downloads/starship-$STARSHIP_VERSION-$STAR_TARGET.tar.gz"
fetch "https://github.com/starship/starship/releases/download/$STARSHIP_VERSION/starship-$STAR_TARGET.tar.gz" "$STAR_TAR" "$STAR_SHA"
mkdir -p "$STATE/starship"
tar -xzf "$STAR_TAR" -C "$STATE/starship"
install -m 755 "$STATE/starship/starship" "$HOME/.local/bin/starship"

# Pinned, small zsh plugins; no Oh My Zsh framework or startup downloads.
if [ "$PLATFORM" = macos ]; then
  while read -r repo rev; do
    [ -n "$repo" ] || continue
    dest="$STATE/$repo"
    if [ ! -d "$dest/.git" ]; then git clone "https://github.com/zsh-users/$repo.git" "$dest"; fi
    [ -z "$(git -C "$dest" status --porcelain)" ] || { echo "Local plugin edits: $dest"; exit 1; }
    git -C "$dest" fetch origin "$rev"
    git -C "$dest" checkout --detach "$rev"
  done < "$ROOT/devenv/shell/plugins.lock"
fi
cp "$ROOT/devenv/shell/interactive.sh" "$HOME/.config/devenv/interactive.sh"
cp "$ROOT/devenv/shell/starship.toml" "$HOME/.config/devenv/starship.toml"
# Append a small portable hook; keep existing conda and personal settings.
if [ "$PLATFORM" = macos ]; then RC="$HOME/.zshrc"; else RC="$HOME/.bashrc"; fi
HOOK='[ ! -r "$HOME/.config/devenv/interactive.sh" ] || . "$HOME/.config/devenv/interactive.sh"'
if ! grep -Fqx "$HOOK" "$RC" 2>/dev/null; then
  [ ! -f "$RC" ] || cp -p "$RC" "$STATE/$(basename "$RC").before-setup-$(date +%Y%m%d-%H%M%S)"
  printf '\n# devenv interactive shell\n%s\n' "$HOOK" >> "$RC"
fi
if [ "$PLATFORM" = linux ]; then
  # Wave uses login bash; an existing .bash_profile must also load interactive bashrc.
  LOGIN_HOOK='case $- in *i*) [ ! -r "$HOME/.bashrc" ] || . "$HOME/.bashrc" ;; esac'
  if ! grep -Fqx "$LOGIN_HOOK" "$HOME/.bash_profile" 2>/dev/null; then
    printf '\n# devenv login bash\n%s\n' "$LOGIN_HOOK" >> "$HOME/.bash_profile"
  fi
fi
node "$ROOT/scripts/lib/configure-wave.cjs" "$ROOT"
bash "$ROOT/scripts/setup-git.sh"
# OS-appropriate GPG pinentry, preserving unrelated gpg-agent options.
mkdir -p "$HOME/.gnupg"
chmod 700 "$HOME/.gnupg"
if [ "$PLATFORM" = macos ]; then PINENTRY=$(command -v pinentry-mac);
else PINENTRY=$(command -v pinentry-curses); fi
AGENT="$HOME/.gnupg/gpg-agent.conf"
[ ! -f "$AGENT" ] || cp -p "$AGENT" "$STATE/gpg-agent.before-setup-$(date +%Y%m%d-%H%M%S)"
{ if [ -f "$AGENT" ]; then sed '/^[[:space:]]*pinentry-program[[:space:]]/d' "$AGENT"; fi
  printf 'pinentry-program %s\n' "$PINENTRY";
} > "$AGENT.devenv-tmp"
chmod 600 "$AGENT.devenv-tmp"
mv "$AGENT.devenv-tmp" "$AGENT"
gpgconf --reload gpg-agent
if ! command -v gpg2 >/dev/null 2>&1; then ln -s "$(command -v gpg)" "$HOME/.local/bin/gpg2"; fi
if [ "$PLATFORM" = macos ] && [ "$SKIP_TOUCHID" = 0 ]; then
  sudo bash "$ROOT/scripts/setup-touchid.sh" "$(brew --prefix pam-reattach)/lib/pam/pam_reattach.so"
fi
printf '\nDevelopment environment configured. Restart Wave / open a new shell.\n'
printf 'On a new computer, sign in to both gh accounts and set Wave OPENAI_KEY via its Secrets UI.\n'
