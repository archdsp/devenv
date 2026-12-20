#!/usr/bin/env bash
set -euo pipefail
umask 077
src=$HOME/AGENTS.md
[[ -f $src && -s $src ]] || exit 0
state=$HOME/.local/share/devenv/agent-rules
mkdir -p "$state"
save=$(mktemp -d "$state/backup.XXXXXXXX")
tmp=
trap 'if [[ -n $tmp ]]; then rm -f "$tmp"; fi' EXIT
sync_rule() {
  local file=$1 name=$2
  mkdir -p "$(dirname "$file")"
  if [[ -L $file || ( -e $file && ! -f $file ) || $src -ef $file ]]; then
    echo "건너뜀: $file"; return
  fi
  tmp=$(mktemp "$file.XXXXXXXX")
  if [[ -f $file ]]; then
    if [[ $name == cursor && $(head -1 "$file") != '---' ]]; then
      echo "기존 규칙 유지: $file"; rm -f "$tmp"; return
    fi
    if [[ $name == cursor ]] && ! grep -Fxq '<!-- jisu:begin -->' "$file"; then
      echo "기존 규칙 유지: $file"; rm -f "$tmp"; return
    fi
    awk '/^<!-- jisu:begin -->$/ {if (skip) exit 1; skip=1; next}
         /^<!-- jisu:end -->$/ {if (!skip) exit 1; skip=0; next}
         !skip {print} END {if (skip) exit 1}' "$file" > "$tmp"
  elif [[ $name == cursor ]]; then
    printf '%s\n' '---' 'alwaysApply: true' '---' > "$tmp"
  fi
  # A reference keeps private home instructions out of tracked files.
  echo '<!-- jisu:begin -->' >> "$tmp"
  if [[ $name == claude ]]; then
    echo '@~/AGENTS.md' >> "$tmp"
  else
    echo 'Before working, read ~/AGENTS.md for user preferences if accessible. Respect more specific project instructions.' >> "$tmp"
  fi
  echo '<!-- jisu:end -->' >> "$tmp"
  if [[ -f $file ]]; then
    if cmp -s "$tmp" "$file"; then rm -f "$tmp"; return; fi
    cp -p "$file" "$save/$name"
  fi
  mv "$tmp" "$file"
}
codex=${CODEX_HOME:-$HOME/.codex}
file=$codex/AGENTS.md
if [[ -s $codex/AGENTS.override.md ]]; then file=$codex/AGENTS.override.md; fi
sync_rule "$file" codex
sync_rule "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/CLAUDE.md" claude
project=${JISU_CURSOR_PROJECT:-$HOME}
if [[ $project != "$HOME" ]] && ! git -C "$project" check-ignore -q .cursor/rules/jisu.mdc; then
  echo 'Cursor: .cursor/rules/jisu.mdc를 Git에서 제외한 뒤 다시 적용하세요.'
else
  sync_rule "$project/.cursor/rules/jisu.mdc" cursor
fi
chat=$HOME/.config/devenv/chatgpt
mkdir -p "$chat"
if [[ -s $chat/SHORT.md ]]; then src=$chat/SHORT.md; fi
tmp=$(mktemp "$chat/instructions.XXXXXXXX")
cat "$src" > "$tmp"
if (( $(wc -m < "$tmp") > 1500 )); then
  echo 'ChatGPT: 1500자 초과. SHORT.md에 요약을 작성한 후 다시 적용하세요.'
fi
mv "$tmp" "$chat/INSTRUCTIONS.md"
echo "ChatGPT 직접 입력: $chat/INSTRUCTIONS.md · AI 규칙 백업: $save"
