#!/usr/bin/env bash
set -euo pipefail
f=/usr/lib/os-release
# ID stays "fedora" so that build and update tools keep working
sed -i -e 's/^NAME=.*/NAME="OSIRIS Linux"/' \
       -e 's/^PRETTY_NAME=.*/PRETTY_NAME="OSIRIS Linux"/' \
       -e '/^LOGO=/d' "$f"
echo 'LOGO=osiris-logo' >> "$f"
