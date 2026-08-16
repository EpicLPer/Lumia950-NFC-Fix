# Design

Userspace already speaks NXP TML (`/dev/pn54x` → `/dev/pn547`, ioctl
`NFC_SET_PWR`). The audio-fix kernel built Qualcomm QNCI instead,
which only matches `qcom,nfc-nci` and never binds the PN547 node.

`nq-nci.c` is the right driver: same ioctl magic (`0xE9`), I²C
read/write, VEN / firmware GPIOs. It was compiled out and too
strict for this DT. `CONFIG_NFC_QNCI` must be off when
`CONFIG_NFC_NQ=y` — both objects export the same ioctl symbols.

The patch:

- Matches `nxp,pn547` and the live `nxp,gpio_*` names (plus
  `qcom,nq-*` aliases in `nfc.dtsi`)
- Makes clock / clkreq optional; votes BBCLK2 when DT provides
  `clocks = <&clock_rpm clk_bb_clk2_pin>`
- Registers `/dev/pn547`
- Does not fail probe if the first NCI reset is empty
- Does **not** hold `read_mutex` across `wait_event` — ioctl /
  close / `do_exit` otherwise slept in D-state and froze the phone
- Wakes the reader on `nfc_release` and on NFC off (`cancel_wait`)
- Drops VEN on `NFC_SET_PWR 0` even when there is no eSE GPIO
  (stock only dropped VEN if `ese_gpio` was valid and low; on
  talkman that was a no-op, so HAL “reset” never reset the chip)
- Pulses VEN on power-on only (off 50 ms, then on)
- Sets the I²C adapter timeout to 250 ms so a silent PN547 cannot
  clock-stretch I²C6 until the SoC watchdogs

A userspace overlay cannot create `/dev/pn547`. The fix is a
rebuilt `Image.gz-dtb` — same path as the audio fix. There is no
Magisk module.

Classic NDEF is userspace: [vendor/README.md](../vendor/README.md).
Do not pulse VEN from the I²C error path; that resets the chip
mid-session and wedges discovery. See [ISSUES.md](ISSUES.md).
