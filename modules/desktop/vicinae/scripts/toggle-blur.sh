#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Toggle Blur
# @vicinae.mode silent
# @vicinae.icon 🌫️

set -euo pipefail

# Included by niri's config.kdl; niri live-reloads when it changes.
file="$HOME/.local/state/niri/blur.kdl"
mkdir -p "${file%/*}"

if grep -qs 'off' "$file"; then
  echo '// blur enabled (from config.kdl)' > "$file"
  echo "Blur on"
else
  echo 'blur { off; }' > "$file"
  echo "Blur off"
fi
