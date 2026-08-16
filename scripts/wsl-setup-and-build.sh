#!/usr/bin/env bash
# Run from WSL. Paths have no spaces.
set -euo pipefail

# Windows WSL often leaks HOME=C:Users...
if [ -z "${HOME:-}" ] || [ ! -d "$HOME" ] || [ "${HOME#/home/}" = "$HOME" ]; then
  echo "HOME must be a Unix path (e.g. /home/you). Run: unset HOME; export HOME=/home/you" >&2
  exit 1
fi
ROOT="${ANDROID_BUILD_ROOT:-$HOME/android}"
SRC="$ROOT/mmo_msm8994"
OUT="$ROOT/out_nfc"
TC="$ROOT/toolchain/gcc-arm-8.3-2019.03-x86_64-aarch64-linux-gnu"
CROSS="$TC/bin/aarch64-linux-gnu-"
JOBS="${JOBS:-4}"

mkdir -p "$ROOT/toolchain"

if [ ! -x "${CROSS}gcc" ]; then
  echo "=== downloading GCC 8.3 toolchain ==="
  curl -fL --retry 3 -o "$ROOT/toolchain/toolchain.tar.xz" \
    "https://developer.arm.com/-/media/Files/downloads/gnu-a/8.3-2019.03/binrel/gcc-arm-8.3-2019.03-x86_64-aarch64-linux-gnu.tar.xz"
  tar -xf "$ROOT/toolchain/toolchain.tar.xz" -C "$ROOT/toolchain"
  rm -f "$ROOT/toolchain/toolchain.tar.xz"
fi
"${CROSS}gcc" --version | head -1

if [ ! -d "$SRC" ]; then
  echo "clone branch lumia950-audio to $SRC and git am patches/0001-nfc-nq-nci-talkman-pn547.patch first" >&2
  exit 1
fi

export ARCH=arm64
export SUBARCH=arm64
export CROSS_COMPILE="$CROSS"

echo "=== defconfig ==="
mkdir -p "$OUT"
make -C "$SRC" O="$OUT" mmo_defconfig
grep -E "CONFIG_NFC" "$OUT/.config"

echo "=== build Image.gz + talkman dtb (jobs=$JOBS) ==="
make -C "$SRC" O="$OUT" -j"$JOBS" Image.gz dtbs

IMAGE="$OUT/arch/arm64/boot/Image.gz"
DTB="$OUT/arch/arm64/boot/dts/mmo/msm8992-mmo-talkman.dtb"
if [ ! -f "$DTB" ]; then
  DTB="$OUT/arch/arm64/boot/dts/msm8992-mmo-talkman.dtb"
fi
if [ ! -f "$IMAGE" ] || [ ! -f "$DTB" ]; then
  echo "missing artifacts" >&2
  ls -la "$OUT/arch/arm64/boot" "$OUT/arch/arm64/boot/dts" "$OUT/arch/arm64/boot/dts/mmo" 2>/dev/null || true
  exit 1
fi

cat "$IMAGE" "$DTB" > "$ROOT/Image.gz-dtb"
echo "built $ROOT/Image.gz-dtb ($(stat -c%s "$ROOT/Image.gz-dtb") bytes)"
echo KERNEL_BUILD_DONE
