#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'gpgconf --kill gpg-agent || :; rm -rf "$tmp"' EXIT
export HOME="$tmp/home" GNUPGHOME="$tmp/keys"
mkdir -p "$HOME" "$GNUPGHOME"
chmod 700 "$GNUPGHOME"
gpg() { command gpg --batch --pinentry-mode loopback --passphrase '' "$@"; }
export -f gpg

gpg --quick-generate-key 'Import User <import@example.invalid>' rsa3072 cert,sign,encr,auth 1d >/dev/null
fpr=$(gpg --with-colons --list-secret-keys | awk -F: '$1=="fpr"{print $10; exit}')
grip=$(gpg --with-colons --with-keygrip --list-keys "$fpr" | awk -F: '
  $1=="pub" || $1=="sub" {auth=($12 ~ /a/); next}
  $1=="grp" && auth {print $10; exit}
')
gpg --armor --export-secret-keys "$fpr" > "$tmp/personal.asc"
# A second key stands in for the company download.
gpg --quick-generate-key 'Work User <work@example.invalid>' rsa3072 cert,sign,encr,auth 1d >/dev/null
work=$(gpg --with-colons --list-secret-keys | awk -F: '$1=="fpr"{id=$10} END{print id}')
[[ $work != "$fpr" ]]
gpg --armor --export-secret-keys "$work" > "$tmp/company.asc"

# Import into a fresh keyring from the downloaded files.
export HOME="$tmp/fresh" GNUPGHOME="$tmp/fresh-keys"
mkdir -p "$HOME/.config/devenv/git" "$GNUPGHOME"
chmod 700 "$GNUPGHOME"
imported=$(bash "$root/scripts/gpg-import.sh" "$tmp/personal.asc")
[[ $imported == "$fpr" ]]
gpg --list-secret-keys "$fpr" >/dev/null
grep -qx "$grip" "$GNUPGHOME/sshcontrol"
grep -q 'BEGIN PGP' <<< "$imported" && exit 1

# Public-only files are rejected for signing setup.
gpg --armor --export "$fpr" > "$tmp/public.asc"
export GNUPGHOME="$tmp/public-keys"
mkdir -m 700 "$GNUPGHOME"
if bash "$root/scripts/gpg-import.sh" "$tmp/public.asc" >/dev/null 2>"$tmp/public.err"; then
  echo 'public-only import should fail' >&2
  exit 1
fi
grep -q '비밀 키' "$tmp/public.err"

# Setup accepts the downloaded file paths and enables signing.
export HOME="$tmp/setup" GNUPGHOME="$tmp/setup-keys"
mkdir -p "$HOME/Workspaces/Acme" "$GNUPGHOME"
chmod 700 "$GNUPGHOME"
git init -q "$HOME/Workspaces/Acme/project"
(
  cd "$HOME/Workspaces/Acme"
  printf '3\n2\nImport User\nimport@example.invalid\n%s\n1\n2\n-\ny\n\nWork User\nwork@example.invalid\nwork\n%s\nn\ny\n' \
    "$tmp/personal.asc" "$tmp/company.asc" |
    bash "$root/scripts/setup.sh" --full >/dev/null
)
test "$(git config --global --includes user.signingkey)" = "$fpr"
test "$(git config --global --includes commit.gpgsign)" = true
test "$(git -C "$HOME/Workspaces/Acme/project" config user.signingkey)" = "$work"
test "$(git -C "$HOME/Workspaces/Acme/project" config commit.gpgsign)" = true
gpg --list-secret-keys "$fpr" >/dev/null
gpg --list-secret-keys "$work" >/dev/null
