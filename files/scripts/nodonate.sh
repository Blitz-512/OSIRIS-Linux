#!/usr/bin/env bash
set -euo pipefail
# A cosmetic tweak must never stop the whole build
python3 /usr/libexec/osiris/nodonate.py || echo "WARNING: could not hide the donate row"
