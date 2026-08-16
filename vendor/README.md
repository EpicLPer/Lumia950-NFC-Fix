# Vendor NFC configs

The kernel patch is enough for **NTAG / Type 2** and **ISO-DEP**
(Wallet, many watches). **Mifare Classic 1K NDEF** also needs these
two files on `/vendor/etc`.

| File | Device path |
|---|---|
| `libnfc-nxp.conf` | `/vendor/etc/libnfc-nxp.conf` |
| `libnfc-nci.conf` | `/vendor/etc/libnfc-nci.conf` |

Back up the live files first. Writes to `/vendor` need root; a
plain `su -c 'cat > ...'` often gets Permission denied — use `dd`.

```text
adb pull /vendor/etc/libnfc-nxp.conf libnfc-nxp.stock.conf
adb pull /vendor/etc/libnfc-nci.conf libnfc-nci.stock.conf
adb push vendor/libnfc-nxp.conf /data/local/tmp/libnfc-nxp.conf
adb push vendor/libnfc-nci.conf /data/local/tmp/libnfc-nci.conf
adb shell su 0 sh -c 'dd if=/data/local/tmp/libnfc-nxp.conf of=/vendor/etc/libnfc-nxp.conf && dd if=/data/local/tmp/libnfc-nci.conf of=/vendor/etc/libnfc-nci.conf && sync'
adb shell svc nfc disable
adb shell svc nfc enable
```

Undo by `dd` of the stock copies.

## What these files change

Relative to the stock talkman overlays:

- **Clock:** `NXP_SYS_CLK_SRC_SEL=0x02` (PLL),
  `NXP_SYS_CLK_FREQ_SEL=0x02` (19.2 MHz). Matches BBCLK2 in the DT.
  Stock `FREQ=0x00` made the HAL program 13 MHz and the field was
  dead.
- **RF:** `NXP_RF_CONF_BLK_1` is NFC-A **106 kbit/s** initiator only
  (PN547 firmware 8.1.x, Sony sumire registers). Not a full alien
  RF dump. Classic is invisible without this.
- **Classic NDEF:** `MIFARE_READER_ENABLE=0x01`,
  `LEGACY_MIFARE_READER=1` (Lineage 18.1 inverted the default;
  NFA reads this from **libnfc-nci.conf**),
  `NFA_PROPRIETARY_CFG` Kovio poll `0x77` (PN547, not `0x70`).
- **Presence check:** `PRESENCE_CHECK_ALGORITHM=0` in both files.
- **Classic keys:** `NXP_CORE_MFCKEY_SETTING` with MAD `A0A1A2A3A4A5`,
  NDEF `D3F5D3F5D3F5`, transport `FF…`, plus `D3F7…`.

**libnfc-nci.conf** lists must use **colons**. Commas crash the
parser. **libnfc-nxp.conf** uses commas. See [docs/ISSUES.md](../docs/ISSUES.md).
