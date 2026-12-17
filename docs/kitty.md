# Kitty, fonts, and colors

Kitty's settings are in `kitty/`. Kitty itself comes from Homebrew on macOS and
from the distribution on Linux (so it uses the system's graphics drivers);
everything else here comes from Nix.

## Quick reference

| Keys | Action |
| --- | --- |
| Ctrl-Shift-C / V | Copy / paste |
| Ctrl-Shift-F | Open the scrollback in a pager |
| Ctrl-Shift-P, then F | Pick a file path on screen and open it in Neovim |
| Ctrl-Shift-P, then N | Pick a file path on screen and type it at the prompt |
| Cmd-click (macOS) or Ctrl-click | Open a link |

Tabs and windows are left to tmux.

## Opening links

Clicking a file link (for example in `ls` output, which `eza` makes clickable)
follows `kitty/open-actions.conf`:

- A directory opens a new Kitty window there.
- `file.py:42` opens Neovim at line 42.
- Documents, images, audio and video open in the system default app (Sioyek for
  PDF and EPUB).
- Anything else opens in Neovim.

## Shell

Kitty starts Fish from `~/.nix-profile/bin` directly, so the managed shell and
prompt load even when the login shell is something else.

## Fonts

Installed by `home/fonts.nix`:

- **CaskaydiaCove Nerd Font**: text and icons.
- **Noto Sans Symbols 2**: Unicode symbols. A build step reads which characters
  the font actually has and writes `kitty/symbol-fonts.conf` mapping them.
- **FiraCode Nerd Font**: only for `∅` (jj's "no description"), which neither
  of the others has.

The font size is 24 on macOS and 20 on Linux.

## Colors

Kitty uses Catppuccin Mocha (`kitty/current-theme.conf`). Shell programs and
tmux use Kitty's colors; Neovim sets Catppuccin separately in `nvim/init.lua`.
