#!/usr/bin/env bash
# Fluent is fetched from upstream and installed with its own installer, which keeps its symlinks
set -euo pipefail
tmp=$(mktemp -d)
curl -fsSL --retry 3 https://github.com/vinceliuice/Fluent-icon-theme/archive/refs/tags/2026-07-27.tar.gz | tar -xz -C "$tmp"
src=$(echo "$tmp"/Fluent-icon-theme-*)
bash "$src"/install.sh -d /usr/share/icons
install -Dm644 "$src"/COPYING /usr/share/licenses/fluent-icon-theme/COPYING
rm -rf "$tmp"
# neofetch is no longer maintained, so the command opens fastfetch
ln -sf fastfetch /usr/bin/neofetch
