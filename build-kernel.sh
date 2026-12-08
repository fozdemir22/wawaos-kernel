#!/usr/bin/env bash
# Build the WawaOS kernel for the Samsung Galaxy S8 (SM-G950F, dreamlte).
#
#   bash build-kernel.sh [output-dir]
#
# Needs (Ubuntu/Debian): git clang lld llvm flex bison bc libelf-dev
#                        libssl-dev rsync python3
# Optional: INITRAMFS_LIST=/path/to/initramfs.list (gen_init_cpio format)
#   to build an init program into the kernel, like the WawaOS release does.
#   Without it the kernel is built with no built-in initramfs.
# Optional: LINUX_SRC=/path/to/linux (a git checkout); otherwise mainline
#   v7.3 is cloned into ./linux.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$(mkdir -p "${1:-$HERE/out}" && cd "${1:-$HERE/out}" && pwd)"
LINUX_REF="${LINUX_REF:-v7.3}"
SRC="${LINUX_SRC:-$HERE/linux}"
BUILD="$OUT/build"
mkdir -p "$BUILD"

if [ ! -d "$SRC/.git" ]; then
    echo "==> Cloning mainline Linux $LINUX_REF (shallow)"
    git clone --depth 1 --branch "$LINUX_REF" \
        https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git "$SRC"
fi
MAKE=(make -C "$SRC" O="$BUILD" ARCH=arm64 LLVM=1 -j"$(nproc)")

echo "==> Applying the WawaOS patches to clean sources"
git -C "$SRC" checkout -q -- .
git -C "$SRC" clean -fdq -- drivers include kernel arch
for p in "$HERE"/patches/*.patch; do
    git -C "$SRC" apply "$p" && echo "   applied: $(basename "$p")"
done

echo "==> Kernel config (arm64 defconfig + config/wawaos.config)"
"${MAKE[@]}" -s defconfig
if [ -n "${INITRAMFS_LIST:-}" ]; then
    sed "s#^CONFIG_INITRAMFS_SOURCE=.*#CONFIG_INITRAMFS_SOURCE=\"$INITRAMFS_LIST\"#" \
        "$HERE/config/wawaos.config" > "$OUT/wawaos.config"
else
    sed "s#^CONFIG_INITRAMFS_SOURCE=.*#CONFIG_INITRAMFS_SOURCE=\"\"#" \
        "$HERE/config/wawaos.config" > "$OUT/wawaos.config"
fi
"$SRC/scripts/kconfig/merge_config.sh" -m -O "$BUILD" "$BUILD/.config" "$OUT/wawaos.config" >/dev/null
# Everything needed is built in; modules off keeps the image small.
sed -i 's/=m$/=n/' "$BUILD/.config"
# The boot partition is 40 MiB: drop other SoC families and subsystems the
# S8 does not use. (MEDIA_SUPPORT stays: the MFC video codec needs it.)
SLIM=(ACPI VIRTUALIZATION KVM EFI XEN SOUND SND ETHERNET
      STAGING CAN BT NFC INFINIBAND MTD SATA_AHCI ATA
      FTRACE KPROBES DEBUG_INFO DEBUG_INFO_BTF HIBERNATION CRASH_DUMP KEXEC
      DRM_NOUVEAU DRM_AMDGPU DRM_RADEON DRM_MSM DRM_LIMA DRM_ETNAVIV DRM_TEGRA)
for o in "${SLIM[@]}"; do "$SRC/scripts/config" --file "$BUILD/.config" -d "$o"; done
for o in $(grep -oE "^CONFIG_ARCH_[A-Z0-9_]+=y" "$BUILD/.config" | sed 's/^CONFIG_//; s/=y$//'); do
    case "$o" in ARCH_EXYNOS) ;; ARCH_HAS*|ARCH_SUPPORTS*|ARCH_USE*|ARCH_WANT*|ARCH_MMAP*|ARCH_INLINE*|ARCH_KEEP*|ARCH_HIBERN*|ARCH_SPARSE*|ARCH_SELECT*|ARCH_ENABLE*|ARCH_PROC*|ARCH_SUSPEND*|ARCH_STACK*|ARCH_MHP*|ARCH_CORRECT*|ARCH_MIGHT*|ARCH_DMA*|ARCH_BINFMT*|ARCH_FORCE*|ARCH_NR*|ARCH_FLATMEM*|ARCH_SPLIT*|ARCH_MEMORY*|ARCH_PERF*|ARCH_DEFAULT*|ARCH_HAVE*) ;;
    *) "$SRC/scripts/config" --file "$BUILD/.config" -d "$o";;
    esac
done
"${MAKE[@]}" -s olddefconfig

echo "==> Checking that the WawaOS options survived"
missing=0
while IFS= read -r line; do
    case "$line" in ''|\#*|CONFIG_INITRAMFS_SOURCE=*) continue;; esac
    grep -qxF "$line" "$BUILD/.config" || { echo "   not set: $line"; missing=1; }
done < "$HERE/config/wawaos.config"
[ $missing = 0 ] && echo "   all set"

echo "==> Building Image"
"${MAKE[@]}" Image
cp "$BUILD/arch/arm64/boot/Image" "$OUT/Image"

echo "==> Building the S8 device tree (dts/wawaos-dreamlte.dts)"
clang -E -nostdinc -undef -D__DTS__ -x assembler-with-cpp \
    -I"$SRC/include" -I"$SRC/arch/arm64/boot/dts" -I"$SRC/scripts/dtc/include-prefixes" \
    "$HERE/dts/wawaos-dreamlte.dts" -o "$OUT/wawaos-dreamlte.dts.pre"
"$BUILD/scripts/dtc/dtc" -I dts -O dtb -q -o "$OUT/dreamlte.dtb" "$OUT/wawaos-dreamlte.dts.pre"

ls -l "$OUT/Image" "$OUT/dreamlte.dtb"
echo
echo "Next: put Image and dreamlte.dtb into uniLoader (see README.md, 'Booting it')."
