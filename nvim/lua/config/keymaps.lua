-- Keymaps that don't belong to a plugin. Plugin keymaps live with the plugin
-- in lua/plugins/. Search them all with <leader>sk.

vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

vim.keymap.set('n', "''", '<C-^>', { desc = 'Switch to alternate file' })
-- '/' in visual mode searches only within the selection.
vim.keymap.set('x', '/', '<Esc>/\\%V', { desc = 'Search within selection' })

-- Quickfix list.
vim.keymap.set('n', '<leader>q', function()
  local qf_open = false
  for _, win in pairs(vim.fn.getwininfo()) do
    if win.quickfix == 1 then
      qf_open = true
    end
  end

  if qf_open then
    vim.cmd 'cclose'
  else
    vim.cmd 'copen'
  end
end, { desc = 'Toggle [Q]uickfix List' })
vim.keymap.set('n', '<C-n>', ':cnext<CR>', { desc = 'Next Quickfix Item' })
vim.keymap.set('n', '<C-p>', ':cprev<CR>', { desc = 'Prev Quickfix Item' })
