# neovim-settings

Despite the name, this is the whole terminal setup: Fish, tmux, Neovim, Kitty,
jj/git, Starship, and assorted command-line tools, installed the same way on
macOS and Linux.

- **What's installed:** [INSTALLED.md](INSTALLED.md) (generated, always current)
- **How each part works, in detail:** [docs/](#other-documents)

## How it works

[Nix](https://nixos.org) installs the packages and
[Home Manager](https://github.com/nix-community/home-manager) puts the
configuration in place. `flake.nix` defines one target per kind of machine:

| Target | Machine |
| --- | --- |
| `spenser@macos` | Apple Silicon Mac |
| `spenser@linux` | x86-64 Linux |
| `spenser@linux-kde` | x86-64 Linux with KDE Plasma (adds keyboard shortcuts) |

Each target starts from `home/common.nix`. It lists the packages, and it reads
the config files in this repository (`tmux/common.conf`, `starship/starship.toml`,
…). Applying a target copies those files into the Nix store and links them into
your home directory.

So, the rule: **edit files here, then apply.** The files in `~/.config` are
read-only links, and changes in this repository do nothing until you apply them.
The checkout can live anywhere.

## Setting up a new machine

### macOS (Apple Silicon)

1. Install the command-line developer tools (git, python3):
   `xcode-select --install`
2. Clone this repository. Use HTTPS if SSH keys aren't set up yet:
   `git clone https://github.com/spenserlaier/neovim-settings.git`
3. Run `./install.sh` from the checkout. It installs Nix (asks for your
   password), then applies `spenser@macos`.
4. Optional: install [Homebrew](https://brew.sh), then
   `brew bundle --file Brewfile` for Kitty and Thunderbird.
5. Log out and back in so every app sees `EDITOR` and the other variables.

### Linux (Fedora and similar)

1. Install git and Kitty from the system package manager, e.g.
   `sudo dnf install git kitty`. Kitty comes from the distribution so it uses
   the system's graphics drivers.
2. Clone the repository and run `./install.sh`. It installs Nix and picks
   `spenser@linux-kde` when you are in a KDE session, otherwise `spenser@linux`.
3. Once per machine, let Nix programs (such as Sioyek) use the graphics
   drivers: `sudo "$(command -v non-nixos-gpu-setup)"`
4. Log out and back in.

**Bazzite** needs `/nix` set up by hand first. `install.sh` stops and points you
to the steps in [docs/install.md](docs/install.md#bazzite).

### After either install

- **Existing config files:** if Home Manager reports that a file such as
  `~/.config/fish/config.fish` is in the way, move it aside and rerun
  `./install.sh`. On a machine with older dotfiles, `./install.sh --dry-run`
  first shows what would change.
- **Shell:** Kitty and tmux start Fish themselves, so the login shell can stay
  as it is.
- **Neovim:** the first `nvim` launch downloads the remaining plugins. This
  needs a network connection.
- **Sign-ins:** run `codex` once to log in. `opencode-local` needs the desktop
  SSH key at `~/.ssh/id_ed25519_desktop` (details in [docs/opencode.md](docs/opencode.md)).
- **Using jj in the checkout:** `jj git init --colocate`

## Day to day

| To… | Run |
| --- | --- |
| Apply changes | `./install.sh` (safe to rerun) or `home-manager switch --flake 'path:.#spenser@macos'` |
| Check everything before committing | `./verify.sh` |
| Refresh INSTALLED.md after adding or removing something | `scripts/inventory.py` |
| Update all packages | `nix flake update`, then apply, then `scripts/inventory.py` |
| See tmux and shell shortcuts | `cheat-sheet` (or `cheat-sheet tmux`, `cheat-sheet fish`) |
| Keep Neovim plugin updates | After `:Lazy update`, copy `~/.local/share/nvim/lazy-lock.json` to `nvim/lazy-lock.json` |

Flake commands use `path:.` rather than `.`. Otherwise Nix only sees files
that git already tracks, which misses jj working-copy changes and new files.

## Where things are

| To change… | Edit |
| --- | --- |
| Installed packages, Git settings, which files get linked | `home/common.nix` |
| Fish: aliases, `nvim`/`rgi`/`fdi` pickers, key bindings | `fish/interactive.fish` |
| Fish functions installed on their own (`opi`, `codex`) | `fish/functions/` (and list them in `home/common.nix`) |
| tmux settings and shortcuts | `tmux/common.conf` |
| tmux pickers, Quick Jump, status markers (Python) | `tmux/scripts/`; shell-command reporting in `fish/tmux-status.fish` |
| Neovim settings and keymaps | `nvim/lua/config/` |
| Neovim plugins (one file per topic: lsp, telescope, git, …) | `nvim/lua/plugins/` ([docs/neovim.md](docs/neovim.md#where-things-are)) |
| Neovim language servers and Tree-sitter parsers | `programs.neovim` in `home/common.nix` |
| Prompt | `starship/starship.toml` |
| jj aliases and settings | `jujutsu/.jjconfig.toml` |
| Kitty | `kitty/` |
| Atuin, Yazi, OpenCode | `atuin/`, `yazi/`, `opencode/` |
| Fonts | `home/fonts.nix` |
| KDE shortcuts | `home/kde.nix` |
| Pinned Codex and Atuin versions | `home/codex-package.nix`, `home/atuin-package.nix` |
| Everything else's version | `flake.lock` (via `nix flake update`) |
| Mac apps outside Nix | `Brewfile` |

Scripts behind commands live in `scripts/`, next to their tests
(`scripts/test-*.py`). `verify.sh` doesn't run those tests; run them directly,
e.g. `python3 scripts/test-jjr.py`.

## Other documents

- [docs/install.md](docs/install.md): installing in detail, Bazzite, GPU drivers, updating
- [docs/shell.md](docs/shell.md): Fish, pickers (`nvim`, `rgi`, `fdi`, `opi`), vi mode, Yazi
- [docs/tmux.md](docs/tmux.md): sessions, Quick Jump, status bar markers
- [docs/jj.md](docs/jj.md): `jjr`, jj aliases, workspaces, the prompt
- [docs/neovim.md](docs/neovim.md): what Nix vs lazy.nvim installs, plugin versions
- [docs/kitty.md](docs/kitty.md): Kitty, link opening, fonts, colors
- [docs/desktop.md](docs/desktop.md): Sioyek, Thunderbird, KDE settings
- [docs/opencode.md](docs/opencode.md): OpenCode with the desktop's model
- [nvim/RACKET.md](nvim/RACKET.md): optional Racket support
- [docs/bazzite-migration-log.md](docs/bazzite-migration-log.md): record of the
  Bazzite migration (historical; mentions since-removed tools such as Ranger)
