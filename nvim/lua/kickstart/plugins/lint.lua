return {

  { -- Linting
    'mfussenegger/nvim-lint',
    event = { 'BufReadPre', 'BufNewFile' },
    config = function()
      local lint = require 'lint'
      lint.linters_by_ft = {
        markdown = { 'markdownlint' },
        sh = { 'shellcheck' },
      }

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
          -- Skip read-only buffers such as LSP hover popups. Prose Markdown
          -- (under a .markdownlint-prose marker) is only linted on :MarkdownlintNow.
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
