# CanMesh — Reticulum LoRa Mesh for Canada

> **[canmesh.ca](https://canmesh.ca)** — A community Reticulum LoRa mesh network for Canada, running on the SenseCAP Solar Node P1 at 915 MHz.

## What is CanMesh?

CanMesh adapts the [ScotMesh](https://wiki.scotmesh.net/) project for Canada. It runs [Reticulum](https://reticulum.network/) — an encrypted, identity-based mesh networking stack — over LoRa radio at the 915 MHz ISM band (the North American equivalent of ScotMesh's 868 MHz).

The reference hardware is the **Seeed SenseCAP Solar Node P1**: a solar-powered, weatherproof LoRa node with an nRF52840 + SX1262 radio, designed for standalone outdoor deployment as a hilltop relay or backyard gateway.

Repository: https://github.com/cortexuvula/canmesh — issues and board notes welcome.

## Quick start

Follow the [canonical setup sequence](https://canmesh.ca/agent): install `prnsd` and prepare USB access, flash with the [CanMesh flasher](https://canmesh.ca/flash), confirm the board enumerates as `1209:0001`, and authorize the host controller using its public key. Then configure, start and verify `prnsd`. The reticulum.rs page is used separately for controller authorization.

To obtain the supported host setup script:
```bash
git clone https://github.com/cortexuvula/canmesh.git
cd canmesh
```

After confirming USB and authorizing the controller as described in the canonical sequence, run `./setup.sh` and check `~/.local/bin/prnsd status`. The script may prompt for USB access setup or authorization confirmation; follow its instructions and rerun it as needed.

See [AGENTS.md](AGENTS.md) for detailed AI-agent-friendly instructions.

## What you need

- A Seeed SenseCAP Solar Node P1 (or P1-Pro)
- A USB-C data cable
- A Linux, macOS, or Windows desktop with Chrome or Edge
- 4× 18650 Li-ion batteries (3.7V, button top — not NiMH); [P1 ships without batteries, P1-Pro includes them](https://www.seeedstudio.com/SenseCAP-Solar-Node-P1-for-Meshtastic-LoRa-p-6425.html)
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

The CanMesh target is 915 MHz, 125 kHz, SF8, CR 4/5 and 17 dBm. Frequency, bandwidth, spreading factor and coding rate must be compatible between peers; transmit power need not match. A fresh P1 starts with LoRa unconfigured, not with a fixed regional channel; a saved profile may persist across updates. See Prns v0.3.8 [`personal-hopspot/README.md:168–170`](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/personal-hopspot/README.md#L168-L170), [runtime `mod.rs:448–460`](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/personal-hopspot/embedded/nrf52840/src/runtime/headless/mod.rs#L448-L460), and [README.md:162](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/personal-hopspot/README.md#L162). Verify settings on the hardware.

### Canadian regulatory compliance

The operator is responsible for checking the device's applicable certification and operating conditions. [RSS-247 §6.3.1](https://ised-isde.canada.ca/site/spectrum-management-telecommunications/en/devices-and-equipment/radio-equipment-standards/radio-standards-specifications-rss/rss-247-digital-transmission-systems-dtss-frequency-hopping-systems-fhss-and-licence-exempt-local#s6.3.1) requires at least 500 kHz measured 6 dB bandwidth for its DTS path; a 125 kHz setting does not establish eligibility for that path or its power limits. [RSS-210 §B.10 and Table B2](https://www.ised-isde.canada.ca/site/spectrum-management-telecommunications/en/devices-and-equipment/radio-equipment-standards/radio-standards-specifications-rss/rss-210-licence-exempt-radio-apparatus-category-i-equipment#sB.10) provide a conditional alternative: at 902–928 MHz the fundamental limit is 50 mV/m at 3 m (CISPR quasi-peak), and harmonics 0.5 mV/m at 3 m, subject to its other measurement and emission conditions. These are not universal transmitter-power settings; compliance requires measurement and verification. [RSS-210 §§3–4](https://www.ised-isde.canada.ca/site/spectrum-management-telecommunications/en/devices-and-equipment/radio-equipment-standards/radio-standards-specifications-rss/rss-210-licence-exempt-radio-apparatus-category-i-equipment#s3) requires Category I certification but exempts covered equipment from licensing. Personal use alone is not a certification exemption. [ISED's certification FAQ](https://ised-isde.canada.ca/site/certification-engineering-bureau/en/common-questions-and-answers) exempts Category I equipment used solely for research and development, experimentation, demonstration or assessment of marketability from certification and labelling, but a developmental licence may be required. [Radiocommunication Regulations §22(2)](https://laws-lois.justice.gc.ca/eng/regulations/sor-96-484/page-2.html) addresses modifications affecting certified parameters. No device-specific compliance or certification has been established here.

### Transport mode

The config template sets `enable_transport = False` (leaf node — does not relay for others). For a hilltop relay or solar-powered standalone node that should route traffic for other nodes, set `enable_transport = True` in `~/.reticulum/config`. Only enable this on always-on nodes with good radio coverage.

## Connect to the network

Once your board is configured and `prnsd` is running, you can connect to other nodes over TCP. A public CanMesh backbone at `canmesh.ca:4242` is planned. For international testing, the external ScotMesh test peer `rns.scotmesh.net:4242` may be used; its availability is not guaranteed:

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
| Radio | [Wio-SX1262 (862–930 MHz)](https://www.seeedstudio.com/Wio-SX1262-with-XIAO-ESP32S3-p-5982.html) |
| Power | 5W solar panel + 4× 18650 Li-ion |
| Enclosure | IPX6 weatherproof |
| Firmware | Hopspot (Prns) v0.3.8 |
| Flash method | [CanMesh browser flasher](https://canmesh.ca/flash) (DFU over WebSerial); reticulum.rs uses UF2 mass-storage |

### Batteries

The P1 takes **4× 18650 Li-ion rechargeable batteries** (3.7V nominal, button top). Not NiMH — those are 1.2V and will not work. [Seeed says P1 ships without batteries and P1-Pro includes four 18650 batteries](https://www.seeedstudio.com/SenseCAP-Solar-Node-P1-for-Meshtastic-LoRa-p-6425.html). For safety, do not charge Li-ion cells below 0 °C; also follow the cell manufacturer's temperature limits. See the [Seeed Wiki](https://wiki.seeedstudio.com/get_started_with_meshtastic_solar_node/) for installation instructions.

## For AI agents

See [AGENTS.md](AGENTS.md) — step-by-step instructions for Hermes, Claude, Codex, or any AI agent to flash and configure a P1.

## Why Hopspot (not microReticulum)?

The microReticulum/RNode firmware has a USB CDC bug on the P1 (`USE_TINYUSB` missing from `variant.h`), which prevents serial communication. Hopspot uses a vendor-specific USB protocol that works correctly. See [AGENTS.md](AGENTS.md) for details.

## Project structure

```
canmesh/
├── README.md                    — this file
├── AGENTS.md                    — AI agent instructions
├── LICENSE                      — project licence
├── THIRD-PARTY.md               — third-party provenance and licences
├── setup.sh                     — host setup script
├── wrangler.toml                — Cloudflare Pages configuration
├── skills-lock.json             — skill dependency lock
├── .github/                     — repository workflows
├── .agents/ and .claude/        — agent skill references
├── config/
│   ├── reticulum-915.conf       — 915 MHz Reticulum config template
│   └── prnsd.service            — systemd user service for persistent prnsd
├── site/                        — website, flasher and firmware assets
├── microReticulum_Firmware/     — vendored reference firmware source (GPL-3.0)
├── microReticulum/              — vendored reference C++ library (Apache-2.0)
└── RNS_Over_Meshcore/           — vendored reference RNS-over-MeshCore source
```

## Credits

CanMesh is adapted from [ScotMesh](https://wiki.scotmesh.net/) — Scotland's community Reticulum network. The shipped Hopspot firmware is by [KenAKAFrosty / Prns](https://github.com/KenAKAFrosty/Prns) (Apache-2.0/MIT). Vendored references include ScotMesh's microReticulum library (Apache-2.0) and microReticulum_Firmware (GPL-3.0).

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
