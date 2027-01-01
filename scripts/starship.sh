#!/usr/bin/env bash
# Install the pinned Starship binary when the prompt tool is missing.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
STATE="$HOME/.local/share/devenv"
export PATH="$HOME/.local/bin:$PATH"
# shellcheck source=devenv/versions.env
source "$ROOT/devenv/versions.env"
if command -v starship >/dev/null 2>&1; then
  exit 0
fi
case "$(uname -s)-$(uname -m)" in
Darwin-arm64)
  STAR_TARGET=aarch64-apple-darwin
  STAR_SHA=$STARSHIP_MAC_ARM_SHA
  ;;
Darwin-x86_64)
  STAR_TARGET=x86_64-apple-darwin
  STAR_SHA=$STARSHIP_MAC_X64_SHA
  ;;
Linux-aarch64)
  STAR_TARGET=aarch64-unknown-linux-musl
  STAR_SHA=$STARSHIP_LINUX_ARM_SHA
  ;;
Linux-x86_64)
  STAR_TARGET=x86_64-unknown-linux-musl
  STAR_SHA=$STARSHIP_LINUX_X64_SHA
  ;;
*)
  echo "Starship을 설치할 수 없는 환경입니다: $(uname -s)-$(uname -m)" >&2; exit 1
  ;;
esac
mkdir -p "$STATE/downloads" "$STATE/starship" "$HOME/.local/bin"
verify() {
  if command -v sha256sum >/dev/null 2>&1; then
    printf '%s  %s\n' "$2" "$1" | sha256sum -c - >&2
  else printf '%s  %s\n' "$2" "$1" | shasum -a 256 -c - >&2; fi
}
STAR_TAR="$STATE/downloads/starship-$STARSHIP_VERSION-$STAR_TARGET.tar.gz"
if [ ! -f "$STAR_TAR" ]; then
  curl -fsSL --retry 3 "https://github.com/starship/starship/releases/download/$STARSHIP_VERSION/starship-$STAR_TARGET.tar.gz" -o "$STAR_TAR"
fi
verify "$STAR_TAR" "$STAR_SHA"
tar -xzf "$STAR_TAR" -C "$STATE/starship"
install -m 755 "$STATE/starship/starship" "$HOME/.local/bin/starship"
