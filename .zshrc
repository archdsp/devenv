#!/bin/zsh
if [ -d "$HOME/.config/zsh" ]; then
  for i in "$HOME"/.config/zsh/* ; do
    [ -r "$i" ] && . "$i"
  done
  unset i
  echo -e -n "\x1b[\x35 q"
  my_zsh_prompt
fi

# Secrets are loaded from ~/.config/zsh/secrets (untracked) by the loop above.
# NEVER put tokens/keys in this file — .zshrc is tracked by git.

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
# anaconda3 위치 자동 감지 ($HOME 우선, 없으면 /opt)
if [ -d "$HOME/anaconda3" ]; then
  __conda_base="$HOME/anaconda3"
elif [ -d "/opt/anaconda3" ]; then
  __conda_base="/opt/anaconda3"
fi
if [ -n "$__conda_base" ]; then
  __conda_setup="$("$__conda_base/bin/conda" 'shell.zsh' 'hook' 2> /dev/null)"
  if [ $? -eq 0 ]; then
    eval "$__conda_setup"
  elif [ -f "$__conda_base/etc/profile.d/conda.sh" ]; then
    . "$__conda_base/etc/profile.d/conda.sh"
  else
    export PATH="$__conda_base/bin:$PATH"
  fi
  unset __conda_setup
fi
unset __conda_base
# <<< conda initialize <<<

# Added by Antigravity
[ -d "$HOME/.antigravity/antigravity/bin" ] && export PATH="$HOME/.antigravity/antigravity/bin:$PATH"

# Managed editor binaries, after conda initialization. Does not shadow Python.
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

# devenv interactive shell
[ ! -r "$HOME/.config/devenv/interactive.sh" ] || . "$HOME/.config/devenv/interactive.sh"
