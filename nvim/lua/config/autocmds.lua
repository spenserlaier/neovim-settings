vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('highlight-yank', { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})

-- Tree-sitter and its parsers come from Nix (see programs.neovim in
-- home/common.nix). Start highlighting whenever a parser exists.
require('nvim-treesitter').setup()
vim.api.nvim_create_autocmd('FileType', {
  pattern = '*',
  callback = function(args)
    -- Skip temporary/UI buffers such as completion popups.
    if vim.bo[args.buf].buftype ~= '' then
      return
    end
    local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
    if lang then
      pcall(vim.treesitter.start, args.buf, lang)
    end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'qf',
  callback = function(event)
    vim.keymap.set('n', 'q', '<cmd>close<CR>', { buffer = event.buf, silent = true })
    -- Open the entry but keep focus in the list, to check several in a row.
    vim.keymap.set('n', '<CR>', '<CR><C-w>p', { buffer = event.buf })
    vim.opt_local.buflisted = false
  end,
})

-- Prose-friendly Markdown: spell check, soft wrap, and j/k by screen line.
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'markdown',
  callback = function(event)
    vim.bo[event.buf].spelllang = 'en_us'
    vim.wo.spell = true
    vim.wo.wrap = true
    vim.wo.linebreak = true

    local opts = { buffer = event.buf, expr = true, silent = true }

    vim.keymap.set('n', 'j', function()
      return vim.v.count == 0 and 'gj' or 'j'
    end, opts)

    vim.keymap.set('n', 'k', function()
      return vim.v.count == 0 and 'gk' or 'k'
    end, opts)
  end,
})
