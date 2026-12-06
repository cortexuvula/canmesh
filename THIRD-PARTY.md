# Third-party code and artefacts

CanMesh adapts [ScotMesh](https://wiki.scotmesh.net/); its wiki is maintained upstream, not redistributed here.

## Vendored reference trees

These trees are references, not the source of the shipped Prns firmware. They are not verbatim copies: upstream files have been omitted, and the firmware README has a CanMesh P1 warning. They retain their own notices and licences; upstream is the source of truth.

| Path | Author / upstream | Pinned commit | Principal licence text |
|---|---|---|---|
| `microReticulum_Firmware/` | ScotMesh fork of attermann's [microReticulum_Firmware](https://github.com/ScotMesh/microReticulum_Firmware) | `4bc61f8f5027747bc276975bd6feb8864bc73e75` | [GPL-3.0](microReticulum_Firmware/LICENSE) |
| `microReticulum/` | ScotMesh fork of attermann's [microReticulum](https://github.com/ScotMesh/microReticulum) | `faa6f9e1bb4810e8c3ff88ab2e47acace9511719` | [Apache-2.0](microReticulum/LICENSE) |
| `RNS_Over_Meshcore/` | ScotMesh fork of [comms-engineer/RNS_Over_Meshcore](https://github.com/ScotMesh/RNS_Over_Meshcore) | `2167780f9b2754070ab944262c1a7831d28a72ce` | [GPL-3.0](RNS_Over_Meshcore/LICENSE) |

### Additional notices inside the reference trees

* Nordic Semiconductor headers under `microReticulum_Firmware/lib/nrf52/s140_nrf52_7.3.0_API/include/` carry Nordic's BSD-style notice in each header, including additional Nordic-chip and binary restrictions (for example [ble.h](microReticulum_Firmware/lib/nrf52/s140_nrf52_7.3.0_API/include/ble.h)); it is **not** plain BSD-3-Clause. Version: S140 7.3.0; original upstream commit: **unknown**.
* Arduino LLC `WVariant.h` files in `microReticulum/variants/`, `microReticulum/examples/` and `microReticulum_Firmware/variants/` include LGPL-2.1-or-later notices, for example [WVariant.h](microReticulum/variants/rak4630/WVariant.h). Full licence: [LGPL-2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt). Original upstream commit: **unknown**.
* `microReticulum_Firmware/Release/esptool/` includes Espressif's esptool scripts, including [esptool.py](microReticulum_Firmware/Release/esptool/esptool.py), GPL-2.0-or-later; copyright Fredrik Ahlberg, Angus Gratton, Espressif Systems and contributors. Full licence: [GPL-2.0](https://www.gnu.org/licenses/old-licenses/gpl-2.0.txt). `esptool.py` is byte-identical to [esptool v3.3.3](https://github.com/espressif/esptool/tree/51296f071131492f701a13fd7b1f54dee7b03ac2), peeled tag commit `51296f071131492f701a13fd7b1f54dee7b03ac2`; the original commit for the other scripts is **unknown**.
* Scott Vokes's heatshrink in `microReticulum/src/microReticulum/Utilities/heatshrink/` carries its [ISC licence](microReticulum/src/microReticulum/Utilities/heatshrink/LICENSE). Original upstream commit: **unknown**.

The containing tree commits above identify these copies; they do not establish original nested dependency commits.

## Shipped firmware binaries

`site/firmware/` mirrors the [Prns v0.3.8 release](https://github.com/KenAKAFrosty/Prns/releases/tag/v0.3.8) by KenAKAFrosty, commit `f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a` (Apache-2.0 / MIT). [LICENSE-APACHE](site/firmware/LICENSE-APACHE), [LICENSE-MIT](site/firmware/LICENSE-MIT), and [THIRD_PARTY_NOTICES.md](site/firmware/THIRD_PARTY_NOTICES.md) are copied from the release's `prnsd-0.3.8-x86_64-unknown-linux-gnu.tar.gz` asset. The DFU files derive from the release UF2; see [firmware README](site/firmware/README.md) for the recipe and hashes.

* `sensecap-solar-node-p1-s140-7.3.0.uf2`: SHA-256 `47b7b859e6d1e3a8215a805d074b64617ee3f1986587375164930eb718ff690b`.
* `application.bin`: SHA-256 `5aa3c6015fc82cfbd6d80cb8ed4d6291537c7defb3cbd1bc48ac2895df58c633`.

## Browser flasher notices

Full copyright, permission and disclaimer text for both projects is reproduced in [site/notices.html](site/notices.html) and linked from the flasher:

* [liamcottle/rnode-flasher](https://github.com/liamcottle/rnode-flasher), Liam Cottle, MIT. Notice obtained at upstream commit `678b1e3aa7ec0f9f4cd8bdb206e1b9d1cd9761c1`; exact source revision used for the CanMesh flasher: **unknown**.
* [adafruit/Adafruit_nRF52_nrfutil](https://github.com/adafruit/Adafruit_nRF52_nrfutil), Nordic Semiconductor and contributors, BSD-3-Clause. Notice obtained at upstream commit `7fdfe15feee5f304fb7d9b031721dcefa1f72b58`; exact source revision used for the CanMesh flasher: **unknown**.

## Vendored agent skills

The trees below come from [cloudflare/skills](https://github.com/cloudflare/skills), according to `skills-lock.json`, which records individual content hashes but no source commit. Their exact upstream commits are **unknown**; the current upstream HEAD is not evidence of the revision installed. Each corresponding `.claude/skills/<name>` is a symlink to the listed tree, not a separate copy. Licence-file presence was checked recursively in each vendored tree; absence does not determine the upstream licensing terms.

| Vendored tree | Upstream commit | Licence file |
|---|---|---|
| `.agents/skills/agents-sdk/` | unknown | absent |
| `.agents/skills/basin/` | unknown | absent |
| `.agents/skills/cf-cli/` | unknown | absent |
| `.agents/skills/cloudflare/` | unknown | absent |
| `.agents/skills/cloudflare-email-service/` | unknown | absent |
| `.agents/skills/cloudflare-one/` | unknown | absent |
| `.agents/skills/cloudflare-one-migrations/` | unknown | absent |
| `.agents/skills/durable-objects/` | unknown | absent |
| `.agents/skills/gateway-workers/` | unknown | absent |
| `.agents/skills/k2/` | unknown | absent |
| `.agents/skills/nextjs-on-cloudflare/` | unknown | absent |
| `.agents/skills/sandbox-migrate-to-next/` | unknown | absent |
| `.agents/skills/sandbox-next/` | unknown | absent |
| `.agents/skills/sandbox-stable/` | unknown | absent |
| `.agents/skills/turnstile-spin/` | unknown | absent |
| `.agents/skills/web-perf/` | unknown | absent |
| `.agents/skills/workers-best-practices/` | unknown | absent |
| `.agents/skills/workers-profiling/` | unknown | absent |
| `.agents/skills/wrangler/` | unknown | absent |

## This repository's own work

CanMesh's own site, `setup.sh`, `AGENTS.md` and configuration are MIT; see [LICENSE](LICENSE). Third-party code and artefacts retain their respective licences.
