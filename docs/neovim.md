# Neovim

The configuration is `nvim/init.lua` plus modules in `nvim/lua/`. Home Manager
links the whole `nvim/` directory to `~/.config/nvim`.

## Who installs what

| Piece | Installed by | Where to change it |
| --- | --- | --- |
| Neovim itself | Nix | `programs.neovim` in `home/common.nix` |
| Tree-sitter and its parsers | Nix | the `withPlugins` list in `home/common.nix` |
| Language servers, formatters, linters | Nix (on Neovim's `PATH` only) | `extraPackages` in `home/common.nix` |
| All other plugins | lazy.nvim, on first launch | `nvim/init.lua`; versions in `nvim/lazy-lock.json` |

Language servers are enabled directly with `vim.lsp.enable`; there is no Mason.
Project-specific tools (such as the `darker` Python formatter) come from the
project's Direnv shell.

The current list of everything is in [INSTALLED.md](../INSTALLED.md#neovim).

## Plugin versions

`~/.config/nvim` is read-only, so lazy.nvim keeps its working lockfile at
`~/.local/share/nvim/lazy-lock.json`. On first launch it is copied from
`nvim/lazy-lock.json`; after that, `:Lazy update` changes only the working copy.

To keep updated versions, copy the working lockfile back into the repository:

```sh
cp ~/.local/share/nvim/lazy-lock.json nvim/lazy-lock.json
```

## Providers

The Node, Python, Ruby, and Perl providers are turned off. Home Manager passes
that setting through the `nvim` wrapper (`sideloadInitLua`), because this
repository provides its own `init.lua`.

## Racket

Optional; see [nvim/RACKET.md](../nvim/RACKET.md).
