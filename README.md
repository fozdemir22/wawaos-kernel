# WawaOS kernel for the Samsung Galaxy S8 (SM-G950F)

Website: https://wawa-ai.com/wawaos

This is the Linux kernel source of **WawaOS**, an independent operating system
for the Exynos Galaxy S8 (`dreamlte`, Exynos 8895). It is mainline Linux 7.3
plus the patches in this repository. No Android, no Samsung kernel.

WawaOS itself (the user interface) is released as a TWRP-flashable zip in
this repository's [Releases](https://github.com/fozdemir22/wawaos-kernel/releases). XDA thread:
[WawaOS on XDA](https://xdaforums.com/t/rom-beta-g950f-wawaos-independent-os-on-mainline-linux-7-3.4811661/).
This repository is the kernel part, published under the
GPL-2.0 like Linux itself.

> Status: **beta / experimental.** Use at your own risk.
> Going back to Android: see [BACK-TO-STOCK.md](BACK-TO-STOCK.md).

## What is in here

| Path | What |
|---|---|
| `patches/0001-ufs-exynos8895.patch` | UFS storage on Exynos 8895 (UFS host + PHY) |
| `patches/0002-restart-debug.patch` | Restart through the PMU, restart to recovery/download |
| `patches/0003-touch-s6sy761-swreset.patch` | Touchscreen software reset after a warm restart |
| `patches/0004-pcie-wifi-exynos8895.patch` | PCIe controller + Broadcom BCM4361 Wi-Fi (brcmfmac) |
| `patches/0005-acpm-exynos8895-readonly-pmic.patch` | ACPM firmware interface for the S2MPS17 PMIC |
| `patches/0006-wawa-abox-playback.patch` | ABOX audio DSP playback, earpiece + loudspeaker |
| `patches/0007-wawa-g3d-panfrost.patch` | Mali-G71 power domain + clock/voltage scaling for Panfrost |
| `patches/0008-wawa-scanout.patch` | Display memory as dma-buf + double buffering (page flip) |
| `patches/0009-wawa-cam.patch` | Front (3H1) and rear (S5K2L2/IMX333 + 73C3 companion) camera, 1080p60 video capture |
| `patches/0010-wawa-mfc-v11.patch` | MFC v11 hardware video codec in mainline `s5p-mfc` (H.264 encoder) + its power domain |
| `patches/0011-wawa-usb.patch` | USB device mode (DWC3 + USB PHY) for MTP file transfer |
| `patches/0012-wawa-mfc-v11-decoder.patch` | MFC v11 H.264 decoder (video playback) |
| `patches/0013-wawa-mfc-v11-close.patch` | MFC v11: close the decoder cleanly between videos |
| `patches/0014-wawa-mfc-v11-keep-alive.patch` | MFC v11: start the codec once and keep it running (fixes crashes when it was restarted) |
| `dts/wawaos-dreamlte.dts` | Device tree: mainline `exynos8895-dreamlte` + WawaOS nodes |
| `config/wawaos.config` | Kernel options, merged on top of arm64 `defconfig` |
| `build-kernel.sh` | Builds `Image` and `dreamlte.dtb` |
| `tools/gen_setfiles.py` | Makes the rear sensor register tables from Samsung's GPL kernel headers |
| `SOURCE-VERSIONS.txt` | Exact Linux / uniLoader versions used for each release |

## Building

On Ubuntu 24.04 (also works in WSL on Windows):

```sh
sudo apt install git clang lld llvm flex bison bc libelf-dev libssl-dev rsync python3
git clone https://github.com/fozdemir22/wawaos-kernel.git
cd wawaos-kernel
bash build-kernel.sh out
```

This clones mainline Linux `v7.3`, applies `patches/*.patch`, configures and
builds `out/Image` and `out/dreamlte.dtb`.

WawaOS builds its init program into the kernel (built-in initramfs). That
user-space part is not in this repository; pass your own with
`INITRAMFS_LIST=/path/to/initramfs.list` (format: `usr/gen_init_cpio`).

## Booting it

The S8's Samsung bootloader (S-Boot) starts
[uniLoader](https://github.com/ivoszbg/uniLoader), which then starts Linux.
WawaOS uses uniLoader **unmodified**, built with its own README commands:

1. Copy `out/Image` to `uniLoader/blob/Image`, `out/dreamlte.dtb` to
   `uniLoader/blob/dtb`, and an empty file (or your ramdisk) to
   `uniLoader/blob/ramdisk`.
2. `make ARCH=aarch64 LLVM=1 dreamlte_defconfig`, then in `.config` turn off
   `CONFIG_SIMPLE_FB` and set `CONFIG_LOGLEVEL=0` (WawaOS does this so the
   boot splash stays up), then `make ARCH=aarch64 LLVM=1`.
3. Put the resulting `uniLoader` binary in the kernel slot of your phone's
   boot image (keep its header, ramdisk, DT image and trailer). The WawaOS
   installer does exactly this on the phone.

## Firmware

The kernel loads proprietary firmware from `/system/lib/firmware`
(`calliope_*.bin` for audio, `brcm/brcmfmac4361*-pcie.*` for Wi-Fi,
`camera/companion_fw_*_3h1.bin` for the rear camera, `mfc_fw.bin` for the
video codec). It is **not** in this repository. The WawaOS installer copies it from the phone's own Samsung
firmware.

## Credits

- Mainline Linux and the Exynos 8895 / dreamlte upstream work
- [uniLoader](https://github.com/ivoszbg/uniLoader) by ivoszbg and contributors
- TurboCE, [galaxy-s8plus-ubuntu](https://github.com/TurboCE/galaxy-s8plus-ubuntu) (S8+ mainline notes, camera sequence reference)
- proshiv85, [dream2lte-mainline](https://github.com/proshiv85-byte/dream2lte-mainline) notes (loudspeaker)
- postmarketOS and the mainline mobile community
- Samsung's GPL kernel source for universal8895 (register values and sequences)
- Panfrost / Mesa developers

## License

GPL-2.0, see `COPYING`. Files carry their own SPDX tags where they differ
(as in Linux).
