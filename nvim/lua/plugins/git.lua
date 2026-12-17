-- Git signs in the gutter and hunk keymaps. <leader>sh (telescope.lua) lists
-- the buffer's hunks.

return {
  'lewis6991/gitsigns.nvim',
  opts = {
    signs = {
      add = { text = '+' },
      change = { text = '~' },
      delete = { text = '_' },
      topdelete = { text = '‾' },
      changedelete = { text = '~' },
    },
    on_attach = function(bufnr)
      local gitsigns = require 'gitsigns'

      local function map(mode, l, r, opts)
        opts = opts or {}
        opts.buffer = bufnr
        vim.keymap.set(mode, l, r, opts)
      end

      map('n', ']h', function()
        if vim.wo.diff then
          vim.cmd.normal { ']c', bang = true }
        else
          gitsigns.nav_hunk 'next'
        end
      end, { desc = 'Jump to Next Git [H]unk' })

      map('n', '[h', function()
        if vim.wo.diff then
          vim.cmd.normal { '[c', bang = true }
        else
          gitsigns.nav_hunk 'prev'
        end
      end, { desc = 'Jump to Previous Git [H]unk' })

      map('n', '<leader>hp', gitsigns.preview_hunk, { desc = 'Preview Git [H]unk' })
      map('n', '<leader>hr', gitsigns.reset_hunk, { desc = '[R]eset Git [H]unk' })
    end,
  },
}
