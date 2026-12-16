#!/bin/sh
set -eu
config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}

if ! command -v rofi >/dev/null 2>&1; then
    exec niri msg action show-hotkey-overlay
fi

awk '
    /^[[:space:]]*[[:alnum:]+_-]+[[:space:]].*\{[^}]*\}/ {
        binding = $1
        sub(/^Mod\+/, "Super+", binding)
        if (match($0, /hotkey-overlay-title="[^"]+"/)) {
            title = substr($0, RSTART + 22, RLENGTH - 23)
        } else {
            title = $0
            sub(/^[^{]*\{[[:space:]]*/, "", title)
            sub(/;[[:space:]]*\}.*/, "", title)
            gsub(/-/, " ", title)
        }
        printf "%-28s %s\n", binding, title
    }
' "$config_home/niri/cfg/keybinds.kdl" |
    rofi -dmenu -i -no-custom -p Keybindings >/dev/null
