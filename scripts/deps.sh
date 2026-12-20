#!/usr/bin/env bash
set -euo pipefail
umask 077
dir="$HOME/.local/share/jisu"
mkdir -p "$dir"
os=$(uname -s)
if [[ $os == Darwin ]]; then scheduler=launchd; else scheduler=cron; fi
plist="$HOME/Library/LaunchAgents/io.github.jisu.deps.plist"
job="gui/$UID/io.github.jisu.deps"
case ${1:-configure} in
  off)
    if [[ $scheduler == launchd ]]; then
      launchctl bootout "$job" 2>/dev/null || :
      rm -f "$plist"
    else
      crontab -l > "$dir/current"
      sed '/# jisu-weekly$/d' "$dir/current" | crontab -
      rm -f "$dir/current"
    fi
    exit ;;
  configure)
    read -rp 'AI CLI (codex/claude/agent): ' ai
    case $ai in codex|claude|agent) command -v "$ai" ;; *) exit 2 ;; esac
    echo '매주 월요일 10시: 공개 npm 버전 변경을 AI에 전달하고 서명 후 GitHub 초안 PR을 요청합니다. AI 비용이 발생할 수 있습니다.'
    read -rp '등록할까요? [y/N] ' reply
    [[ $reply == [yY] ]] || exit 0
    command -v jisu >/dev/null
    command -v gh >/dev/null
    command -v npm >/dev/null
    printf '%s\n' "$ai" > "$dir/ai"
    paths=/usr/bin:/bin:/usr/sbin:/sbin
    for tool in "$ai" jisu gh npm node gpg git; do
      binary=$(type -P "$tool") || { echo "Missing $tool"; exit 1; }
      [[ $binary == /* ]] || exit 2
      paths="${binary%/*}:$paths"
    done
    printf '#!/bin/bash\nexport PATH=%q\nexec jisu deps run >> %q 2>&1\n' "$paths" "$dir/weekly.log" > "$dir/weekly"
    chmod 700 "$dir/weekly"
    if [[ $scheduler == launchd ]]; then
      mkdir -p "$HOME/Library/LaunchAgents"
      plutil -create xml1 "$plist"
      plutil -insert Label -string io.github.jisu.deps "$plist"
      plutil -insert Program -string "$dir/weekly" "$plist"
      plutil -insert StartCalendarInterval -json '{"Weekday":1,"Hour":10,"Minute":0}' "$plist"
      launchctl bootout "$job" 2>/dev/null || :
      launchctl bootstrap "gui/$UID" "$plist"
    else
      command -v crontab >/dev/null
      if ! LC_ALL=C crontab -l > "$dir/current" 2>"$dir/error"; then grep -q 'no crontab' "$dir/error" || exit 1; fi
      # shellcheck disable=SC2016
      { sed '/# jisu-weekly$/d' "$dir/current"; echo '0 10 * * 1 "$HOME/.local/share/jisu/weekly" # jisu-weekly'; } | crontab -
      rm -f "$dir/current"
    fi
    exit ;;
  run) ai=$(cat "$dir/ai") ;;
  *) exit 2 ;;
esac
repo=archdsp/devenv
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
user=$(gh api user --jq .login)
branch=codex/jisu-deps
if [[ -n $(gh pr list -R "$repo" --head "$branch" --json number --jq '.[].number') ]]; then exit 0; fi
git clone -q --depth 1 --branch main "https://github.com/$repo.git" source
cd source/editors/node
node -e 'for(const k of Object.keys(require("./package.json").dependencies)) console.log(k)' > "$tmp/packages"
while read -r pkg; do
  [[ $pkg =~ ^(@[a-z0-9-]+/)?[a-z0-9-]+$ ]] || exit 2
  npm install --ignore-scripts --no-audit --no-fund --package-lock-only --save-exact "$pkg@latest"
done < "$tmp/packages"
git diff --quiet -- package.json && exit 0
git diff --check
git diff -- package.json > "$tmp/changes"
cd "$tmp"
prompt="Review this public npm update in Korean. Give risks and tests only. No commands or file editing. $(cat changes)"
case $ai in
  codex) codex exec --skip-git-repo-check --sandbox read-only -o review "$prompt" ;;
  claude) claude -p --tools '' "$prompt" > review ;;
  agent) agent --mode ask -p "$prompt" > review ;;
  *) exit 2 ;;
esac
test -s review
cd source
git switch -c "$branch"
summary=$(node -e 'console.log(Object.entries(require("./editors/node/package.json").dependencies).map(([k,v])=>k+"@"+v).join(", "))')
while IFS= read -r -d '' doc; do
  [[ $doc == *.md ]] || exit 2
  printf '\n- Editor dependency review: %s\n' "$summary" >> "$doc"
  git add -- "$doc"
done < <(git ls-files -z -- README.md docs/)
git add editors/node/package{,-lock}.json
bash scripts/check-docs.sh
git commit -S -m 'Chore : 편집기 언어 도구 의존성 업데이트' -m '## Description
공개 npm 최신 버전으로 패키지와 잠금 파일을 갱신한다.

## How to test
설치 스크립트 비활성화 상태에서 잠금 파일 생성과 git diff --check 통과.'
if [[ $user != archdsp ]]; then gh repo fork "$repo" --clone=false --remote=false; fi
git push "https://github.com/$user/devenv.git" "HEAD:refs/heads/$branch"
gh pr create --draft --repo "$repo" --base main --head "$user:$branch" --title 'Chore : 편집기 도구 업데이트' --body-file "$tmp/review"
