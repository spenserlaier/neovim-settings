# Desktop apps and settings

## Sioyek (PDF and EPUB viewer)

Installed by Nix on both platforms (`home/sioyek.nix`) and made the default
viewer during activation, so `open`, `xdg-open`, Yazi, `opi`, and Kitty links all
reach it.

- **Linux:** default for PDF and EPUB (in `~/.config/mimeapps.list`). Its
  desktop entry uses an absolute path, because the desktop session may not have
  Nix's `PATH`. On machines with the Nvidia driver it renders on the CPU,
  which is fine since page rendering is CPU work anyway (see
  [install.md](install.md#linux-graphics-drivers-for-nix-programs)).
- **macOS:** default for PDF only; EPUB keeps the system default. Delete any
  separately installed `/Applications/sioyek.app`, because macOS may open
  either copy.

## Thunderbird

From Nix on Linux, from Homebrew on macOS.

## KDE Plasma

The `spenser@linux-kde` target (`home/kde.nix`) sets:

- Caps Lock acts as Escape. This replaces any other keyboard (XKB) options.
- Ctrl+Alt+T opens Kitty instead of Konsole.

Other Plasma settings are left alone. Log out and back in if the keyboard change
doesn't apply.

Other desktops would need their own module: GNOME through `dconf.settings`
(`xkb-options` and a custom keybinding). macOS has no managed equivalent.
