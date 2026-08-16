# Known issues

These are still true on the current kernel (audio-fix + this NFC
patch) and the `vendor/` configs.

## Extra NFC apps (NFSee)

**Leave NFSee closed and disabled** while using system NFC.

`im.nfc.nfsee` registers `TECH_DISCOVERED` only (not NDEF). The
system NFC service already owns the PN547. When both talk to the
chip at once you get I²C NACKs, an unexpected `CORE_RESET`, and
either:

- `com.android.nfc` aborting (tile looks dead until the process
  restarts), or
- a System UI freeze / ANR, or
- on earlier kernels, an I²C6 hang that watchdog-rebooted the phone

The kernel no longer holds a mutex across the IRQ wait, and it no
longer pulses VEN on every I²C error. That removed the *phone-killing*
path. Two clients on one controller is still unsafe.

Disable (keeps the app installed):

```text
adb shell pm disable-user --user 0 im.nfc.nfsee
```

Re-enable from Settings → Apps if you want it later. Do not use it
as a second reader on top of the system prompt.

Any other app that grabs the tag while `com.android.nfc` is still
in the session has the same risk.

## Unexpected CORE_RESET (Empty tag / NFC process crash)

AOSP `libnfc_nci_jni` calls `abort()` on `NFA_DM_NFCC_TIMEOUT_EVT`.
That is usually an unexpected `CORE_RESET_NTF` while a command is
outstanding (`nfc_ncif_cmd_timeout` → `nfaDeviceManagementCallback`).

What you see: the NFC process dies and restarts. The next tap may
open **Tag Viewer → Empty tag** (`TECH_DISCOVERED` without NDEF)
instead of the URL. Later taps work again. The phone stays up.

This happened once in a ~50-tap Classic session. Fast lift of the
tag can trigger it. It is a userspace abort, not a kernel oops.

`dumpsys nfc` hanging, or the tile stuck on “turning on”, is a
different failure (service wedged). Kill `com.android.nfc` or
toggle airplane / reboot. Do not leave a second reader open.

## I²C NACKs

The PN547 sometimes NACKs a write (`nfc_write: failed to write -107`,
slave `0x28`). The NXP HAL retries (“Maybe in Standby Mode”). That
is normal. The kernel must **not** pulse VEN on those errors — a
mid-session VEN pulse resets the chip, `RF_DEACTIVATE` never
completes, and the NFC service can wedge so the tile looks off.

## Mifare Classic without the vendor overlays

Forum Type 2 (NTAG) and ISO-DEP (Wallet / watch) work from the
kernel alone. Classic 1K NDEF URLs need `vendor/libnfc-*.conf`
(`LEGACY_MIFARE_READER=1`, 106 kbit/s RF block, PN547 protocol IDs).
Without those, the radio often never sees the card.

## libnfc-nci.conf syntax

`NFA_PROPRIETARY_CFG` in **libnfc-nci.conf** must use **colons**
(`{05:FF:FF:...}`). Comma lists abort `ConfigFile::parseFromString`
(`Check failed: value_parsed`) and loop-crash NFC. The NXP HAL file
(`libnfc-nxp.conf`) still uses commas. That split is required.

## Firmware

The chip already runs **8.1.22**. The talkman `libpn547_fw.so` blob
is file version 1.22; the HAL loads it and **does not flash** it.
Do not overlay a random phone’s firmware or WOA `NXPPN547FW.dat`
as that `.so` — a bad image can leave the controller in download
mode.

## Not tested on this kernel

Host card emulation, Android Beam, writing tags, and cityman
(950 XL). Wallet / watch was proven before the last I²C-timeout
change; it was not repeated on the final image.

## No Magisk module in this repo

NFC is the kernel patch (and the `vendor/` configs for Classic).
If some *other* module hides `NfcNci`, NFC will look dead until
you disable that module. An abnormal reboot can also put Magisk
into safe mode and turn every module off — that does not undo
this kernel.
