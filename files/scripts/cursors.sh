#!/usr/bin/env bash
# The cursors ship as an archive so their symlinks survive editing on Windows
set -euo pipefail
a=/usr/share/osiris/cursors.tar.gz
rm -rf /usr/share/icons/OSIRIS-Cursors /usr/share/icons/OSIRIS-Cursors-Light
tar -xzf "$a" -C /usr/share/icons
rm "$a"
