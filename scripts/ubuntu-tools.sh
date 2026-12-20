#!/usr/bin/env bash
set -euo pipefail
ubuntu_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
packages=()
fallback=()
while read -r pkg; do
  if [[ $pkg == \?* ]]; then
    pkg=${pkg#?}
    if ! grep -Eq 'Candidate: [^ (]' <<< "$(LC_ALL=C apt-cache policy "$pkg")"; then
      case "$pkg" in
        du-dust) fallback+=(dust) ;;
        *) fallback+=("$pkg") ;;
      esac
      continue
    fi
  fi
  packages+=("$pkg")
done < "$ubuntu_root/devenv/ubuntu.list"
sudo apt-get install -y "${packages[@]}"
bash "$ubuntu_root/scripts/ubuntu-input.sh" byobu
if [[ ${XDG_CURRENT_DESKTOP:-} == *GNOME* && -z ${SSH_CONNECTION:-} && -t 0 ]]; then
  read -rp 'Caps Lock 끄기 + 오른쪽 Alt 한영 전환 설정? [y/N] ' choice || choice=n
  if [[ $choice == [yY] ]]; then
    sudo apt-get install -y ibus-hangul
    bash "$ubuntu_root/scripts/ubuntu-input.sh" hangul
  fi
fi
if [ "${#fallback[@]}" -gt 0 ]; then
  if command -v brew >/dev/null; then
    brew install "${fallback[@]}"
  else
    printf 'Optional tools unavailable via apt. With Linuxbrew: brew install %s\n' "${fallback[*]}" >&2
  fi
fi
