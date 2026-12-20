#!/usr/bin/env bash
set -euo pipefail

identity() {
  local ident
  if ident=$(git var "GIT_${1}_IDENT" 2>/dev/null); then
    printf '%s>\n' "${ident%>*}"
  else
    printf '미설정\n'
  fi
}

urls() {
  # Never print URL credentials, query strings, fragments or remote helper commands.
  git remote get-url "$@" 2>/dev/null | perl -ne '
    chomp;
    s/[?#].*//;
    if (m{^((?:https?|ssh|git|ftps?|file)://)}i) {
      s{^(\w+://)[^/]*@}{$1}i;
    } elsif (m{^[a-z][\w+.-]*(?:::|://)}i) {
      $_ = "[custom transport]";
    } else {
      s{^[^/]+@([^/:]+:)}{$1};
    }
    s/[[:cntrl:]]//g;
    print "$_\n";
  '
}

printf '작성자     %s\n커미터     %s\n' "$(identity AUTHOR)" "$(identity COMMITTER)"
if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo '저장소     Git 저장소 밖'
  exit 0
fi
root=$(git rev-parse --show-toplevel 2>/dev/null || git rev-parse --absolute-git-dir)
branch=$(git symbolic-ref --quiet --short HEAD || printf 'detached HEAD @ %s' "$(git rev-parse --short HEAD)")
upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || :)
printf '저장소     %s\n브랜치     %s\n추적       %s\n' "$root" "$branch" "${upstream:-없음}"
remotes=$(git remote)
if [[ -z $remotes ]]; then echo '원격       없음'; exit 0; fi
while IFS= read -r remote; do
  fetch=$(urls -- "$remote")
  push=$(urls --push --all -- "$remote")
  printf '원격       %s  %s\n' "$remote" "$fetch"
  if [[ $push != "$fetch" ]]; then printf '푸시       %s\n' "$push"; fi
done <<< "$remotes"
