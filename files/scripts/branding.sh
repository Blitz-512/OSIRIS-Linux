#!/usr/bin/env bash
set -euo pipefail
f=/usr/lib/os-release
# ID stays "fedora" so that build and update tools keep working
sed -i -e 's/^NAME=.*/NAME="OSIRIS Linux"/' \
       -e 's/^PRETTY_NAME=.*/PRETTY_NAME="OSIRIS Linux"/' \
       -e '/^LOGO=/d' "$f"
echo 'LOGO=osiris-logo' >> "$f"

# Also replace Fedora's login logo, for screens that ignore the dconf setting
cp /usr/share/pixmaps/osiris-gdm.png /usr/share/pixmaps/fedora-gdm-logo.png

# Logo on the About page (dark and light)
cp /usr/share/pixmaps/osiris-about-dark.png /usr/share/pixmaps/fedora_whitelogo_med.png
cp /usr/share/pixmaps/osiris-about-light.png /usr/share/pixmaps/fedora_logo_med.png

# Call the Settings app "Configurator", in every language
d=/usr/share/applications/org.gnome.Settings.desktop
sed -i -e '/^Name\[/d' -e '0,/^Name=/s/^Name=.*/Name=Configurator/' "$d"
