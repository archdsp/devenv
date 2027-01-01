#!/usr/bin/env bash
set -euo pipefail
umask 077
root=$(cd "$(dirname "$0")/.." && pwd)
dest="$HOME/.config/devenv"
state="$HOME/.local/share/devenv/terminal"
files=(prompt.sh cpu.zsh interactive.sh github-ssh.sh work-scope.sh starship.toml atuin/config.toml git/common.gitconfig git/pager.gitconfig)
mkdir -p "$state" "$dest/atuin" "$dest/git" "$HOME/.cache/devenv"
backup() {
  local dir file
  dir=$(mktemp -d "$state/backup.XXXXXXXX")
  mkdir "$dir/git" "$dir/atuin"
  for file in "${files[@]}"; do
    if [ -f "$dest/$file" ]; then cp -p "$dest/$file" "$dir/$file"; fi
  done
  touch "$dir/complete"
  echo "${dir##*/}"
}
case ${1:-check} in
  backup)
    if [[ $# == 1 ]]; then backup; exit; fi
    [[ $# == 3 && -n $3 ]] || { echo 'jisu backup [--dir PATH | --repo OWNER/NAME]'; exit 2; }
    case $2 in
      --dir)
        mkdir -p -- "$3"
        state=$(cd -- "$3" && pwd -P)
        id=$(backup)
        printf '%s/%s\n' "$state" "$id" ;;
      --repo)
        repo=$3
        [[ $repo =~ ^[a-zA-Z0-9_-]+/[a-zA-Z0-9_.-]+$ && ${repo#*/} != .* ]] || exit 2
        private_repo() {
          local login owner
          login=$(gh api --hostname github.com user --jq .login) || return 1
          owner=$(gh api --hostname github.com "repos/$repo" --jq \
            'select(.visibility=="private" and .private and .permissions.push) | .owner.login') || return 1
          [[ -n $login && $owner == "$login" && $login == "${repo%/*}" ]]
        }
        private_repo || { echo '본인 소유의 쓰기 가능한 비공개 GitHub 저장소만 허용합니다.'; exit 1; }
        id=$(backup)
        echo "로컬 백업: $id"
        echo "github.com/$repo → jisu/$id.tar.gpg (기본 브랜치)"
        read -rp '공통 셸·Git 설정을 암호화해 업로드할까요? [y/N] ' answer
        [[ $answer == [yY] ]] || exit 0
        if [[ -t 0 ]]; then GPG_TTY=$(tty); export GPG_TTY; fi
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        COPYFILE_DISABLE=1 tar -C "$state" -cf - "$id" |
          gpg --no-symkey-cache --symmetric --output "$tmp/archive.gpg"
        [[ -s $tmp/archive.gpg ]] || exit 1
        private_repo || exit 1
        {
          printf '{"message":"Backup jisu %s","content":"' "$id"
          base64 < "$tmp/archive.gpg" | tr -d '\r\n'
          printf '"}'
        } | gh api --hostname github.com -X PUT "repos/$repo/contents/jisu/$id.tar.gpg" --input - --silent
        echo "업로드 완료: $repo/jisu/$id.tar.gpg" ;;
      *) echo 'jisu backup [--dir PATH | --repo OWNER/NAME]'; exit 2 ;;
    esac ;;
  refresh)
    shift
    backup
    for file in "$@"; do
      case $file in interactive.sh|starship.toml|prompt.sh|cpu.zsh) ;; *) exit 2 ;; esac
      [[ -f $dest/$file && ! -L $dest/$file ]] || continue
      cp "$root/devenv/shell/$file" "$dest/$file"
    done ;;
  apply|refresh-shell)
    backup
    agent_dir="${GNUPGHOME:-$HOME/.gnupg}"
    agent_conf="$agent_dir/gpg-agent.conf"
    if command -v gpgconf >/dev/null && [[ ! -L $agent_conf ]] &&
       [[ ! -e $agent_conf || ( -f $agent_conf && -r $agent_conf && -w $agent_conf ) ]] &&
       ! grep -Eq '^[[:space:]]*(enable|disable)-ssh-support([[:space:]]|$)' "$agent_conf" 2>/dev/null; then
      mkdir -p "$agent_dir"
      printf '\nenable-ssh-support\n' >> "$agent_conf"
      gpgconf --reload gpg-agent || echo 'SSH 지원을 위해 gpg-agent를 다시 시작하세요.' >&2
    fi
    if [[ $1 == refresh-shell ]]; then
      cp "$root/devenv/shell/interactive.sh" "$dest/"
      cp "$root/scripts/github-ssh.sh" "$root/scripts/work-scope.sh" "$dest/"
      chmod 755 "$dest/github-ssh.sh"
      bash "$root/scripts/github-ssh-sync.sh" >&2 || :
      bash "$root/scripts/github-ssh-install.sh" >&2 || :
      exit 0
    fi
    bash "$root/scripts/home-local.sh" >&2
    node "$root/scripts/lib/configure-cmux.cjs" >&2
    node "$root/scripts/lib/configure-cursor.cjs" >&2
    bash "$root/scripts/agent-rules.sh" >&2
    cp "$root"/devenv/shell/{prompt.sh,cpu.zsh,starship.toml,interactive.sh} "$dest/"
    cp "$root/scripts/github-ssh.sh" "$root/scripts/work-scope.sh" "$dest/"
    chmod 755 "$dest/github-ssh.sh"
    bash "$root/scripts/github-ssh-sync.sh" >&2 || echo 'GitHub SSH 키 전환을 준비하지 못했습니다.' >&2
    bash "$root/scripts/github-ssh-install.sh" >&2 || echo 'GitHub SSH 경로 전환을 설치하지 못했습니다.' >&2
    bash "$root/scripts/starship.sh" >&2 || echo 'Starship을 설치하지 못했습니다. 셸을 다시 열기 전에 설치를 확인하세요.' >&2
    cp "$root/devenv/shell/atuin.toml" "$dest/atuin/config.toml"
    cp "$root/devenv/git/common.gitconfig" "$dest/git/"
    if command -v delta >/dev/null 2>&1; then
      git config -f "$dest/git/pager.gitconfig" core.pager delta
    elif [ -f "$dest/git/pager.gitconfig" ]; then
      git config -f "$dest/git/pager.gitconfig" --unset-all core.pager '^delta$' || [ "$?" = 5 ]
    fi
    ;;
  restore)
    [[ ${2:-} =~ ^backup\.[a-zA-Z0-9]+$ && -f "$state/$2/complete" ]] || exit 2
    backup
    for file in "${files[@]}"; do
      if [ -f "$state/$2/$file" ]; then
        cp -p "$state/$2/$file" "$dest/$file"
      else
        rm -f "$dest/$file"
      fi
    done
    ;;
  check)
    for file in prompt.sh cpu.zsh starship.toml interactive.sh; do
      cmp "$root/devenv/shell/$file" "$dest/$file"
    done
    cmp "$root/scripts/github-ssh.sh" "$dest/github-ssh.sh"
    cmp "$root/scripts/work-scope.sh" "$dest/work-scope.sh"
    cmp "$root/devenv/shell/atuin.toml" "$dest/atuin/config.toml"
    cmp "$root/devenv/git/common.gitconfig" "$dest/git/common.gitconfig"
    git config -f "$dest/git/common.gitconfig" --list >/dev/null
    if command -v delta >/dev/null 2>&1; then
      test "$(git config -f "$dest/git/pager.gitconfig" core.pager)" = delta
    fi
    ;;
  *) echo "Usage: $0 apply|backup|restore BACKUP_ID|check" >&2; exit 2 ;;
esac
