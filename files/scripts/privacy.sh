#!/usr/bin/env bash
set -euo pipefail
# Usage counting, crash uploading and network printer auto-discovery
systemctl mask rpm-ostree-countme.timer abrtd.service abrt-journal-core.service abrt-oops.service cups-browsed.service

# Replace the Fedora name. ID stays "fedora" because update and build tools need it
f=/usr/lib/os-release
. "$f"
sed -i -e '/^\(NAME\|PRETTY_NAME\|VERSION\|VERSION_CODENAME\|VARIANT\|DEFAULT_HOSTNAME\|ID\)=/d' \
       -e '/_URL=/d' -e '/^REDHAT_/d' "$f"
cat >> "$f" <<X
ID=fedora
NAME="OSIRIS"
PRETTY_NAME="OSIRIS"
VERSION="$VERSION_ID"
DEFAULT_HOSTNAME="osiris"
HOME_URL="https://github.com/Blitz-512/osiris-linux"
BUG_REPORT_URL="https://github.com/Blitz-512/osiris-linux/issues"
X
for r in /usr/lib/fedora-release /etc/system-release /etc/redhat-release; do
    [ -f "$r" ] && echo "OSIRIS release $VERSION_ID" > "$r"
done

# Fedora 45 moved its repo files; the ISO builder still looks in /etc/yum.repos.d
cp -n /usr/share/dnf5/repos.d/fedora*.repo /etc/yum.repos.d/ 2>/dev/null || true
