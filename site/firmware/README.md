# CanMesh Firmware Mirror — SenseCAP Solar Node P1

Firmware images for the SenseCAP Solar Node P1 / P1-Pro, mirrored from the
[Prns v0.3.8 release](https://github.com/KenAKAFrosty/Prns/releases/tag/v0.3.8), by KenAKAFrosty (commit `f4d5dcb8ffaaa0b87e96974c4cd8676b11c7a82a`).

The release archive includes [LICENSE-APACHE](LICENSE-APACHE), [LICENSE-MIT](LICENSE-MIT), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md); these copies come from its `prnsd-0.3.8-x86_64-unknown-linux-gnu.tar.gz` asset.

## Files

| File | Description | Size |
|------|-------------|------|
| `application.bin` | Raw firmware binary (DFU serial) | 485,120 bytes |
| `application.dat` | DFU init packet (CRC-16 checksum) | 14 bytes |
| `manifest.json` | DFU manifest for adafruit-nrfutil zip packages | 376 bytes |
| `prns-hopspot-0.3.8-sensecap-solar-node-p1.zip` | Complete DFU zip package | 486,002 bytes |
| `prns-hopspot-0.3.8-seeed-sensecap-solar-node-p1-sensecap-solar-node-s140-7.3.0.uf2` | Original UF2 (for mass-storage flashing) | 970,240 bytes |

## What these are

The P1 uses the **Adafruit nRF52 bootloader** (XIAO-BOOT, VID 2886:0059). When
in bootloader mode, the board accepts firmware via the **Nordic DFU serial
protocol** at 115200 baud.

The Prns v0.3.8 release publishes a `.uf2` file for mass-storage flashing (drag
and drop onto the XIAO-BOOT drive). The web flasher at `canmesh.ca/flash` uses
DFU serial over WebSerial instead, which requires `application.bin` (the raw
firmware) and `application.dat` (a 14-byte init packet containing the firmware
CRC-16 and softdevice requirements).

## How these were generated

```bash
# 1. Download the UF2 from the Prns v0.3.8 release
curl -fsSL -o firmware.uf2 https://github.com/KenAKAFrosty/Prns/releases/download/v0.3.8/prns-hopspot-0.3.8-seeed-sensecap-solar-node-p1-sensecap-solar-node-s140-7.3.0.uf2

# 2. Convert UF2 → raw binary (payload starts at 0x00027000)
python3 ../../microReticulum_Firmware/tools/uf2conv.py firmware.uf2 -c -o application.bin

# 3. Generate the DFU init packet (.dat) with CRC-16
#    Fields (DFU v0.5 format, little-endian):
#      device_type:     0xFFFF (any)
#      device_revision: 0xFFFF (any)
#      app_version:     0xFFFFFFFF (any)
#      sd_req[0]:       0x0123 (S140 7.3.0 fwid)
#      firmware_crc16:  CRC-16/CCITT of application.bin
python3 -c "
import struct
data = open('application.bin','rb').read()
crc = 0xffff
for b in data:
    crc = ((crc>>8)&0xff)|((crc<<8)&0xff00)
    crc ^= b
    crc ^= (crc&0xff)>>4
    crc ^= (crc<<12)
    crc ^= ((crc&0xff)<<5)
crc &= 0xffff
pkt = struct.pack('<HHIHHH', 0xFFFF, 0xFFFF, 0xFFFFFFFF, 1, 0x0123, crc)
open('application.dat','wb').write(pkt)
print(f'CRC16: 0x{crc:04X}')
"

# 4. Create the DFU zip package
zip -0 -j prns-hopspot-0.3.8-sensecap-solar-node-p1.zip \
  application.bin application.dat manifest.json
```

## Verifying integrity

### Upstream provenance of the UF2

The mirrored UF2 came from the Prns v0.3.8 release. Verify the signed release
manifest first, then check the UF2 against it — do not trust a bare hash list.

```bash
curl -fsSL -o flash-manifest.json https://github.com/KenAKAFrosty/Prns/releases/download/v0.3.8/flash-manifest.json
curl -fsSL -o flash-manifest.json.minisig https://github.com/KenAKAFrosty/Prns/releases/download/v0.3.8/flash-manifest.json.minisig
printf 'untrusted comment: minisign public key\nRWQagUCx2MT1G8GWiTmVGnBTDlIbJketjPupSYmBpT8fH9xZRGfsW1a7\n' > prns.pub
minisign -Vm flash-manifest.json -p prns.pub
# Expected trusted comment: prns-release-sha256:42b67b94b263fc5b3a66af2bcfba7d83d222928efe6d3109c086807a26643cef
grep -A2 'sensecap-solar-node-s140-7.3.0.uf2' flash-manifest.json
# The manifest entry's sha256 must equal the UF2 value below.
```

`RWQagUCx2MT1G8GWiTmVGnBTDlIbJketjPupSYmBpT8fH9xZRGfsW1a7` is the Prns release
key from `release/keys/minisign.pub` at tag v0.3.8.

### Local mirror sums

```bash
sha256sum application.bin
# Expected: 5aa3c6015fc82cfbd6d80cb8ed4d6291537c7defb3cbd1bc48ac2895df58c633

sha256sum prns-hopspot-0.3.8-seeed-sensecap-solar-node-p1-sensecap-solar-node-s140-7.3.0.uf2
# Expected: 47b7b859e6d1e3a8215a805d074b64617ee3f1986587375164930eb718ff690b
# (matches flash-manifest.json from the Prns release)

sha256sum application.dat
# Expected: 2f44f08909fb7e2a54fcd1b1dc559d6522bcc01be550837fa068ef06863d3f19

sha256sum manifest.json
# Expected: 69f6054156401f415ca14a89ce857c60d7bd82245a1cd77eeb93f316f54be0d3

sha256sum prns-hopspot-0.3.8-sensecap-solar-node-p1.zip
# Expected: 4a73e7c87bc701a3278b84e1d2098b9d74e634550e99e793d774c9ddda0daefc
```

## Updating to a new firmware version

1. Download the new `.uf2` from the Prns releases page.
2. Verify its SHA-256 against the `flash-manifest.json`.
3. Convert to `.bin` with `uf2conv.py`.
4. Recompute the CRC-16 and regenerate `application.dat`.
5. Update `manifest.json`'s `firmware_crc16` and any changed init packet fields, then regenerate the ZIP and all documented hashes.
6. Update the version and hash references in `flash.html` and `site/agent.html`.
