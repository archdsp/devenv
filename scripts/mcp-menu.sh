#!/usr/bin/env bash
set -euo pipefail
file=$(cd "$(dirname "$0")" && pwd)/lib/mcp.cjs
run() { node "$file" "$@"; }
pick() {
  FZF_DEFAULT_OPTS='' FZF_DEFAULT_OPTS_FILE=/dev/null fzf --height=80% --layout=reverse \
    --no-sort --border=rounded --pointer='▸' --color='pointer:green,hl:cyan' \
    --header="$profile · ↑↓ 이동  Enter 선택  Esc 뒤로" --prompt="$1 › "
}
confirm() {
  local answer
  read -rp "$1 [y/N] " answer && [[ $answer == [yY] ]]
}
command -v fzf >/dev/null || { echo 'fzf가 필요합니다.'; exit 1; }
while :; do
  profile=$(run workspace) || profile='경로 오류 · workspace에서 수정'
  row=$(printf '%s\n' 'catalog    추천 서버 추가' 'add        HTTPS 주소 직접 입력' \
    'login      서버 계정 인증' 'sync       세 앱 연결 준비' 'launch     현재 프로필로 앱 열기' \
    'status     등록 및 로그인 이력' 'doctor     도구와 설정 진단' 'workspace  회사 경로 변경' \
    'logout     로그아웃 및 해제 안내' 'remove     목록에서만 제거' 'import     이전 개인 목록 가져오기' |
    pick 'jisu MCP') || break
  op=${row%% *}
  case $op in
    catalog)
      entry=$(run catalog | pick '추천 서버') || continue
      run add "${entry%% *}" || : ;;
    add)
      read -rp '이름 (Enter 취소) › ' id || break
      [[ -n $id ]] || continue
      read -rp 'HTTPS URL (토큰 제외) › ' url || break
      [[ -n $url ]] || continue
      run add "$id" "$url" || : ;;
    workspace)
      read -rp '회사 폴더 (Enter 취소, --reset 기본값) › ' dir || break
      [[ -n $dir ]] || continue
      run workspace "$dir" || : ;;
    sync|import)
      run list || :
      confirm "$op · 현재 프로필에 적용할까요?" || continue
      run "$op" || : ;;
    login|logout|launch|remove)
      args=("$op")
      if [[ $op != launch ]]; then
        ids=$(run ids) || continue
        if [[ -z $ids ]]; then read -rp '서버를 먼저 추가하세요 · Enter ' _ || break; continue; fi
        id=$(pick '서버' <<< "$ids") || continue
        args+=("$id")
      fi
      if [[ $op != remove ]]; then
        app=$(printf '%s\n' cursor claude chatgpt | pick '앱') || continue
        args+=("$app")
      fi
      confirm "${args[*]} 실행할까요?" || continue
      run "${args[@]}" || : ;;
    status|doctor) run "$op" || : ;;
  esac
  read -rp 'Enter · 메뉴로 돌아가기 ' _ || break
done
