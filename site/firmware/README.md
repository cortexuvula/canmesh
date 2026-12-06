# CanMesh Firmware Mirror — SenseCAP Solar Node P1

Firmware images for the SenseCAP Solar Node P1 / P1-Pro, mirrored from the
[Prns v0.3.8 release](https://github.com/KenAKAFrosty/Prns/releases/tag/v0.3.8).

## Files

| File | Description | Size |
|------|-------------|------|
| `application.bin` | Raw firmware binary (DFU serial) | 485,120 bytes |
| `application.dat` | DFU init packet (CRC-16 checksum) | 14 bytes |
| `manifest.json` | DFU manifest for adafruit-nrfutil zip packages | 352 bytes |
| `prns-hopspot-0.3.8-sensecap-solar-node-p1.zip` | Complete DFU zip package | 485,822 bytes |
| `sensecap-solar-node-p1-s140-7.3.0.uf2` | Original UF2 (for mass-storage flashing) | 970,240 bytes |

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
curl -L -o firmware.uf2 \
  https://github.com/KenAKAFrosty/Prns/releases/download/v0.3.8/ \
  prns-hopspot-0.3.8-seeed-sensecap-solar-node-p1-sensecap-solar-node-s140-7.3.0.uf2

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
zip -j prns-hopspot-0.3.8-sensecap-solar-node-p1.zip \
  application.bin application.dat manifest.json
```

## Verifying integrity

```bash
sha256sum application.bin
# Expected: 5aa3c6015fc82cfbd6d80cb8ed4d6291537c7defb3cbd1bc48ac2895df58c633

sha256sum sensecap-solar-node-p1-s140-7.3.0.uf2
# Expected: 47b7b859e6d1e3a8215a805d074b64617ee3f1986587375164930eb718ff690b
# (matches flash-manifest.json from the Prns release)
```

## Updating to a new firmware version

1. Download the new `.uf2` from the Prns releases page.
2. Verify its SHA-256 against the `flash-manifest.json`.
3. Convert to `.bin` with `uf2conv.py`.
4. Recompute the CRC-16 and regenerate `application.dat`.
5. Update `manifest.json` with the new version and hash.
6. Update the version references in `flash.html`.
