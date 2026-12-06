# CanMesh — Reticulum LoRa Mesh for Canada

> **[canmesh.ca](https://canmesh.ca)** — A community Reticulum LoRa mesh network for Canada, running on the SenseCAP Solar Node P1 at 915 MHz.

## What is CanMesh?

CanMesh adapts the [ScotMesh](https://wiki.scotmesh.net/) project for Canada. It runs [Reticulum](https://reticulum.network/) — an encrypted, identity-based mesh networking stack — over LoRa radio at the 915 MHz ISM band (the North American equivalent of ScotMesh's 868 MHz).

The reference hardware is the **Seeed SenseCAP Solar Node P1**: a solar-powered, weatherproof LoRa node with an nRF52840 + SX1262 radio, designed for standalone outdoor deployment as a hilltop relay or backyard gateway.

Repository: https://github.com/cortexuvula/canmesh — issues and board notes welcome.

## Quick start

1. **Flash a board:** Open [reticulum.rs/flash/seeed-sensecap-solar-node-p1](https://reticulum.rs/flash/seeed-sensecap-solar-node-p1) in Chrome or Edge. Double-tap reset on the P1 to enter bootloader mode. The flasher installs Hopspot (Prns) firmware and the board reboots automatically.

2. **Set up the host:**
   ```bash
   cd ~/Development/canmesh
   ./setup.sh
   ```

3. **Verify:**
   ```bash
   ~/.local/bin/prnsd status
   ```

See [AGENTS.md](AGENTS.md) for detailed AI-agent-friendly instructions.

## What you need

- A Seeed SenseCAP Solar Node P1 (or P1-Pro)
- A USB-C data cable
- A Linux, macOS, or Windows desktop with Chrome or Edge
- 4× 18650 Li-ion batteries (3.7V, button top — not NiMH)
- About 10 minutes

## How it works

```
  ┌─────────────────────────────────────────────────┐
  │  SenseCAP Solar Node P1 (solar + battery)        │
  │  ┌───────────┐    ┌──────────┐    ┌───────────┐  │
  │  │ nRF52840  │───▶│ SX1262   │───▶│ 915 MHz   │  │
  │  │ Hopspot   │    │ Radio    │    │ LoRa ISM  │  │
  │  │ Firmware  │    └──────────┘    └───────────┘  │
  │  └─────┬─────┘                                   │
  │        │ USB-C (vendor-specific 1209:0001)       │
  └────────┼────────────────────────────────────────┘
           │
  ┌────────┼────────────────────────────────────────┐
  │  Host  │  prnsd (Reticulum daemon)              │
  │        │  PrnsUsbAuto → Hopspot-LoRa (915 MHz)   │
  │        │  Bridges LoRa to TCP, I2P, other RNS    │
  └────────┴────────────────────────────────────────┘
```

The board runs its own Reticulum identity and routes traffic over LoRa at 915 MHz. `prnsd` on the host bridges it to the wider Reticulum network. The board can also operate standalone (solar-powered, no host) as a relay.

## 915 MHz radio profile (North America)

| Parameter | Value |
|---|---|
| Frequency | 915 MHz (915,000,000 Hz) |
| Bandwidth | 125 kHz |
| Spreading factor | SF8 |
| Coding rate | 4/5 |
| TX power | 17 dBm |

Every radio on the mesh must match all five parameters exactly. A radio that differs on any one is not weakly connected — it is deaf, and nothing reports an error. The Hopspot firmware auto-configures these based on the SX1262's frequency range (779–928 MHz).

### Canadian regulatory compliance

The 915 MHz ISM band (902–928 MHz) is license-free in Canada under **ISED RSS-247**. The TX power of 17 dBm (50 mW) is well within the Canadian limit of 30 dBm conducted power. No individual device certification is required for personal/experimental use, but devices sold commercially must be ISED-certified.

### Transport mode

The config template sets `enable_transport = False` (leaf node — does not relay for others). For a hilltop relay or solar-powered standalone node that should route traffic for other nodes, set `enable_transport = True` in `~/.reticulum/config`. Only enable this on always-on nodes with good radio coverage.

## Connect to the network

Once your board is flashed and `prnsd` is running, you can connect to other CanMesh nodes over TCP. A public CanMesh backbone at `canmesh.ca:4242` is planned — until it's live, you can peer directly with other nodes or connect to the [ScotMesh backbone](https://rns.scotmesh.net/) for international testing:

```
[[ScotMesh Backbone]]
  type = TCPClientInterface
  enabled = yes
  target_host = rns.scotmesh.net
  target_port = 4242
```

## Hardware

### Seeed SenseCAP Solar Node P1

| Spec | Value |
|---|---|
| MCU | XIAO nRF52840 Plus |
| Radio | Wio-SX1262 (779–928 MHz) |
| Power | 5W solar panel + 4× 18650 Li-ion |
| Enclosure | IPX6 weatherproof |
| Firmware | Hopspot (Prns) v0.3.8 |
| Flash method | reticulum.rs browser flasher (DFU over WebSerial) |

### Batteries

The P1 takes **4× 18650 Li-ion rechargeable batteries** (3.7V nominal, button top). Not NiMH — those are 1.2V and will not work. See the [Seeed Wiki](https://wiki.seeedstudio.com/meshtastic_solar_node/) for installation instructions.

## For AI agents

See [AGENTS.md](AGENTS.md) — step-by-step instructions for Hermes, Claude, Codex, or any AI agent to flash and configure a P1.

## Why Hopspot (not microReticulum)?

The microReticulum/RNode firmware has a USB CDC bug on the P1 (`USE_TINYUSB` missing from `variant.h`), which prevents serial communication. Hopspot uses a vendor-specific USB protocol that works correctly. See [AGENTS.md](AGENTS.md) for details.

## Project structure

```
canmesh/
├── README.md                    — this file
├── AGENTS.md                    — AI agent instructions
├── setup.sh                     — host setup script
├── config/
│   ├── reticulum-915.conf       — 915 MHz Reticulum config template
│   └── prnsd.service           — systemd user service for persistent prnsd
├── microReticulum_Firmware/     — firmware source (GPL-3.0)
├── microReticulum/              — C++ Reticulum library source
├── RNS_Over_Meshcore/           — RNS-over-MeshCore interface source
└── scotmesh-wiki/               — ScotMesh wiki source
```

## Credits

CanMesh is adapted from [ScotMesh](https://wiki.scotmesh.net/) — Scotland's community Reticulum network. The firmware is by [ScotMesh](https://github.com/ScotMesh) (microReticulum, GPL-3.0) and [KenAKAFrosty](https://github.com/KenAKAFrosty/Prns) (Hopspot/Prns, Apache-2.0/MIT).

## License

This project's own work — the site, `setup.sh`, `AGENTS.md`, the config templates — is MIT, see
[LICENSE](LICENSE). Vendored upstream trees and firmware binaries keep their own licences, with
upstream URLs and pinned commits listed in [THIRD-PARTY.md](THIRD-PARTY.md):

- microReticulum_Firmware (vendored): GPL-3.0
- microReticulum library (vendored): Apache-2.0
- RNS_Over_Meshcore (vendored): GPL-3.0
- Prns/Hopspot firmware and prnsd: Apache-2.0 / MIT

## Community

- [ScotMesh Discord](https://discord.gg/ytxfyuDmSt) — the parent community
- [Reticulum docs](https://reticulum.network/manual/)
- [reticulum.rs](https://reticulum.rs/) — Hopspot/Prns documentation and flasher
