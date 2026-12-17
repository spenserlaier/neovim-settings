-- Text editing: indentation, pairs, surroundings, text objects.

return {
  'NMAC427/guess-indent.nvim', -- Detect tabstop and shiftwidth automatically

  { 'windwp/nvim-autopairs', event = 'InsertEnter', opts = {} },

  -- Surroundings: ys{motion}{char} adds, ds{char} deletes, cs{old}{new} replaces.
  { 'kylechui/nvim-surround', opts = {} },

  { -- % jumps between matching pairs, including if/end and similar.
    'andymass/vim-matchup',
    event = 'BufReadPost',
    init = function()
      vim.g.matchup_matchparen_stopline = 40000
      vim.g.matchup_matchparen_timeout = 50000
      vim.g.matchup_motion_timeout = 50000
      vim.g.matchup_matchparen_deferred = 1
      -- Show the start of a block in a popup when it is off-screen.
      vim.g.matchup_matchparen_offscreen = { method = 'popup' }
    end,
    config = function()
      require('custom.delimiter_tint').setup()
    end,
  },

  { -- mini.nvim: around/inside text objects (va) yinq ci') and the statusline.
    'echasnovski/mini.nvim',
    config = function()
      require('mini.ai').setup { n_lines = 500 }

      local statusline = require 'mini.statusline'
      statusline.setup { use_icons = vim.g.have_nerd_font }
      -- Show the cursor location as LINE:COLUMN.
      ---@diagnostic disable-next-line: duplicate-set-field
      statusline.section_location = function()
        return '%2l:%-2v'
      end
    end,
  },

  { -- Function and class text objects (af, if, ac, ic) and motions (]f [f ]c [c).
    'nvim-treesitter/nvim-treesitter-textobjects',
    branch = 'main',
    config = function()
      require('nvim-treesitter-textobjects').setup {
        select = {
          enable = true,
          lookahead = true,
        },
      }

      local select = require('nvim-treesitter-textobjects.select').select_textobject
      local move = require 'nvim-treesitter-textobjects.move'

      -- stylua: ignore start
      vim.keymap.set({ 'x', 'o' }, 'af', function() select('@function.outer', 'textobjects') end, { desc = 'Select outer part of a function' })
      vim.keymap.set({ 'x', 'o' }, 'if', function() select('@function.inner', 'textobjects') end, { desc = 'Select inner part of a function' })
      vim.keymap.set({ 'x', 'o' }, 'ac', function() select('@class.outer', 'textobjects') end, { desc = 'Select outer part of a class' })
      vim.keymap.set({ 'x', 'o' }, 'ic', function() select('@class.inner', 'textobjects') end, { desc = 'Select inner part of a class' })
      vim.keymap.set('n', ']f', function() move.goto_next_start('@function.outer', 'textobjects') end, { desc = 'Next function start' })
      vim.keymap.set('n', ']c', function() move.goto_next_start('@class.outer', 'textobjects') end, { desc = 'Next class start' })
      vim.keymap.set('n', '[f', function() move.goto_previous_start('@function.outer', 'textobjects') end, { desc = 'Previous function start' })
      vim.keymap.set('n', '[c', function() move.goto_previous_start('@class.outer', 'textobjects') end, { desc = 'Previous class start' })
      -- stylua: ignore end
    end,
  },

  -- Highlight TODO, NOTE, etc. in comments
  { 'folke/todo-comments.nvim', event = 'VimEnter', dependencies = { 'nvim-lua/plenary.nvim' }, opts = { signs = false } },
}
