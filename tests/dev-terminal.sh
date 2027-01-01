#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" TERM=xterm-256color
unset GNUPGHOME
export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/.config"
unset ATUIN_SESSION
tool="$root/scripts/terminal.sh"
mkdir -p "$HOME/.config/devenv"
echo original > "$HOME/.config/devenv/prompt.sh"
(
  prefix="$tmp/Cellar/jisu/test"
  mkdir -p "$prefix" "$tmp/opt"
  cp -R "$root/bin" "$root/scripts" "$root/devenv" "$prefix/"
  ln -s "$prefix" "$tmp/opt/jisu"
  export PATH="$prefix/bin:$PATH" JISU_UPDATE_CHECK=0
  cp "$root/devenv/shell/starship.toml" "$HOME/.config/devenv/"
  brew() {
    if [[ $1 == --prefix ]]; then echo "$HOME"
    else echo '# upgraded' >> "$HOME/opt/jisu/devenv/shell/starship.toml"; fi
  }
  export -f brew
  jisu upgrade
  grep -qx '# upgraded' "$HOME/.config/devenv/starship.toml"
  grep -qx original "$HOME/.config/devenv/prompt.sh"
)
echo 'local-only-rule' > "$HOME/AGENTS.md"
unset CODEX_HOME CLAUDE_CONFIG_DIR JISU_CURSOR_PROJECT
mkdir -p "$HOME/.codex"
echo original > "$HOME/.codex/AGENTS.md"
id=$(bash "$tool" apply)
if command -v gpgconf >/dev/null; then
  grep -qx enable-ssh-support "$HOME/.gnupg/gpg-agent.conf"
fi
grep -qx original "$HOME/.codex/AGENTS.md"
grep -qx '@~/AGENTS.md' "$HOME/.claude/CLAUDE.md"
grep -qx 'alwaysApply: true' "$HOME/.cursor/rules/jisu.mdc"
cmp "$HOME/AGENTS.md" "$HOME/.config/devenv/chatgpt/INSTRUCTIONS.md"
bash "$root/scripts/agent-rules.sh"
[[ $(grep -c jisu:begin "$HOME/.codex/AGENTS.md") == 1 ]]
(
  exported=$(bash "$tool" backup --dir "$tmp/export folder")
  cmp "$exported/starship.toml" "$HOME/.config/devenv/starship.toml"
  test -f "$exported/complete"
  if command -v gpg >/dev/null && command -v gpgconf >/dev/null; then
    export GNUPGHOME="$tmp/keys"
    mkdir -m700 "$GNUPGHOME"
    trap 'gpgconf --kill gpg-agent || :' EXIT
    gpg() { command gpg --pinentry-mode loopback --batch --passphrase test-only "$@"; }
    gh() {
      case $4 in
        user) echo owner ;;
        repos/owner/private) echo owner ;;
        repos/owner/public) return 0 ;;
        -X) [[ $5 == PUT && $6 == repos/owner/private/contents/jisu/*.tar.gpg ]] || return 1
          cat > "$HOME/payload" ;;
        *) return 1 ;;
      esac
    }
    export -f gh gpg
    if printf 'y\n' | bash "$tool" backup --repo owner/public; then exit 1; fi
    printf 'n\n' | bash "$tool" backup --repo owner/private
    [[ ! -e $HOME/payload ]]
    printf 'y\n' | bash "$tool" backup --repo owner/private
    cut -d '"' -f8 "$HOME/payload" | openssl base64 -d -A |
      gpg --decrypt | tar tf - | grep '/starship.toml$'
  fi
)
bash "$tool" check
bash "$tool" apply >/dev/null
bash "$tool" restore "$id" >/dev/null
grep -qx original "$HOME/.config/devenv/prompt.sh"
test ! -e "$HOME/.config/devenv/interactive.sh"
if bash "$tool" restore ../bad; then exit 1; fi
bash "$tool" apply >/dev/null
export SSH_AUTH_SOCK="$tmp/forwarded"
if command -v gpgconf >/dev/null; then
  gpgconf --launch gpg-agent
  test_sock=$(gpgconf --list-dirs agent-ssh-socket)
  export test_sock
fi
for shell in bash zsh; do
  opts=(--norc -ic)
  if [[ $shell == zsh ]]; then opts=(-fic); fi
  # shellcheck disable=SC2016
  "$shell" "${opts[@]}" '
    unset SSH_CLIENT SSH_TTY SSH_CONNECTION
    _devenv_loaded=1
    gpgconf() { [[ $1 == --launch ]] || echo "$HOME/test.sock"; }
    ssh-add() { [[ $SSH_AUTH_SOCK == "$HOME/test.sock" ]]; }
    export SSH_AUTH_SOCK=/var/run/com.apple.launchd.example/Listeners
    source "$HOME/.config/devenv/interactive.sh"
    [[ $SSH_AUTH_SOCK == /var/run/com.apple.launchd.example/Listeners ]] || exit 1
    [[ -S $test_sock ]] || exit 0
    gpgconf() { [[ $1 == --launch ]] || echo "$test_sock"; }
    ssh-add() { [[ $SSH_AUTH_SOCK == "$test_sock" ]]; }
    source "$HOME/.config/devenv/interactive.sh"
    [[ $SSH_AUTH_SOCK == "$test_sock" ]]
  '
done
if command -v gpgconf >/dev/null; then gpgconf --kill gpg-agent; fi
bash --noprofile --norc -ic '. "$HOME/.config/devenv/interactive.sh"; shopt -q histverify && test "$SSH_AUTH_SOCK" = "$HOME/forwarded"'
zsh -fic '. "$HOME/.config/devenv/interactive.sh"; [[ -o histverify && -o autopushd && $SSH_AUTH_SOCK = "$HOME/forwarded" ]]'
test -z "$(git -C "$root" ls-files -- .ssh)"
if command -v atuin >/dev/null; then
  for shell in bash zsh; do
    opts=(--norc -ic)
    if [[ $shell == zsh ]]; then opts=(-fic); fi
    # shellcheck disable=SC2016
    "$shell" "${opts[@]}" '
      source "$HOME/.config/devenv/interactive.sh"
      [[ -n $ATUIN_SESSION ]] || exit 0
      h=$(atuin history start -- jisu-example) || exit 1
      atuin history end --exit 0 "$h" || exit 1
      history 1 | grep -E "[0-9]{4}-[0-9]{2}-[0-9]{2} .*  $(id -un)  jisu-example"
    '
  done
fi
(
  apt-cache() { echo 'Candidate: (none)'; }
  export BYOBU_PREFIX="$HOME/mock-byobu"
  unset BYOBU_CONFIG_DIR XDG_CONFIG_HOME XDG_CURRENT_DESKTOP
  mkdir -p "$BYOBU_PREFIX/share/byobu/keybindings"
  touch "$BYOBU_PREFIX/share/byobu/keybindings/f-keys.tmux"
  sudo() { [[ "$*" == 'apt-get install -y git '* && "$*" == *' tmux byobu '* ]]; }
  brew() { [[ "$*" == 'install git-delta dust atuin lazygit' ]]; }
  # shellcheck source=../scripts/ubuntu-tools.sh
  source "$root/scripts/ubuntu-tools.sh"
)
for file in .ssh/config .ssh/config.d/00-personal.conf .ssh/config.d/10-comapany.conf; do
  git -C "$root" check-ignore -q "$file"
done
