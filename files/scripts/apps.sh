#!/usr/bin/env bash
# Drop the terminal-style monitors; Mission Center replaces them
set -euo pipefail
for p in htop nvtop; do
    if rpm -q "$p" >/dev/null 2>&1; then dnf -y remove "$p"; fi
done
