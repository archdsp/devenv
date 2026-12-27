-- First choice is the default. Only listed values are accepted; never execute preferences.
local rows, by_key = {}, {}
local function option(key, label, choices)
  local values = vim.split(choices or 'true false', ' ')
  local row = { key = key, label = label, values = values, index = 1 }
  table.insert(rows, row)
  by_key[key] = row
end

option('number', '줄 번호')
option('relativenumber', '상대 줄 번호', 'false true')
option('cursorline', '현재 줄 강조', 'false true')
option('wrap', '긴 줄 화면에서 접기')
option('termguicolors', '24비트 색상')
option('signcolumn', '진단 기호 열', 'yes auto no number')
option('expandtab', '탭을 공백으로 입력 (Make 제외)')
option('tabstop', '탭 표시 너비', '4 2 8 1 3 6')
option('shiftwidth', '들여쓰기 폭 (0은 tabstop)', '4 2 8 0 1 3 6')
option('smartindent', '스마트 들여쓰기')
option('ignorecase', '검색 시 대소문자 무시')
option('smartcase', 'ignorecase 사용 중 대문자 입력 시 구분')
option('undofile', '다시 열어도 실행 취소 기록 유지')
option('autoread', '외부 변경 자동 읽기')
option('updatetime', '유휴 이벤트 대기(ms)', '300 100 200 500 1000 4000')
option('completeopt', '완성 메뉴 동작', 'menu,menuone,noselect menu,menuone menu,menuone,noinsert')
local native_count = #rows

option('leader', '단축키 시작 키', 'space comma semicolon')
option('completion', '자동 완성')
option('delay', '자동 완성 대기(ms)', '120 0 50 200 300 500')
option('info', '완성 설명 대기(ms)', '200 0 100 300 500')
option('signature', '함수 서명 대기(ms)', '100 0 200 300 500')
option('pairs', '괄호 자동 닫기')
option('surround', '감싸기 편집')
option('pick', '파일·문자열 찾기')
option('statusline', '상태 표시줄')
option('icons', '상태 표시줄 아이콘', 'false true')
option('format', '포맷 단축키 (Python Ruff, C/C++ clang-format, 셸 shfmt)')
option('fallback', '전용 포맷터가 없을 때 LSP 사용', 'fallback never prefer')
option('timeout', '포맷 제한(ms)', '3000 1000 5000 10000')
option('virtual_text', '진단 메시지 줄 끝에 표시', 'false true')
option('signs', '진단 기호')
option('underline', '진단 밑줄')
option('basedpyright', 'Python 언어 서버')
option('analysis', 'Python 진단 범위', 'openFilesOnly workspace')
option('clangd', 'C/C++ 언어 서버')
option('jobs', 'clangd 작업 수', '2 1 4 8')
option('index', 'clangd 백그라운드 인덱싱')
option('tidy', 'clang-tidy 검사')
option('bashls', '셸 언어 서버')
option('make', 'Make 언어 서버')
option('cmake', 'CMake 언어 서버')
option('yaml', 'YAML 언어 서버')
option('json', 'JSON 언어 서버')
option('taplo', 'TOML 언어 서버')
option('ai', 'AI 터미널 분할 방향', 'bottom right')

local path = vim.fn.expand('~/.config.d/nvim/jisu.conf')
local original = vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
local lines, positions, invalid = {}, {}, {}
for i, line in ipairs(original) do
  lines[i] = line
  local key, value = line:match('^%s*([%w_]+)%s*=%s*(%S+)%s*$')
  local row = by_key[key]
  if row then
    local index = vim.fn.index(row.values, value) + 1
    if index > 0 and not positions[key] then
      row.index, positions[key] = index, i
    else
      table.insert(invalid, i)
    end
  elseif not line:match('^%s*#') and not line:match('^%s*$') then
    table.insert(invalid, i)
  end
end
if #invalid > 0 then
  vim.notify(path .. ' 잘못된 값 또는 중복 항목: ' .. table.concat(invalid, ', '), vim.log.levels.WARN)
