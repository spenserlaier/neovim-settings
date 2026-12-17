# Installing and maintaining

The short version is in the [README](../README.md#setting-up-a-new-machine).
This page has the details and the special cases.

## What `install.sh` does

1. Picks the target from the machine (`scripts/home-target.sh`, shared with
   `verify.sh`): `spenser@macos` on Apple Silicon, `spenser@linux-kde` on x86-64
   Linux when `XDG_CURRENT_DESKTOP` contains `KDE`, otherwise `spenser@linux`.
2. Installs Nix if it is missing:
   - Linux with SELinux (enforcing or permissive): the Determinate installer,
     which includes the SELinux policy.
   - Bazzite: never; it only checks the hand-made setup (see below).
   - Everything else: the official multi-user installer.
3. Runs `home-manager switch` for the target. The first run bootstraps Home
   Manager with `nix run`; later runs use the installed `home-manager`.

It is safe to rerun at any time; that is also the easiest way to apply changes.
`./install.sh --dry-run` prints what step 3 would do without changing anything.

To pick a target yourself (for example over SSH, where `XDG_CURRENT_DESKTOP` is
unset):

```sh
home-manager switch --flake 'path:.#spenser@linux-kde'
```

## When activation complains about existing files

Home Manager checks for files in the way before it changes anything, and
refuses to overwrite files it doesn't own. Move the named file aside (keep it
until the new setup works) and rerun `./install.sh`.

One case it can't catch: an old symlink such as `~/.config/fish` pointing into
this checkout. Home Manager would follow it and write into the repository.
On a machine with older dotfiles, move such links aside first, and use
`./install.sh --dry-run` to look over the planned changes before the first
real run.

## Linux: graphics drivers for Nix programs

Programs built by Nix can't load the distribution's OpenGL drivers on their own.
Run this once per machine after the first activation:

```sh
sudo "$(command -v non-nixos-gpu-setup)"
```

It links Nix's Mesa drivers to `/run/opengl-driver` and installs a
`systemd-tmpfiles` rule that recreates the link at boot. Activation prints a
reminder if it is missing or if a package update means it must be run again.

Mesa covers AMD and Intel. The proprietary Nvidia driver isn't set up, because
its Nix libraries would have to match the host driver exactly and would break on
every driver update. On Nvidia machines, programs that need OpenGL use Mesa's
CPU renderer instead (see Sioyek in [desktop.md](desktop.md)).

## Bazzite

Bazzite's root filesystem is read-only, so `/nix` has to be set up before
anything else. `install.sh` checks for this and stops if it is missing.

1. Make the root filesystem transient so `/nix` can be mounted: add
   `[root] transient = true` to `/etc/ostree/prepare-root.conf`, keeping the
   existing composefs and read-only sysroot settings. Track it with
   `rpm-ostree initramfs-etc` and reboot. The tested sequence, including how to
   roll back the boot change, is in the
   [migration log](bazzite-migration-log.md).
2. Install Nix with the Determinate `ostree` planner. Review its plan before
   accepting:

   ```sh
   curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install ostree
   ```

3. Reboot and check: `/nix` is mounted read-write from `/var/home/nix`,
   `nix --version` works, and `nix run nixpkgs#hello` succeeds.
4. Run `./install.sh` (after `./install.sh --dry-run` if the machine has older
   dotfiles). On Bazzite it checks the `/nix` mount and refuses to install Nix
   itself; otherwise it works as on any other machine.

Fish puts `~/.nix-profile/bin` first in `PATH`, so new shells use the managed
tools even if the desktop session still has older paths.

## macOS: Homebrew apps

Kitty and Thunderbird come from Homebrew on macOS (`Brewfile`). Fonts, Codex,
and everything else come from Nix.

```sh
brew bundle --file Brewfile
```

## Checking changes

```sh
./verify.sh
```

It evaluates all three targets, checks that [INSTALLED.md](../INSTALLED.md) is
current, builds this machine's target without activating it, and checks the
Neovim wrapper's parsers and tools against the built files.

To build without activating:

```sh
nix build 'path:.#homeConfigurations."spenser@macos".activationPackage'
```

`path:.` (rather than `.`) lets Nix see files that git doesn't track yet,
including jj working-copy changes.

## Updating

```sh
nix flake update            # newer nixpkgs, Home Manager, Plasma Manager
./install.sh                # apply
scripts/inventory.py        # descriptions or packages may have changed
```

Codex and Atuin are pinned separately in `home/codex-package.nix` and
`home/atuin-package.nix` (version plus hashes).
