# `$(times)` would measure a fresh subshell. Use zsh's auto-removed
# scratch file to read the interactive shell's own and reaped child times.
_devenv_cpu_sample() {
  emulate -L zsh
  local LC_ALL=C part user sys child_user child_sys
  local -F 2 total=0
  builtin times >| "$1" || return 1
  {
    read -r user sys && read -r child_user child_sys
  } < "$1" || return 1
  for part in "$user" "$sys" "$child_user" "$child_sys"; do
    part=${part%s}
    total=$(( total + 60 * ${part%m*} + ${part#*m} ))
  done
  _devenv_cpu_now=$total
}

_devenv_cpu_start() {
  unset _devenv_cpu_before
  _devenv_cpu_sample =(<<<"") && _devenv_cpu_before=$_devenv_cpu_now
  return 0
}

_devenv_cpu_finish() {
  unset DEVENV_CPU
  if [[ -n ${_devenv_cpu_before:-} ]] && _devenv_cpu_sample =(<<<""); then
    LC_ALL=C printf -v DEVENV_CPU '%.2f' "$(( _devenv_cpu_now - _devenv_cpu_before ))"
    export DEVENV_CPU
  fi
  unset _devenv_cpu_before
}

add-zsh-hook preexec _devenv_cpu_start
add-zsh-hook precmd _devenv_cpu_finish
