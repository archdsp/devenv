#!/usr/bin/env bash
# Company features apply only under $HOME/Workspaces/<company>/.

devenv_home_physical() {
  (cd "$HOME" && pwd -P)
}

devenv_workspaces_root() {
  printf '%s\n' "$(devenv_home_physical)/Workspaces"
}

devenv_company_name_ok() {
  local name=$1
  [[ -n $name && $name != . && $name != .. && $name != .* && $name != */* && $name != *\\* ]]
}

devenv_resolve_path() {
  local input=$1 expanded
  expanded=${input/#\~\//$HOME/}
  expanded=${expanded%/}
  if [[ -d $expanded ]]; then
    (cd "$expanded" && pwd -P)
  else
    printf '%s\n' "$expanded"
  fi
}

devenv_company_root() {
  local here=${1:-} workspaces rel company
  if [[ -z $here ]]; then
    here=$(pwd -P 2>/dev/null || pwd)
  else
    here=$(devenv_resolve_path "$here")
  fi
  workspaces=$(devenv_workspaces_root)
  [[ $here == "$workspaces"/* ]] || return 1
  rel=${here#"$workspaces"/}
  company=${rel%%/*}
  devenv_company_name_ok "$company" || return 1
  printf '%s\n' "$workspaces/$company"
}

devenv_in_company() {
  devenv_company_root "${1:-}" >/dev/null
}

devenv_valid_company_path() {
  local resolved
  resolved=$(devenv_resolve_path "$1")
  devenv_company_root "$resolved" >/dev/null || return 1
  printf '%s\n' "$resolved"
}
