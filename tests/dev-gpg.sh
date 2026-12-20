#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
export HOME="$tmp" GNUPGHOME="$tmp/keys"
mkdir -m 700 "$GNUPGHOME"
trap 'gpgconf --kill gpg-agent || :; rm -rf "$tmp"' EXIT
gpg() { command gpg --batch --pinentry-mode loopback --passphrase '' "$@"; }
pbcopy() { cat > "$HOME/copied"; }
export -f gpg pbcopy
run() { bash "$root/bin/jisu" gpg; }
printf 'cha suyeon\nuser@example.invalid\ny\ny\ny\n' | run
keys=$(gpg --with-colons --list-secret-keys)
awk -F: '
  $1=="sec" || $1=="ssb" {
    if ($12 !~ /s/ || $12 !~ /e/ || $12 !~ /a/ || ($1=="sec" && $12 !~ /c/)) bad=1
    n++
  }
  END {exit (bad || n!=2)}' <<< "$keys"
sub=$(awk -F: '$1=="fpr"{id=$10} END{print id}' <<< "$keys")
file="$HOME/.ssh/jisu-$sub.pub"
cmp "$HOME/copied" "$file"
gpg --export-ssh-key "$sub!" | awk '{print $1,$2}' | cmp - "$file"
printf '1\nn\n' | run
! cmp -s "$HOME/copied" "$file" || exit 1
echo keep > "$file"
if printf '2\nn\n' | run; then exit 1; fi
grep -qx keep "$file"
[[ ! -e $HOME/.ssh/config ]]
