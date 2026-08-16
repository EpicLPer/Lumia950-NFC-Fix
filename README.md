# Lumia 950 (RM-1104 / talkman) — working NFC

A **kernel patch** that makes NFC work on the Microsoft Lumia 950
running community LineageOS 18.1. Optional vendor configs add
**Mifare Classic** NDEF URLs. There is no Magisk module.

The controller is an **NXP PN547** on I²C bus 6, address `0x28`. The
ROM already ships the NXP HAL and `NfcNci`. The
[audio-fix](https://github.com/EpicLPer/Lumia950-Audio-Fix) kernel
never created `/dev/pn547`, so the HAL aborted in a loop.

Apply this patch on top of
[`EpicLPer/android_kernel_mmo_msm8994`](https://github.com/EpicLPer/android_kernel_mmo_msm8994)
branch `lumia950-audio`.

## Status (16 Aug 2026)

| | |
|---|---|
| NFC tile on / off | works |
| NTAG216 (NFC Forum Type 2) URL | works from the kernel alone |
| Google Wallet / watch (ISO-DEP) | works from the kernel alone |
| Mifare Classic 1K NDEF URL | works with the `vendor/` configs |
| Antenna | back cover, **Qi / center** (not the top edge) |
| HCE / Beam / writing tags / 950 XL | not tested |

**Leave NFSee and other extra NFC apps closed.** Two clients on the
PN547 can freeze System UI or kill `com.android.nfc`. Details:
[docs/ISSUES.md](docs/ISSUES.md).

## What you need

- Lumia 950 **RM-1104** (talkman) on LineageOS 18.1. Root or TWRP
  to flash boot. 950 XL is untested.
- A Linux host **or WSL**. The kernel **must** be built on a path
  **without spaces** (not a `C:\Users\...\Desktop\...` mount).
- GCC **8.3** aarch64 (same as the audio kernel). GCC 15 will not
  build this 3.10 tree.
- `git`, `make`, `python3`, `adb`.
- Your **current** boot partition, dumped before you flash. This
  repo does not ship a boot image.

## What you flash

1. **Required:** the kernel patch. That creates `/dev/pn547`, binds
   `nq-nci`, votes BBCLK2, actually resets VEN (talkman has no eSE),
   and uses a 250 ms I²C timeout so a silent chip cannot hang the
   wireless-charger bus.
2. **Optional:** `vendor/libnfc-nxp.conf` and `vendor/libnfc-nci.conf`
   on `/vendor/etc` if you want Classic 1K NDEF URLs.

## Before you flash

- Dump boot and keep the file **off the phone**.
  [docs/RESTORE.md](docs/RESTORE.md).
- Do **not** flash a TWRP `boot.emmc.win` from before the audio
  kernel. That undoes loudspeaker work too.
- I²C6 is shared with the **SMB1358** wireless charger. Do not
  unbind `smb1358-charger`.
- Read [docs/RISKS.md](docs/RISKS.md) and [docs/ISSUES.md](docs/ISSUES.md).

## Do this

Commands below assume this repo is `Lumia950-NFC-Fix` next to a
kernel clone. Full toolchain notes: [docs/BUILD.md](docs/BUILD.md).

### 1. Back up boot

```text
adb shell su -c 'dd if=/dev/block/bootdevice/by-name/boot of=/data/local/tmp/boot-backup.img bs=4096'
adb pull /data/local/tmp/boot-backup.img boot-backup.img
```

Keep `boot-backup.img` (~34 MiB). That is what you flash back.

### 2. Build the kernel (Linux / WSL)

```bash
# If WSL leaked a Windows HOME:
#   unset HOME; export HOME=/home/<you>
# Use -j4. Do not expand $(nproc) from PowerShell.

git clone --depth 1 --branch lumia950-audio \
  https://github.com/EpicLPer/android_kernel_mmo_msm8994.git mmo_msm8994
cd mmo_msm8994
git am /path/to/Lumia950-NFC-Fix/patches/0001-nfc-nq-nci-talkman-pn547.patch

export ARCH=arm64
export CROSS_COMPILE=/path/to/gcc-arm-8.3-.../bin/aarch64-linux-gnu-
mkdir -p ../out_nfc
make O=../out_nfc mmo_defconfig
# expect: CONFIG_NFC_NQ=y  and  # CONFIG_NFC_QNCI is not set
make O=../out_nfc -j4 Image.gz dtbs

DTB=../out_nfc/arch/arm64/boot/dts/msm8992-mmo-talkman.dtb
# some trees put it under dts/mmo/
cat ../out_nfc/arch/arm64/boot/Image.gz "$DTB" > ../Image.gz-dtb
```

`scripts/wsl-setup-and-build.sh` downloads the 8.3 toolchain and
runs `make` after the tree is cloned and the patch is applied.
Set `ANDROID_BUILD_ROOT` if you do not use `$HOME/android`.

### 3. Pack and flash

```text
python3 scripts/bootimg.py replace-kernel \
  boot-backup.img \
  Image.gz-dtb \
  boot-nfc.img

adb push boot-nfc.img /data/local/tmp/boot-nfc.img
adb shell su -c 'dd if=/data/local/tmp/boot-nfc.img of=/dev/block/bootdevice/by-name/boot bs=4096 && sync'
adb reboot
```

`bootimg.py` replaces only the kernel. The ramdisk is copied as-is
(so Magisk stays installed if you already use it). This project
does not install Magisk.

If the phone does not boot, flash `boot-backup.img` back
([docs/RESTORE.md](docs/RESTORE.md)).

### 4. Check the kernel

```text
adb shell su -c 'ls -l /dev/pn547 /dev/pn54x'
adb shell su -c '/system/bin/i2cdetect -y 6'
adb shell dumpsys nfc | head
```

You want `/dev/pn547` present, `UU` at `0x28` (NFC) **and** `0x1c`
(charger), and `mState=on`. Unlock the screen and hold an NTAG on
the Qi pad. More checks: [docs/TESTING.md](docs/TESTING.md).

### 5. Classic NDEF only

NTAG and Wallet do not need this. For a Mifare Classic 1K URL,
copy the two files in `vendor/` over `/vendor/etc` — back up the
stock copies first. Steps: [vendor/README.md](vendor/README.md).

`libnfc-nci.conf` byte lists must use **colons**. Commas crash NFC.

## What the patch changes

`patches/0001-nfc-nq-nci-talkman-pn547.patch`:

- `CONFIG_NFC_NQ=y`, `CONFIG_NFC_QNCI` off (they will not link
  together)
- Bind `nxp,pn547` and the GPIOs already in `nfc.dtsi`
  (IRQ 29, VEN 30, FW 94)
- Register `/dev/pn547` (init already points `/dev/pn54x` at it)
- Clock / clkreq optional; vote BBCLK2 when the DT has it
- Do not hold `read_mutex` across the IRQ wait
- Drop VEN on power-off even with no eSE GPIO; pulse VEN on
  power-on only
- 250 ms I²C adapter timeout

Why: [docs/DESIGN.md](docs/DESIGN.md). Pins: [docs/HARDWARE.md](docs/HARDWARE.md).

## Layout

```
README.md                 start here
docs/BUILD.md             toolchain, make, pack, flash
docs/RESTORE.md           dump boot; flash it back
docs/TESTING.md           what “works” means
docs/ISSUES.md            NFSee, Empty tag, I²C NACKs
docs/RISKS.md             I²C6 / firmware / boot flash
docs/HARDWARE.md          chip, bus, GPIOs, antenna
docs/DESIGN.md            why nq-nci
patches/0001-*.patch      the kernel change
vendor/                   Classic NDEF libnfc-*.conf
scripts/bootimg.py        swap kernel, keep the ramdisk
scripts/wsl-setup-and-build.sh
```

## License

GPL-2.0-or-later. See `LICENSE`.
