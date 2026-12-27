#!/usr/bin/env bash
# Only the home dotfiles repository, never a project under the current directory.
set -euo pipefail
umask 077
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
src=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
cd "$HOME"
[[ -d .git && ! -L .git ]] || exit 0
[[ $(git rev-parse --show-toplevel) == "$(pwd -P)" ]] || exit 0
[[ $(git rev-parse --absolute-git-dir) == "$(pwd -P)/.git" ]] || exit 0
state=.git/jisu-home
attrs=.git/info/attributes
[[ ! -L $state && ! -L .git/info && ! -L $attrs && ! -L .git/info/exclude ]] || exit 1
mkdir -p "$state" .git/info
chmod 700 "$state"

tracked() { git ls-files --error-unmatch -- "$1" >/dev/null 2>&1; }
append() {
  if ! grep -Fqx -- "$2" "$1" 2>/dev/null; then
    printf '\n%s\n' "$2" >> "$1"
  fi
}

# info/exclude has lower priority than explicit ! rules in a tracked .gitignore.
# A clean/smudge pair keeps the final local rules out of the public file.
rules=('# jisu: home-only exclusions' '/WIP.md' '/.agents/skills/' '/.config/devenv/git/' '/.gitconfig.local' '/.gitconfig' '/.claude/settings.json' '/.codex/config.toml')
for rule in "${rules[@]:1}"; do append .git/info/exclude "$rule"; done

# Replace saved settings only after a complete copy.
save_copy() {
  local tmp
  tmp=$(mktemp "$state/copy.XXXXXXXX")
  cp "$1" "$tmp"
  mv -f "$tmp" "$2"
}
save_copy "$src/home-filter.pl" "$state/filter.pl"
printf '%s\n' "${rules[@]}" > "$state/rules"
configured=no
for file in .gitignore .claude/settings.json .codex/config.toml .gitconfig; do
  [[ ! -L $file && ! -L ${file%%/*} ]] || continue
  current=$(git check-attr filter -- "$file")
  case ${current##*: } in
    unspecified|jisu-home) ;;
    *) continue ;; # Existing filters, including older jisu installations, take precedence.
  esac
  if ! tracked "$file" && [[ $file != .gitignore || ! -f $file ]]; then continue; fi
  if ! git diff --cached --quiet -- "$file"; then
    echo "이미 스테이징된 파일은 직접 확인하세요: $file" >&2
    continue
  fi
  if [[ $file != .gitignore && -f $file ]]; then
    save_copy "$file" "$state/${file##*/}"
  fi
  if [[ $configured != yes ]]; then
    for mode in clean smudge; do
      git config --local "filter.jisu-home.$mode" "perl .git/jisu-home/filter.pl $mode %f"
    done
    git config --local filter.jisu-home.required true
    configured=yes
  fi
  append "$attrs" "/$file filter=jisu-home"
  if [[ $file == .gitignore && -f $file ]] && ! grep -Fxq "${rules[0]}" "$file"; then
    cp -p "$file" "$state/ignore.before"
    printf '\n%s\n' "${rules[0]}" >> "$file"
    printf '%s\n' "${rules[@]:1}" >> "$file"
  fi
done
