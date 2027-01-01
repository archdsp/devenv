#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
HOME=$(cd "$tmp" && pwd -P)
export HOME
export TERM=xterm-256color STARSHIP_CONFIG="$root/devenv/shell/starship.toml"
unset STARSHIP_SHELL STARSHIP_START_TIME STARSHIP_DURATION STARSHIP_CMD_STATUS
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
cd "$HOME"

if [ "${1:-}" = render ]; then
  export DEVENV_OK=0 DEVENV_CPU=0.03
  output=$(starship prompt -s 0 -d 0)
  [[ $output == *exit:0*'real 0ms'*'CPU 0.03s'* && $output != *sign:* ]]
  unset DEVENV_OK
  git init --quiet
  git config commit.gpgsign false
  output=$(starship prompt -s 7 -d 25)
  [[ $output == *sign:off*exit:7*'real 25ms'* && $output != *HEAD:* ]]
  # Use existing objects and a temporary index. Leave the source repo untouched.
  if source_git=$(git -C "$root" rev-parse --absolute-git-dir 2>/dev/null); then
    output=$(GIT_DIR="$source_git" GIT_INDEX_FILE="$tmp/index" GIT_WORK_TREE="$tmp" \
      GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=commit.gpgsign GIT_CONFIG_VALUE_0=true \
      starship prompt -s 0 -d 0)
    [[ $output == *HEAD:*sign:on* ]]
  fi
  exit 0
fi

mkdir -p Workspaces/Work/project Workspaces/Work-other Work
ln -s Workspaces/Work/project link
# shellcheck source=../devenv/shell/prompt.sh
source "$root/devenv/shell/prompt.sh"
for dir in Workspaces/Work Workspaces/Work/project Workspaces/Work-other link; do
  cd "$HOME/$dir"
  _devenv_prompt_context
  [[ $DEVENV_CONTEXT == '🏢 회사' ]]
done
for dir in Work Workspaces; do
  cd "$HOME/$dir"
  _devenv_prompt_context
  [[ $DEVENV_CONTEXT == '🏠 개인' ]]
done
mkdir -p "$HOME/.config/devenv" "$HOME/Workspaces/MotifDrive/project"
printf '%s\n' "$HOME/Workspaces/MotifDrive" > "$HOME/.config/devenv/work-root"
cd "$HOME/Workspaces/MotifDrive/project"
_devenv_prompt_context
[[ $DEVENV_CONTEXT == '🏢 회사' ]]
cd "$HOME/Workspaces/Work"
_devenv_prompt_context
[[ $DEVENV_CONTEXT == '🏠 개인' ]]
printf '  %s/Workspaces/MotifDrive  \n' "$HOME" > "$HOME/.config/devenv/work-root"
cd "$HOME/Workspaces/MotifDrive/project"
_devenv_prompt_context
[[ $DEVENV_CONTEXT == '🏢 회사' ]]
cd "$HOME/Workspaces/Work"
_devenv_prompt_context
[[ $DEVENV_CONTEXT == '🏠 개인' ]]
cd "$HOME"
_devenv_prompt_context
[[ $DEVENV_CONTEXT == '🏠 개인' ]]
[[ $DEVENV_ACCOUNT == "proc "*/"$(ulimit -Su)  CPU "*"%  RSS "*GiB ]]

if command -v zsh >/dev/null; then
zsh -efc '
  autoload -Uz add-zsh-hook
  source "$1/devenv/shell/cpu.zsh"
  source "$1/devenv/shell/prompt.sh"
  _devenv_cpu_start
  awk "BEGIN {for (i=0;i<3000000;i++) j++}"
  STARSHIP_DURATION=100 STARSHIP_CMD_STATUS=0
  _devenv_cpu_finish
  _devenv_prompt_context
  [[ $DEVENV_OK == 0 && $DEVENV_CONTEXT == "🏠 개인" ]]
  (( DEVENV_CPU > 0 ))
  unset STARSHIP_DURATION STARSHIP_CMD_STATUS
  _devenv_cpu_finish
  _devenv_prompt_context
  [[ -z ${DEVENV_CPU-} && -z ${DEVENV_OK-} ]]
' zsh "$root"

# Simulate a running zsh after Homebrew has removed its old Cellar directory.
zsh -efc '
  autoload -Uz add-zsh-hook
  source "$1/devenv/shell/prompt.sh"
  module_path=("$HOME/missing-cellar")
  expected=$(/bin/bash -p -c "ulimit -Su")
  for n in 1 2; do
    _devenv_prompt_context
    [[ $DEVENV_ACCOUNT == "proc "*/"$expected  CPU "*"%  RSS "*GiB ]] || exit 1
  done
' zsh "$root" 2>"$tmp/module-errors"
if [[ -s $tmp/module-errors ]]; then cat "$tmp/module-errors" >&2; exit 1; fi
fi

if command -v starship >/dev/null; then
  mkdir -p "$HOME/.config/devenv"
  cp "$root/devenv/shell/"{interactive.sh,prompt.sh,starship.toml} "$HOME/.config/devenv/"
  bash --noprofile --norc -ic '
    source "$HOME/.config/devenv/interactive.sh"
    declare -F starship_precmd >/dev/null
    if [[ -n ${precmd_functions-} && -z ${__bp_imported-}${bash_preexec_imported-} ]]; then
      [[ ${PROMPT_COMMAND-} == *starship_precmd* ]]
    fi
    starship_precmd
    [[ $PS1 != *"\\u@\\h"* && $PS1 == *"❯"* ]]
  '
fi
