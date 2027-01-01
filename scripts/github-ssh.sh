#!/usr/bin/env bash
# Use the company GPG authentication key for GitHub SSH inside the work root.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
ssh_bin=${JISU_SSH_BIN:-/usr/bin/ssh}
scope=''
if [[ -r $HOME/.config/devenv/work-scope.sh ]]; then
  scope=$HOME/.config/devenv/work-scope.sh
elif [[ -r $here/work-scope.sh ]]; then
  scope=$here/work-scope.sh
fi

github=0
forced=0
prev=''
for arg in "$@"; do
  case $prev in
  -i) forced=1 ;;
  -o)
    case $arg in
    IdentityFile=* | IdentitiesOnly=*) forced=1 ;;
    esac
    ;;
  esac
  case $arg in
  -i?* | -oIdentityFile=* | -oIdentitiesOnly=*) forced=1 ;;
  esac
  case $arg in
  github.com | git@github.com | gist.github.com | git@gist.github.com | ssh.github.com | git@ssh.github.com)
    github=1
    ;;
  *@github.com | *@gist.github.com | *@ssh.github.com) github=1 ;;
  esac
  prev=$arg
done

if [[ $github == 1 && $forced == 0 && -n $scope ]]; then
  # shellcheck source=scripts/work-scope.sh
  source "$scope"
  pub=$HOME/.config/devenv/ssh/personal.pub
  if devenv_in_company; then
    pub=$HOME/.config/devenv/ssh/work.pub
  fi
  if [[ -r $pub ]]; then
    exec "$ssh_bin" -o IdentitiesOnly=yes -o IdentityFile="$pub" "$@"
  fi
fi
exec "$ssh_bin" "$@"
