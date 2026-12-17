-- Moving around: between files (Harpoon, Oil), within the screen (Flash), and
-- between Neovim splits and tmux panes.

local function harpoon()
  return require 'harpoon'
end

return {
  { -- Harpoon: a short per-project list of files to jump between.
    'ThePrimeagen/harpoon',
    branch = 'harpoon2',
    dependencies = { 'nvim-lua/plenary.nvim' },
    event = 'VeryLazy',
    -- setup() registers the hooks that save the list and cursor positions.
    config = function()
      harpoon():setup()
    end,
    keys = {
      -- stylua: ignore start
      { '<leader>ma', function() harpoon():list():add() end, desc = 'Harpoon: [A]dd file' },
      { '<leader>mm', function() harpoon().ui:toggle_quick_menu(harpoon():list()) end, desc = 'Harpoon: [M]enu' },
      { '<leader>1', function() harpoon():list():select(1) end, desc = 'Harpoon: File 1' },
      { '<leader>2', function() harpoon():list():select(2) end, desc = 'Harpoon: File 2' },
      { '<leader>3', function() harpoon():list():select(3) end, desc = 'Harpoon: File 3' },
      { '<leader>4', function() harpoon():list():select(4) end, desc = 'Harpoon: File 4' },
      { '<C-S-P>', function() harpoon():list():prev() end, desc = 'Harpoon: previous file' },
      { '<C-S-N>', function() harpoon():list():next() end, desc = 'Harpoon: next file' },
      -- stylua: ignore end
    },
  },

  { -- Oil: edit a directory like a buffer. Rename, delete, or create files by
    -- editing lines, then :w to apply. Also what opens for `nvim .`.
    'stevearc/oil.nvim',
    lazy = false, -- must be ready to take over directory buffers at startup
    opts = {},
    config = function(_, opts)
      require('oil').setup(opts)
      vim.api.nvim_create_user_command('E', 'Oil', { desc = 'Open the current directory in Oil' })
    end,
  },

  { -- Flash: jump anywhere on screen by typing a label.
    'folke/flash.nvim',
    event = 'VeryLazy',
    ---@type Flash.Config
    opts = {},
    keys = {
      -- stylua: ignore start
      { 's', mode = { 'n', 'x', 'o' }, function() require('flash').jump() end, desc = 'Flash' },
      { 'S', mode = { 'n', 'x', 'o' }, function() require('flash').treesitter() end, desc = 'Flash Treesitter' },
      { 'r', mode = 'o', function() require('flash').remote() end, desc = 'Remote Flash' },
      { 'R', mode = { 'o', 'x' }, function() require('flash').treesitter_search() end, desc = 'Treesitter Search' },
      { '<c-s>', mode = { 'c' }, function() require('flash').toggle() end, desc = 'Toggle Flash Search' },
      -- stylua: ignore end
    },
  },

  -- Ctrl-h/j/k/l move between Neovim splits and tmux panes.
  { 'christoomey/vim-tmux-navigator' },
}
