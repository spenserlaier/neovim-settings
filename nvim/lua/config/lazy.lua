-- Install lazy.nvim if needed, then load every plugin spec in lua/plugins/.

local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

-- Home Manager keeps the config in the read-only Nix store. Seed a writable
-- lockfile once so first-run installs and later updates can record versions.
-- See docs/neovim.md for copying updates back into nvim/lazy-lock.json.
local lazy_lockfile = vim.fn.stdpath 'data' .. '/lazy-lock.json'
if not vim.uv.fs_stat(lazy_lockfile) then
  vim.fn.mkdir(vim.fn.stdpath 'data', 'p')
  vim.fn.writefile(vim.fn.readfile(vim.fn.stdpath 'config' .. '/lazy-lock.json'), lazy_lockfile)
end

require('lazy').setup({ { import = 'plugins' } }, {
  lockfile = lazy_lockfile,
  install = { colorscheme = { 'catppuccin' } },
  -- Preserve native packages supplied through Home Manager's pack/hm/start.
  performance = {
    reset_packpath = false,
  },
})
