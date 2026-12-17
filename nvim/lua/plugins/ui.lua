-- Interface: key hints, indent guides, and the sticky context line.
-- The statusline is mini.statusline (editing.lua); colors are in colorschemes.lua.

return {
  { -- Shows available keys after a pause, grouped by prefix.
    'folke/which-key.nvim',
    event = 'VimEnter',
    opts = {
      delay = 0,
      spec = {
        { '<leader>s', group = '[S]earch' },
        { '<leader>t', group = '[T]oggle' },
        { '<leader>h', group = 'Git [H]unk', mode = { 'n', 'v' } },
        { '<leader>m', group = 'Harpoon [M]arks' },
      },
    },
  },

  { -- Indentation guides, including on blank lines.
    'lukas-reineke/indent-blankline.nvim',
    main = 'ibl',
    opts = {},
  },

  { -- Pins the enclosing function/class to the top of the window; [u jumps to it.
    'nvim-treesitter/nvim-treesitter-context',
    event = 'BufReadPre',
    opts = {
      enable = true,
      max_lines = 2,
      trim_scope = 'outer',
      mode = 'cursor',
    },
    config = function(_, opts)
      require('treesitter-context').setup(opts)
      -- Set here rather than in `keys` so it registers reliably.
      vim.keymap.set('n', '[u', function()
        require('treesitter-context').go_to_context(vim.v.count1)
      end, { desc = 'Jump Up to Context' })
    end,
  },
}
