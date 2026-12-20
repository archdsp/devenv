#!/usr/bin/env bash
# Privileged portion only. Password fallback remains available; no NOPASSWD sudoers.
set -euo pipefail
check_order() {
  local dir=$1
  awk -v localfile="$dir/sudo_local" '
    function rule(line, fields) {
      sub(/^[[:space:]]+/, "", line)
      split(line,fields,/[[:space:]]+/)
      if (fields[1] != "auth") return
      if (fields[2]=="sufficient" && fields[3]=="pam_tid.so") { ready=1; exit }
      if (fields[2]=="required" || fields[2]=="requisite") exit
    }
    $1=="auth" && $2=="include" && $3=="sudo_local" {
      while ((getline line < localfile)>0) rule(line)
      close(localfile)
      next
    }
    {rule($0)}
    END { exit !ready }
  ' "$dir/sudo"
}
if [[ ${1:-} == --check ]]; then check_order "${2:-/etc/pam.d}"; exit; fi
[ "$(uname -s)" = Darwin ] || exit 0
[ "$(id -u)" = 0 ] || { echo 'Run with sudo: bash scripts/setup-touchid.sh [pam_reattach.so]' >&2; exit 1; }
TARGET=/etc/pam.d/sudo_local
if ! awk '$1=="auth" && $2=="include" && $3=="sudo_local" {ok=1;exit}
  $1=="auth" && ($2=="required" || $2=="requisite") {exit}
  END{exit !ok}' /etc/pam.d/sudo; then
  echo '/etc/pam.d/sudo does not include sudo_local; refusing to modify sudo policy.' >&2
  exit 1
fi
if check_order /etc/pam.d; then echo 'Touch ID already configured'; exit 0; fi
if [[ -L $TARGET || ( -e $TARGET && ! -f $TARGET ) ]] ||
   { [[ -f $TARGET ]] && grep -Eq '^[[:space:]]*auth[[:space:]]' "$TARGET"; }; then
  echo "Review existing $TARGET policy manually; no changes made." >&2
  exit 1
fi
MODULE=${1:-}
if [ -n "$MODULE" ] && [ ! -f "$MODULE" ]; then echo 'pam_reattach module not found' >&2; exit 1; fi
TEMP=$(mktemp /etc/pam.d/sudo_local.devenv.XXXXXX)
trap 'rm -f "$TEMP"' EXIT
{
  echo '# Touch ID for local sudo; managed by devenv. Password fallback is preserved.'
  [ -z "$MODULE" ] || printf 'auth optional %s\n' "$MODULE"
  echo 'auth sufficient pam_tid.so'
  if [ -f "$TARGET" ]; then
    awk '!/^# Touch ID for local sudo; managed by devenv/ && !/^[[:space:]]*auth[[:space:]]+.*pam_(tid|reattach)\.so/' "$TARGET"
  fi
} > "$TEMP"
if [ -f "$TARGET" ] && cmp -s "$TARGET" "$TEMP"; then echo 'Touch ID already configured'; exit 0; fi
[ ! -f "$TARGET" ] || cp -p "$TARGET" "$TARGET.before-devenv-$(date +%Y%m%d-%H%M%S)"
chown root:wheel "$TEMP"
chmod 644 "$TEMP"
mv "$TEMP" "$TARGET"
echo 'Touch ID configured for local sudo. SSH sessions still use normal authentication.'
