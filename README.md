# LineageOS 22.2 for the Moto G5S (montana)

Device tree for building LineageOS 22.2 (Android 15) for the Motorola Moto G5S.

**LineageOS 22.2 boots on the Moto G5S** (first boot on 2026-12-30).

> [!WARNING]
> This is still an early test version. Most of the hardware has not been checked
> yet, so it is not ready for daily use. Only install it if you know how to
> recover your device.

## Status

| Item | Result |
|---|---|
| Full ROM build | Works |
| Boot to the home screen | Works |
| LineageOS recovery | Works |
| Wi-Fi and Bluetooth | Turn on; not fully tested |
| SELinux | Enforcing in this tree, but the build that booted was permissive |
| Calls, SMS and mobile data | Not tested |
| Camera | **Broken:** the preview works, but taking a photo or recording a video fails |
| Audio, flashlight, fingerprint, GPS, sensors, NFC | Not tested |

## About this tree

| | |
|---|---|
| Device | Moto G5S (`montana`), not the G5S Plus (`sanders`) |
| SoC / GPU | Qualcomm MSM8937 (Snapdragon 430) / Adreno 505 |
| Kernel | 4.9.337 with eBPF backports (LineageOS 18.1 used 3.18) |
| Partitions | Retrofitted dynamic partitions: `system` and `oem` are combined into `super` |
| HALs | Treble, using `hardware/qcom-caf/msm8953` |
| Proprietary blobs | `montana` and `deen_sprout`, with common blobs from the `sanders` 22.2 tree |

