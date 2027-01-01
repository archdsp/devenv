# Sourced after Starship has registered its status and duration hooks.
_devenv_prompt_context() {
  local here rows elapsed limit work
  # Starship's zsh hook has already stopped its timer. Bash stops it later.
  if [ -n "${ZSH_VERSION:-}" ]; then
    elapsed=${STARSHIP_DURATION:-}
  else
    elapsed=${STARSHIP_START_TIME:-}
  fi
  unset DEVENV_OK
  if [ "${STARSHIP_CMD_STATUS:-}" = 0 ] && [ -n "$elapsed" ]; then
    export DEVENV_OK=0
  fi

  here=$(pwd -P 2>/dev/null) || here=$PWD
  work="$HOME/Workspaces"
  if [ -d "$HOME" ]; then work="$(cd "$HOME" && pwd -P)/Workspaces"; fi
  configured=
  if [ -r "$HOME/.config/devenv/work-root" ]; then
    configured=$(head -1 "$HOME/.config/devenv/work-root" | tr -d '\r')
    configured="${configured#"${configured%%[![:space:]]*}"}"
    configured="${configured%"${configured##*[![:space:]]}"}"
    configured=${configured%/}
    if [ -n "$configured" ] && [ -d "$configured" ]; then
      configured=$(cd "$configured" && pwd -P)
    fi
  fi
  export DEVENV_CONTEXT='🏠 개인'
  if [ -n "$configured" ] && [ "$configured" != "$work" ]; then
    case "$here/" in
      "$configured/"*) export DEVENV_CONTEXT='🏢 회사' ;;
    esac
  else
    case "$here/" in
      "$work/"?*)
        company=${here#"$work"/}
        company=${company%%/*}
        case "$company" in
          ''|.*|*/*) ;;
          *) export DEVENV_CONTEXT='🏢 회사' ;;
        esac ;;
    esac
  fi

  # Take one snapshot before starting awk. Exclude the measuring ps itself.
  unset DEVENV_ACCOUNT
  # An open Homebrew zsh can outlive its versioned module directory.
  if [ -n "${ZSH_VERSION:-}" ] && ! zmodload zsh/rlimits 2>/dev/null; then
    limit=$(/bin/bash -p -c 'ulimit -Su' 2>/dev/null) || limit='?'
  else
    limit=$(ulimit -Su 2>/dev/null) || limit='?'
  fi
  rows=$(LC_ALL=C exec ps -U "$UID" -o ppid=,rss=,pcpu=,comm= 2>/dev/null) || return 0
  DEVENV_ACCOUNT=$(LC_ALL=C awk -v shell="$$" -v maxproc="$limit" '
    $1 == shell && $4 ~ /(^|\/)ps$/ { next }
    $2 ~ /^[0-9]+$/ { count++; rss += $2; cpu += $3 }
    END {
      if (count) printf "proc %d/%s  CPU %.1f%%  RSS %.1fGiB", count, maxproc, cpu, rss / 1048576
    }' <<< "$rows") || return 0
  export DEVENV_ACCOUNT
}

unset DEVENV_CPU
if [ -n "${ZSH_VERSION:-}" ]; then
  add-zsh-hook precmd _devenv_prompt_context
else
  # Discard Bash's synthetic startup timer.
  unset STARSHIP_START_TIME
  # Read by the generated Starship Bash prompt.
  # shellcheck disable=SC2034
  starship_precmd_user_func=_devenv_prompt_context
fi
