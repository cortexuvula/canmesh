# CanMesh — Reticulum LoRa Mesh for Canada

> **[canmesh.ca](https://canmesh.ca)** — A Canadian Reticulum mesh using the Ratspeak Americas / Medium Fast radio profile at 915 MHz.

## What is CanMesh?

CanMesh adapts the [ScotMesh](https://wiki.scotmesh.net/) project for Canada. It runs [Reticulum](https://reticulum.network/) — an encrypted, identity-based mesh networking stack — over LoRa radio at the 915 MHz ISM band (the North American equivalent of ScotMesh's 868 MHz).

The reference hardware is the **Seeed SenseCAP Solar Node P1**: a solar-powered, weatherproof LoRa node with an nRF52840 + SX1262 radio, designed for standalone outdoor deployment as a hilltop relay or backyard gateway.

Repository: https://github.com/cortexuvula/canmesh — issues and board notes welcome.

## Quick start

**Already have a Ratspeak radio?** Skip the P1 setup. Check the [operating conditions](#canadian-regulatory-compliance) first. With a compatible RNode, open [Ratspeak Core](https://docs.ratspeak.org/docs/networking/lora-and-rnode) → **Network → Radio**, select the radio and keep **Americas (915 MHz) / Medium Fast**. On a standalone handheld, use the same region and preset. Check the [profile](#canmesh-radio-profile-americas--medium-fast) if you have saved settings.

**Setting up a SenseCAP P1?** First check that your Prns Remote Control client can set and read back the [manual radio profile](#canmesh-radio-profile-americas--medium-fast). CanMesh does not supply that client. Follow the [host setup sequence](https://canmesh.ca/agent): install `prnsd` and prepare USB access. If Hopspot is not already installed, use the [P1 flasher](https://canmesh.ca/flash). Confirm USB `1209:0001`, authorize the controller on reticulum.rs and configure the P1 separately. `setup.sh` only configures the host.

### P1 host setup only

Skip these commands if you use Ratspeak Core or a standalone handheld without a P1.

```bash
git clone https://github.com/cortexuvula/canmesh.git
cd canmesh
```

After confirming USB and authorizing the controller, run `./setup.sh` and check `~/.local/bin/prnsd status`. If the Linux USB rule is missing, the script prints the required command and exits. Review the existing rules before making changes, then rerun the script. Confirm authorization only after the board has accepted the controller.

See [AGENTS.md](AGENTS.md) for detailed AI-agent-friendly instructions.

## What you need for a P1

- A Seeed SenseCAP Solar Node P1 (or P1-Pro)
- A USB-C data cable
- Desktop Chrome or Edge for the browser steps; Linux or macOS for `setup.sh`
- A Prns Remote Control client with LoRa configuration and readback support
- 4× 18650 Li-ion batteries (3.7V, button top — not NiMH); [P1 ships without batteries, P1-Pro includes them](https://www.seeedstudio.com/SenseCAP-Solar-Node-P1-for-Meshtastic-LoRa-p-6425.html)

## How it works

```
Direct:  Ratspeak A ← LoRa → Ratspeak B
Relay:   Ratspeak A ← LoRa → configured P1 ← LoRa → Ratspeak B
```

Two Ratspeak radios can communicate directly. A P1 is optional. Set and check its LoRa profile, then [test it as a third node](https://canmesh.ca/docs#p1-discovery). If the test passes, you can use the P1 as a relay without a computer.

On a connected host, `PrnsUsbAuto` discovers the P1 over USB. It does not set the radio profile or make the host a bridge. To forward between networks, the host needs a second working interface and [transport mode](#transport-mode).

## CanMesh radio profile: Americas / Medium Fast

The [Ratspeak Core 1.0.1 defaults](https://github.com/ratspeak/ratspeak-core/blob/f55aa6a802d981b17b7cf4f6e57d90cd906e8d3c/crates/ratspeak-common/src/radio.rs#L346-L358) and [Ratspeak Handheld 2.4.0](https://docs.ratspeak.org/docs/networking/lora-and-rnode) use **Medium Fast** for new settings. Region sets the frequency; the preset sets the modulation. In RNode mode the host controls the radio. The preamble below is the handheld value, not an extra `RNodeInterface` setting.

| Parameter | Value |
|---|---|
| Frequency | 915 MHz (915,000,000 Hz) |
| Bandwidth | 250 kHz |
| Spreading factor | SF9 |
| Coding rate | 4/5 |
| Preamble | 18 symbols |
| TX power | 17 dBm in the Ratspeak preset, not a network requirement |

**SenseCAP P1 / P1-Pro:** a [fresh Hopspot v0.3.8 board](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/personal-hopspot/README.md#L168-L170) starts with LoRa unconfigured. Use an [authorized controller](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/personal-hopspot/README.md#L233-L247) to save a manual LoRa profile. Set **915.000 MHz** explicitly and use [MediumFast modulation](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/prns-core/src/interfaces/lora/profile.rs#L147-L151) or enter the values above. [US915 Auto](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/prns-core/src/interfaces/subghz/regions/us915/mod.rs#L22-L31) selects a different channel and modulation. Neither flashing nor `PrnsUsbAuto` applies this profile. Check the saved settings after restart.

For example, Prns v0.3.8 reports `L,0,915000,9,2,5,17,18` for this manual US915 profile at 17 dBm. Power may differ. This is a [readback example](https://canmesh.ca/docs#p1-readback), not a host configuration line. The USB authorization page and `prnsd status` do not read back the profile.

**Moving from 125 kHz / SF8?** Old and new profiles cannot hear each other directly. Agree on a changeover time, record the old settings and retune both ends of one test link. With other paths disabled, check for fresh announces in both directions before moving relays. If that fails, restore both previous profiles. A saved profile [can survive an update](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/personal-hopspot/README.md#L162); no reflash is needed just to retune a configurable node. TX powers need not match. Check permitted power before transmitting.

**Start with two Ratspeak radios.** Turn off other paths, announce from both ends and exchange a message and reply. Hopspot v0.3.8 is not a substitute for the second messaging peer: the P1’s [own node page](https://github.com/KenAKAFrosty/Prns/blob/f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a/personal-hopspot/embedded/nrf52840/src/boards/sensecap_solar_node/mod.rs#L33-L35) uses a signed but unstamped announce. [Ratspeak Core](https://github.com/ratspeak/rsReticulum/blob/0b7c207b8b5b0f2430f6d85d5ba90766b712b798/crates/rns-transport/src/actor/inbound.rs#L678-L711) and [Handheld](https://github.com/ratspeak/rsReticulumLite/blob/a46cdc956a1c4f99480ff5ff145aae8c8ec25ee6/src/transport.rs#L1826-L1835) reject unstamped announces by default. The Cardputer’s [peer list](https://github.com/ratspeak/ratspeak-handheld/blob/b3622814245cc1c5e86c8927ebecba34f9681e15/src/boards/cardputer/main.cpp#L737-L743) also filters for `lxmf.delivery`, not node pages.

**Test the P1 as a third node.** Keep the two Ratspeak peers within range of the P1 but out of direct range of each other. Exclude other paths and confirm the peers cannot reach each other with the P1 off. Turn it on and announce again. Check for a fresh two-hop route through the P1 in each direction and exchange a new message and reply. If you cannot verify the [relay test](https://canmesh.ca/docs#p1-discovery), stop and restore the previous settings. USB activity alone does not prove forwarding.

### Canadian regulatory compliance

The operator is responsible for checking the device's applicable certification and operating conditions. [RSS-247 §6.3.1](https://ised-isde.canada.ca/site/spectrum-management-telecommunications/en/devices-and-equipment/radio-equipment-standards/radio-standards-specifications-rss/rss-247-digital-transmission-systems-dtss-frequency-hopping-systems-fhss-and-licence-exempt-local#s6.3.1) requires at least 500 kHz measured 6 dB bandwidth for its DTS path; the 250 kHz CanMesh setting does not establish eligibility for that path or its power limits. [RSS-210 §B.10 and Table B2](https://www.ised-isde.canada.ca/site/spectrum-management-telecommunications/en/devices-and-equipment/radio-equipment-standards/radio-standards-specifications-rss/rss-210-licence-exempt-radio-apparatus-category-i-equipment#sB.10) provide a conditional alternative: at 902–928 MHz the fundamental limit is 50 mV/m at 3 m (CISPR quasi-peak), and harmonics 0.5 mV/m at 3 m, subject to its other measurement and emission conditions. These are not universal transmitter-power settings; compliance requires measurement and verification. [RSS-210 §§3–4](https://www.ised-isde.canada.ca/site/spectrum-management-telecommunications/en/devices-and-equipment/radio-equipment-standards/radio-standards-specifications-rss/rss-210-licence-exempt-radio-apparatus-category-i-equipment#s3) requires Category I certification but exempts covered equipment from licensing. Personal use alone is not a certification exemption. [ISED's certification FAQ](https://ised-isde.canada.ca/site/certification-engineering-bureau/en/common-questions-and-answers) exempts Category I equipment used solely for research and development, experimentation, demonstration or assessment of marketability from certification and labelling, but a developmental licence may be required. [Radiocommunication Regulations §22(2)](https://laws-lois.justice.gc.ca/eng/regulations/sor-96-484/page-2.html) addresses modifications affecting certified parameters. No device-specific compliance or certification has been established here.

### Transport mode

The template sets `enable_transport = False`: the host does not forward traffic for others. To use an always-on **host** as a relay, set `enable_transport = True` in the `[reticulum]` section of `~/.reticulum/config` after reviewing its interfaces. This host setting does not configure a standalone P1.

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
├── tests/                       — radio profile and site consistency checks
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
