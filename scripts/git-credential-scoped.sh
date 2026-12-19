#!/usr/bin/env bash
# Git credential helper protocol. Never log secrets; do not fall back to another account.
set -euo pipefail
ACCOUNT=${1:?account required}
ACTION=${2:-get}
[ "$ACTION" = get ] || exit 0
PROTOCOL='' HOST=''
while IFS='=' read -r key value; do
  [ -n "$key" ] || break
  case "$key" in protocol) PROTOCOL=$value ;; host) HOST=$value ;; esac
done
[ "$PROTOCOL" = https ] && [ "$HOST" = github.com ] || exit 0
# Ignore an obsolete cached username; select only the account required by this config.
REAL_GH=$(cat "$HOME/.config/devenv/gh-path")
unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN
if ! TOKEN=$("$REAL_GH" auth token --hostname github.com --user "$ACCOUNT"); then
  printf 'quit=true\n\n'
  exit 0
fi
printf 'username=%s\npassword=%s\n\n' "$ACCOUNT" "$TOKEN"
