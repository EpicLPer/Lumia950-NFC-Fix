# Hardware

Phone: Microsoft Lumia 950 RM-1104 (talkman), MSM8992, LineageOS 18.1.

## Controller

Stock Windows feature. WOA ships `ACPI\PN547` (`MSNfcI2C547.dll` +
`NXPPN547FW.dat`).

On Android the OF client is:

```
OF_FULLNAME=/soc/i2c@f9928000/pn547@28
OF_COMPATIBLE_0=nxp,pn547
```

`f9928000` is BLSP1 I²C6. The NXP HAL opens `/dev/pn54x`, not
`/dev/i2c-6`.

Same adapter: **SMB1358** wireless charger at `6-001c`. Do not unbind
it or reset the I²C controller.

Chip firmware already in the controller: **8.1.22**.

## GPIOs

From the live boot DTB and `arch/arm64/boot/dts/mmo/common/nfc.dtsi`.
Same numbers as mainline
`msm8994-msft-lumia-octagon.dtsi`.

| Signal | Android DT property | TLMM GPIO |
|---|---|---|
| IRQ | `nxp,gpio_irq` / `interrupts` | **29** |
| VEN / reset | `nxp,gpio_ven` | **30** |
| FW download / mode | `nxp,gpio_mode` | **94** |

No eSE GPIO. `gpiochip0` is TLMM (base 0, 146 pins). Excerpt:
`vendor-ref/live-boot-pn547.dts.txt`.

## Clock

The node has `qcom,clk-src = "BBCLK2"`. The patch adds
`clocks = <&clock_rpm clk_bb_clk2_pin>` so the kernel votes that
clock. There is no clkreq GPIO.

`vendor/libnfc-nxp.conf` selects PLL / 19.2 MHz
(`NXP_SYS_CLK_SRC_SEL=0x02`, `NXP_SYS_CLK_FREQ_SEL=0x02`).

## Antenna

The coil is in the **back cover**, shared with Qi. Usable field is
the wireless-charge pad (center / upper-middle of the back). The
top edge is the wrong place.

## Userspace

Init (`init.talkman.rc`) already does `chmod` / `chown` on
`/dev/pn547` and `symlink /dev/pn547 /dev/pn54x`.

HIDL NFC 1.0: `android.hardware.nfc@1.0-impl.so`,
`nfc_nci.msm8992.so`. Optional firmware blob:
`android_device_msft_talkman` `nfc/src/libpn547_fw.c`. The HAL
does not flash it onto an 8.1.22 chip. Do not use a random phone’s
`.so` or WOA `NXPPN547FW.dat`.
