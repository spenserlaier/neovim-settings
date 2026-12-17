#!/usr/bin/env bash
# Set up or update this machine: install Nix if it's missing, then apply the
# Home Manager configuration for this kind of machine. Safe to rerun; it is also
# how to apply changes. Details: docs/install.md.
#
# Usage: ./install.sh [--dry-run]
#   --dry-run  print what activation would change, without changing anything.
#              Worth doing first on a machine that has older dotfiles.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/home-target.sh
source "$repo_root/scripts/home-target.sh"

nix_profile='/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh'

main() {
  local dry_run=false
  case "${1:-}" in
    '') ;;
    --dry-run) dry_run=true ;;
    *)
      echo 'Usage: ./install.sh [--dry-run]' >&2
      exit 2
      ;;
  esac

  local target
  target="$(home_target)"

  load_nix
  if is_bazzite; then
    check_bazzite_nix
  elif ! have_nix; then
    install_nix
  fi
  activate "$target" "$dry_run"
}

have_nix() {
  command -v nix >/dev/null 2>&1
}

# A Nix installed earlier may not be on PATH until a new login shell starts.
load_nix() {
  if ! have_nix && [[ -r "$nix_profile" ]]; then
    # shellcheck disable=SC1090
    source "$nix_profile"
  fi
}

is_bazzite() {
  [[ "$(uname -s)" == Linux && -r /etc/os-release ]] || return 1
  # shellcheck disable=SC1091
  (source /etc/os-release && [[ "${ID:-}" == bazzite || "${VARIANT_ID:-}" == bazzite ]])
}

# Bazzite's root filesystem is read-only, so Nix needs a special installation
# (docs/install.md#bazzite) that the normal installers can't do. Only check it.
check_bazzite_nix() {
  if ! have_nix; then
    echo 'Bazzite needs Nix installed by hand first: see docs/install.md#bazzite.' >&2
    exit 1
  fi
  local mount options
  mount="$(findmnt -n -T /nix -o TARGET 2>/dev/null || true)"
  options="$(findmnt -n -T /nix -o OPTIONS 2>/dev/null || true)"
  if [[ "$mount" != /nix || ",$options," != *,rw,* || ! /nix -ef /var/home/nix ]]; then
    echo 'Bazzite needs a writable /nix mount backed by /var/home/nix.' >&2
    echo 'Check nix.mount and the Nix installation (docs/install.md#bazzite).' >&2
    exit 1
  fi
}

install_nix() {
  if selinux_enabled; then
    # Determinate's installer also installs the SELinux policy Nix needs.
    echo 'Installing Nix with the SELinux-compatible Determinate installer...'
    curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix |
      sh -s -- install
  else
    echo 'Installing Nix with the official multi-user installer...'
    local mode=--daemon # multi-user; the macOS installer always is
    [[ "$(uname -s)" == Darwin ]] && mode=''
    curl --proto '=https' --tlsv1.2 -sSf -L https://nixos.org/nix/install |
      sh -s -- ${mode:+"$mode"}
  fi

  load_nix
  if ! have_nix; then
    echo 'Nix was installed, but is not available in this shell.' >&2
    echo 'Open a new shell and run ./install.sh again.' >&2
    exit 1
  fi
}

# True on Linux with SELinux enforcing or permissive (the file exists in both).
selinux_enabled() {
  [[ "$(uname -s)" == Linux ]] || return 1
  if command -v selinuxenabled >/dev/null 2>&1; then
    selinuxenabled
  else
    [[ -e /sys/fs/selinux/enforce ]]
  fi
}

activate() {
  local target="$1" dry_run="$2"
  # The first run has no home-manager command yet, so run it from its flake.
  local home_manager=(home-manager)
  command -v home-manager >/dev/null 2>&1 || home_manager=(nix run home-manager/master --)

  if [[ "$dry_run" == true ]]; then
    "${home_manager[@]}" switch -n --flake "path:$repo_root#$target"
    echo "Dry run only; nothing was changed. Target: $target"
  else
    "${home_manager[@]}" switch --flake "path:$repo_root#$target"
    echo "Home Manager configuration activated: $target"
  fi
}

main "$@"
