#!/usr/bin/env bash
# Check the configuration before committing. Changes nothing outside the Nix
# store: it evaluates every target, checks INSTALLED.md is current, builds this
# machine's target, and tests Neovim against that build. The scripts/test-*.py
# tests are separate (see README.md).
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=scripts/home-target.sh
source scripts/home-target.sh

echo "Evaluating Home Manager targets..."
for target in spenser@macos spenser@linux spenser@linux-kde; do
  nix eval --raw "path:.#homeConfigurations.\"$target\".activationPackage.drvPath" >/dev/null
done

echo "Checking INSTALLED.md matches the configuration..."
python3 scripts/inventory.py --check

target="$(home_target)"
echo "Building $target without creating a result symlink..."
generation="$(nix build --no-link --print-out-paths "path:.#homeConfigurations.\"$target\".activationPackage" | tail -n 1)"

echo "Checking tracked data files..."
jq empty nvim/lazy-lock.json

echo "Checking the Nix-wrapped Neovim runtime..."
# Home Manager installs Neovim plugins in its XDG data tree at activation.
# Point this isolated check at the built tree so it can inspect those plugins
# without changing the live home directory.
XDG_DATA_HOME="$generation/home-files/.local/share" \
  "$generation/home-path/bin/nvim" --headless -u NORC -l scripts/verify-neovim.lua

echo "Verification passed."
