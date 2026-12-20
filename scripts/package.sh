#!/usr/bin/env bash
set -euo pipefail
umask 022
cd "$(dirname "$0")/.."
version=$(cat VERSION)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
out=${1:?output directory required}
mkdir -p "$out"
out=$(cd "$out" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base="$tmp/pkg/usr/share/archdsp-devenv"
mkdir -p "$base" "$tmp/pkg/usr/bin" "$tmp/pkg/DEBIAN"
chmod 755 "$tmp/pkg"
git -c tar.umask=0022 archive "${2:-HEAD}" -- VERSION bin/devenv scripts/{setup,setup-editors,terminal,ubuntu-tools}.sh \
  devenv/{Brewfile,ubuntu.list,shell,git/common.gitconfig} editors .emacs .emacs.d |
  tar xf - -C "$base"
install -m755 "$base/bin/devenv" "$tmp/pkg/usr/bin/devenv"
tar_cmd=tar
if command -v gtar >/dev/null; then tar_cmd=gtar; fi
"$tar_cmd" --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --format=gnu \
  -C "$tmp/pkg/usr/share" -cf "$out/devenv-$version.tar" archdsp-devenv
cat > "$tmp/pkg/DEBIAN/control" <<EOF
Package: archdsp-devenv
Version: $version
Architecture: all
Maintainer: archdsp <archdsp@users.noreply.github.com>
Depends: bash, git
Description: Interactive terminal and editor setup for Ubuntu
EOF
dpkg-deb --root-owner-group --build "$tmp/pkg" "$out/archdsp-devenv_${version}_all.deb"
