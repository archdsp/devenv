#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
bad=0
while IFS= read -r -d '' file; do
  name=${file##*/}
  if [[ ${name%.*} == *[abcdefghijklmnopqrstuvwxyz]* ]]; then
    printf '마크다운 파일명은 대문자로 작성하세요: %s\n' "$file" >&2
    bad=1
  fi
done < <(git ls-files -z -- '*.[mM][dD]')
git ls-files --error-unmatch README.md >/dev/null
while IFS= read -r -d '' file; do
  if git diff --cached --quiet -- "$file" || ! git diff --quiet -- "$file"; then
    printf '문서 갱신 후 전체를 검토하여 스테이징하세요: %s\n' "$file" >&2
    bad=1
  fi
done < <(git ls-files -z -- README.md docs/)
while IFS= read -r -d '' file; do
  printf '추적되지 않은 문서: %s\n' "$file" >&2
  bad=1
done < <(git ls-files -oz --exclude-standard -- docs/)
exit "$bad"
