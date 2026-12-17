-- Formatting (conform) and linting (nvim-lint). The tools come from Nix, or
-- per project from a Direnv shell (e.g. darker for Python).

return {
  {
    'stevearc/conform.nvim',
    event = { 'BufWritePre' },
    cmd = { 'ConformInfo' },
    keys = {
      {
        '<leader>f',
        function()
          require('conform').format { async = true, lsp_format = vim.bo.filetype == 'racket' and 'first' or 'fallback' }
        end,
        mode = '',
        desc = '[F]ormat buffer',
      },
    },
    opts = {
      notify_on_error = false,
      format_on_save = function(bufnr)
        -- No format-on-save for languages without one settled style.
        local disable_filetypes = { cpp = true, javascript = true, javascriptreact = true, typescriptreact = true, typescript = true }
        if disable_filetypes[vim.bo[bufnr].filetype] then
          return nil
        else
          return {
            timeout_ms = 2000, -- darker can be slow
            lsp_format = vim.bo[bufnr].filetype == 'racket' and 'first' or 'fallback',
          }
        end
      end,
      formatters_by_ft = {
        lua = { 'stylua' },
        c = { 'clang_format' },
        python = { 'darker' },
        racket = { 'racket_compact', lsp_format = 'first' },
      },
      formatters = {
        racket_compact = {
          format = function(...)
            require('custom.racket_format').format(...)
          end,
        },
        clang_format = {
          command = 'clang-format',
          args = { '-style', '{IndentWidth: 4,TabWidth: 4,UseTab: Never}' },
        },
        darker = {
          command = 'darker',
          args = { '--no-isort', '--stdout', '--stdin-filename', '$FILENAME', '-' },
        },
      },
    },
  },

  {
    'mfussenegger/nvim-lint',
    event = { 'BufReadPre', 'BufNewFile' },
    config = function()
      local lint = require 'lint'
      lint.linters_by_ft = {
        markdown = { 'markdownlint' },
        sh = { 'shellcheck' },
      }

      -- Markdown under a directory with a .markdownlint-prose marker is prose
      -- (e.g. book chapters): lint it only on demand with :MarkdownlintNow.
      local function is_prose_markdown(bufnr)
        if vim.bo[bufnr].filetype ~= 'markdown' then
          return false
        end

        local path = vim.api.nvim_buf_get_name(bufnr)
        return path ~= '' and #vim.fs.find('.markdownlint-prose', { path = vim.fs.dirname(path), upward = true }) > 0
      end

      vim.api.nvim_create_user_command('MarkdownlintNow', function()
        if vim.bo.filetype == 'markdown' then
          lint.try_lint 'markdownlint'
        end
      end, { desc = 'Lint the current Markdown buffer, including prose chapters' })

      local lint_augroup = vim.api.nvim_create_augroup('lint', { clear = true })
      vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWritePost', 'InsertLeave' }, {
        group = lint_augroup,
        callback = function()
          -- Skip read-only buffers such as LSP hover popups.
          if vim.bo.modifiable and is_prose_markdown(vim.api.nvim_get_current_buf()) then
            vim.diagnostic.reset(lint.get_namespace 'markdownlint', vim.api.nvim_get_current_buf())
          elseif vim.bo.modifiable then
            lint.try_lint()
          end
        end,
      })
    end,
  },
}
