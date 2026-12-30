#!/usr/bin/env bash
set -euo pipefail
python3 /usr/libexec/osiris/blacklogin.py || echo "WARNING: login background unchanged"
