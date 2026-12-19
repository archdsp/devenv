#!/usr/bin/env bash
# Privileged portion only. Password fallback remains available; no NOPASSWD sudoers.
set -euo pipefail
[ "$(uname -s)" = Darwin ] || exit 0
[ "$(id -u)" = 0 ] || { echo 'Run with sudo: bash scripts/setup-touchid.sh [pam_reattach.so]' >&2; exit 1; }
TARGET=/etc/pam.d/sudo_local
if ! grep -Eq '^[^#]*include[[:space:]]+sudo_local' /etc/pam.d/sudo; then
  echo '/etc/pam.d/sudo does not include sudo_local; refusing to modify sudo policy.' >&2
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
