#!/usr/bin/env bash
# Download updates in the background; they take effect at the next restart
set -euo pipefail
printf '[Daemon]\nAutomaticUpdatePolicy=stage\n' > /etc/rpm-ostreed.conf
systemctl enable rpm-ostreed-automatic.timer
