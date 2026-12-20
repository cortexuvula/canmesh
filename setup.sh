#!/usr/bin/env bash
# Set up prnsd and a Reticulum interface for the SenseCAP Solar Node P1.
set -euo pipefail

version=0.3.8
os=$(uname -s)
arch=$(uname -m)
case "$os:$arch" in
  Linux:x86_64) target=x86_64-unknown-linux-gnu; expected=c9d1245123d107c6c5022a3a9612f6c67e3a3e11ae4f6e2a4dd2c7e2618d1633 ;;
  Linux:aarch64|Linux:arm64) target=aarch64-unknown-linux-gnu; expected=f34e3a2086dc115d42ba43c5383685da5c271fc393502f614be332689a5cfd21 ;;
  Darwin:x86_64) target=x86_64-apple-darwin; expected=fe4f92628e3a3cf314bbf52f584f5d8051db38e63f773e5b3a818ecd1c29172d ;;
  Darwin:arm64|Darwin:aarch64) target=aarch64-apple-darwin; expected=9a1ea2f12a32e4929d818d494fe517ab75e16a69c866640dd26eb1b9c9438d3d ;;
  *) echo "Unsupported platform: $os $arch" >&2; exit 1 ;;
esac
archive="prnsd-${version}-${target}.tar.gz"
release="https://github.com/KenAKAFrosty/Prns/releases/download/v${version}"
install_dir="$HOME/.local/bin"
config_dir="$HOME/.reticulum"
config_file="$config_dir/config"
udev_rule=/etc/udev/rules.d/99-hopspot.rules
udev_content='SUBSYSTEM=="usb", ATTR{idVendor}=="1209", ATTR{idProduct}=="0001", TAG+="uaccess"'
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "=== CanMesh setup ==="
version_pattern='(^|[^0-9.])0[.]3[.]8([^0-9.]|$)'
installed_version=
if [ -x "$install_dir/prnsd" ]; then
  installed_version=$("$install_dir/prnsd" --version 2>/dev/null || true)
fi
if printf '%s\n' "$installed_version" | grep -E "$version_pattern" >/dev/null; then
  echo "prnsd $version already installed"
else
  curl -fsSL --proto '=https' "$release/SHA256SUMS.txt" -o "$work/SHA256SUMS.txt"
  curl -fsSL --proto '=https' "$release/$archive" -o "$work/$archive"
  if ! awk -v file="$archive" -v hash="$expected" '$1 == hash && ($2 == file || $2 == "*" file) { found++ } END { exit found != 1 }' "$work/SHA256SUMS.txt"; then
    echo "Release checksum does not match pinned SHA-256 for $archive" >&2; exit 1
  fi
  if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum "$work/$archive")
  else
    actual=$(shasum -a 256 "$work/$archive")
  fi
  actual=${actual%% *}
  if [ "$actual" != "$expected" ]; then
    echo "SHA-256 mismatch for $archive; aborting before extraction" >&2; exit 1
  fi
  tar xzf "$work/$archive" -C "$work"
  mkdir -p "$install_dir"
  install "$work/prnsd-${version}-${target}/prnsd" "$install_dir/prnsd"
fi

if [ "$os" = Linux ]; then
  if [ ! -f "$udev_rule" ] || ! grep -Fq "$udev_content" "$udev_rule"; then
    echo "Missing udev rule: $udev_rule" >&2
    echo "Run: echo '$udev_content' | sudo tee $udev_rule && sudo udevadm control --reload-rules && sudo udevadm trigger" >&2
    exit 1
  fi
else
  echo "macOS: udev rules are not applicable."
fi

board_found=false
if [ "$os" = Linux ]; then
  for device in /sys/bus/usb/devices/*; do
    [ -r "$device/idVendor" ] && [ -r "$device/idProduct" ] || continue
    if [ "$(<"$device/idVendor")" = 1209 ] && [ "$(<"$device/idProduct")" = 0001 ]; then
      board_found=true; break
    fi
  done
else
  if system_profiler SPUSBDataType | awk '
    /Product ID:/ { product = ($0 ~ /0x0001([[:space:]]|$)/) }
    /Vendor ID:/ { if (product && $0 ~ /0x1209([[:space:]]|$)/) found = 1; product = 0 }
    END { exit !found }
  '; then board_found=true; fi
fi
if [ "$board_found" != true ]; then
  echo "Missing USB board 1209:0001. Flash the P1 and connect it with a USB data cable." >&2
  echo "See https://canmesh.ca/flash" >&2
  exit 1
fi
echo "USB board 1209:0001 detected."

mkdir -p "$config_dir"
if [ ! -f "$config_file" ]; then
  cat > "$config_file" <<'CONF'
[reticulum]
  enable_transport = False
  share_instance = Yes
  instance_name = default

[logging]
  loglevel = 4

[interfaces]
CONF
fi
if grep -Eq '^[[:space:]]*type[[:space:]]*=[[:space:]]*PrnsUsbAuto([[:space:]]*([#;].*)?)?$' "$config_file"; then
  echo "PrnsUsbAuto already configured; leaving config unchanged."
else
  backup="$config_file.$(date +%Y%m%d%H%M%S).bak"
  if [ -e "$backup" ]; then backup="$backup.$$"; fi
  cp -p "$config_file" "$backup"
  awk '
    BEGIN { inserted = 0 }
    { print }
    !inserted && /^[[:space:]]*\[interfaces\][[:space:]]*([#;].*)?$/ {
      print ""; print "  [[Hopspot-LoRa]]"; print "    type = PrnsUsbAuto"; print "    interface_enabled = Yes"; inserted = 1
    }
    END {
      if (!inserted) {
        print ""; print "[interfaces]"; print "  [[Hopspot-LoRa]]"; print "    type = PrnsUsbAuto"; print "    interface_enabled = Yes"
      }
    }
  ' "$config_file" > "$work/config"
  cp "$work/config" "$config_file"
  echo "Updated $config_file (backup: $backup)"
fi

echo "Before starting, authorize this host's controller on the board."
echo "If needed: $install_dir/prnsd id -g $config_dir/hopspot-controller"
echo "Public key: $install_dir/prnsd id -i $config_dir/hopspot-controller -x"
echo "Authorize the public key via https://reticulum.rs/flash/seeed-sensecap-solar-node-p1; keep the private key secret."
echo "CanMesh (Ratspeak Americas / Medium Fast): 915 MHz, 250 kHz, SF9, CR 4/5, 18-symbol preamble."
echo "This script does not set or verify the radio. Check permitted power before transmitting."
echo "Use an authorized controller to check manual LoRa on the P1, not US915 Auto: https://canmesh.ca/docs#radio"
printf 'Has this controller been authorized on the connected board? [y/N] '
IFS= read -r answer || answer=
case "$answer" in y|Y|yes|YES) ;; *) echo "Controller authorization not confirmed; not starting prnsd." >&2; exit 1 ;; esac

"$install_dir/prnsd" stop || true
"$install_dir/prnsd" start --detach
"$install_dir/prnsd" status
printf 'Inspect daemon logs: %s/prnsd logs\n' "$install_dir"
