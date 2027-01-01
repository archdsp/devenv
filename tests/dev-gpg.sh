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
run() { bash "$root/bin/jisu" gpg "$@"; }
printf 'cha suyeon\nuser@example.invalid\ny\nn\n' | run
mkdir -p "$HOME/Workspaces/Acme"
(
  cd "$HOME/Workspaces/Acme"
  printf '1\ny\ny\nn\nn\n' | run
)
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
(
  cd "$HOME/Workspaces/Acme"
  printf '1\ny\nn\nn\nn\n' | run
)
expire=$(gpg --with-colons --list-keys "$sub" | awk -F: '$1=="sub" {print $7; exit}')
[[ -z $expire ]]
# A later extra subkey must not be renewed just because it is last.
primary=$(gpg --with-colons --list-secret-keys | awk -F: '$1=="fpr"{print $10; exit}')
gpg --quick-add-key "$primary" rsa3072 sign,encr,auth 2y >/dev/null
extra=$(gpg --with-colons --list-secret-keys | awk -F: '$1=="fpr"{id=$10} END{print id}')
[[ $extra != "$sub" ]]
mkdir -p "$HOME/.config/devenv/git"
git config -f "$HOME/.config/devenv/git/work.gitconfig" user.signingkey "$sub"
(
  cd "$HOME/Workspaces/Acme"
  printf '1\ny\nn\nn\nn\n' | run
)
expire=missing
extra_expire=missing
want= exp=
while IFS=: read -r kind _ _ _ _ _ exp_field _ _ fpr _; do
  case $kind in
    sub) exp=$exp_field ;;
    fpr)
      [[ $fpr == "$sub" ]] && expire=$exp
      [[ $fpr == "$extra" ]] && extra_expire=$exp
      ;;
  esac
done < <(gpg --with-colons --list-keys)
[[ -z $expire ]]
[[ -n $extra_expire && $extra_expire != missing ]]
printf '1\nn\n' | run
! cmp -s "$HOME/copied" "$file" || exit 1
run list | grep 'user@example.invalid'
printf '1\nCorrect Name\nnew@example.invalid\ny\n' | run edit
run list | grep 'new@example.invalid'
(
  cd "$HOME/Workspaces/Acme"
  printf '1\nn\nn\ny\nWork User\nwork@example.invalid\ny\nn\n' | run
)
run list | grep 'work@example.invalid'
gh() {
  case "$1 $2" in
    'auth status') printf 'personal\nwork\n' ;;
    'auth token') [[ $6 == work ]] || return 1; echo fake ;;
    'api --hostname')
      [[ $GH_TOKEN == fake ]] || return 1
      shift 3
      case "$1" in
        user) echo "${MOCK_LOGIN:-work}" ;;
        -X) [[ $2 == DELETE ]] || return 1; echo "$3" >> "$HOME/deletes" ;;
        --paginate)
          if [[ $4 == *'@tsv'* ]]; then
            if [[ $2 == user/gpg_keys ]]; then awk '{print "41\t"$0}' "$HOME/gpg_ids"
            else awk '{print (41+NR)"\t"$0}' "$HOME/ssh_keys"; fi
            return
          fi
          if [[ $2 == user/gpg_keys ]]; then cat "$HOME/gpg_ids"; else cat "$HOME/ssh_keys"; fi ;;
        user/gpg_keys) [[ $3 == 'armored_public_key=-----BEGIN PGP PUBLIC KEY BLOCK-----'* ]] || return 1
          echo GPG >> "$HOME/posts"
          command gpg --with-colons --list-keys | awk -F: '$1=="pub" {print $5}' > "$HOME/gpg_ids" ;;
        user/keys) [[ ${MOCK_FAIL:-0} == 0 ]] || return 1; echo SSH >> "$HOME/posts"; echo "${3#key=} comment" >> "$HOME/ssh_keys" ;;
        *) return 1 ;;
      esac ;;
    *) return 1 ;;
  esac
}
export -f gh
touch "$HOME/gpg_ids" "$HOME/ssh_keys"
if printf '2\ny\n2\n' | MOCK_LOGIN=personal run; then exit 1; fi
printf '2\ny\n2\ny\ny\nn\n' | run
[[ ! -f $HOME/posts ]]
printf '2\ny\n2\ny\ny\ny\n' | run
printf '2\ny\n2\ny\ny\ny\n' | run
[[ $(cat "$HOME/posts") == $'GPG\nSSH' ]]
printf '2\n1\n1\n3\ny\nn\n' | run github
printf '2\n2\n1\n3\nn\n' | run github
printf '2\n1\n1\n2\n2\n' | run github
if printf '2\n1\n1\n2\n1\ny\ny\ny\n' | MOCK_FAIL=1 run github; then exit 1; fi
[[ ! -e $HOME/deletes ]]
printf '2\n1\n1\n2\n1\ny\ny\ny\n' | run github
grep -qx user/keys/42 "$HOME/deletes"
printf '2\n2\n1\n3\ny\ny\n' | run github
grep -qx user/gpg_keys/41 "$HOME/deletes"
echo keep > "$file"
if printf '2\nn\n' | run; then exit 1; fi
grep -qx keep "$file"
[[ ! -e $HOME/.ssh/config ]]
