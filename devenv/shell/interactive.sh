# Shared interactive additions. Works in bash and zsh; no package installs here.
case $- in *i*) ;; *) return ;; esac
export PATH="$HOME/.local/bin:$PATH"
export STARSHIP_CONFIG="$HOME/.config/devenv/starship.toml"
export EDITOR='emacs -nw' VISUAL='emacs -nw'
export LESS='-R -S -F -X'
export LESSCHARSET=utf-8
export GPG_TTY=$(tty)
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
alias e='emacs -nw'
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
  autoload -Uz compinit
  compinit -d "$HOME/.cache/devenv/zcompdump"
  zstyle ':completion:*' menu select
  if command -v fzf >/dev/null 2>&1; then
    if fzf --zsh >/dev/null 2>&1; then eval "$(fzf --zsh)"; fi
  fi
  if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init zsh)"; fi
  if command -v starship >/dev/null 2>&1; then
    eval "$(starship init zsh)"
    . "$HOME/.config/devenv/cpu.zsh"
    . "$HOME/.config/devenv/prompt.sh"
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
  shopt -s histappend checkwinsize
  [ ! -r /usr/share/bash-completion/bash_completion ] || . /usr/share/bash-completion/bash_completion
  if command -v fzf >/dev/null 2>&1; then
    if fzf --bash >/dev/null 2>&1; then eval "$(fzf --bash)"
    elif [ -r /usr/share/doc/fzf/examples/key-bindings.bash ]; then . /usr/share/doc/fzf/examples/key-bindings.bash; fi
  fi
  if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init bash)"; fi
  if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
    . "$HOME/.config/devenv/prompt.sh"
  fi
fi
