# Third-party code and artefacts in this repository

CanMesh is an adaptation of [ScotMesh](https://wiki.scotmesh.net/). The trees below are
vendored verbatim so the site and the flashing instructions stay pinned to what was actually
tested. **None of them are modified in place** — treat upstream as the source of truth for
their code, and take updates from there.

| Path | Upstream | Pinned commit | Licence |
|---|---|---|---|
| `microReticulum_Firmware/` | https://github.com/ScotMesh/microReticulum_Firmware | `4bc61f8f5027747bc276975bd6feb8864bc73e75` | GPL-3.0 |
| `microReticulum/` | https://github.com/ScotMesh/microReticulum | `faa6f9e1bb4810e8c3ff88ab2e47acace9511719` | Apache-2.0 |
| `RNS_Over_Meshcore/` | https://github.com/ScotMesh/RNS_Over_Meshcore (fork of https://github.com/comms-engineer/RNS_Over_Meshcore) | `2167780f9b2754070ab944262c1a7831d28a72ce` | GPL-3.0 |
| `scotmesh-wiki/` | https://github.com/ScotMesh/scotmesh-wiki | `1f931bb1b2732b4abae32a23982f9135494b3dd0` | see tree |

## Firmware binaries

`site/firmware/` mirrors the [Prns v0.3.8 release](https://github.com/KenAKAFrosty/Prns/releases/tag/v0.3.8)
by KenAKAFrosty (Apache-2.0 / MIT). The DFU package files were derived from the release UF2 —
the recipe and the expected SHA-256 sums are in `site/firmware/README.md`.

- `sensecap-solar-node-p1-s140-7.3.0.uf2` — SHA-256 `47b7b859e6d1e3a8215a805d074b64617ee3f1986587375164930eb718ff690b`, matches the release's `flash-manifest.json`
- `application.bin` — SHA-256 `5aa3c6015fc82cfbd6d80cb8ed4d6291537c7defb3cbd1bc48ac2895df58c633`

## Vendored agent skills

`.agents/skills/` and `.claude/skills/` hold Cloudflare's published skills, tracked by
`skills-lock.json`. They are tooling for editing the site, not part of it.

## This repository's own work

The site (`site/`), `setup.sh`, `AGENTS.md`, `config/`, the patched firmware variant notes and
the 915 MHz documentation are CanMesh's: MIT, see `LICENSE`.
