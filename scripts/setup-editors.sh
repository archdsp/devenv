#!/usr/bin/env bash
# macOS / Ubuntu 24.04+; no sudo writes to user configuration directories.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
STATE="$HOME/.local/share/devenv"
BIN="$HOME/.local/bin"
BACKUP="$STATE/backups/$(date +%Y%m%d-%H%M%S)-$$"
# shellcheck source=editors/versions.env
source "$ROOT/editors/versions.env"
MODE=${1:-install}
case "$MODE" in install|--check|--skip-system|--nvim) ;; *) echo "Usage: $0 [--check|--skip-system|--nvim]"; exit 2 ;; esac
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
find_conda() {
  if command -v conda >/dev/null 2>&1; then command -v conda; return; fi
  local candidate
  for candidate in "$HOME/anaconda3/bin/conda" "$HOME/miniconda3/bin/conda" /opt/anaconda3/bin/conda /opt/miniconda3/bin/conda; do
    if [ -x "$candidate" ]; then printf '%s\n' "$candidate"; return; fi
  done
  return 1
}
check() {
  local bad=0 tool
  for tool in emacs nvim git rg cmake clangd basedpyright-langserver ruff cmake-language-server yaml-language-server vscode-json-language-server taplo; do
    if command -v "$tool" >/dev/null 2>&1; then printf 'OK %s: %s\n' "$tool" "$(command -v "$tool")"; else printf 'MISSING %s\n' "$tool"; bad=1; fi
  done
  find_conda >/dev/null || { echo 'MISSING Anaconda/Miniconda'; bad=1; }
  if [ -x "$STATE/doom/bin/doom" ]; then
    printf 'Doom: %s\n' "$(git -C "$STATE/doom" rev-parse HEAD)"
  else echo 'MISSING Doom runtime'; bad=1; fi
  for tool in claude codex; do
    if command -v "$tool" >/dev/null 2>&1; then echo "OK optional $tool"; else echo "OPTIONAL $tool: install and sign in separately"; fi
  done
  return "$bad"
}
export PATH="$BIN:$PATH"
if [ "$MODE" = --check ]; then check; exit; fi
CONDA=$(find_conda) || fail 'Install Anaconda/Miniconda first, then rerun. base will not be modified.'
case "$(uname -s)" in
  Darwin) PLATFORM=macos ;;
  Linux)
    [ -r /etc/os-release ] || fail 'Cannot identify Linux distribution'
    # shellcheck disable=SC1091
    . /etc/os-release
    [ "$ID" = ubuntu ] || fail 'Supported Linux distribution: Ubuntu 24.04+'
    [ "${VERSION_ID%%.*}" -ge 24 ] || fail 'Ubuntu 24.04+ required (Emacs 29+)'
    PLATFORM=linux ;;
  *) fail 'Only macOS and Ubuntu are supported' ;;
esac
case "$(uname -m)" in arm64|aarch64) ARCH=arm64 ;; x86_64) ARCH=x86_64 ;; *) fail 'Unsupported CPU' ;; esac
if [ "$MODE" != --skip-system ]; then
  if [ "$PLATFORM" = macos ]; then
    command -v brew >/dev/null || fail 'Install Homebrew first: https://brew.sh'
    brew install git ripgrep fd cmake llvm node shellcheck shfmt rust
    if [[ $MODE != --nvim ]]; then brew install emacs libtool; fi
  else
    sudo apt-get update
    sudo apt-get install -y git ripgrep fd-find cmake clangd clang-format nodejs npm curl ca-certificates build-essential shellcheck shfmt
    if [[ $MODE != --nvim ]]; then sudo apt-get install -y emacs libtool-bin libvterm-dev; fi
  fi
fi
for tool in git curl tar npm node cmake; do command -v "$tool" >/dev/null || fail "Missing dependency: $tool"; done
if [[ $MODE != --nvim ]]; then
  emacs -Q --batch --eval '(unless (version<= "29.1" emacs-version) (kill-emacs 1))' || fail 'Emacs 29.1+ required'
