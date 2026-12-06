# AGENTS.md — Instructions for AI Agents

This file tells an AI agent (Hermes, Claude, Codex, or similar) how to flash and configure a Seeed SenseCAP Solar Node P1 for 915 MHz LoRa Reticulum networking in Canada.

## Prerequisites

- Linux host (Arch, Ubuntu, Debian, or similar)
- SenseCAP Solar Node P1 connected via USB-C data cable
- Chrome or Edge browser installed (for WebSerial/WebUSB)
- `python3` and `pip` available
- `sudo` access (for udev rule creation)

## Step 1: Flash the board with Hopspot firmware

The board must be flashed via the reticulum.rs browser flasher. This requires a human to open the browser and click through the flasher — the agent cannot do this step.

**Tell the user:**

> Open https://reticulum.rs/flash/seeed-sensecap-solar-node-p1 in Chrome or Edge. Double-tap the reset button on the SenseCAP Solar Node P1 to enter bootloader mode (a USB drive called "XIAO-BOOT" will appear). Follow the flasher's instructions — it will detect the board, flash the Hopspot firmware, and the board will reboot automatically.

**Verify the flash succeeded:**

After the user confirms the flash is done, check the USB device:

```bash
for d in /sys/bus/usb/devices/*/; do
  v=$(cat "$d/idVendor" 2>/dev/null)
  p=$(cat "$d/idProduct" 2>/dev/null)
  prod=$(cat "$d/product" 2>/dev/null)
  if [ "$v" = "1209" ]; then
    echo "Board detected: VID=$v PID=$p Product=$prod"
  fi
done
```

The board should show as **VID=1209 PID=0001 Product="Personal Hopspot (SenseCAP Solar Node)"**.

If the board does NOT appear (it may need a physical replug), tell the user:

> Unplug the USB cable, wait 5 seconds, plug it back in.

## Step 2: Authorize the controller

The board refuses to be managed until one controller identity is granted admin access over USB.
Generate the identity on the host — the private half never leaves it:

```bash
prnsd id -g ~/.reticulum/hopspot-controller      # create; prints the identity hash
prnsd id -i ~/.reticulum/hopspot-controller -x   # print the public key
```

**Tell the user:**

> Paste that public key into "Controller public key" at https://reticulum.rs/flash/seeed-sensecap-solar-node-p1/ and click "Authorize controller over USB" in Chrome or Edge. Close anything else using the board's USB port first.

If the grant is skipped, `prnsd` logs `did not answer the handshake` and the interface never comes up.


## Step 3: Run the setup script

```bash
cd ~/Development/canmesh
chmod +x setup.sh
./setup.sh
```

This script:
1. Downloads and installs `prnsd` (Prns Reticulum daemon) to `~/.local/bin/`
2. Creates a udev rule for the Hopspot board's USB device (VID 1209:0001)
3. Reloads udev rules
4. Adds the PrnsUsbAuto interface to `~/.reticulum/config`
5. Starts `prnsd` in the background

**If the udev rule requires sudo**, the script will print the exact command for the user to run:

```
echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="1209", ATTR{idProduct}=="0001", MODE="0666"' | sudo tee /etc/udev/rules.d/99-hopspot.rules && sudo udevadm control --reload-rules && sudo udevadm trigger
```

## Step 4: Verify the board is communicating

```bash
~/.local/bin/prnsd status
```

Expected output:
```
 Hopspot-LoRa
    Status    : Up
    Mode      : Point-to-Point
    Traffic   : ↑XXX B    ↓XXX B
```

If the interface shows **Down** with zero traffic, the udev rule was not applied (USB permission denied). Tell the user to run the sudo command above, then restart prnsd:

```bash
pkill -f "prnsd run"
~/.local/bin/prnsd run &
```

## Step 5: Confirm 915 MHz

The Hopspot firmware auto-configures the SX1262 radio to 915 MHz based on the module's frequency range (779–928 MHz). No manual configuration is needed. The interface showing "Up" with traffic confirms the radio is active.

If there are other Reticulum LoRa nodes in range at 915 MHz, they will appear in the path table:

```bash
~/.local/bin/prnsd path --table
```

## Troubleshooting

### Board not detected on USB

- The board may be in bootloader mode (XIAO-BOOT, PID 0059). Double-tap reset to toggle.
- Try a different USB cable — some cables are charge-only and don't carry data.
- Try a different USB port.

### prnsd: "permission denied (errno 13)"

The udev rule was not applied. Run:
```bash
echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="1209", ATTR{idProduct}=="0001", MODE="0666"' | sudo tee /etc/udev/rules.d/99-hopspot.rules
sudo udevadm control --reload-rules && sudo udevadm trigger
```
Then unplug and replug the board, and restart prnsd.

### prnsd: "did not answer the handshake"

The board may be running the wrong firmware (e.g., a GitHub-released UF2 instead of the reticulum.rs flasher build). Re-flash from https://reticulum.rs/flash/seeed-sensecap-solar-node-p1.

Also ensure no other process is holding the USB device:
```bash
pkill -f "prnsd run"
# Wait 2 seconds, then restart
~/.local/bin/prnsd run &
```

### Interface shows "Down" with traffic

This is normal when no other Reticulum LoRa nodes are in range. The radio is active and announcing on 915 MHz, but there is no link partner to communicate with. The interface will show "Up" once another node comes within range.

## What NOT to do

- **Do NOT flash microReticulum/RNode firmware** on the SenseCAP Solar Node P1. It has a USB CDC bug (missing `USE_TINYUSB` in the board's `variant.h`) that prevents serial communication. Use Hopspot/Prns firmware instead.
- **Do NOT flash the RAK4631 firmware variant** on the P1. It starts at flash address 0x26000, which corrupts the S140 7.3.0 softdevice (0x1000–0x27000). Use the board-specific firmware from reticulum.rs.
- **Do NOT set radio frequency parameters on PrnsUsbAuto.** The `--frequency`, `--bandwidth`, `--spreading-factor`, `--coding-rate`, and `--txpower` flags do not apply to `PrnsUsbAuto` — the board auto-configures. Use `RNodeInterface` if you need to set these manually (for a different board like the Heltec T114).
- **Do NOT create multiple PrnsUsbAuto interface stanzas.** It is a singleton — one config entry auto-discovers all connected Hopspot boards.
- **Do NOT skip the controller authorization.** Flashing alone does not grant management access; without the grant in Step 2 the daemon cannot reach the board.
