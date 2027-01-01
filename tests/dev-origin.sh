#!/usr/bin/env bash
set -eu
cli="$PWD/scripts/lib/origin.cjs"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
export HOME="$PWD" PATH="$PWD:$PATH" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
unset JISU_ORIGIN_WORK_API_KEY JISU_GITHUB_WORK_TOKEN CURSOR_API_KEY CURSOR_AUTH_TOKEN
git init -q
git remote add github https://github.com/example/demo.git
printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$*" >> "$HOME/origin-calls"' \
'case "$1 $2" in
"repo view") echo "{\"mirrorStatus\":\"$MODE\",\"githubNodeId\":\"node\"}" ;;
"auth status") test -f "$HOME/origin-logged-in" || test "${ORIGIN_LOGGED_IN:-0}" = 1 ;;
"auth login") touch "$HOME/origin-logged-in" ;;
*) echo "origin $*" ;;
esac' > origin
printf '%s\n' '#!/bin/sh' 'test -z "$JISU_ORIGIN_PERSONAL_API_KEY" || exit 3
case "$1" in api) echo example/demo ;; *) echo "gh $*" ;; esac' > gh
chmod +x origin gh
export MODE=inbound JISU_ORIGIN_PERSONAL_API_KEY=dummy
node "$cli" git remote origin user/demo
node "$cli" git provider origin
test "$(git remote get-url origin)" = https://origin.cursor.com/user/demo.git
test "$(git remote get-url github)" = https://github.com/example/demo.git
test "$(node "$cli" origin pr list)" = "gh pr list -R example/demo"
export MODE=no-mirror
test "$(node "$cli" origin pr list)" = "origin pr list -R user/demo"
export MODE=unknown
if node "$cli" origin pr list; then exit 1; fi
if node "$cli" origin mirror sync main; then exit 1; fi
if node "$cli" origin mirror create example/demo; then exit 1; fi
: > "$HOME/origin-calls"
node "$cli" origin mirror create example/demo --confirm >/dev/null
grep -qx 'repo create-mirrored example/demo --github-repo example/demo' "$HOME/origin-calls"
mkdir -p "$HOME/Workspaces/Acme" "$HOME/Workspaces/MotifDrive" .config/devenv
printf '%s\n' "$HOME/Work" > .config/devenv/work-root
if (cd "$HOME/Workspaces/Acme" && node "$cli" origin repo list); then exit 1; fi
printf '%s\n' "$HOME/Workspaces/MotifDrive" > .config/devenv/work-root
(cd "$HOME/Workspaces/Acme" && node "$cli" origin repo list)
if (cd "$HOME/Workspaces/MotifDrive" && node "$cli" origin repo list); then exit 1; fi
unset JISU_ORIGIN_PERSONAL_API_KEY
: > "$HOME/origin-calls"
ORIGIN_LOGGED_IN=0 node "$cli" origin setup >/dev/null
grep -qx 'auth login --local' "$HOME/origin-calls"
grep -qx 'auth setup-git --local' "$HOME/origin-calls"
: > "$HOME/origin-calls"
ORIGIN_LOGGED_IN=1 node "$cli" origin setup >/dev/null
if grep -qx 'auth login --local' "$HOME/origin-calls"; then exit 1; fi
grep -qx 'auth setup-git --local' "$HOME/origin-calls"
