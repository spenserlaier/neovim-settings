-- Completion, snippets, and docstring generation.

return {
  {
    'saghen/blink.cmp',
    event = 'VimEnter',
    version = '1.*',
    dependencies = {
      {
        'L3MON4D3/LuaSnip',
        version = '2.*',
        -- Builds regex support for snippets.
        build = (function()
          if vim.fn.executable 'make' == 0 then
            return
          end
          return 'make install_jsregexp'
        end)(),
        dependencies = {
          {
            'rafamadriz/friendly-snippets',
            config = function()
              require('luasnip.loaders.from_vscode').lazy_load()
            end,
          },
        },
        opts = {},
      },
      'folke/lazydev.nvim',
    },
    --- @module 'blink.cmp'
    --- @type blink.cmp.Config
    opts = {
      -- Enter accepts; Tab/Shift-Tab cycle items and jump through snippets.
      -- Ctrl-Space opens the menu or docs, Ctrl-E hides it, Ctrl-K toggles signature help.
      keymap = {
        preset = 'enter',
        ['<Tab>'] = { 'select_next', 'snippet_forward', 'fallback' },
        ['<S-Tab>'] = { 'select_prev', 'snippet_backward', 'fallback' },
      },

      appearance = {
        nerd_font_variant = 'mono',
      },

      completion = {
        documentation = { auto_show = true, auto_show_delay_ms = 500 },
      },

      sources = {
        default = { 'lsp', 'path', 'snippets', 'lazydev' },
        providers = {
          lazydev = { module = 'lazydev.integrations.blink', score_offset = 100 },
        },
      },

      snippets = { preset = 'luasnip' },

      -- The Lua matcher avoids downloading blink's prebuilt Rust binary.
      fuzzy = { implementation = 'lua' },

      signature = { enabled = true },
    },
  },

  { -- Docstring generation
    'danymat/neogen',
    config = true,
    keys = {
      {
        '<leader>nf',
        function()
          require('neogen').generate()
        end,
        desc = '[N]eogen: Generate [F]unction Docstring',
      },
    },
    opts = {
      snippet_engine = 'luasnip',
      languages = {
        python = {
          template = {
            annotation_convention = 'numpydoc', -- or "google_docstrings", "sphinx"
          },
        },
      },
    },
  },
}
