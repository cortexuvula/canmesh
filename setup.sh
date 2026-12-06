#!/usr/bin/env bash
# CanMesh setup script — installs prnsd, udev rules, and Reticulum config for 915 MHz
# For SenseCAP Solar Node P1 with Hopspot (Prns) firmware
set -euo pipefail

PRNSD_VERSION="0.3.8"
ARCH=$(uname -m)
case "$ARCH" in
  x86_64)  PRNSD_ARCH="x86_64-unknown-linux-gnu" ;;
  aarch64) PRNSD_ARCH="aarch64-unknown-linux-gnu" ;;
  *) echo "Unsupported architecture: $ARCH"; exit 1 ;;
esac
PRNSD_URL="https://github.com/KenAKAFrosty/Prns/releases/download/v${PRNSD_VERSION}/prnsd-${PRNSD_VERSION}-${PRNSD_ARCH}.tar.gz"
UDEV_RULE='/etc/udev/rules.d/99-hopspot.rules'
UDEV_CONTENT='SUBSYSTEM=="usb", ATTR{idVendor}=="1209", ATTR{idProduct}=="0001", MODE="0666"'
CONFIG_DIR="$HOME/.reticulum"
CONFIG_FILE="$CONFIG_DIR/config"
INSTALL_DIR="$HOME/.local/bin"

echo "=== CanMesh Setup — SenseCAP Solar Node P1 at 915 MHz ==="
echo ""

# --- Step 1: Install prnsd ---
echo "[1/5] Installing prnsd v${PRNSD_VERSION}..."

if [ -x "${INSTALL_DIR}/prnsd" ] && [ "$(${INSTALL_DIR}/prnsd --version 2>/dev/null || echo '')" = "prnsd ${PRNSD_VERSION}" ]; then
  echo "  prnsd already installed at ${INSTALL_DIR}/prnsd"
else
  TMPDIR=$(mktemp -d)
  echo "  Downloading from GitHub..."
  curl -sL "$PRNSD_URL" -o "${TMPDIR}/prnsd.tar.gz"
  tar xzf "${TMPDIR}/prnsd.tar.gz" -C "$TMPDIR"
  mkdir -p "$INSTALL_DIR"
  install "${TMPDIR}/prnsd-${PRNSD_VERSION}-${PRNSD_ARCH}/prnsd" "${INSTALL_DIR}/prnsd"
  chmod +x "${INSTALL_DIR}/prnsd"
  rm -rf "$TMPDIR"
  echo "  Installed: ${INSTALL_DIR}/prnsd $(${INSTALL_DIR}/prnsd --version)"
fi

# --- Step 2: Create udev rule ---
echo ""
echo "[2/5] Setting up USB permissions for Hopspot board (VID 1209:0001)..."

if [ -f "$UDEV_RULE" ] && grep -q "1209" "$UDEV_RULE" 2>/dev/null; then
  echo "  udev rule already exists at ${UDEV_RULE}"
else
  echo "  Creating udev rule requires sudo. Please run this in another terminal:"
  echo ""
  echo "  echo '${UDEV_CONTENT}' | sudo tee ${UDEV_RULE} && sudo udevadm control --reload-rules && sudo udevadm trigger"
  echo ""
  echo "  The script will continue without the udev rule."
  echo "  After running the sudo command, unplug and replug the board, then restart prnsd."
fi

# --- Step 3: Configure Reticulum ---
echo ""
echo "[3/5] Configuring Reticulum for 915 MHz PrnsUsbAuto interface..."

mkdir -p "$CONFIG_DIR"

# Create default config if it doesn't exist
if [ ! -f "$CONFIG_FILE" ]; then
  echo "  Creating default Reticulum config at ${CONFIG_FILE}"
  cat > "$CONFIG_FILE" << 'CONFEOF'
[reticulum]
  enable_transport = False
  share_instance = Yes
  instance_name = default

[logging]
  loglevel = 4

[interfaces]
CONFEOF
fi

# Add PrnsUsbAuto interface if not already present
if grep -q "Hopspot-LoRa" "$CONFIG_FILE" 2>/dev/null; then
  echo "  PrnsUsbAuto interface already in config"
else
  echo "  Adding PrnsUsbAuto interface (Hopspot-LoRa)..."
  cat >> "$CONFIG_FILE" << 'CONFEOF'

  [[Hopspot-LoRa]]
    type = PrnsUsbAuto
    interface_enabled = Yes
CONFEOF
  echo "  Added Hopspot-LoRa interface to ${CONFIG_FILE}"
fi

# --- Step 4: Check for the board ---
echo ""
echo "[4/5] Checking for SenseCAP Solar Node P1 on USB..."

BOARD_FOUND=""
for d in /sys/bus/usb/devices/*/; do
  v=$(cat "${d}idVendor" 2>/dev/null || true)
  p=$(cat "${d}idProduct" 2>/dev/null || true)
  prod=$(cat "${d}product" 2>/dev/null || true)
  if [ "$v" = "1209" ] && [ "$p" = "0001" ]; then
    BOARD_FOUND="$prod"
    break
  fi
done

if [ -n "$BOARD_FOUND" ]; then
  echo "  Found: ${BOARD_FOUND}"
else
  echo "  WARNING: No Hopspot board detected (VID 1209:0001)."
  echo "  Make sure the board is flashed with Hopspot firmware from:"
  echo "  https://reticulum.rs/flash/seeed-sensecap-solar-node-p1"
  echo "  And that it is plugged in via a USB data cable."
fi

# --- Step 5: Start prnsd ---
echo ""
echo "[5/5] Starting prnsd..."

# Kill any existing prnsd
pkill -f "prnsd run" 2>/dev/null || true
sleep 1

echo "  Starting prnsd in background..."
nohup "${INSTALL_DIR}/prnsd" run > /dev/null 2>&1 &
sleep 5

# Show status
echo ""
echo "=== Status ==="
"${INSTALL_DIR}/prnsd" status 2>/dev/null || echo "  (prnsd may need a moment to start)"

echo ""
echo "=== Done ==="
echo ""
echo "If the Hopspot-LoRa interface shows 'Up', the board is communicating at 915 MHz."
echo "If it shows 'Down' with traffic, the radio is active but no other LoRa nodes are in range."
echo "If it shows 'Down' with zero traffic, check the udev rule (sudo) and replug the board."
echo ""
echo "To check for other Reticulum nodes:  ~/.local/bin/prnsd path --table"
echo "To view interfaces:                  ~/.local/bin/prnsd interfaces list"
