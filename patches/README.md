# Patches

`git am` onto
[EpicLPer/android_kernel_mmo_msm8994](https://github.com/EpicLPer/android_kernel_mmo_msm8994)
`lumia950-audio` (Linux 3.10.108). Same base as the audio fix.

| Patch | What |
|---|---|
| `0001-nfc-nq-nci-talkman-pn547.patch` | Bind PN547, `/dev/pn547`, VEN reset without eSE, no mutex-across-wait, 250 ms I²C timeout. `CONFIG_NFC_NQ=y`, `CONFIG_NFC_QNCI` off |

Add your own `Signed-off-by` before sending upstream.

Classic NDEF is not in this patch. See `vendor/`.
