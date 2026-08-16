# Build

Do this on a Linux path **without spaces**. A Windows workspace path
with spaces will break kbuild.

Windows WSL often leaks `HOME=C:\Users\...`. If `$HOME` is not
`/home/...`, run `unset HOME; export HOME=/home/<you>` first.

Do not expand `$(nproc)` from PowerShell — it eats the `$`. Use a
`.sh` file, or pass `-j4` explicitly. `-j8` can OOM an 8 GiB WSL VM.

## 1. Toolchain

GCC **8.3** aarch64 (same as the audio kernel). GCC 15 will not build
this 3.10 tree cleanly.

```bash
mkdir -p "$HOME/android/toolchain"
cd "$HOME/android/toolchain"
curl -fL -o toolchain.tar.xz \
  https://developer.arm.com/-/media/Files/downloads/gnu-a/8.3-2019.03/binrel/gcc-arm-8.3-2019.03-x86_64-aarch64-linux-gnu.tar.xz
tar -xf toolchain.tar.xz
export CROSS_COMPILE="$HOME/android/toolchain/gcc-arm-8.3-2019.03-x86_64-aarch64-linux-gnu/bin/aarch64-linux-gnu-"
export ARCH=arm64
```

## 2. Kernel

```bash
cd "$HOME/android"
git clone --depth 1 --branch lumia950-audio \
  https://github.com/EpicLPer/android_kernel_mmo_msm8994.git mmo_msm8994
cd mmo_msm8994
git am /path/to/Lumia950-NFC-Fix/patches/0001-nfc-nq-nci-talkman-pn547.patch
```

If `git am` fights line endings, `git apply --ignore-space-change`
the same patch.

```bash
mkdir -p "$HOME/android/out_nfc"
make -C "$HOME/android/mmo_msm8994" O="$HOME/android/out_nfc" mmo_defconfig
grep NFC "$HOME/android/out_nfc/.config"
# expect: CONFIG_NFC_NQ=y  and  # CONFIG_NFC_QNCI is not set
make -C "$HOME/android/mmo_msm8994" O="$HOME/android/out_nfc" -j4 Image.gz dtbs
DTB="$HOME/android/out_nfc/arch/arm64/boot/dts/msm8992-mmo-talkman.dtb"
# some trees put it under dts/mmo/
cat "$HOME/android/out_nfc/arch/arm64/boot/Image.gz" "$DTB" \
  > "$HOME/android/Image.gz-dtb"
```

`scripts/wsl-setup-and-build.sh` is this sequence (toolchain + make)
once the tree is cloned and the patch is applied. Set
`ANDROID_BUILD_ROOT` if you do not use `$HOME/android`.

## 3. Pack boot

Dump the phone’s current boot partition first
([RESTORE.md](RESTORE.md)). Use that dump as the template — not an
old TWRP backup from before the audio kernel.

```bash
python3 scripts/bootimg.py replace-kernel \
  boot-backup.img \
  "$HOME/android/Image.gz-dtb" \
  boot-nfc.img
```

The packed image is ~10 MiB (header + kernel + ramdisk). The
~34 MiB dump is what you flash **back** if you need to undo.

## 4. Flash

```bash
adb push boot-nfc.img /data/local/tmp/boot-nfc.img
adb shell su -c 'dd if=/data/local/tmp/boot-nfc.img of=/dev/block/bootdevice/by-name/boot bs=4096 && sync'
adb reboot
```

If it does not come back, [RESTORE.md](RESTORE.md).

NTAG and Wallet work from the kernel alone. Classic NDEF also needs
[vendor/README.md](../vendor/README.md).
