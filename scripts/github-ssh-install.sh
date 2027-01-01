#!/usr/bin/env bash
# Put the GitHub SSH helper on PATH so existing shells do not need the function.
set -euo pipefail
mkdir -p "$HOME/.local/bin"
wrapper="$HOME/.local/bin/ssh"
if [[ -e $wrapper || -L $wrapper ]]; then
  if [[ -f $wrapper && ! -L $wrapper ]] && grep -Fq 'github-ssh.sh' "$wrapper"; then
    :
  else
    echo "기존 $wrapper 을 보존합니다." >&2
    exit 0
  fi
fi
cat >"$wrapper" <<'EOF'
#!/usr/bin/env bash
if [ -x "$HOME/.config/devenv/github-ssh.sh" ]; then
  exec "$HOME/.config/devenv/github-ssh.sh" "$@"
fi
exec /usr/bin/ssh "$@"
EOF
chmod 755 "$wrapper"
