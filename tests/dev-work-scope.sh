#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"
# shellcheck source=scripts/work-scope.sh
source "$root/scripts/work-scope.sh"
mkdir -p "$HOME/Workspaces/Acme/project" "$HOME/Workspaces/MotifDrive/repo" "$HOME/.config/devenv"
test "$(devenv_company_root "$HOME/Workspaces/Acme/project")" = "$(cd "$HOME/Workspaces/Acme" && pwd -P)"
devenv_in_company "$HOME/Workspaces/MotifDrive/repo"
! devenv_in_company "$HOME/Workspaces"
printf '%s\n' "$HOME/Workspaces/MotifDrive" > "$HOME/.config/devenv/work-root"
test "$(devenv_company_root "$HOME/Workspaces/MotifDrive/repo")" = "$(cd "$HOME/Workspaces/MotifDrive" && pwd -P)"
! devenv_in_company "$HOME/Workspaces/Acme/project"
# Padded work-root must match the JavaScript trim, not fall back to every company folder.
printf '  %s/Workspaces/MotifDrive  \n' "$HOME" > "$HOME/.config/devenv/work-root"
test "$(devenv_configured_work_root)" = "$(cd "$HOME/Workspaces/MotifDrive" && pwd -P)"
test "$(devenv_company_root "$HOME/Workspaces/MotifDrive/repo")" = "$(cd "$HOME/Workspaces/MotifDrive" && pwd -P)"
! devenv_in_company "$HOME/Workspaces/Acme/project"
devenv_setup_company_path "$HOME/Workspaces/Acme" >/dev/null
! devenv_setup_company_path "$HOME/Work" >/dev/null
node -e '
  const scope = require(process.argv[1])
  const home = process.argv[2]
  if (scope.companyRoot(home + "/Workspaces/Acme/project", home)) process.exit(1)
  if (!scope.companyRoot(home + "/Workspaces/MotifDrive/repo", home)) process.exit(1)
' "$root/scripts/lib/work-scope.cjs" "$HOME"