This repository is a fork of
[JarlPenguin/android_device_motorola_montana](https://github.com/JarlPenguin/android_device_motorola_montana).
The `lineage-22.2` branch starts from the official LineageOS `lineage-18.1`
branch (commit `a81d123`). It also includes the files it needs from
`android_device_motorola_msm8937-common`, so no separate common tree is required.

**AI disclosure:** Anthropic's Claude Opus 5.6 was used to build this new
LineageOS 22.2 tree.

## Supported models

One build covers every model. All of them share the `montana` codename, and the
tree adapts to the model reported by the bootloader.

| Model | NFC |
|---|---|
| XT1792 | Off |
| XT1793 | On |
| XT1794 | On |
| XT1795 | Off |
| XT1797 | On |
| XT1799-2 | On, with its own configuration |

Single or dual SIM is also detected from the bootloader, including the number of
SIM slots shown by Android. If your XT1795 has NFC, please open an issue: the
public specifications for this model disagree.

The Wi-Fi calibration is the one the stock ROM uses in Brazil, Argentina and India.
For European models (XT1793 and XT1794), the default stock calibration is a better
match. To use it, before downloading the blobs, replace `WCNSS_qcom_wlan_nv_Brazil.bin`
with `WCNSS_qcom_wlan_nv.bin` in `proprietary-files.txt` and `tools/fetch-blobs.sh`,
and set `WIFI_NV_SHA1` to `911832fe95a3aa030149e554d88477f0322a7ee2`.

## Building

You need a working LineageOS 22.2 build environment with the source already
synced. Run every command from the root of the LineageOS source.

1. Clone this tree:

   ```bash
   git clone -b lineage-22.2 https://github.com/zanfss0/android_device_motorola_montana_lineage22 device/motorola/montana
   ```

2. Install the local manifest and sync again. This downloads the kernel and
   `hardware/motorola`:

   ```bash
   mkdir -p .repo/local_manifests
   cp device/motorola/montana/local_manifests/montana.xml .repo/local_manifests/
   repo sync
   ```

3. Apply the montana patch to the kernel:

   ```bash
   git -C kernel/motorola/msm8953 am "$PWD/device/motorola/montana/patches/kernel/0001-ARM64-montana-bring-up-for-Android-15.patch"
   ```

4. Download the proprietary blobs and generate `vendor/motorola/montana`:

   ```bash
   ./device/motorola/montana/tools/fetch-blobs.sh
   ```

5. Build the ROM:

   ```bash
   source build/envsetup.sh
   breakfast montana
   brunch montana
   ```

SELinux stays **enforcing**, also on the first boot. If something does not work,
collect the denials and add the missing rules to `sepolicy/vendor`:

```bash
adb shell dmesg | grep 'avc: *denied'
```

## Before installing

> [!CAUTION]
> Installing this ROM overwrites `system` and `oem` and requires formatting
> `/data`, which erases all apps, photos and files on the phone.

1. **Back up your data** and the `persist`, `modemst1`, `modemst2`, `fsg` and
   `hw` partitions. Copy the backups to a computer. Losing these partitions can
   permanently cost you your IMEI.

   These backups are unique to your phone and contain its IMEI. **Never share or
   upload them, and never flash another phone's backup.** They are not needed to
   build the ROM and are not part of it. Keep them only to restore the same phone
   if something goes wrong.
2. **Check the firmware.** The phone must be on the stock Android 8.1 (Oreo)
   firmware.
3. **Check the partition sizes.** Boot into a custom recovery, connect the phone
   and run this read-only script from the source root:

   ```bash
   ./device/motorola/montana/tools/check-partitions.sh
   ```

   If any line says `FAIL`, **do not install**. The sizes in `BoardConfig.mk`
   must be corrected first.
4. **Install the recovery from this build first.** Older TWRP and OrangeFox
   recoveries cannot mount dynamic partitions.
   Recovery images built with a kernel patch from before 30 December 2026 do not
   start. Apply the current patch again and rebuild, or replace the kernel inside
   the image with `tools/fix-recovery.py`.
5. **Format `/data`** before the first boot.

## Google apps (optional)

Google apps are not included. The ROM leaves room for the reduced set of
[MindTheGapps](https://wiki.lineageos.org/gapps/) for Android 15 (arm64), which has
the Play Store and Play Services. The installer leaves out the large apps, such as
the Google app and TalkBack, on its own. This has not been tested on a phone yet.

1. Install the ROM, but do not start the system.
2. In the recovery, select **Advanced > Reboot to recovery**.
3. Sideload the MindTheGapps package, then start the system.

If the ROM has already started without Google apps, format `/data` first.

To go back to LineageOS 18.1, restore the stock firmware first.

## Known limitations

- **The camera cannot take photos or record videos.** The preview opens and
  focuses, but the camera stops as soon as a capture starts, in every app tested.
  It only opens again after a reboot. The cause is not known yet; logs are welcome.
- **No `/data` encryption.** LineageOS 18.1 used full-disk encryption (FDE),
  which Android 15 no longer supports. File-based encryption (FBE) first needs
  the MSM8937 inline crypto engine (ICE) to be validated on this kernel.
- **The recovery image may be too large.** The partition is only 16.1 MiB, while
  `sanders` has 20.1 MiB. If the build reports that the image is too big, try one
  of these:
  - set `BOARD_KERNEL_LZ4C_DT := true` in `BoardConfig.mk`;
  - remove `fastbootd` from `device.mk`;
  - disable unneeded options in the kernel's `montana_recovery_defconfig`.
- **RIL:** the tree always uses `qcrild`, like the official MSM8937 trees.

## Credits

- **LineageOS:** Bruno Martins and the other authors of the `montana`,
  `msm8937-common` and `mithorium` trees
- **JarlPenguin:** the original tree this repository is forked from
- **mthlma:** `montana` vendor blobs
- **AsdMonio:** mirror of the stock `montana` Wi-Fi calibration
- **wiktorek140:** port of the 4.9 kernel to `montana`
- **Sanders-Revived:** eBPF kernel and the `sanders` 22.2 tree

## License

Original contributions made for this `lineage-22.2` port are licensed under the
[GNU General Public License, version 3](LICENSE). You may use, study, modify and
share them. If you distribute a modified version, you must provide its source
code under the same license.

The GPLv3 does **not** replace the licenses of third-party files:

- Files with their own license or copyright notice stay under those terms. Most
  are Apache 2.0 or BSD, from LineageOS, AOSP, The Linux Foundation and others.
- `idc/uinput-fpc.idc` and `keylayout/uinput-fpc.kl` are licensed under GPLv2.
- The kernel patch in `patches/kernel` follows the Linux kernel license (GPLv2).
- Some files in `configs/camera`, `configs/sensors` and `gps/etc` carry Qualcomm
  proprietary notices. They are not covered by the GPLv3.
- Files imported from other projects without a notice stay under the license of
  the project they came from.
- The proprietary blobs downloaded by `tools/fetch-blobs.sh` are not part of this
  repository and are not covered by its license.
