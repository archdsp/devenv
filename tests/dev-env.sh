#!/usr/bin/env bash
set -euo pipefail
cli="$PWD/bin/jisu"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp GIT_CONFIG_NOSYSTEM=1 GIT_CEILING_DIRECTORIES="$tmp"
git init -q "$tmp/project"
mkdir "$tmp/project/sub"
cd "$tmp/project/sub"
git config user.name Example
git config user.email user@example.org
git remote add origin 'https://user:secret@example.org/team/app.git?secret'
git remote set-url --push origin 'git@example.net:team/app.git'
git remote add custom 'ext::secret %S user@host:secret'
out=$(GIT_AUTHOR_EMAIL=author@example.org "$cli" env)
[[ $out != *secret* && $out == *author@example.org* && $out == *user@example.org* ]]
[[ $out == *https://example.org/team/app.git* && $out == *example.net:team/app.git* ]]
