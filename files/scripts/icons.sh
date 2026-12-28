#!/usr/bin/env bash
# MoreWaita is fetched from upstream so that its symlinks survive
set -euo pipefail
tmp=$(mktemp -d)
curl -fsSL --retry 3 https://github.com/somepaulo/MoreWaita/archive/refs/tags/v50.1.tar.gz | tar -xz -C "$tmp"
src=$(echo "$tmp"/MoreWaita-*)
dest=/usr/share/icons/MoreWaita
mkdir -p "$dest" /usr/share/licenses/morewaita
cp -a "$src"/{index.theme,scalable,symbolic,16x16} "$dest"/
cp "$src"/LICENSE /usr/share/licenses/morewaita/
find "$dest" -name '*.build' -delete
gtk-update-icon-cache -f -t "$dest" || true
rm -rf "$tmp"
# neofetch is no longer maintained, so the command opens fastfetch
ln -sf fastfetch /usr/bin/neofetch
