# Back up and restore boot

This repo does not ship a boot image. Dump **your** current
partition before you flash, and keep that file off the phone.

Do not flash an old TWRP `boot.emmc.win` from before the audio
kernel. That will undo loudspeaker/headphone work as well as NFC.

## Backup (do this first)

```text
adb shell su -c 'dd if=/dev/block/bootdevice/by-name/boot of=/data/local/tmp/boot-backup.img bs=4096'
adb pull /data/local/tmp/boot-backup.img boot-backup.img
```

That ~34 MiB file is a full partition dump. Keep a copy on the PC.

## Pack a new kernel into that dump

`scripts/bootimg.py` replaces only the kernel and copies the ramdisk
as-is (so an already-patched Magisk ramdisk stays patched). This
project does not install Magisk.

```text
python3 scripts/bootimg.py replace-kernel \
  boot-backup.img \
  Image.gz-dtb \
  boot-nfc.img
```

`boot-nfc.img` is ~10 MiB. Flash that. To go back, flash
`boot-backup.img` (the full dump), not the packed file.

## Restore while adb still works

```text
adb push boot-backup.img /data/local/tmp/boot.img
adb shell su -c 'dd if=/data/local/tmp/boot.img of=/dev/block/bootdevice/by-name/boot bs=4096 && sync'
adb reboot
```

## Restore from TWRP (phone will not boot)

1. Boot TWRP (volume + power, or `adb reboot recovery`).
2. `adb push boot-backup.img /tmp/boot.img`
3. `adb shell dd if=/tmp/boot.img of=/dev/block/bootdevice/by-name/boot`
4. Reboot.

Vendor `libnfc-*.conf` copies on `/vendor` are **not** undone by a
boot restore. Put the stock files back if you changed them
([vendor/README.md](../vendor/README.md)).
