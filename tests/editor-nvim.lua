-- Run in an empty temporary directory with the installed Neovim configuration.
local function check()
  assert(MiniCompletion and MiniPick and package.loaded.conform)
  assert(vim.fn.exists(':ChatGPT') == 2)
  for _, pair in ipairs({
    { 'example.py', 'basedpyright' }, { 'example.cpp', 'clangd' },
    { 'example.c', 'clangd' }, { 'example.sh', 'bashls' },
    { 'Makefile', 'make' }, { 'CMakeLists.txt', 'cmake' },
  }) do
    vim.cmd.edit(pair[1])
    if pair[2] == 'make' then assert(not vim.bo.expandtab) end
    assert(vim.wait(10000, function()
      local client = vim.lsp.get_clients({ bufnr = 0, name = pair[2] })[1]
      return client and client.initialized
    end), pair[1] .. ': ' .. pair[2] .. ' unavailable')
    print(pair[1], pair[2], 'OK')
  end
end
local ok, err = pcall(check)
if not ok then print(err); vim.cmd('cquit') end
vim.cmd('qa!')
