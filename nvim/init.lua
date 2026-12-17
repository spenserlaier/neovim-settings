-- Leader must be set before plugins load.
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.g.have_nerd_font = true
vim.opt.termguicolors = true

-- [[ Options ]]

vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.softtabstop = 4
vim.o.expandtab = true
vim.o.smartindent = true

vim.o.number = true
vim.o.relativenumber = true
vim.o.mouse = 'a'
vim.o.showmode = false -- the statusline shows it

-- Disable netrw; Oil handles directories.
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

-- [[ Keymaps ]]

vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- [[ Autocommands ]]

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

-- [[ Plugins (lazy.nvim) ]]

local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = 'https://github.com/folke/lazy.nvim.git'
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', lazyrepo, lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end

---@type vim.Option
local rtp = vim.opt.rtp
rtp:prepend(lazypath)

-- Home Manager keeps the config in the read-only Nix store. Seed a writable
-- lockfile once so first-run installs and later updates can record versions.
local lazy_lockfile = vim.fn.stdpath 'data' .. '/lazy-lock.json'
if not vim.uv.fs_stat(lazy_lockfile) then
  vim.fn.mkdir(vim.fn.stdpath 'data', 'p')
  vim.fn.writefile(vim.fn.readfile(vim.fn.stdpath 'config' .. '/lazy-lock.json'), lazy_lockfile)
end

