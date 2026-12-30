#!/usr/bin/env bash
# Magic lamp minimize animation (GPL-3.0), pinned to a known commit
set -euo pipefail
tmp=$(mktemp -d)
curl -fsSL --retry 3 https://github.com/hermes83/compiz-alike-magic-lamp-effect/archive/69f0a5a17b554c9ce0119dace7044b9d6917c399.tar.gz | tar -xz -C "$tmp"
src=$(echo "$tmp"/compiz-alike-*)
dest=/usr/share/gnome-shell/extensions/compiz-alike-magic-lamp-effect@hermes83.github.com
mkdir -p "$dest"
cp -a "$src"/{extension.js,prefs.js,settings_data.js,metadata.json,schemas,assets,LICENSE} "$dest"/
glib-compile-schemas "$dest"/schemas
rm -rf "$tmp"
