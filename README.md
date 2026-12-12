# MacBook Pro T2 (`BCM4364B3`) Bluetooth Audio Stuttering Fix for Linux

A lightweight, verified fix for **Bluetooth A2DP audio stuttering / dropouts** and **12-second HFP/HSP disconnect loops** on **Apple MacBook Pro 16" (2019, `MacBookPro16,1`)** and other T2 Macs using the **Broadcom `BCM4364B3` UART Bluetooth controller** (`hci_uart_bcm`) on Linux.

> Tested on **CachyOS (Arch Linux)** with kernel `7.3.7-2-cachyos`, PipeWire + WirePlumber, and BlueZ `5.88`, using Sennheiser HD 450SE (`aptX`) and Bose Ultra Open Earbuds.

---

## What Problem Does This Solve?

On T2 MacBooks with the Broadcom `BCM4364B3` UART Bluetooth chip (`MODALIAS=acpi:BCM2E7C:APPLE-UART-BLTH:`):

1. **A2DP Audio Stuttering / Buffering**
   Even with strong signal and 5 GHz Wi-Fi, Bluetooth audio playback stutters because the Broadcom UART controller does not prioritize ACL audio link traffic by default.
   - **Root Fix**: Sends the Broadcom vendor-specific HCI command **`HCI_BRCM_SET_ACL_PRIORITY`** (`OGF 0x3F`, `OCF 0x0057`, opcode `0xFC57`) with **3-byte parameters** (`<handle_le_uint16> 0x01`) whenever a Bluetooth ACL link (`hci0:*`) connects.
   - **Why 3 bytes?** On `BCM4364B3`, the 4-byte variant (`<handle> 0x00 0x01` or `0x01 0x00`) returns `status=0x12` (*Invalid HCI Command Parameters*), whereas the 3-byte payload returns `status=0x00` (*Success*) and immediately eliminates stuttering.
   - **Why `udev` + `systemd`?** Modern `systemd-udevd` sandboxing blocks `AF_BLUETOOTH` sockets inside `udev-worker`, causing direct `RUN+=` scripts to fail silently on reconnect. Delegating via `TAG+="systemd", ENV{SYSTEMD_WANTS}="brcm-acl-priority@%k.service"` executes the command cleanly in root `systemd` context on every connect/reconnect.

2. **Frequent 12-Second Disconnect Loops**
   Headphones repeatedly connecting and dropping due to HFP/HSP profile negotiation (`ext_io_disconnected`) are stabilized by restricting PipeWire/WirePlumber's BlueZ role to `a2dp_sink` / `a2dp_source` and disabling `node.pause-on-idle`.

---

## Supported Distributions & Hardware

- **Hardware**: `MacBookPro16,1` (and other Apple T2 Macs with `BCM4364B3` over `hci_uart_bcm` / `serial0-0`)
- **Linux Distributions**:
  - **Arch Linux / CachyOS / EndeavourOS / Manjaro**
  - **Ubuntu / Debian / Pop!_OS / Fedora / openSUSE** (any modern Linux distribution using **systemd**, **udev**, **BlueZ**, **PipeWire + WirePlumber**, and **Python 3**)

### Important Notes (What NOT To Do on `BCM4364B3`)
- **Do NOT blacklist `hci_uart_bcm` in favor of `hci_bcm4377`**: `hci_bcm4377` is PCIe-only and does not support `BCM4364`.
- **Do NOT install `brcm/BCM.hcd`**: On T2 Macs without an ACPI reset GPIO, loading `BCM.hcd` triggers `0xfc18 tx timeout (-110)`. Leave the controller on its default firmware.
- **Prefer 5 GHz Wi-Fi**: The Broadcom combo chip shares the 2.4 GHz radio between Wi-Fi and Bluetooth.

---

## Repository Contents

| File | Purpose |
| :--- | :--- |
| `bin/brcm-acl-priority` | Python 3 script sending `HCI_BRCM_SET_ACL_PRIORITY` (`0xFC57`, 3-byte `<HB`) over raw `AF_BLUETOOTH` HCI socket |
| `systemd/brcm-acl-priority@.service` | `systemd` oneshot template unit triggered per `hci0:<handle>` link |
| `udev/90-brcm-acl-priority.rules` | `udev` rule delegating `hci0:*` link additions to `systemd` |
| `wireplumber/52-bluez-a2dp-stable.conf` | Optional WirePlumber config locking BlueZ to A2DP & disabling `pause-on-idle` |
| `install.sh` | Installs the script, systemd unit, udev rule, and WirePlumber config |
| `uninstall.sh` | Cleanly removes all installed files and reloads rules |

---

## Quick Installation

```bash
git clone https://github.com/okakarobiono/macbook-t2-bcm4364-bluetooth-audio-fix.git
cd macbook-t2-bcm4364-bluetooth-audio-fix
chmod +x install.sh uninstall.sh
./install.sh
```

> `./install.sh` uses `sudo` to install system files under `/usr/local/bin/`, `/etc/systemd/system/`, and `/etc/udev/rules.d/`, and installs the WirePlumber config into `~/.config/wireplumber/wireplumber.conf.d/`.

---

## Verification

1. Connect your Bluetooth headphones and check the active ACL link handle:
   ```bash
   ls -la /sys/class/bluetooth/
   ```
   You should see an entry like `hci0:11` or `hci0:13`.

2. Confirm `systemd` executed the priority command on connect:
   ```bash
   journalctl -u "brcm-acl-priority@*" -n 10 --no-pager
   ```
   Expected output:
   ```text
   Finished Set Broadcom ACL Priority for hci0:11.
   ```

3. Simulate the `udev` rule:
   ```bash
   udevadm test --action=add /sys/class/bluetooth/hci0:11 2>&1 | grep -E "90-brcm|SYSTEMD_WANTS|TAGS"
   ```

---

## License

MIT License — see [LICENSE](LICENSE).
