# shellcheck shell=bash
# Sourced by install.sh and verify.sh.

# Print the flake.nix Home Manager target for this machine.
home_target() {
  case "$(uname -s)-$(uname -m)" in
    Darwin-arm64)
      echo 'spenser@macos'
      ;;
    Linux-x86_64)
      # The KDE target adds Plasma keyboard settings (home/kde.nix).
      if [[ ":${XDG_CURRENT_DESKTOP:-}:" == *:KDE:* ]]; then
        echo 'spenser@linux-kde'
      else
        echo 'spenser@linux'
      fi
      ;;
    *)
      echo "Unsupported machine: $(uname -s)-$(uname -m)" >&2
      return 1
      ;;
  esac
}
