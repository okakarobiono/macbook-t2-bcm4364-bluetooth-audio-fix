#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Installing Broadcom BCM4364B3 Bluetooth ACL Priority fix..."
sudo install -Dm755 "${SCRIPT_DIR}/bin/brcm-acl-priority" /usr/local/bin/brcm-acl-priority
sudo install -Dm644 "${SCRIPT_DIR}/systemd/brcm-acl-priority@.service" /etc/systemd/system/brcm-acl-priority@.service
sudo install -Dm644 "${SCRIPT_DIR}/udev/90-brcm-acl-priority.rules" /etc/udev/rules.d/90-brcm-acl-priority.rules

sudo systemctl daemon-reload
sudo udevadm control --reload-rules

if command -v wireplumber >/dev/null 2>&1; then
    mkdir -p "${HOME}/.config/wireplumber/wireplumber.conf.d"
    install -m644 "${SCRIPT_DIR}/wireplumber/52-bluez-a2dp-stable.conf" \
        "${HOME}/.config/wireplumber/wireplumber.conf.d/52-bluez-a2dp-stable.conf"
    systemctl --user restart pipewire pipewire-pulse wireplumber || true
fi

echo "Done. Reconnect your Bluetooth headphones to apply automatically."
