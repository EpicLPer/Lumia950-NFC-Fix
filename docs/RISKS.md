# Risks

- **I²C bus 6** also has the SMB1358 wireless charger (`0x1c`). The
  NFC GPIOs are TLMM 29/30/94, not the I²C lines. Do not unbind
  `smb1358-charger`. A hung PN547 can clock-stretch this bus until
  the SoC watchdogs.
- **Firmware.** A bad `libpn547_fw.so` can leave the controller in
  download mode. Use only the blob from this port’s
  `nfc/src/libpn547_fw.c`, or none. Do not overlay WOA
  `NXPPN547FW.dat` as the `.so`.
- **Boot flash.** A bad `Image.gz-dtb` will not boot. Flash back
  the dump you took before you started ([RESTORE.md](RESTORE.md)).
  Do not use a TWRP boot backup from before the audio kernel.
- **Second NFC app.** NFSee (or any extra reader) on top of the
  system stack has frozen the UI and has rebooted the phone. See
  [ISSUES.md](ISSUES.md).
- Not a charging fix. Do not raise FCC/ICL.
