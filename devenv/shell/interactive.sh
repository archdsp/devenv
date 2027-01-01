# Shared interactive additions. Works in bash and zsh; no package installs here.
case $- in *i*) ;; *) return ;; esac
# Refresh the agent even when re-sourcing an already initialized shell.
if [ -t 0 ]; then GPG_TTY=$(tty); export GPG_TTY; fi
if [ -z "${SSH_CONNECTION:-}${SSH_CLIENT:-}${SSH_TTY:-}" ] && command -v gpgconf >/dev/null 2>&1; then
  case "${SSH_AUTH_SOCK:-}" in
    ''|/var/run/com.apple.launchd.*/Listeners|/private/var/run/com.apple.launchd.*/Listeners)
      if _jisu_sock=$(gpgconf --list-dirs agent-ssh-socket 2>/dev/null) &&
         gpgconf --launch gpg-agent >/dev/null 2>&1 && [ -S "$_jisu_sock" ] &&
         { [ -z "${SSH_AUTH_SOCK:-}" ] || SSH_AUTH_SOCK="$_jisu_sock" ssh-add -l >/dev/null 2>&1; }; then
        export SSH_AUTH_SOCK="$_jisu_sock"
      fi
      unset _jisu_sock
      ;;
  esac
fi
export PATH="$HOME/.local/bin:$PATH"
if [ -z "${GIT_SSH_COMMAND:-}" ] && [ -x "$HOME/.config/devenv/github-ssh.sh" ]; then
  GIT_SSH_COMMAND="$HOME/.config/devenv/github-ssh.sh"
  export GIT_SSH_COMMAND
fi
ssh() {
  if [ -x "$HOME/.config/devenv/github-ssh.sh" ]; then
    "$HOME/.config/devenv/github-ssh.sh" "$@"
  else
    command ssh "$@"
  fi
}
[ -z "${_devenv_loaded:-}" ] || return 0
_devenv_loaded=1
# Keep the command lookup cache and prompt hooks current in the calling shell.
jisu() {
  command jisu "$@" || return $?
  case ${1:-} in
    upgrade|update|alias|setup|apply)
      hash -r
      if [ -n "${ZSH_VERSION:-}" ]; then
        source <(command jisu completion zsh)
      else
        eval "$(command jisu completion bash)"
      fi
      if [ "${1:-}" != alias ] && command -v starship >/dev/null && [ -r "$HOME/.config/devenv/prompt.sh" ]; then
        . "$HOME/.config/devenv/prompt.sh"
      fi ;;
  esac
}
export STARSHIP_CONFIG="$HOME/.config/devenv/starship.toml"
export EDITOR='emacs -nw' VISUAL='emacs -nw'
export LESS='-R -S -F -X'
export LESSCHARSET=utf-8
if command -v emacsclient >/dev/null 2>&1; then
  export EDITOR='emacsclient -t -a emacs' VISUAL='emacsclient -t -a emacs'
fi
if [ -s "$HOME/.config/devenv/editor" ]; then
  IFS= read -r EDITOR < "$HOME/.config/devenv/editor"
  export EDITOR VISUAL="$EDITOR"
fi
_devenv_shell=bash
[ -z "${ZSH_VERSION:-}" ] || _devenv_shell=zsh
if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv hook "$_devenv_shell")"
  if [ -f "$HOME/.envrc" ]; then
    _jisu_direnv_home=$(cd -P -- "$HOME" && pwd -P)
    # Preserve direnv's own hook (including unload and exit status handling).
    _jisu_direnv_errors() {
      local line
      while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
          *"direnv: error $HOME/.envrc is blocked."*|*"direnv: error $_jisu_direnv_home/.envrc is blocked."*) continue ;;
        esac
        printf '%s\n' "$line" >&2
      done
    }
    _jisu_hook=$(typeset -f _direnv_hook)
    if [[ $_jisu_hook == _direnv_hook* ]]; then
      eval "_jisu_direnv_original${_jisu_hook#_direnv_hook}"
      _direnv_hook() {
        _jisu_direnv_original 2> >(_jisu_direnv_errors)
      }
    fi
    unset _jisu_hook
  fi
fi
if command -v atuin >/dev/null 2>&1 && [ -r "$HOME/.config/devenv/atuin/config.toml" ]; then
  export ATUIN_CONFIG_DIR="$HOME/.config/devenv/atuin"
  if [ "$_devenv_shell" = zsh ] || [ "${BASH_VERSINFO[0]:-0}" -ge 4 ]; then
    eval "$(atuin init "$_devenv_shell" --disable-up-arrow --disable-ctrl-r)"
    _jisu_atuin_history=1
  fi
  alias ah='atuin search -i'
