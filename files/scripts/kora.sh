#!/usr/bin/env bash
# Fetch Kora from upstream so that its symlinks survive (they break when copied through Windows or a zip)
set -euo pipefail
dest="${1:-/usr/share/icons}"
tmp=$(mktemp -d)
curl -fsSL --retry 3 https://github.com/bikass/kora/archive/refs/tags/v2.0.6.tar.gz | tar -xz -C "$tmp"
mkdir -p "$dest"
rm -rf "$dest/kora"
cp -a "$tmp"/kora-*/kora "$dest/kora"
install -Dm644 "$tmp"/kora-*/LICENSE /usr/share/licenses/kora-icon-theme/LICENSE 2>/dev/null || true
gtk-update-icon-cache -f "$dest/kora" 2>/dev/null || true
rm -rf "$tmp"
