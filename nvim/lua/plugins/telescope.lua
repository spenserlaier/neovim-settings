-- Fuzzy finder. Keymaps start with <leader>s ("search").

return {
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
            builtin.quickfix()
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
    vim.keymap.set('n', '<leader>sc', builtin.colorscheme, { desc = '[S]earch [C]olorschemes' })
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
}
