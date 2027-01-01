# Company features apply under the configured company workspace.
# Default without a specific work-root: $HOME/Workspaces/<company>/.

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

devenv_trim() {
  local value=$1
  value=${value//$'\r'/}
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s\n' "$value"
}

devenv_read_work_root_file() {
  local file=$1 value
  [[ -r $file ]] || return 1
  IFS= read -r value < "$file" || true
  devenv_trim "$value"
}

devenv_resolve_path() {
  local input=$1 expanded
  expanded=$(devenv_trim "$input")
  expanded=${expanded/#\~\//$HOME/}
  expanded=${expanded%/}
  if [[ -d $expanded ]]; then
    (cd "$expanded" && pwd -P)
  else
    printf '%s\n' "$expanded"
  fi
}

devenv_legacy_company_root() {
  local here=$1 workspaces rel company
  workspaces=$(devenv_workspaces_root)
  [[ $here == "$workspaces"/* ]] || return 1
  rel=${here#"$workspaces"/}
  company=${rel%%/*}
  devenv_company_name_ok "$company" || return 1
  printf '%s\n' "$workspaces/$company"
}

devenv_configured_work_root() {
  local file="$HOME/.config/devenv/work-root" value workspaces
  workspaces=$(devenv_workspaces_root)
  if [[ -r $file ]]; then
    value=$(devenv_read_work_root_file "$file")
    value=${value%/}
    if [[ -n $value ]]; then
      value=$(devenv_resolve_path "$value")
      if [[ $value == "$workspaces" ]]; then
        printf '%s\n' "$workspaces"
        return 0
      fi
      if devenv_legacy_company_root "$value" >/dev/null; then
        printf '%s\n' "$value"
        return 0
      fi
    fi
  fi
  printf '%s\n' "$workspaces"
}

devenv_company_root() {
  local here=${1:-} configured workspaces
  if [[ -z $here ]]; then
    here=$(pwd -P 2>/dev/null || pwd)
  else
    here=$(devenv_resolve_path "$here")
  fi
  configured=$(devenv_configured_work_root)
  workspaces=$(devenv_workspaces_root)
  if [[ $configured == "$workspaces" ]]; then
    devenv_legacy_company_root "$here"
    return
  fi
  [[ $here == "$configured" || $here == "$configured"/* ]] || return 1
  printf '%s\n' "$configured"
}

devenv_in_company() {
  devenv_company_root "${1:-}" >/dev/null
}

devenv_setup_company_path() {
  local resolved workspaces
  resolved=$(devenv_resolve_path "$1")
  workspaces=$(devenv_workspaces_root)
  if [[ $resolved == "$workspaces" ]]; then
    printf '%s\n' "$resolved"
    return 0
  fi
  devenv_legacy_company_root "$resolved" >/dev/null || return 1
  printf '%s\n' "$resolved"
}

devenv_valid_company_path() {
  local resolved
  resolved=$(devenv_resolve_path "$1")
  devenv_company_root "$resolved" >/dev/null || return 1
  printf '%s\n' "$resolved"
}
