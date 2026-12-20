# jisu bash
_jisu_complete() {
  local cur="${COMP_WORDS[COMP_CWORD]}" item
  local -a args=("${COMP_WORDS[@]:1:COMP_CWORD-1}")
  COMPREPLY=()
  while IFS= read -r item; do
    if [[ $item == "$cur"* ]]; then COMPREPLY+=("$item"); fi
  done < <(command jisu __complete "${args[@]}")
  case "${args[*]}" in
    log|storage|repo|'backup --dir') compopt -o dirnames 2>/dev/null || : ;;
    cat|cat\ *) compopt -o filenames 2>/dev/null || :
      while IFS= read -r item; do COMPREPLY+=("$item"); done < <(compgen -f -- "$cur") ;;
  esac
  return 0
}
complete -F _jisu_complete jisu devenv
_jgit_complete() {
  if (( COMP_CWORD == 1 )); then
    COMPREPLY=()
    if [[ graph == "${COMP_WORDS[1]}"* ]]; then COMPREPLY=(graph); fi
  else
    compopt -o dirnames 2>/dev/null || :
  fi
}
complete -F _jgit_complete jgit
if [[ -r $HOME/.config/devenv/aliases ]]; then
  read -r _jisu_alias < "$HOME/.config/devenv/aliases" || :
  if [[ $_jisu_alias =~ ^[a-z][a-z0-9_-]*$ ]]; then complete -F _jisu_complete "$_jisu_alias"; fi
  unset _jisu_alias
fi
