# Going back to Android (Samsung stock) from WawaOS

WawaOS replaces the Android system on SYSTEM and the kernel on BOOT. Your
modem, IMEI (EFS) and bootloader are never touched, so going back is a
normal Samsung firmware flash.

Everything on the phone (WawaOS notes, music, photos, Wi-Fi networks) is
lost when you go back. Copy what you want to keep to your PC first (TWRP >
Mount > MTP, or TWRP File Manager).

## Way 1: Odin + Samsung stock firmware (recommended, cleanest)

You need: a Windows PC, a USB cable, about 30 minutes.

1. **Download the firmware** for SM-G950F and your region (CSC). Free tools
   that download straight from Samsung's servers: *Bifrost* or *SamFw
   Tool*/*Frija*. Pick the **latest** version for your region.
   - Important: the bootloader version can't go down. If your phone's
     bootloader is e.g. `G950FXXUCDVG4` (the "C" = binary 12), the firmware
     you flash must be the same binary or newer. The latest firmware is
     always fine.
2. **Unzip** it. You get five files: `BL_...`, `AP_...`, `CP_...`,
   `CSC_...` and `HOME_CSC_...`.
3. **Install the Samsung USB driver** on the PC, and download **Odin
   3.14.x** (unzip, run `Odin3.exe` as administrator).
4. **Phone into Download mode:** power off, then hold **Volume Down + Bixby**
   and plug in the USB cable (from WawaOS: power menu > Restart to download,
   if your build has it). Press **Volume Up** to continue on the warning.
5. In Odin, load:
   - BL -> `BL_...tar.md5`
   - AP -> `AP_...tar.md5` (takes a minute to check)
   - CP -> `CP_...tar.md5`
   - CSC -> **`CSC_...`** (not HOME_CSC: CSC wipes the phone, which you
     want after WawaOS)
6. Odin's Options tab: only **Auto Reboot** and **F. Reset Time** ticked.
7. Click **Start**. Wait for **PASS!** The phone restarts into Android
   (first start takes a few minutes).

Notes:
- This also puts back Samsung's stock recovery (TWRP is gone). Flash TWRP
  again with Odin (AP slot) if you want it.
- If you were signed in to a Google account before WawaOS, Android may ask
  for that account at setup (Factory Reset Protection). Have the password
  ready.
- **No IMEI / no signal after going back?** (should not happen, WawaOS never
  writes EFS). The installer saved `efs-backup-*.img` in `/sdcard/WawaOS`
  (copy it to your PC early). Restore it in TWRP > Advanced > Terminal:
  `dd if=/sdcard/WawaOS/efs-backup-20261205-201500.img of=/dev/block/by-name/EFS`
  (use the real name of your backup file)
  only if you are sure the EFS is really broken.

## Way 2: TWRP (back to the custom ROM you had)

If you still have TWRP and your old custom ROM zip:

1. Boot TWRP (power off, then hold **Volume Up + Bixby + Power**).
2. Wipe > Advanced Wipe: tick **Dalvik/ART Cache, Cache, System, Data**,
   swipe. Then Wipe > **Format Data** (type `yes`). WawaOS turned on the
   ext4 encryption feature on DATA; Format Data gives Android a clean one.
3. Install your ROM zip (and GApps/Magisk if you used them).
4. Reboot > System.

If you made a full TWRP backup (Boot + System + Data) before WawaOS, you can
instead Restore it after step 2.

## Only the WawaOS kernel was the problem?

Every install saves the previous boot image as
`/sdcard/WawaOS/boot-backup-<date>.img`. TWRP > Install > Install Image >
pick it > **Boot**. (This alone does not bring Android back: SYSTEM still
holds WawaOS.)