fi
# Only replace display requests. Shell history flags and event numbers remain native.
history() {
  local count=${1:-50}
  if [[ $# -gt 1 || ! $count =~ ^[1-9][0-9]*$ ]]; then
    builtin history "$@"
    return
  fi
  if [[ ${_jisu_atuin_history:-} == 1 && -n ${ATUIN_SESSION:-} ]]; then
    command atuin search --filter-mode global --limit "$count" --timezone local \
      --format '{time}  {user}  {command}' && return 0
  fi
  if [[ -n ${ZSH_VERSION:-} ]]; then
    builtin fc -li "-$count" | awk '{$3=$3 "  ? "; print}'
  else
    HISTTIMEFORMAT='%Y-%m-%d %H:%M:%S  ?  ' builtin history "$count"
  fi
}
export FZF_DEFAULT_OPTS='--height=45% --layout=reverse --border --info=inline --color=fg:#cdd6f4,bg:#1e1e2e,hl:#f38ba8,fg+:#cdd6f4,bg+:#313244,hl+:#f38ba8'
if command -v rg >/dev/null 2>&1; then
  export FZF_DEFAULT_COMMAND='rg --files --hidden --glob !.git'
  export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi
alias lg='git lg'
alias lga='git lga'
alias lgn='git lgn'
alias gs='git status -sb'
alias gd='git diff'
alias nv='nvim'
alias e="$EDITOR"
if command -v eza >/dev/null 2>&1; then
  alias ll='eza -lah --git --icons'
  alias lt='eza --tree --level=2 --icons'
fi
if command -v bat >/dev/null 2>&1; then alias catp='bat --paging=never';
elif command -v batcat >/dev/null 2>&1; then alias catp='batcat --paging=never'; fi
# Authenticate on demand. Never disable sudo passwords or run sudo from the prompt.
if [ -n "${ZSH_VERSION:-}" ]; then
  HISTFILE="$HOME/.zsh_history"
  HISTSIZE=50000
  SAVEHIST=50000
  setopt HIST_IGNORE_ALL_DUPS SHARE_HISTORY HIST_REDUCE_BLANKS INTERACTIVE_COMMENTS
  bindkey -e
  setopt HIST_VERIFY HIST_IGNORE_SPACE HIST_FIND_NO_DUPS EXTENDED_HISTORY
  setopt AUTO_PUSHD PUSHD_IGNORE_DUPS LONG_LIST_JOBS
  autoload -Uz edit-command-line
  zle -N edit-command-line
  bindkey '^X^E' edit-command-line
  autoload -Uz compinit
  compinit -d "$HOME/.cache/devenv/zcompdump"
  zstyle ':completion:*' menu select
  if command -v jisu >/dev/null; then source <(command jisu completion zsh 2>/dev/null); fi
  if command -v fzf >/dev/null 2>&1; then
    if fzf --zsh >/dev/null 2>&1; then eval "$(fzf --zsh)"; fi
  fi
  if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init zsh)"; fi
  if command -v starship >/dev/null 2>&1; then
    eval "$(starship init zsh)"
    . "$HOME/.config/devenv/cpu.zsh"
    . "$HOME/.config/devenv/prompt.sh"
  fi
  if ! command -v starship >/dev/null 2>&1; then
    PROMPT='%F{cyan}────────────────────────────────────%f
%F{cyan}[%D{%Y-%m-%d %a %H:%M:%S}]%f %F{yellow}[dir]: %~%f
%F{blue}%n@%m%f %(?.%F{green}.%F{red})exit:%?%f ❯ '
  fi
  for plugin in "$HOME/.local/share/devenv/zsh-autosuggestions/zsh-autosuggestions.zsh" \
                "$HOME/.local/share/devenv/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"; do
    [ ! -r "$plugin" ] || . "$plugin"
  done
  unset plugin
else
  HISTSIZE=50000
  HISTFILESIZE=100000
  HISTCONTROL=ignoreboth:erasedups
  shopt -s histappend checkwinsize histverify
  if command -v jisu >/dev/null; then eval "$(command jisu completion bash 2>/dev/null)"; fi
  if [ "${BASH_VERSINFO[0]}" -ge 4 ]; then shopt -s globstar dirspell; fi
  bind -m emacs-standard '"\C-x\C-e": edit-and-execute-command'
  [ ! -r /usr/share/bash-completion/bash_completion ] || . /usr/share/bash-completion/bash_completion
  if command -v fzf >/dev/null 2>&1; then
    if fzf --bash >/dev/null 2>&1; then eval "$(fzf --bash)"
    elif [ -r /usr/share/doc/fzf/examples/key-bindings.bash ]; then . /usr/share/doc/fzf/examples/key-bindings.bash; fi
  fi
  if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init bash)"; fi
  if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
    . "$HOME/.config/devenv/prompt.sh"
    # Atuin 18.8 registers precmd_functions without bash-preexec. Starship then
    # hooks those arrays and leaves PROMPT_COMMAND unchanged, so PS1 stays stock.
    if declare -F starship_precmd >/dev/null &&
       [[ ${PROMPT_COMMAND[*]-} != *starship_precmd* ]] &&
       [[ -z ${__bp_imported-}${bash_preexec_imported-} ]]; then
      if [[ -n ${PROMPT_COMMAND-} ]]; then
        PROMPT_COMMAND=starship_precmd_pre$'\n'"${PROMPT_COMMAND}"$'\n\n'starship_precmd_post
      else
        PROMPT_COMMAND=starship_precmd
      fi
    fi
  else
    PS1='\[\e[36m\]────────────────────────────────────\[\e[0m\]\n\[\e[36m\][\d \t]\[\e[0m\] \[\e[33m\][dir]: \w\[\e[0m\]\n\[\e[34m\]\u@\h\[\e[0m\] $? ❯ '
  fi
fi
