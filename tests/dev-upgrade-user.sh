#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"
prefix="$HOME/.local"
share="$prefix/share/archdsp-devenv"
mkdir -p "$share/bin" "$prefix/bin" "$tmp/release" "$tmp/mock"
printf '0.0.1\n' >"$share/VERSION"
printf '#!/bin/sh\necho old\n' >"$share/bin/devenv"
chmod 755 "$share/bin/devenv"

pkg="$tmp/pkg/archdsp-devenv"
mkdir -p "$pkg/bin"
printf '0.0.2\n' >"$pkg/VERSION"
for exe in devenv jisu jisu-status jcat jgit; do
  printf '#!/bin/sh\necho %s\n' "$exe" >"$pkg/bin/$exe"
  chmod 755 "$pkg/bin/$exe"
done
tar -C "$tmp/pkg" -cf "$tmp/release/devenv-0.0.2.tar" archdsp-devenv
(
  cd "$tmp/release"
  if command -v sha256sum >/dev/null; then
    sha256sum devenv-0.0.2.tar >SHA256SUMS
  else shasum -a 256 devenv-0.0.2.tar >SHA256SUMS; fi
)
printf 'test-key\n' >"$tmp/release/devenv.gpg"
printf 'test-sig\n' >"$tmp/release/SHA256SUMS.asc"

cat >"$tmp/mock/curl" <<'EOF'
#!/usr/bin/env bash
out=''
url=''
while [[ $# -gt 0 ]]; do
  case $1 in
    -o) out=$2; shift 2 ;;
    -*) shift ;;
    *) url=$1; shift ;;
  esac
done
cp "${url#file://}" "$out"
EOF
cat >"$tmp/mock/gpg" <<'EOF'
#!/usr/bin/env bash
case " $* " in
  *' --show-keys '*) echo 'fpr:::::::::9180AF15A882E5EE17C45FCEA2793D5BB23BF1AD:' ;;
  *) exit 0 ;;
esac
EOF
chmod 755 "$tmp/mock/curl" "$tmp/mock/gpg"
export PATH="$tmp/mock:$PATH"
export JISU_RELEASE_URL="file://$tmp/release"
bash "$root/scripts/upgrade-user.sh"
test "$(cat "$share/VERSION")" = 0.0.2
test "$("$prefix/bin/jisu")" = jisu

# Already current: no rewrite needed.
already=$(bash "$root/scripts/upgrade-user.sh")
grep -qx 'jisu 0.0.2' <<<"$already"

# Source checkouts must keep refusing upgrade.
if "$root/bin/devenv" upgrade >"$tmp/out" 2>"$tmp/err"; then
  echo 'source checkout upgrade should fail' >&2
  exit 1
fi
grep -q 'Source checkout: manage with Git.' "$tmp/out" "$tmp/err"

# A user-local CLI must not treat ~/.local as a source checkout.
install -m 755 "$root/bin/devenv" "$prefix/bin/devenv"
mkdir -p "$share/scripts"
cp "$root/scripts/upgrade-user.sh" "$share/scripts/upgrade-user.sh"
# Force an older VERSION so upgrade runs again.
printf '0.0.1\n' >"$share/VERSION"
out=$("$prefix/bin/devenv" upgrade)
grep -qx 'jisu 0.0.2' <<<"$out"
test "$(cat "$share/VERSION")" = 0.0.2
