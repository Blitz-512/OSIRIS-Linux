#!/usr/bin/env bash
# Offer only the OSIRIS wallpapers in Settings
set -euo pipefail
d=/usr/share/gnome-background-properties
mkdir -p "$d"
rm -f "$d"/*.xml
{
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<wallpapers>'
    for w in "Sea Stack:sea-stack" "Mountain:mountain" "Morning Dew:morning-dew"; do
        f="/usr/share/backgrounds/osiris/${w#*:}.jpg"
        echo "  <wallpaper><name>${w%:*}</name><filename>$f</filename><filename-dark>$f</filename-dark><options>zoom</options></wallpaper>"
    done
    echo '</wallpapers>'
} > "$d/osiris.xml"
