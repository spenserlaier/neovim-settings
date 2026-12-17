vim.opt.termguicolors = true

vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.softtabstop = 4
vim.o.expandtab = true
vim.o.smartindent = true

vim.o.number = true
vim.o.relativenumber = true
vim.o.mouse = 'a'
vim.o.showmode = false -- the statusline shows it

-- Disable netrw; Oil handles directories (lua/plugins/navigation.lua).
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Share the system clipboard. Scheduled because it can slow startup.
vim.schedule(function()
  vim.o.clipboard = 'unnamedplus'
end)

-- Django templates.
vim.filetype.add {
  pattern = {
    ['.*templates/.*%.html'] = 'htmldjango',
  },
}

vim.o.breakindent = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.signcolumn = 'yes'
vim.o.updatetime = 250
vim.o.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.o.inccommand = 'split'
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.confirm = true

-- Persistent undo. Under sudo, keep root's undo files in root's home so they
-- don't end up owned by root inside the user's state directory (macOS).
local undodir
if vim.env.USER == 'root' or vim.env.SUDO_USER then
  undodir = '/var/root/.local/state/nvim/undo'
else
  undodir = vim.fn.expand '~/.local/state/nvim/undo'
end
if vim.fn.isdirectory(undodir) == 0 then
  vim.fn.mkdir(undodir, 'p')
end
vim.opt.undodir = undodir
vim.opt.undofile = true
