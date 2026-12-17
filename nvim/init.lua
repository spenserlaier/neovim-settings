-- Neovim entry point.
--   lua/config/   editor settings, keymaps, autocommands, plugin manager setup
--   lua/plugins/  one file per topic; lazy.nvim loads every file in it
--   lua/custom/   helper modules used by the plugin config
-- docs/neovim.md has the overview.

-- Leader must be set before plugins load.
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.have_nerd_font = true

require 'config.options'
require 'config.keymaps'
require 'config.autocmds'
require 'config.lazy'

-- The colorscheme. Try others with :Telescope colorscheme (installed ones are
-- in lua/plugins/colorschemes.lua), then change this line to keep one.
vim.cmd.colorscheme 'catppuccin'
