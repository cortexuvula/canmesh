# CanMesh agent setup

Follow https://canmesh.ca/agent for the browser steps; do not reproduce the flash procedure here. This host walkthrough follows its order: host checks, install, udev, flash, USB check, authorization, config, start, verification, report. Stop on a failed command or failed human step; do not claim hardware success without evidence.

## 1. Check the host

Use Linux x86_64 or aarch64, a SenseCAP Solar Node P1 or P1-Pro, a USB-C data cable, desktop Chrome or Edge, `git`, `curl`, `tar`, `sha256sum`, `awk`, and sudo access. Report the distro, architecture and browser availability. This walkthrough is Linux-specific; the daemon also has macOS releases. Check for an existing binary without assuming `~/.local/bin` is on PATH:

```bash
uname -sm
if [ -x "$HOME/.local/bin/prnsd" ]; then ~/.local/bin/prnsd --version; else echo 'Not installed'; fi
```

Clone into the current directory (if an existing clone is intended, enter it instead):

```bash
git clone https://github.com/cortexuvula/canmesh.git && cd canmesh
```

## 2. Install the daemon

`setup.sh` installs the pinned v0.3.8 archive, but also gates on udev, USB and authorization and can start the daemon, so do not run the full script yet. Install separately now, using the same pinned hashes. Skip the download only if the check above showed version 0.3.8. Stop on any error.

```bash
(
  set -eu
  case "$(uname -m)" in
    x86_64) target=x86_64-unknown-linux-gnu; expected=c9d1245123d107c6c5022a3a9612f6c67e3a3e11ae4f6e2a4dd2c7e2618d1633 ;;
    aarch64|arm64) target=aarch64-unknown-linux-gnu; expected=f34e3a2086dc115d42ba43c5383685da5c271fc393502f614be332689a5cfd21 ;;
    *) echo 'Unsupported architecture' >&2; exit 1 ;;
  esac
  archive="prnsd-0.3.8-${target}.tar.gz"
  release=https://github.com/KenAKAFrosty/Prns/releases/download/v0.3.8
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  curl -fsSL --proto '=https' "$release/SHA256SUMS.txt" -o "$work/SHA256SUMS.txt"
  curl -fsSL --proto '=https' "$release/$archive" -o "$work/$archive"
  awk -v file="$archive" -v hash="$expected" '$1 == hash && ($2 == file || $2 == "*" file) { found++ } END { exit found != 1 }' "$work/SHA256SUMS.txt"
  printf '%s  %s\n' "$expected" "$work/$archive" | sha256sum -c -
  tar xzf "$work/$archive" -C "$work"
  mkdir -p "$HOME/.local/bin"
  install "$work/prnsd-0.3.8-${target}/prnsd" "$HOME/.local/bin/prnsd"
)
~/.local/bin/prnsd --version
```

## 3. Install the Linux udev rule

Check `/etc/udev/rules.d/99-hopspot.rules` first. If it lacks the exact rule below, have the user approve and run the command. It overwrites that rule file, so inspect and preserve any existing content before proceeding. The script only prints this command and exits when the rule is missing; it does not install or reload the rule itself. `uaccess` depends on the active local session; headless hosts may need additional permissions.

```bash
 echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="1209", ATTR{idProduct}=="0001", TAG+="uaccess"' | sudo tee /etc/udev/rules.d/99-hopspot.rules && sudo udevadm control --reload-rules && sudo udevadm trigger
```

## 4. Flash

Hand the browser step to the human via https://canmesh.ca/agent and wait. The flash report alone does not establish that the application booted.

## 5. Confirm USB enumeration

Check both VID and PID; if absent, ask the user to replug the data cable and check again. Stop if still absent.

```bash
found=0
for d in /sys/bus/usb/devices/*; do
  [ -r "$d/idVendor" ] && [ -r "$d/idProduct" ] || continue
  if [ "$(cat "$d/idVendor")" = 1209 ] && [ "$(cat "$d/idProduct")" = 0001 ]; then
    echo 'Board detected: 1209:0001'
    [ ! -r "$d/product" ] || cat "$d/product"
    found=1
  fi
done
[ "$found" = 1 ] || { echo 'Board 1209:0001 not detected' >&2; false; }
```

## 6. Controller identity and authorization

Create the config directory first. Reuse an existing controller identity; do not overwrite it. Generate one only when the file is absent, then display its **public** key (`-x`; never use private export `-X`):

```bash
mkdir -p ~/.reticulum
if [ ! -e ~/.reticulum/hopspot-controller ]; then ~/.local/bin/prnsd id -g ~/.reticulum/hopspot-controller; fi
~/.local/bin/prnsd id -i ~/.reticulum/hopspot-controller -x
```

Have the human authorize that public key over USB as described at https://canmesh.ca/agent; wait for explicit confirmation. Keep the private identity file secret. **The named controller identity file is not auto-discovered by the setup script or configured as the daemon's identity.** Authorization alone does not prove the daemon uses this identity; the required controller integration and handshake must be independently verified. Do not assert they are connected merely because the grant was entered.

## 7–8. Merge configuration and start

From the clone, after udev, USB detection and authorization, run:

```bash
bash ./setup.sh
```

The script checks the pinned installation, checks the exact udev rule and USB VID/PID, creates a config if absent, backs it up before inserting a `PrnsUsbAuto` stanza under `[interfaces]` if one is not already present, asks for authorization confirmation, then stops any existing daemon and starts it with `~/.local/bin/prnsd start --detach`. It does not validate the controller grant or configure the controller identity file. Review an existing config before running; do not add duplicate `PrnsUsbAuto` stanzas or radio parameters to that stanza. If the script exits for a missing prerequisite, fix it and rerun; do not confirm authorization unless it occurred.

## 9. Verify and inspect radio

```bash
~/.local/bin/prnsd status
~/.local/bin/prnsd path --table
~/.local/bin/prnsd logs
```

Record the actual interface state and byte counters and whether the path command succeeded. **A healthy interface cannot yet be defined from Up/Down or traffic counters alone:** solo-node status semantics and working radio traffic need hardware confirmation. An empty path table can simply mean no observed peers; neither status nor counters prove the radio settings.

CanMesh uses the [Ratspeak Americas / Medium Fast profile](https://docs.ratspeak.org/docs/networking/lora-and-rnode): **915 MHz, 250 kHz, SF9, CR 4/5**, 18-symbol preamble. The preset's 17 dBm is not a requirement or regulatory authorization. Verify the operating conditions for the board and antenna before transmitting.

The P1 owns its radio settings. An authorized controller must set manual LoRa with the exact frequency above; [US915 Auto is different](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/prns-core/src/interfaces/subghz/regions/us915/mod.rs#L22-L31). A fresh P1 starts unconfigured and saved settings may persist. Neither flashing, `PrnsUsbAuto` nor a successful USB check sets or verifies the profile. Ask the operator for a board-side readback after restart; flag any missing evidence. Get approval before retuning a node, and verify a two-way LoRa-only exchange before claiming interoperability.

If logs report `did not answer the handshake`, stop and investigate board enumeration, USB access, other processes holding the device, and controller authorization/integration. Do not attribute that error to a GitHub UF2 merely because it came from GitHub. If permission fails, inspect the rule and session access and replug; do not assume every Down state is a permission problem.

## 10. Report

Report distro and architecture, installed version, udev rule, observed USB VID/PID, controller identity hash (not private key), authorization confirmation, interface state and counters, path command result, and every unverified item, including controller integration and radio parameters. Stop and ask for help if the board is absent, flashing fails, permissions remain denied, or the handshake fails.
