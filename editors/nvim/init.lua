-- No plugin manager, downloads, or package installation during startup.
if vim.fn.has('nvim-0.11') == 0 then
  error('Neovim 0.11+ required. Run scripts/setup-editors.sh')
end
-- ~/.config.d/nvim/jisu.conf: 항목별 설명·허용값·기본값. jisu nvim config로 편집.
-- 전체 내장 옵션: :options / 개별 도움말: :help 'tabstop'
local dir = vim.fs.dirname(debug.getinfo(1, 'S').source:sub(2))
local prefs = dofile(dir .. '/settings.lua').values
vim.g.mapleader = ({ space = ' ', comma = ',', semicolon = ';' })[prefs.leader]
vim.env.PATH = vim.fn.expand('~/.local/bin') .. ':' .. vim.env.PATH
local plugins = vim.fn.expand('~/.local/share/devenv/nvim-plugins/')
for _, name in ipairs({ 'mini.nvim', 'conform.nvim' }) do
  vim.opt.rtp:prepend(plugins .. name)
end
local has_mini, completion = pcall(require, 'mini.completion')
if has_mini then
  if prefs.completion then
    completion.setup({ delay = { completion = prefs.delay, info = prefs.info, signature = prefs.signature } })
  end
  if prefs.pairs then require('mini.pairs').setup() end
  if prefs.surround then require('mini.surround').setup() end
  if prefs.statusline then require('mini.statusline').setup({ use_icons = prefs.icons }) end
end
if has_mini and prefs.pick then
  require('mini.pick').setup()
  vim.keymap.set('n', '<leader>pf', MiniPick.builtin.files, { desc = 'Find files' })
  vim.keymap.set('n', '<leader>pg', MiniPick.builtin.grep_live, { desc = 'Live grep' })
end
local has_format, conform = pcall(require, 'conform')
if has_format and prefs.format then
  conform.setup({ formatters_by_ft = {
    python = { 'ruff_format' }, c = { 'clang_format' }, cpp = { 'clang_format' },
    sh = { 'shfmt' }, bash = { 'shfmt' },
  } })
  vim.keymap.set('n', '<leader>cf', function()
    conform.format({ lsp_format = prefs.fallback, timeout_ms = prefs.timeout })
  end, { desc = 'Format buffer' })
end
vim.diagnostic.config({ virtual_text = prefs.virtual_text, signs = prefs.signs, underline = prefs.underline })
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter' }, { command = 'checktime' })
-- Protect make recipe tabs, matching Emacs makefile-mode.
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'make', callback = function() vim.opt_local.expandtab = false end,
})

local function root(buf)
  local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
  if not dir or dir == '' then dir = vim.fn.getcwd() end
  local found = vim.fs.root(dir, { '.git', 'pyproject.toml', 'CMakeLists.txt', 'Makefile' })
  if found == vim.env.HOME then return dir end -- home is the dotfiles Git repository
  return found or dir
end
local environments = {}
local function python_for(project)
  local prefix = environments[project] or vim.env.CONDA_PREFIX
  if prefix and vim.fn.executable(prefix .. '/bin/python') == 1 then
    return prefix .. '/bin/python'
  end
  local python = vim.fn.exepath('python3')
  return python ~= '' and python or vim.fn.exepath('python')
end
local servers = {
  clangd = {
    cmd = { 'clangd', '--background-index=' .. tostring(prefs.index), '--clang-tidy=' .. tostring(prefs.tidy), '-j=' .. prefs.jobs },
    filetypes = { 'c', 'cpp', 'objc', 'objcpp', 'cuda' },
  },
  basedpyright = {
    cmd = { 'basedpyright-langserver', '--stdio' }, filetypes = { 'python' },
    before_init = function(_, config)
      config.settings.python = { pythonPath = python_for(config.root_dir) }
    end,
    settings = { basedpyright = { analysis = { diagnosticMode = prefs.analysis } } },
  },
  cmake = { cmd = { 'cmake-language-server' }, filetypes = { 'cmake' } },
  bashls = {
    cmd = { 'bash-language-server', 'start' }, filetypes = { 'sh', 'bash' },
    cmd_env = { PATH = vim.fn.expand('~/.local/share/devenv/node-tools/bin') .. ':' .. vim.env.PATH },
  },
  make = { cmd = { 'makefile-lsp' }, filetypes = { 'make' } },
  yaml = { cmd = { 'yaml-language-server', '--stdio' }, filetypes = { 'yaml' } },
  json = { cmd = { 'vscode-json-language-server', '--stdio' }, filetypes = { 'json', 'jsonc' } },
  taplo = { cmd = { 'taplo', 'lsp', 'stdio' }, filetypes = { 'toml' } },
}
for name, config in pairs(servers) do
  config.root_dir = function(buf, on_dir) on_dir(root(buf)) end
  vim.lsp.config(name, config)
  if prefs[name] and vim.fn.executable(config.cmd[1]) == 1 then vim.lsp.enable(name) end
