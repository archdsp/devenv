#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"
cli=${1:-bin/devenv}
test "$("$cli" version)" = "jisu $(cat VERSION)"
"$cli" status
printf '0\n' | "$cli" --tui > "$tmp/dashboard"
grep -Fq '[x] git' "$tmp/dashboard"
grep -Eq 'Disk .*% .*GiB' "$tmp/dashboard"
grep -Eq 'RAM .*% .*GiB' "$tmp/dashboard"
printf 'n\n' | "$cli" dns
"$cli" doctor
if "$cli" invalid; then exit 1; fi
"$cli" apply
"$cli" check
id=$("$cli" backup)
echo changed > "$HOME/.config/devenv/prompt.sh"
if "$cli" check; then exit 1; fi
"$cli" restore "$id"
"$cli" check
