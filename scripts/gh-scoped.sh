#!/usr/bin/env bash
# Use the matching stored gh account without changing gh's global active account.
set -euo pipefail
REAL_GH=$(cat "$HOME/.config/devenv/gh-path")
profile=personal
HERE=$(pwd -P)
work="$HOME/Workspaces"
if [ -d "$HOME" ]; then work="$(cd "$HOME" && pwd -P)/Workspaces"; fi
case "$HERE/" in
  "$work/"?*)
    company=${HERE#"$work"/}
    company=${company%%/*}
    case "$company" in
      ''|.*|*/*) ;;
      *) profile=work ;;
    esac ;;
esac
ACCOUNT=$(git config -f "$HOME/.config/devenv/git/$profile.gitconfig" credential.https://github.com.username)
# Auth management must access the real multi-account keyring, not a token override.
case "${1:-}" in auth|completion|version|--version|--help|help) exec "$REAL_GH" "$@" ;; esac
unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN
if ! GH_TOKEN=$("$REAL_GH" auth token --hostname github.com --user "$ACCOUNT"); then
  echo "Login required for $ACCOUNT: gh auth login --hostname github.com" >&2
  exit 1
fi
export GH_TOKEN
exec "$REAL_GH" "$@"
