# Testing

After the patched kernel is on the phone:

```text
adb shell su -c 'ls -l /dev/pn547 /dev/pn54x'
adb shell su -c 'dmesg | grep -iE "pn547|nq-nci|nfc"'
adb shell su -c '/system/bin/i2cdetect -y 6'
adb shell dumpsys nfc | head
adb shell svc nfc disable
adb shell svc nfc enable
```

Unlock the screen. Hold tags on the **Qi / center** of the back
cover. Leave NFSee and other extra readers closed.

| Check | Fail | Pass (this phone, 16 Aug 2026) |
|---|---|---|
| `/dev/pn547` | missing | `crw-` `nfc:nfc` |
| `i2cdetect` `0x1c` | not `UU` | `UU` (SMB1358 still bound) |
| `i2cdetect` `0x28` | `--` | `UU` (`nq-nci` bound) |
| `com.android.nfc` | `crash_dump64` loop | one process, `nfc.initialized=true` |
| `dumpsys nfc` | timeout / off | `mState=on` immediately |
| `svc nfc` off/on | process dies | `mState` follows, process stays |
| NTAG216 URL | no prompt | system NDEF prompt |
| Wallet / watch | no activation | ISO-DEP / NFC-A |
| Classic 1K URL | invisible / no NDEF | browser opens the URL (`vendor/` configs) |

If `dumpsys nfc` hangs, the service is wedged — see
[ISSUES.md](ISSUES.md). Do not treat the tile as “user turned NFC
off.”