fi
mkdir -p "$STATE" "$BIN" "$HOME/.config"
# Serialize setup to avoid concurrent package managers or partially replaced links.
LOCK="$STATE/setup.lock"
mkdir "$LOCK" 2>/dev/null || fail "Another setup is running. If stale, remove $LOCK"
trap 'rmdir "$LOCK"' EXIT
backup() {
  local relative=${1#"$HOME/"}
  if [[ $relative == /* ]]; then relative="external$relative"; fi
  if [ -e "$1" ] || [ -L "$1" ]; then
    mkdir -p "$BACKUP/$(dirname "$relative")"
    mv "$1" "$BACKUP/$relative"
  fi
}
link_file() {
  local src=$1 dst=$2
  [ "$src" = "$dst" ] && return
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then return; fi
  backup "$dst"
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
}

# Official, hash-verified Neovim binaries: same version on both operating systems.
ASSET="nvim-$PLATFORM-$ARCH"
case "$PLATFORM-$ARCH" in
  macos-arm64) SHA=$NVIM_MACOS_ARM64_SHA ;;
  macos-x86_64) SHA=$NVIM_MACOS_X86_64_SHA ;;
  linux-arm64) SHA=$NVIM_LINUX_ARM64_SHA ;;
  linux-x86_64) SHA=$NVIM_LINUX_X86_64_SHA ;;
esac
NVIM_DIR="$STATE/$NVIM_VERSION/$ASSET"
if [ ! -x "$NVIM_DIR/bin/nvim" ]; then
  mkdir -p "$STATE/$NVIM_VERSION"
  ARCHIVE="$STATE/$NVIM_VERSION/$ASSET.tar.gz"
  curl -fL --retry 3 "https://github.com/neovim/neovim/releases/download/$NVIM_VERSION/$ASSET.tar.gz" -o "$ARCHIVE"
  if command -v sha256sum >/dev/null; then
    printf '%s  %s\n' "$SHA" "$ARCHIVE" | sha256sum -c -
  else
    printf '%s  %s\n' "$SHA" "$ARCHIVE" | shasum -a 256 -c -
  fi
  tar -xzf "$ARCHIVE" -C "$STATE/$NVIM_VERSION"
fi
link_file "$NVIM_DIR/bin/nvim" "$BIN/nvim"

# Dedicated tool environment; no packages installed into base or project environments.
TOOLS="$STATE/conda-tools"
if [ ! -x "$TOOLS/bin/python" ]; then
  "$CONDA" env create --prefix "$TOOLS" --file "$ROOT/editors/environment.yml" --yes
elif ! cmp -s "$ROOT/editors/environment.yml" "$STATE/environment.yml"; then
  "$CONDA" env update --prefix "$TOOLS" --file "$ROOT/editors/environment.yml"
fi
cp "$ROOT/editors/environment.yml" "$STATE/environment.yml"
for tool in basedpyright basedpyright-langserver ruff cmake-language-server; do
  link_file "$TOOLS/bin/$tool" "$BIN/$tool"
done
NODE_DIR="$STATE/node"
if ! node -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 20 ? 0 : 1)'; then
  if [[ ! -x $STATE/node-tools/bin/node ]]; then
    "$CONDA" create -y -p "$STATE/node-tools" --override-channels -c conda-forge 'nodejs=22'
  fi
  export PATH="$STATE/node-tools/bin:$PATH"
fi
mkdir -p "$NODE_DIR"
if ! cmp -s "$ROOT/editors/node/package-lock.json" "$NODE_DIR/installed.lock" || [ ! -d "$NODE_DIR/node_modules" ]; then
  rm -f "$NODE_DIR/installed.lock"
  cp "$ROOT/editors/node/package.json" "$ROOT/editors/node/package-lock.json" "$NODE_DIR/"
  npm ci --prefix "$NODE_DIR" --ignore-scripts
  cp "$NODE_DIR/package-lock.json" "$NODE_DIR/installed.lock"
fi
for tool in bash-language-server yaml-language-server vscode-json-language-server taplo; do
  link_file "$NODE_DIR/node_modules/.bin/$tool" "$BIN/$tool"
done
if [ "$PLATFORM" = macos ] && command -v brew >/dev/null; then
  LLVM=$(brew --prefix llvm)
  link_file "$LLVM/bin/clangd" "$BIN/clangd"
  link_file "$LLVM/bin/clang-format" "$BIN/clang-format"
fi

MAKE_REV=2bfe2e288c68431a3d5cf47f70439b69888cd618
if [[ ! -x $STATE/make-lsp/bin/makefile-lsp ]] || ! grep -q "$MAKE_REV" "$STATE/make-lsp/.crates.toml" 2>/dev/null; then
  if [[ $PLATFORM == linux && $MODE != --skip-system ]]; then
    if [[ ! -x $STATE/rust-tools/bin/cargo ]]; then
      "$CONDA" create -y -p "$STATE/rust-tools" --override-channels -c conda-forge 'rust>=1.90'
    fi
    export PATH="$STATE/rust-tools/bin:$PATH"
  fi
  cargo install --locked --git https://github.com/jelmer/makefile-lsp.git --rev "$MAKE_REV" --root "$STATE/make-lsp" makefile-lsp
fi
link_file "$STATE/make-lsp/bin/makefile-lsp" "$BIN/makefile-lsp"

plugin() {
  local repo=$1 rev=$2 target="$STATE/nvim-plugins/$2" tmp
  if [[ ! -d $target ]]; then
    tmp=$(mktemp -d "$STATE/plugin.XXXXXXXX")
    git init -q "$tmp"
    git -C "$tmp" fetch -q --depth=1 "https://github.com/$repo.git" "$rev"
    git -C "$tmp" checkout -q --detach "$rev"
    mv "$tmp" "$target"
  fi
  [[ $(git -C "$target" rev-parse HEAD) == "$rev" ]] || fail "Unexpected revision: $repo"
  link_file "$target" "$STATE/nvim-plugins/${repo##*/}"
}
mkdir -p "$STATE/nvim-plugins" "$HOME/.config.d"
plugin nvim-mini/mini.nvim 94cae4660a8b2d95dbbd56e1fbc6fcfa2716d152
plugin stevearc/conform.nvim 3543d000dafbc41cc7761d860cfdb24e82154f75
config="$HOME/.config.d/nvim"
if [[ -L $config ]]; then backup "$config"; fi
mkdir -p "$config"
for file in settings.lua init.lua; do
  if ! cmp -s "$ROOT/editors/nvim/$file" "$config/$file"; then
    backup "$config/$file"
    cp "$ROOT/editors/nvim/$file" "$config/$file"
  fi
done
"$BIN/nvim" -u NONE -i NONE --headless -c 'lua local ok, err = pcall(function() dofile(vim.fn.expand("~/.config.d/nvim/settings.lua")).initialize() end); if not ok then print(err); vim.cmd("cquit") end' +qa
link_file "$config" "${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
if [[ $MODE == --nvim ]]; then
  "$BIN/nvim" --headless '+lua if not (package.loaded["mini.completion"] and package.loaded.conform) then vim.cmd("cquit") end' +qa
  if ! command -v codex >/dev/null && [[ -t 0 ]]; then
    read -rp 'ChatGPT 연결용 Codex CLI도 설치할까요? [y/N] ' answer || answer=n
    if [[ $answer == [yY] ]]; then
      if [[ $PLATFORM == macos ]]; then brew install --cask codex
      else npm install --prefix "$HOME/.local" -g @openai/codex@latest; fi
      echo 'codex login으로 ChatGPT 로그인 후 Neovim에서 :ChatGPT를 실행하세요.'
    fi
  fi
  printf 'Neovim 준비 완료: %s · 백업(변경 시): %s\n' "$config" "$BACKUP"
  exit 0
fi

# Clone runtime separately from the home Git checkout; never run git clean/reset on HOME.
DOOM="$STATE/doom"
if [ ! -d "$DOOM/.git" ]; then
  [ ! -e "$DOOM" ] || fail "Unmanaged path exists: $DOOM"
  git clone https://github.com/doomemacs/core.git "$DOOM"
fi
[ -z "$(git -C "$DOOM" status --porcelain --untracked-files=no)" ] || fail 'Doom runtime has local edits; preserve them before setup'
if [ "$(git -C "$DOOM" rev-parse HEAD)" != "$DOOM_REV" ]; then
  git -C "$DOOM" fetch origin "$DOOM_REV"
  git -C "$DOOM" checkout --detach "$DOOM_REV"
fi
git -C "$DOOM" submodule update --init --recursive
# Existing XDG Emacs configuration is left intact; explicit bridge selects our runtime.
link_file "$ROOT/editors/doom" "$HOME/.config/doom"
link_file "$ROOT/.emacs" "$HOME/.emacs"
link_file "$ROOT/.emacs.d/early-init.el" "$HOME/.emacs.d/early-init.el"
link_file "$ROOT/.emacs.d/init.el" "$HOME/.emacs.d/init.el"
# An old byte-compiled init takes precedence over its source.
backup "$HOME/.emacs.elc"
backup "$HOME/.emacs.d/early-init.elc"
backup "$HOME/.emacs.d/init.elc"
export EMACSDIR="$DOOM/" DOOMDIR="$HOME/.config/doom/"
"$DOOM/bin/doom" --force install --no-env
link_file "$DOOM/bin/doom" "$BIN/doom"
check
printf '\nSetup complete. Backups (if any): %s\n' "$BACKUP"
printf 'Add ~/.local/bin to PATH. Run emacs or nvim. AI CLI login is separate.\n'
