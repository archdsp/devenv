#!/usr/bin/env bash
set -eu
cli="$PWD/scripts/lib/origin.cjs"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
export HOME="$PWD" PATH="$PWD:$PATH" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
unset JISU_ORIGIN_WORK_API_KEY JISU_GITHUB_WORK_TOKEN
git init -q
git remote add origin https://github.com/example/demo.git
printf '%s\n' '#!/bin/sh' 'case "$1 $2" in
"repo view") echo "{\"mirrorStatus\":\"$MODE\",\"githubNodeId\":\"node\"}" ;;
*) echo "origin $*" ;;
esac' > origin
printf '%s\n' '#!/bin/sh' 'test -z "$JISU_ORIGIN_PERSONAL_API_KEY" || exit 3
case "$1" in api) echo example/demo ;; *) echo "gh $*" ;; esac' > gh
chmod +x origin gh
export MODE=inbound JISU_ORIGIN_PERSONAL_API_KEY=dummy
node "$cli" git remote origin user/demo
node "$cli" git provider origin
test "$(git remote get-url origin)" = https://github.com/example/demo.git
test "$(node "$cli" origin pr list)" = "gh pr list -R example/demo"
export MODE=no-mirror
test "$(node "$cli" origin pr list)" = "origin pr list -R user/demo"
export MODE=unknown
if node "$cli" origin pr list; then exit 1; fi
if node "$cli" origin mirror sync main; then exit 1; fi
mkdir -p .config/devenv
pwd -P > .config/devenv/work-root
if node "$cli" origin repo list; then exit 1; fi