require('lazy').setup({
  'NMAC427/guess-indent.nvim', -- Detect tabstop and shiftwidth automatically
  'https://github.com/stevearc/oil.nvim',
  'https://github.com/flazz/vim-colorschemes',
  {
    'andymass/vim-matchup',
    event = 'BufReadPost',
    init = function()
      vim.g.matchup_matchparen_stopline = 40000
      vim.g.matchup_matchparen_timeout = 50000
      vim.g.matchup_motion_timeout = 50000
      vim.g.matchup_matchparen_deferred = 1
      -- Show the start of a block in a popup when it is off-screen.
      vim.g.matchup_matchparen_offscreen = { method = 'popup' }
    end,
    config = function()
      require('custom.delimiter_tint').setup()
    end,
  },

  { -- Git signs in the gutter; keymaps are in lua/kickstart/plugins/gitsigns.lua
    'lewis6991/gitsigns.nvim',
    opts = {
      signs = {
        add = { text = '+' },
        change = { text = '~' },
        delete = { text = '_' },
        topdelete = { text = '‾' },
        changedelete = { text = '~' },
      },
    },
  },

  { -- Shows pending keybinds
    'folke/which-key.nvim',
    event = 'VimEnter',
    opts = {
      delay = 0,
      spec = {
        { '<leader>s', group = '[S]earch' },
        { '<leader>t', group = '[T]oggle' },
        { '<leader>h', group = 'Git [H]unk', mode = { 'n', 'v' } },
      },
    },
  },

  {
    'ThePrimeagen/harpoon',
    branch = 'harpoon2',
    dependencies = { 'nvim-lua/plenary.nvim' },
  },

  { -- Fuzzy finder
    'nvim-telescope/telescope.nvim',
    event = 'VimEnter',
    dependencies = {
      'nvim-lua/plenary.nvim',
      {
        'nvim-telescope/telescope-fzf-native.nvim',
        build = 'make',
        cond = function()
          return vim.fn.executable 'make' == 1
        end,
      },
      { 'nvim-telescope/telescope-ui-select.nvim' },
      { 'nvim-tree/nvim-web-devicons', enabled = vim.g.have_nerd_font },
    },
    config = function()
      require('telescope').setup {
        defaults = {
          path_display = { 'smart' },
          preview_title = true,
          layout_config = {
            horizontal = {
              width = 0.99,
              height = 0.98,
              preview_cutoff = 0,
            },
          },
        },
        pickers = { colorscheme = {
          enable_preview = true,
        } },
        extensions = {
          ['ui-select'] = {
            require('telescope.themes').get_dropdown(),
          },
        },
      }

      pcall(require('telescope').load_extension, 'fzf')
      pcall(require('telescope').load_extension, 'ui-select')

      local builtin = require 'telescope.builtin'

      -- List the buffer's git hunks. gitsigns fills the quickfix list
      -- asynchronously, so poll for the change before opening it.
      vim.keymap.set('n', '<leader>sh', function()
        local get_qf_state = function()
          local qf = vim.fn.getqflist { id = 0, changedtick = 1 }
          return tostring(qf.id) .. '-' .. tostring(qf.changedtick)
        end

        local initial_state = get_qf_state()
        require('gitsigns').setqflist('all', { open = false })

        local attempts = 0
        local function check_state()
          attempts = attempts + 1
          if get_qf_state() ~= initial_state then
            if #vim.fn.getqflist() > 0 then
              require('telescope.builtin').quickfix()
            else
              print 'No hunks found.'
            end
          elseif attempts < 50 then
            -- Check every 10ms, up to 500ms.
            vim.defer_fn(check_state, 10)
          else
            -- Likely zero hunks: gitsigns didn't update the list.
            print 'No hunks found (timeout).'
          end
        end

        check_state()
      end, { desc = '[S]earch [H]unks' })
      vim.keymap.set('n', '<leader>sk', builtin.keymaps, { desc = '[S]earch [K]eymaps' })
      vim.keymap.set('n', '<leader>sf', builtin.find_files, { desc = '[S]earch [F]iles' })
      vim.keymap.set('n', '<leader>ss', builtin.builtin, { desc = '[S]earch [S]elect Telescope' })
      vim.keymap.set('n', '<leader>sw', builtin.grep_string, { desc = '[S]earch current [W]ord' })
      vim.keymap.set('n', '<leader>sg', builtin.live_grep, { desc = '[S]earch by [G]rep' })
      vim.keymap.set('n', '<leader>sd', builtin.diagnostics, { desc = '[S]earch [D]iagnostics' })
      vim.keymap.set('n', '<leader>sr', builtin.resume, { desc = '[S]earch [R]esume' })
      vim.keymap.set('n', '<leader>s.', builtin.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
      vim.keymap.set('n', '<leader><leader>', builtin.buffers, { desc = '[ ] Find existing buffers' })
      vim.keymap.set('n', '<leader>sb', builtin.current_buffer_fuzzy_find, { desc = '[S]earch current [B]uffer' })

      vim.keymap.set('n', '<leader>/', function()
        builtin.current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
          winblend = 10,
          previewer = false,
        })
      end, { desc = '[/] Fuzzily search in current buffer' })

      vim.keymap.set('n', '<leader>s/', function()
        builtin.live_grep {
          grep_open_files = true,
          prompt_title = 'Live Grep in Open Files',
        }
      end, { desc = '[S]earch [/] in Open Files' })

      vim.keymap.set('n', '<leader>sn', function()
        builtin.find_files { cwd = vim.fn.stdpath 'config' }
      end, { desc = '[S]earch [N]eovim files' })
    end,
  },

  -- [[ LSP ]]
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

      vim.api.nvim_create_autocmd('CursorHold', {
        callback = function()
          vim.diagnostic.open_float(nil, { focusable = false })
        end,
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

      -- LSP executables are supplied by Home Manager. Project-specific servers
      -- can instead be supplied by a Direnv development shell.
      local servers = {
        'clangd',
        'pyright',
        'ts_ls',
        'lua_ls',
        'pylsp',
        'bashls',
        'yamlls',
        'taplo',
      }

      vim.lsp.enable(servers)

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

  { -- Formatting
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
        python = { 'darker' }, -- supplied per project, e.g. by a Direnv shell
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

  { -- Completion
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

  {
    'NLKNguyen/papercolor-theme',
  },

  -- Highlight TODO, NOTE, etc. in comments
  { 'folke/todo-comments.nvim', event = 'VimEnter', dependencies = { 'nvim-lua/plenary.nvim' }, opts = { signs = false } },

  -- Surroundings: ys{motion}{char} adds, ds{char} deletes, cs{old}{new} replaces.
  {
    'https://github.com/kylechui/nvim-surround',
    opts = {},
  },

  {
    'echasnovski/mini.nvim',
    config = function()
      -- Better around/inside text objects, e.g. va) yinq ci'
      require('mini.ai').setup { n_lines = 500 }

      local statusline = require 'mini.statusline'
      statusline.setup { use_icons = vim.g.have_nerd_font }

      -- Show the cursor location as LINE:COLUMN.
      ---@diagnostic disable-next-line: duplicate-set-field
      statusline.section_location = function()
        return '%2l:%-2v'
      end
    end,
  },
  {
    'folke/flash.nvim',
    event = 'VeryLazy',
    ---@type Flash.Config
    opts = {},
    keys = {
      {
        's',
        mode = { 'n', 'x', 'o' },
        function()
          require('flash').jump()
        end,
        desc = 'Flash',
      },
      {
        'S',
        mode = { 'n', 'x', 'o' },
        function()
          require('flash').treesitter()
        end,
        desc = 'Flash Treesitter',
      },
      {
        'r',
        mode = 'o',
        function()
          require('flash').remote()
        end,
        desc = 'Remote Flash',
      },
      {
        'R',
        mode = { 'o', 'x' },
        function()
          require('flash').treesitter_search()
        end,
        desc = 'Treesitter Search',
      },
      {
        '<c-s>',
        mode = { 'c' },
        function()
          require('flash').toggle()
        end,
        desc = 'Toggle Flash Search',
      },
    },
  },
  {
    'nvim-treesitter/nvim-treesitter-textobjects',
    branch = 'main',
    config = function()
      require('nvim-treesitter-textobjects').setup {
        select = {
          enable = true,
          lookahead = true,
        },
      }

      local ts_select = require 'nvim-treesitter-textobjects.select'
      local ts_move = require 'nvim-treesitter-textobjects.move'

      vim.keymap.set({ 'x', 'o' }, 'af', function()
        ts_select.select_textobject('@function.outer', 'textobjects')
      end, { desc = 'Select outer part of a function' })

      vim.keymap.set({ 'x', 'o' }, 'if', function()
        ts_select.select_textobject('@function.inner', 'textobjects')
      end, { desc = 'Select inner part of a function' })

      vim.keymap.set({ 'x', 'o' }, 'ac', function()
        ts_select.select_textobject('@class.outer', 'textobjects')
      end, { desc = 'Select outer part of a class' })

      vim.keymap.set({ 'x', 'o' }, 'ic', function()
        ts_select.select_textobject('@class.inner', 'textobjects')
      end, { desc = 'Select inner part of a class' })

      vim.keymap.set('n', ']f', function()
        ts_move.goto_next_start('@function.outer', 'textobjects')
      end, { desc = 'Next function start' })

      vim.keymap.set('n', ']c', function()
        ts_move.goto_next_start('@class.outer', 'textobjects')
      end, { desc = 'Next class start' })

      vim.keymap.set('n', '[f', function()
        ts_move.goto_previous_start('@function.outer', 'textobjects')
      end, { desc = 'Previous function start' })

      vim.keymap.set('n', '[c', function()
        ts_move.goto_previous_start('@class.outer', 'textobjects')
      end, { desc = 'Previous class start' })
    end,
  },

  -- Ctrl-h/j/k/l move between Neovim splits and tmux panes.
  { 'christoomey/vim-tmux-navigator' },

  require 'kickstart.plugins.indent_line',
  require 'kickstart.plugins.lint',
  require 'kickstart.plugins.autopairs',
  require 'kickstart.plugins.neo-tree',
  require 'kickstart.plugins.gitsigns',

  {
    'zaldih/themery.nvim',
    cmd = 'Themery',
    dependencies = {
      { 'folke/tokyonight.nvim', lazy = false },
      { 'catppuccin/nvim', name = 'catppuccin', lazy = false },
      { 'ellisonleao/gruvbox.nvim', lazy = false },
      { 'EdenEast/nightfox.nvim', lazy = false },
      { 'rebelot/kanagawa.nvim', lazy = false },
      { 'navarasu/onedark.nvim', lazy = false },
      { 'Mofiqul/dracula.nvim', lazy = false },
      { 'shaunsingh/nord.nvim', lazy = false },
      { 'audibleblink/hackthebox.vim', lazy = false },
    },
    config = function()
      require('themery').setup {
        themes = vim.fn.getcompletion('', 'color'),
        livePreview = true,
      }
    end,
  },
  { -- Pins the enclosing function/class to the top of the window
    'nvim-treesitter/nvim-treesitter-context',
    event = 'BufReadPre',
    opts = {
      enable = true,
      max_lines = 2,
      trim_scope = 'outer',
      mode = 'cursor',
    },
    config = function(_, opts)
      require('treesitter-context').setup(opts)
      -- Set here rather than in `keys` so it registers reliably.
      vim.keymap.set('n', '[u', function()
        require('treesitter-context').go_to_context(vim.v.count1)
      end, { desc = 'Jump Up to Context' })
    end,
  },
}, {
  lockfile = lazy_lockfile,
  -- Preserve native packages supplied through Home Manager's pack/hm/start.
  performance = {
    reset_packpath = false,
  },
})

-- [[ Harpoon ]]

local harpoon = require 'harpoon'

vim.keymap.set('n', '<leader>ha', function()
  harpoon:list():add()
end, { desc = 'Harpoon: [A]dd file' })

vim.keymap.set('n', '<leader>hm', function()
  harpoon.ui:toggle_quick_menu(harpoon:list())
end, { desc = 'Harpoon: [M]enu' })

-- <leader>1..4 rather than Harpoon's suggested <C-h/t/n/s>, which would
-- shadow split navigation.
vim.keymap.set('n', '<leader>1', function()
  harpoon:list():select(1)
end, { desc = 'Harpoon: File 1' })
vim.keymap.set('n', '<leader>2', function()
  harpoon:list():select(2)
end, { desc = 'Harpoon: File 2' })
vim.keymap.set('n', '<leader>3', function()
  harpoon:list():select(3)
end, { desc = 'Harpoon: File 3' })
vim.keymap.set('n', '<leader>4', function()
  harpoon:list():select(4)
end, { desc = 'Harpoon: File 4' })

vim.keymap.set('n', '<C-S-P>', function()
  harpoon:list():prev()
end, { desc = 'Harpoon: previous file' })
vim.keymap.set('n', '<C-S-N>', function()
  harpoon:list():next()
end, { desc = 'Harpoon: next file' })

-- [[ Oil ]]

require('oil').setup()
vim.api.nvim_create_user_command('E', 'Oil', {})

-- [[ Quickfix ]]

vim.keymap.set('n', '<leader>q', function()
  local qf_open = false
  for _, win in pairs(vim.fn.getwininfo()) do
    if win.quickfix == 1 then
      qf_open = true
    end
  end

  if qf_open then
    vim.cmd 'cclose'
  else
    vim.cmd 'copen'
  end
end, { desc = 'Toggle [Q]uickfix List' })

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'qf',
  callback = function(event)
    vim.keymap.set('n', 'q', '<cmd>close<CR>', { buffer = event.buf, silent = true })
    -- Open the entry but keep focus in the list, to check several in a row.
    vim.keymap.set('n', '<CR>', '<CR><C-w>p', { buffer = event.buf })
    vim.opt_local.buflisted = false
  end,
})
vim.keymap.set('n', '<C-n>', ':cnext<CR>', { desc = 'Next Quickfix Item' })
vim.keymap.set('n', '<C-p>', ':cprev<CR>', { desc = 'Prev Quickfix Item' })

-- [[ Miscellaneous ]]

vim.keymap.set('n', "''", '<C-^>', { desc = 'Switch to alternate file' })
-- '/' in visual mode searches only within the selection.
vim.keymap.set('x', '/', '<Esc>/\\%V', { desc = 'Search within selection' })

vim.cmd.colorscheme 'catppuccin'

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
