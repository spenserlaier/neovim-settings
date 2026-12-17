-- Installed colorschemes. The active one is set at the end of init.lua.
--
-- Only Catppuccin loads at startup. The others load when first used:
-- :Telescope colorscheme (<leader>sc) lists and previews all of them, and
-- lazy.nvim loads the plugin when you pick one. To add another dark theme,
-- add its repository here with `lazy = true`.

return {
  { 'catppuccin/nvim', name = 'catppuccin', lazy = false, priority = 1000 },
  { 'Mofiqul/dracula.nvim', lazy = true },
  { 'folke/tokyonight.nvim', lazy = true },
  { 'rebelot/kanagawa.nvim', lazy = true },
  { 'ellisonleao/gruvbox.nvim', lazy = true },
  { 'EdenEast/nightfox.nvim', lazy = true },
}
