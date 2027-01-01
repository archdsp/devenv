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
git -c tar.umask=0022 archive "${2:-HEAD}" -- VERSION bin/{jisu,jisu-status,devenv,jcat,jgit} scripts/lib/{mcp,origin,configure-cmux,configure-cursor,work-scope}.cjs scripts/{commands.tsv,home-local.sh,home-filter.pl,markdown.pl,help.sh,jisu.bash,_jisu,work-scope.sh,gh-scoped.sh,git-credential-scoped.sh} scripts/{mcp-menu,setup,setup-editors,terminal,squirtle,agent-rules,ubuntu-tools,ubuntu-input,manage,tools,deps,personal,setup-touchid,packages,gpg,gpg-github,gpg-import,github-ssh,github-ssh-sync,github-ssh-install,upgrade-user,starship,maintenance,log,env,graph-action,rebase,menu,notice}.sh \
  devenv/{Brewfile,ubuntu.list,versions.env,shell,cursor,git/common.gitconfig} editors .emacs .emacs.d |
  tar xf - -C "$base"
install -m755 "$base/bin/"{devenv,jisu,jisu-status,jcat,jgit} "$tmp/pkg/usr/bin/"
share="$tmp/pkg/usr/share"
mkdir -p "$share/man/man1" "$share/bash-completion/completions" "$share/zsh/vendor-completions"
bash "$base/scripts/help.sh" man > "$base/jisu.1"
cp "$base/jisu.1" "$share/man/man1/"
cp "$base/scripts/jisu.bash" "$share/bash-completion/completions/jisu"
ln -s jisu "$share/bash-completion/completions/jgit"
cp "$base/scripts/_jisu" "$share/zsh/vendor-completions/"
tar_cmd=tar
if command -v gtar >/dev/null; then tar_cmd=gtar; fi
"$tar_cmd" --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --format=gnu \
  -C "$tmp/pkg/usr/share" -cf "$out/devenv-$version.tar" archdsp-devenv
cat > "$tmp/pkg/DEBIAN/control" <<EOF
Package: jisu
Replaces: archdsp-devenv (<< 0.2.0)
Breaks: archdsp-devenv (<< 0.2.0)
Version: $version
Architecture: all
Maintainer: archdsp <archdsp@users.noreply.github.com>
Depends: bash, nodejs, git, bat, procps, fzf, curl, ca-certificates, gnupg, openssh-client, perl
Recommends: gh, wl-clipboard, xclip
Description: Interactive terminal and editor setup for Ubuntu
EOF
git show "${2:-HEAD}:scripts/postinst.sh" > "$tmp/pkg/DEBIAN/postinst"
chmod 755 "$tmp/pkg/DEBIAN/postinst"
dpkg-deb --root-owner-group --build "$tmp/pkg" "$out/jisu_${version}_all.deb"
mkdir -p "$tmp/transition/DEBIAN"
printf 'Package: archdsp-devenv\nVersion: %s\nArchitecture: all\nDepends: jisu (= %s)\nMaintainer: archdsp <archdsp@users.noreply.github.com>\nDescription: Transitional package for jisu\n' "$version" "$version" > "$tmp/transition/DEBIAN/control"
dpkg-deb --root-owner-group --build "$tmp/transition" "$out/archdsp-devenv_${version}_all.deb"
