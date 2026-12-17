# Neovim

Home Manager links the whole `nvim/` directory to `~/.config/nvim`.

## Where things are

| File | Contents |
| --- | --- |
| `nvim/init.lua` | Entry point: leader key, loads the rest, sets the colorscheme |
| `nvim/lua/config/options.lua` | Editor options, undo, clipboard |
| `nvim/lua/config/keymaps.lua` | Keymaps not tied to a plugin (quickfix, alternate file, …) |
| `nvim/lua/config/autocmds.lua` | Tree-sitter highlighting, yank highlight, Markdown prose mode |
| `nvim/lua/config/lazy.lua` | Installs lazy.nvim and loads `lua/plugins/` |
| `nvim/lua/plugins/lsp.lua` | Language servers, diagnostics, LSP keymaps (`gd`, `gr`, `K`, …) |
| `nvim/lua/plugins/completion.lua` | blink.cmp, snippets, neogen |
| `nvim/lua/plugins/formatting.lua` | conform (format on save, `<leader>f`) and nvim-lint |
| `nvim/lua/plugins/telescope.lua` | Fuzzy finding, the `<leader>s…` keys |
| `nvim/lua/plugins/git.lua` | gitsigns: gutter signs, `]h`/`[h`, `<leader>hp`/`hr` |
| `nvim/lua/plugins/navigation.lua` | Harpoon, Oil, Flash, tmux pane navigation |
| `nvim/lua/plugins/editing.lua` | Pairs, surround, matchup, text objects, mini.nvim, statusline |
| `nvim/lua/plugins/ui.lua` | which-key, indent guides, sticky context |
| `nvim/lua/plugins/colorschemes.lua` | Installed colorschemes |
| `nvim/lua/custom/` | Helper modules (Racket formatter, delimiter colors) |

To add a plugin, add a spec to the matching file in `lua/plugins/` (or a new
file there; lazy.nvim loads them all). Every keymap has a description, so
`<leader>sk` searches all of them, and which-key shows them after a pause.

## Who installs what

| Piece | Installed by | Where to change it |
| --- | --- | --- |
| Neovim itself | Nix | `programs.neovim` in `home/common.nix` |
| Tree-sitter and its parsers | Nix | the `withPlugins` list in `home/common.nix` |
| Language servers, formatters, linters | Nix (on Neovim's `PATH` only) | `extraPackages` in `home/common.nix` |
| All other plugins | lazy.nvim, on first launch | `nvim/lua/plugins/`; versions in `nvim/lazy-lock.json` |

Language servers are enabled directly with `vim.lsp.enable`; there is no Mason.
Project-specific tools (such as the `darker` Python formatter) come from the
project's Direnv shell. The full list is in [INSTALLED.md](../INSTALLED.md#neovim).

## Harpoon

A short list of files per project that you jump between directly.

| Keys | Action |
| --- | --- |
| `<leader>ma` | Add the current file |
| `<leader>mm` | Show the list (edit it like a buffer to reorder or remove) |
| `<leader>1`–`4` | Jump to file 1–4 |
| Ctrl-Shift-P / N | Previous / next file in the list |

## Oil

Opening a directory (`nvim .`, `:e somedir`, or `:E` for the current file's
directory) shows it as an editable buffer. Rename a file by editing its line,
delete by deleting the line, create by adding a line (end with `/` for a
directory), then `:w` to apply; Oil asks for confirmation first. `-` goes to the
parent directory, Enter opens the entry, `g?` lists the rest.

## Colorschemes

Catppuccin is set at the end of `nvim/init.lua`. `<leader>sc` lists every
installed colorscheme with a live preview; the alternatives (Dracula, Tokyo
Night, Kanagawa, Gruvbox, Nightfox) load only when picked. Picking one lasts for
the session; to keep it, change the line in `init.lua`. To install another,
add it to `nvim/lua/plugins/colorschemes.lua`.

## Plugin versions

`~/.config/nvim` is read-only, so lazy.nvim keeps its working lockfile at
`~/.local/share/nvim/lazy-lock.json`. On first launch it is copied from
`nvim/lazy-lock.json`; after that, `:Lazy update` changes only the working copy.

To keep updated versions, copy the working lockfile back into the repository:

```sh
cp ~/.local/share/nvim/lazy-lock.json nvim/lazy-lock.json
```

After removing a plugin, run `:Lazy clean` and remove its entry from
`nvim/lazy-lock.json` too.

## Providers

The Node, Python, Ruby, and Perl providers are turned off. Home Manager passes
that setting through the `nvim` wrapper (`sideloadInitLua`), because this
repository provides its own `init.lua`.

## Racket

Optional; see [nvim/RACKET.md](../nvim/RACKET.md).
