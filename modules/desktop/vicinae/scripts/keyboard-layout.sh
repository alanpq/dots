#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Switch Keyboard Layout
# @vicinae.mode silent
# @vicinae.icon ⌨️

set -euo pipefail

cur=$(kbd-layout current)
choice=$(kbd-layout list \
  | awk -v c="$cur" '{ printf "%d: %s%s\n", NR-1, $0, (NR-1 == c ? "  ●" : "") }' \
  | vicinae dmenu --placeholder "Keyboard layout") || exit 0

[ -z "$choice" ] && exit 0
idx=${choice%%:*}
kbd-layout set "$idx"
kbd-layout list | sed -n "$((idx + 1))p"
