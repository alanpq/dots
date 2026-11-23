#!/usr/bin/env bash
# @vicinae.schemaVersion 1
# @vicinae.title Change Timezone
# @vicinae.mode silent
# @vicinae.icon 🌍

current=$(timedatectl show -p Timezone --value)

tz=$(timedatectl list-timezones | vicinae dmenu --placeholder "Timezone (current: $current)")

[ -z "$tz" ] && exit 0   # cancelled

if timedatectl set-timezone "$tz"; then
  notify-send "Timezone changed" "$current → $tz"
else
  notify-send -u critical "Failed to set timezone" "$tz"
fi
