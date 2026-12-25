#!/bin/bash
# Installs wtype (for Super+C and Super+V) and the key press counter for the dock mascot.
set -euo pipefail
[ "$EUID" -eq 0 ] || { echo "Run this with sudo."; exit 1; }
here=$(dirname "$(readlink -f "$0")")
pacman -S --needed --noconfirm wtype
install -Dm755 "$here/material-typing" /usr/local/lib/material-typing
install -Dm644 "$here/material-typing.service" /etc/systemd/system/material-typing.service
systemctl daemon-reload
systemctl enable material-typing.service
systemctl restart material-typing.service
sleep 1
systemctl is-active material-typing.service
cat /run/material-typing/count
echo "Done."
