#!/usr/bin/env bash
set -euo pipefail

echo "Removing Broadcom BCM4364B3 Bluetooth ACL Priority fix..."
sudo rm -f /usr/local/bin/brcm-acl-priority
sudo rm -f /etc/systemd/system/brcm-acl-priority@.service
sudo rm -f /etc/udev/rules.d/90-brcm-acl-priority.rules

sudo systemctl daemon-reload
sudo udevadm control --reload-rules

rm -f "${HOME}/.config/wireplumber/wireplumber.conf.d/52-bluez-a2dp-stable.conf"
if command -v wireplumber >/dev/null 2>&1; then
    systemctl --user restart pipewire pipewire-pulse wireplumber || true
fi

echo "Uninstalled."
