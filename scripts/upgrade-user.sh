#!/usr/bin/env bash
# Upgrade a user-local jisu install under ~/.local without sudo.
set -euo pipefail
umask 077
prefix=${JISU_PREFIX:-$HOME/.local}
share="$prefix/share/archdsp-devenv"
url=${JISU_RELEASE_URL:-https://github.com/archdsp/devenv/releases/latest/download}
[[ -f $share/VERSION ]] || {
  echo '사용자 설치본을 찾지 못했습니다.' >&2
  exit 1
}
command -v curl >/dev/null || {
  echo 'curl이 필요합니다.' >&2
  exit 1
}
command -v gpg >/dev/null || {
  echo 'gpg가 필요합니다.' >&2
  exit 1
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 3 "$url/devenv.gpg" -o "$tmp/devenv.gpg"
curl -fsSL --retry 3 "$url/SHA256SUMS" -o "$tmp/SHA256SUMS"
curl -fsSL --retry 3 "$url/SHA256SUMS.asc" -o "$tmp/SHA256SUMS.asc"
test "$(gpg --show-keys --with-colons "$tmp/devenv.gpg" | awk -F: '$1=="fpr"{print $10}')" = 9180AF15A882E5EE17C45FCEA2793D5BB23BF1AD
GNUPGHOME="$tmp/gnupg"
mkdir -m 700 "$GNUPGHOME"
export GNUPGHOME
gpg --batch --import "$tmp/devenv.gpg" >/dev/null
gpg --batch --verify "$tmp/SHA256SUMS.asc" "$tmp/SHA256SUMS" >/dev/null

tar_name=$(awk '$2 ~ /^devenv-[0-9]+\.[0-9]+\.[0-9]+\.tar$/ {print $2; exit}' "$tmp/SHA256SUMS")
[[ $tar_name =~ ^devenv-[0-9]+\.[0-9]+\.[0-9]+\.tar$ ]] || {
  echo '릴리스 tar 이름을 확인하지 못했습니다.' >&2
  exit 1
}
latest=${tar_name#devenv-}
latest=${latest%.tar}
current=$(cat "$share/VERSION")
if [[ $current == "$latest" ]]; then
  echo "jisu $current"
  exit 0
fi

curl -fsSL --retry 3 "$url/$tar_name" -o "$tmp/$tar_name"
(
  cd "$tmp"
  if command -v sha256sum >/dev/null; then
    grep -F "  $tar_name" SHA256SUMS | sha256sum -c -
  else
    grep -F "  $tar_name" SHA256SUMS | shasum -a 256 -c -
  fi
)
mkdir -p "$tmp/extract" "$prefix/bin" "$prefix/share"
tar xf "$tmp/$tar_name" -C "$tmp/extract"
[[ -f $tmp/extract/archdsp-devenv/VERSION ]] || {
  echo '받은 패키지에서 VERSION을 찾지 못했습니다.' >&2
  exit 1
}
test "$(cat "$tmp/extract/archdsp-devenv/VERSION")" = "$latest"

backup="$prefix/share/archdsp-devenv.bak.$$"
mv "$share" "$backup"
mv "$tmp/extract/archdsp-devenv" "$share"
rm -rf "$backup"
for exe in devenv jisu jisu-status jcat jgit; do
  install -m 755 "$share/bin/$exe" "$prefix/bin/$exe"
done
echo "jisu $latest"