end

local M = { values = {} }
for i, row in ipairs(rows) do
  local value = row.values[row.index]
  if value == 'true' then value = true
  elseif value == 'false' then value = false
  else value = tonumber(value) or value end
  M.values[row.key] = value
  if i <= native_count then vim.opt[row.key] = value end
end

local function save()
  if #invalid > 0 then error('jisu.conf 오류를 먼저 수정하세요: ' .. table.concat(invalid, ', ')) end
  if #original > 0 and vim.fn.getftype(path) == '' then error('설정 파일이 삭제되었습니다.') end
  if vim.fn.getftype(path) ~= '' and (vim.fn.getftype(path) ~= 'file'
      or not vim.deep_equal(original, vim.fn.readfile(path))) then
    error('설정 파일을 확인한 뒤 다시 열어 주세요: ' .. path)
  end
  if #lines == 0 then
    lines = { '# jisu Neovim | #을 지워 적용합니다. 첫 값이 기본값입니다. 한 항목은 한 번만 지정하세요.' }
  end
  for _, row in ipairs(rows) do
    local key = row.key
    local setting = key .. '=' .. row.values[row.index]
    if positions[key] then
      lines[positions[key]] = setting
    else
      local example = '# ' .. key .. '=' .. row.values[1]
      local pos = vim.fn.index(lines, example) + 1
      if pos == 0 then
        vim.list_extend(lines, { '', '# ' .. row.label .. ' | ' .. table.concat(row.values, ' / '), example })
        pos = #lines
      end
      if row.index ~= 1 then lines[pos] = setting end
    end
  end
  local tmp = path .. '.' .. vim.fn.getpid()
  local fd = assert(vim.uv.fs_open(tmp, 'wx', 384), '임시 파일 생성 실패')
  vim.uv.fs_close(fd)
  if vim.fn.writefile(lines, tmp) ~= 0 or vim.fn.rename(tmp, path) ~= 0 then
    vim.fn.delete(tmp)
    error('설정 저장 실패')
  end
end

function M.menu()
  local buf = vim.api.nvim_get_current_buf()
  vim.bo.buftype, vim.bo.bufhidden, vim.bo.swapfile = 'nofile', 'wipe', false
  vim.wo.wrap, vim.wo.cursorline = true, true
  vim.o.laststatus = 2
  vim.wo.statusline = '  JISU  /  Neovim   ↑↓ 이동   ←→ Space 변경   r 기본값   s 저장   q 취소'
  local function render()
    local output = {}
    for i, row in ipairs(rows) do
      local v = row.values[row.index]
      local mark = v == 'true' and '[x]' or v == 'false' and '[ ]' or ' <' .. v .. '>'
      output[i] = string.format(' %s %-16s %s  %s', row.index == 1 and ' ' or '*', row.key, mark, row.label)
      if #row.values > 2 or v ~= 'true' and v ~= 'false' then
        output[i] = output[i] .. '  ·  ' .. table.concat(row.values, ' / ')
      end
    end
    vim.bo.modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, output)
    vim.bo.modifiable = false
    vim.bo.modified = false
  end
  local function bind(key, fn)
    vim.keymap.set('n', key, fn, { buffer = buf, silent = true })
  end
  local function change(delta)
    local n = vim.fn.line('.')
    local row = rows[n]
    row.index = delta == 0 and 1 or (row.index - 1 + delta) % #row.values + 1
    render()
    vim.api.nvim_win_set_cursor(0, { n, 0 })
  end
  for _, key in ipairs({ '<Right>', '<Space>', '<CR>' }) do bind(key, function() change(1) end) end
  bind('<Left>', function() change(-1) end)
  bind('r', function() change(0) end)
  bind('s', function() save(); vim.cmd('qa!') end)
  for _, key in ipairs({ 'q', '<Esc>' }) do bind(key, function() vim.cmd('qa!') end) end
  render()
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
end

function M.initialize()
  if vim.fn.getftype(path) == '' then save() end
end
return M