end
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(event)
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if prefs.completion and not has_mini and client and client:supports_method('textDocument/completion') then
      vim.lsp.completion.enable(true, client.id, event.buf, { autotrigger = true })
    end
    local function map(lhs, rhs, desc)
      vim.keymap.set('n', lhs, rhs, { buffer = event.buf, desc = desc })
    end
    map('gd', vim.lsp.buf.definition, 'Definition')
    map('gr', vim.lsp.buf.references, 'References')
    map('K', vim.lsp.buf.hover, 'Documentation')
    map('gi', vim.lsp.buf.implementation, 'Implementation')
    map('<leader>ds', vim.lsp.buf.document_symbol, 'Document symbols')
    map('<leader>dl', vim.diagnostic.setloclist, 'Buffer diagnostics')
    map('<leader>rn', vim.lsp.buf.rename, 'Rename')
    map('<leader>ca', vim.lsp.buf.code_action, 'Code action')
  end,
})
vim.api.nvim_create_user_command('CondaEnv', function(opts)
  local prefix = vim.fn.fnamemodify(vim.fn.expand(opts.args), ':p'):gsub('/$', '')
  if vim.fn.executable(prefix .. '/bin/python') ~= 1 then
    error('Selected directory has no executable bin/python')
  end
  local project = root(0)
  environments[project] = prefix
  for _, client in ipairs(vim.lsp.get_clients({ name = 'basedpyright' })) do
    if client.root_dir == project then
      client.config.settings.python = { pythonPath = prefix .. '/bin/python' }
      client:notify('workspace/didChangeConfiguration', { settings = client.config.settings })
    end
  end
  vim.notify('Project Python: ' .. prefix .. '/bin/python')
end, { nargs = 1, complete = 'dir' })

local function agent(command)
  if vim.fn.executable(command) == 0 then
    vim.notify(command .. ' is not installed / not on PATH', vim.log.levels.ERROR)
    return
  end
  local cwd = root(0)
  vim.cmd(prefs.ai == 'right' and 'botright vsplit' or 'botright split')
  vim.cmd('enew')
  vim.fn.jobstart({ command }, { term = true, cwd = cwd })
  vim.cmd('startinsert')
end
local map = vim.keymap.set
vim.api.nvim_create_user_command('ChatGPT', function() agent('codex') end, {})
map('n', '<leader>ac', function() agent('codex') end, { desc = 'Codex' })
map('n', '<leader>al', function() agent('claude') end, { desc = 'Claude Code' })
map('n', '<leader>ai', function() agent('aider') end, { desc = 'Aider (optional)' })
map('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Leave terminal input' })
map('n', '<M-9>', '<cmd>split<cr>')
map('n', '<M-0>', '<cmd>vsplit<cr>')
map('n', '<M-p>', '<cmd>close<cr>')
map('n', '<M-_>', '<cmd>vertical resize -1<cr>')
map('n', '<M-+>', '<cmd>vertical resize +1<cr>')
map('n', '<M-->', '<cmd>resize -1<cr>')
map('n', '<M-=>', '<cmd>resize +1<cr>')
for key, direction in pairs({ Left = 'h', Right = 'l', Up = 'k', Down = 'j' }) do
  map('n', '<C-c><' .. key .. '>', '<C-w>' .. direction)
end
map('n', '<leader>w', '<cmd>write<cr>')
map('n', '<leader>b', '<cmd>ls<cr>:buffer ')
map('n', '<leader>f', ':find ')
map('n', '<leader>e', '<cmd>Explore<cr>')
map('n', '<leader>d', vim.diagnostic.open_float)
vim.opt.grepprg = 'rg --vimgrep --smart-case'
vim.opt.grepformat = '%f:%l:%c:%m'
vim.api.nvim_create_user_command('Search', function(opts)
  local output = vim.fn.systemlist({ 'rg', '--vimgrep', '--smart-case', '--', opts.args, root(0) })
  if vim.v.shell_error > 1 then error(table.concat(output, '\n')) end
  vim.fn.setqflist({}, ' ', { title = opts.args, lines = output, efm = '%f:%l:%c:%m' })
  vim.cmd('copen')
end, { nargs = 1 })
map('n', '<leader>s', ':Search ')
-- Default Markdown syntax, netrw, :make, :terminal remain available.
