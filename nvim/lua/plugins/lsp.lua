-- Language servers and diagnostics. The server executables come from Nix
-- (extraPackages in home/common.nix); this file only enables and tunes them.

return {
  { -- Lua LSP support for the Neovim API in this config
    'folke/lazydev.nvim',
    ft = 'lua',
    opts = {
      library = {
        { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
      },
    },
  },
  {
    'neovim/nvim-lspconfig',
    dependencies = {
      { 'j-hui/fidget.nvim', opts = {} }, -- LSP progress messages
      'saghen/blink.cmp',
    },
    config = function()
      vim.lsp.config('*', {
        capabilities = require('blink.cmp').get_lsp_capabilities(),
      })

      vim.api.nvim_create_autocmd('LspAttach', {
        group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
        callback = function(event)
          local map = function(keys, func, desc, mode)
            mode = mode or 'n'
            vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
          end

          map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
          map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
          map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')
          map('K', vim.lsp.buf.hover, 'Hover Documentation')

          -- Navigation through Telescope pickers.
          local builtin = require 'telescope.builtin'
          local actions = require 'telescope.actions'
          local telescope_opts = {
            layout_strategy = 'horizontal',
            layout_config = {
              horizontal = {
                width = 0.95,
                height = 0.95,
                preview_width = 0.5,
              },
            },
            sorting_strategy = 'ascending',
            path_display = { 'smart' },
            show_line = true,
            previewer = true,
          }

          map('gd', function()
            builtin.lsp_definitions(vim.tbl_extend('force', telescope_opts, {
              attach_mappings = function(_, map_inner)
                map_inner('i', '<CR>', actions.select_default)
                map_inner('n', '<CR>', actions.select_default)
                return true
              end,
            }))
          end, 'Go to Definition')

          map('gr', function()
            builtin.lsp_references(vim.tbl_extend('force', telescope_opts, {
              attach_mappings = function(_, map_inner)
                map_inner('i', '<CR>', actions.select_vertical)
                map_inner('n', '<CR>', actions.select_vertical)
                return true
              end,
            }))
          end, 'References (Vertical Split)')

          map('gi', function()
            builtin.lsp_implementations(telescope_opts)
          end, 'Implementations (Telescope)')

          map('gy', function()
            builtin.lsp_type_definitions(telescope_opts)
          end, 'Type Definitions (Telescope)')

          map('gO', builtin.lsp_document_symbols, 'Open Document Symbols')
          map('gW', builtin.lsp_dynamic_workspace_symbols, 'Open Workspace Symbols')

          local client = vim.lsp.get_client_by_id(event.data.client_id)

          -- Highlight other uses of the symbol under the cursor.
          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
            local highlight_augroup = vim.api.nvim_create_augroup('lsp-highlight', { clear = false })
            vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.document_highlight,
            })

            vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
              buffer = event.buf,
              group = highlight_augroup,
              callback = vim.lsp.buf.clear_references,
            })

            vim.api.nvim_create_autocmd('LspDetach', {
              group = vim.api.nvim_create_augroup('lsp-detach', { clear = true }),
              callback = function(event2)
                vim.lsp.buf.clear_references()
                vim.api.nvim_clear_autocmds { group = 'lsp-highlight', buffer = event2.buf }
              end,
            })
          end

          if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
            map('<leader>th', function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
            end, '[T]oggle Inlay [H]ints')
          end
        end,
      })

      -- Diagnostics appear in a float when the cursor rests on a line, not inline.
      vim.diagnostic.config {
        severity_sort = true,
        float = {
          border = 'rounded',
          source = 'if_many',
          max_width = 80,
          max_height = 15,
          focusable = false,
          style = 'minimal',
        },
        underline = { severity = vim.diagnostic.severity.ERROR },
        signs = vim.g.have_nerd_font and {
          text = {
            [vim.diagnostic.severity.ERROR] = '󰅚 ',
            [vim.diagnostic.severity.WARN] = '󰀪 ',
            [vim.diagnostic.severity.INFO] = '󰋽 ',
            [vim.diagnostic.severity.HINT] = '󰌶 ',
          },
        } or {},
        virtual_text = false,
      }
      vim.api.nvim_create_autocmd('CursorHold', {
        callback = function()
          vim.diagnostic.open_float(nil, { focusable = false })
        end,
      })

      vim.lsp.config('ts_ls', {
        filetypes = { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' },
      })

      vim.lsp.config('lua_ls', {
        settings = {
          Lua = {
            completion = { callSnippet = 'Replace' },
          },
        },
      })

      vim.lsp.config('pylsp', {
        settings = {
          pylsp = {
            plugins = {
              pyflakes = { enabled = false },
              pycodestyle = { enabled = false },
              mccabe = { enabled = false },
            },
          },
        },
      })

      -- Project-specific servers can instead come from a Direnv development shell.
      vim.lsp.enable {
        'clangd',
        'pyright',
        'ts_ls',
        'lua_ls',
        'pylsp',
        'bashls',
        'yamlls',
        'taplo',
      }

      -- Racket is optional and managed outside Home Manager. Only probe for its
      -- language server when opening Racket, and quietly skip it if unavailable.
      vim.api.nvim_create_autocmd('FileType', {
        pattern = 'racket',
        once = true,
        callback = function()
          local racket = vim.fn.exepath 'racket'
          if racket == '' then
            return
          end

          vim.system({ racket, '-e', '(collection-file-path "main.rkt" "racket-langserver")' }, { timeout = 5000 }, function(result)
            if result.code == 0 then
              vim.schedule(function()
                vim.lsp.config('racket_langserver', {
                  cmd = { racket, '--lib', 'racket-langserver' },
                  filetypes = { 'racket' },
                })
                vim.lsp.enable 'racket_langserver'
              end)
            end
          end)
        end,
      })
    end,
  },
}
