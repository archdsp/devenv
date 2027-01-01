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

# Home remotes only: origin → Origin service, github → GitHub. Never add company remotes here.
remote_host() {
  case $1 in
    *origin.cursor.com*) printf 'origin\n' ;;
    *github.com*) printf 'github\n' ;;
    *) printf 'other\n' ;;
  esac
}
remote_repo() {
  local url=$1
  url=${url%.git}
  url=${url%/}
  printf '%s\n' "${url##*/}"
}
# $HOME is the Mac home devenv repo; its directory name is the user folder, not devenv.
repo_name=devenv
if git remote get-url origin >/dev/null 2>&1; then
  origin_url=$(git remote get-url origin)
  case $(remote_host "$origin_url") in
    origin) repo_name=$(remote_repo "$origin_url") ;;
    github)
      repo_name=$(remote_repo "$origin_url")
      if ! git remote get-url github >/dev/null 2>&1; then
        git remote rename origin github
      fi
      ;;
  esac
fi
if git remote get-url github >/dev/null 2>&1; then
  github_url=$(git remote get-url github)
  if [[ $(remote_host "$github_url") == github ]]; then
    repo_name=$(remote_repo "$github_url")
  fi
fi
if git remote get-url origin >/dev/null 2>&1 &&
   [[ $(remote_host "$(git remote get-url origin)") == origin ]]; then
  repo_name=$(remote_repo "$(git remote get-url origin)")
fi
[[ $repo_name =~ ^[A-Za-z0-9._-]+$ ]] || repo_name=devenv
if ! git remote get-url origin >/dev/null 2>&1; then
  git remote add origin "https://origin.cursor.com/dsparch/${repo_name}.git"
elif [[ $(remote_host "$(git remote get-url origin)") != origin ]]; then
  echo '홈 origin remote가 Origin URL이 아닙니다. 기존 값을 유지합니다.' >&2
fi
if ! git remote get-url github >/dev/null 2>&1; then
  git remote add github "https://github.com/archdsp/${repo_name}.git"
elif [[ $(remote_host "$(git remote get-url github)") != github ]]; then
  echo '홈 github remote가 GitHub URL이 아닙니다. 기존 값을 유지합니다.' >&2
fi
if git remote get-url cursor >/dev/null 2>&1; then
  echo '홈에 cursor remote가 있습니다. Origin remote 이름은 origin을 사용하세요.' >&2
fi
if command -v origin >/dev/null; then
  origin auth setup-git --local >/dev/null 2>&1 || echo 'Origin 로컬 Git helper를 확인하세요: origin auth setup-git --local' >&2
fi
