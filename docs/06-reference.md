# Reference

Facts, hashes and addresses used throughout this repository. Labels have the same meaning as in
the README: **[verified]** on the test unit, **[firmware]** read from the vendor package,
**[not verified]**.

## Firmware package

| Item | Value |
|---|---|
| Vendor folder | `QZD_公版经典01海外_G6_20250607_美欧通` |
| Update package | `update_car.zip`, 977,597,463 bytes |
| SHA-256 of `update_car.zip` | `bc534ea257086c6650a4c25b6b39e89d6f8893e761a6f83f910edacf16e5df79` |
| Build | `QKQ1.200816.002`, incremental `eng.levylin.20250423.143314` |
| Build fingerprint | `google/trinket/trinket:10/QKQ1.200816.002/eng.levylin.20250423.143314:user/release-keys` |
| Android version | 10 |
| Device codename | `trinket` (Qualcomm SM6125) |
| ABIs | `arm64-v8a`, `armeabi-v7a`, `armeabi` |
| Build type | `user`, `ro.debuggable=0`, `ro.secure=1` |
| Android version as reported by the unit | 10, API level 29 **[verified]**. A vendor claim of Android 12 does not match this firmware. |
| OTA signer | `CN=release, OU=Zhantang, O=Zhantang, L=SH, ST=SH, C=CN`, RSA-2048, SHA1withRSA |
| Vendor's own `carupdate` | 1,651,580 bytes, SHA-256 `192f611886e0fb669d9ef5b71c7924ec77785feeae8692eee1d6461b8309f7de` |

`getprop ro.build.fingerprint` on the unit reports a different product name
(`google/s9863a1h10_Natv/s9863a1h10:10/…`) with the same build identifier **[verified]**.

### Contents of the vendor folder

| File | Purpose |
|---|---|
| `update_car.zip` | The signed OTA. The only file needed for a normal update. |
| `carupdate` | The vendor's factory installer. Erases user data when run. |
| `carapp.pkg`, `config_file/`, `mcu_up.bin`, `preload_apk/`, `qzd_media/`, `logo.bmp`, `carproduct.cfg` | Used only by the factory installer |
| `更新说明.txt` | Changelog; contains no instructions |

### What `update_car.zip` writes

System, vendor and product (as block image updates), then: `oem` (reformatted and repopulated),
`boot`, `xbl`, `xbl_a`, `xblbak`, `xbl_config`, `xbl_configbak`, `abl`, `recovery`, `vbmeta`, `dtbo`,
`rpm`, `tz`, `vbmeta_system`, `devcfg`, `persist`, and the backup copies `vbmetabak`, `dtbobak`,
`rpmbak`, `tzbak`, `devcfgbak`. It does not format `userdata` **[firmware]**.

## Hashes of the stock images

These are the images exactly as the update installs them, as used by
`recovery/restore-partitions/carupdate` and `tools/prepare_kit.sh`.

| Image | Size | SHA-256 |
|---|---|---|
| `boot.img` | 67,108,864 | `fddc67a4696258e14a922c2ca57fb67737c0b546e0eb98d69fcfb06306e8ea0a` |
| `recovery.img` | 100,663,296 | `bae1dcadea31fa52663575ade0568f47d66457a6f7e039ce67e8ef67206bca25` |
| `vbmeta.img` | 8,192 | `d95232d8891177d5f2d2e50cb6fb1d7542fcba56eaebfd9ecc4059662763877a` |
| `vbmeta_system.img` | 4,096 | `1aa3d01a728885e03035512071fcd997dedc7db6c843c49c36a81aa71f792bad` |

In `update_car.zip`, `vbmeta.img` and `vbmeta_system.img` are under `firmware-update/`.

## Magisk

| Item | Value |
|---|---|
| Version used | v30.7 (the version the manual-start recipe was tested with upstream) |
| Official download | `https://github.com/topjohnwu/Magisk/releases/download/v30.7/Magisk-v30.7.apk` |
| Size | 11,613,864 bytes |
| SHA-256 | `e0d32d2123532860f97123d927b1bb86c4e08e6fd8a48bfc6b5bee0afae9ebd5` |

The hash matches the digest GitHub publishes for that release.

## The `carupdate` file format

| Offset | Size | Content |
|---|---|---|
| 0 | 4 | `FF 77 CC 55` (magic `0x55CC77FF`, little-endian) |
| 4 | 4 | Payload length, little-endian; must equal file size minus 12 |
| 8 | 4 | Ignored |
| 12 | … | Payload |

- The file must be larger than 1023 bytes.
- The file is opened read-write by the recovery.
- A payload script must start with `#!/system/bin/sh`. Use LF line endings.
- Optional check: if `ro.gen.product.hwid` is 1, the payload must contain `QZDMKTIME:` followed by
  `YYYYMMDD-HHMMSS` later than `20190920-120000` (compared as two integers against
  `0x013416C80001D4C0`).
- The payload is run with three arguments: `/tmp/installbin`, the directory it was found in, and
  the block device it was found on **[verified]**.

## Partition map

Names are under `/dev/block/by-name/` in the recovery **[verified]**.

| Partition | Block device | Notes |
|---|---|---|
| `boot` | `sde11` | Patched by the Magisk app; restored by the restore payload |
| `bootbak` | `sde30` | Not touched by anything here |
| `recovery` | `sda10` | Stock recovery with the `carupdate` loader |
| `vbmeta`, `vbmetabak` | `sde16`, `sde35` | Verification metadata |
| `vbmeta_system` | `sda11` | |
| `oem` | `sda18` | Holds the root hook |
| `extdata` | `sda17` | Vendor settings |
| `userdata` | `sda19` | |
| `super` | `sda9` | System, vendor, product |
| `misc` | `sda6` | Bootloader control block |
| `persist` | `sda5` | Overwritten by the vendor update |
| `devinfo` | `sde39` | Bootloader state; not examined |
| `cache` | `sda15` | |
| `osbackup` | `sda16` | Also searched for `carupdate` |

## The recovery loader

Addresses are in `/system/bin/recovery` from `recovery.img` **[firmware]**.

| Function | Address | What it does |
|---|---|---|
| `QZD::qzd_main` | `0x3a67c` | Main entry. Detects the factory mode (`argc == 3` and `argv[0] == "/tmp/installbin"`). |
| `QZD::forceSwitchUsbToHost` | `0x37cac` | Writes `host` to `/sys/gen-plat/usb/host_dev`. |
| Search loop | `0x3b5f0` | Up to 15 passes, one second apart, printing "try to find exe %d". |
| `QZD::searchUpdateFile` | `0x393dc` | Chooses USB, internal storage, or `/osbackup`. |
| `QZD::IsHaveUsbStorage` | `0x38050` | Scans `/sys/bus/scsi/devices` for names starting `host` or `target`. |
| `QZD::searchExeFileInExternalStorage` | `0x38e50` | Mounts `sd*` or `mmcblk1` devices at `/storage/sdcard1` as VFAT (flags `0xc04`, options `shortname=mixed,utf8`), falling back to `/sbin/ntfs-3g`. |
| Internal storage search | `0x389a0` | Looks in `/data/media/0/fota`. |
| `QZD::checkUpdateBinfileAndCreatRealUpdateFile` | `0x38598` | Checks the header, writes `/tmp/installbin` with mode 0755. |
| Payload start | `0x3c794` | `execv("/tmp/installbin", …)` in a forked child; the parent then sleeps forever. |

Search order per pass: USB or SD card, then `/data/media/0/fota/carupdate`, then
`/osbackup/carupdate`.

The recovery service is defined in the recovery's `init.rc` as
`service recovery /system/bin/recovery` with `seclabel u:r:recovery:s0`.

## The Android side of the hook

| Item | Value | Source |
|---|---|---|
| Service definition | `service blink /oem/bin/blink.sh`, `class core`, `user root`, `group root` | `/init.gen.rc`, imported by `/init.rc` |
| SELinux domain | `typepermissive blink`; `typetransition init blink_exec process blink` | platform policy |
| File labels | `/(system\|oem)/bin/blink` and `/(system\|oem)/bin/blink.sh` → `u:object_r:blink_exec:s0` | vendor `file_contexts` |
| `/oem` mount | `/dev/block/by-name/oem /oem ext4 ro,barrier=1,discard` | vendor `fstab.qcom` |
| Original `blink.sh` | 168 bytes, owner `0:2000`, mode `0777` | `update_car.zip`, `hook/stock/blink.sh` |
| `/oem/bin/blink` | Vendor Bluetooth/BLE daemon ("BLINK-6125") | firmware and unit |
| Hook as installed | 1696 bytes, same owner, mode and label as the original | install log |

Relevant excerpts are in `docs/evidence/` (`init.gen.rc.txt`, `sepolicy-blink-rules.txt`,
`file_contexts-blink.txt`, `vendor-fstab.qcom.txt`, `updater-script.txt`,
`recovery-prop.default.txt`, `recovery.fstab.txt`).

### Environment observed in the recovery

From `docs/evidence/01-recovery-diagnostic-log.txt`:

- `uid=0(root)`, context `u:r:recovery:s0`, `getenforce`: Permissive.
- The USB stick was `/dev/block/sdg1`, mounted read-write at `/storage/sdcard1` as VFAT.
- `/oem` was not mounted.
- `ro.gen.product.hwid` is 7, `ro.debuggable` 0, `ro.secure` 1.
- Tools present: `toybox` (with `mount`, `dd`, `base64`, `sha256sum`, `setenforce`, `chcon`),
  `/system/bin/sh`, `/sbin/busybox` (with `reboot`), `/sbin/ntfs-3g`, and the `/sbin/cp` wrapper.

### Environment observed in Android

From `docs/evidence/04-root-proof-run-log.txt` and `05-magisk-installer-log.txt`:

- `uid=0(root)`, context `u:r:blink:s0`, `getenforce`: Permissive.
- `init` exports `BOOTCLASSPATH`, `DEX2OATBOOTCLASSPATH` and `SYSTEMSERVERCLASSPATH` to its
  services, so scripts run by the hook inherit them.
- `PATH` for the hook includes `/oem/bin`, `/sbin`, `/system/bin` and `/system/xbin`.
- The unit's `unzip` is Android's own: `usage: unzip [-d DIR] [-lnopqv] ZIP [FILE...] [-x FILE...]`.

## Verified-boot state and partition hashes on the test unit

From `docs/evidence/06-boot-and-magisk-check-log.txt`, taken after Magisk was installed.

| Property | Value |
|---|---|
| `ro.boot.verifiedbootstate` | `orange` |
| `ro.boot.vbmeta.device_state` | `unlocked` |
| `ro.boot.flash.locked` | `0` |
| `ro.boot.veritymode` | `enforcing` |
| Kernel command line | contains `selinux=0` |
| Kernel | `4.14.117-perf` |

| Partition | Size | SHA-256 of the image-sized part | Matches stock? |
|---|---|---|---|
| `boot` | 67,108,864 | `0274fb157fa726029deb22c71fb31b56073845fe34910ce5d0447db171e9deb4` | No: patched by the Magisk app |
| `bootbak` | 67,108,864 | `7f6503a6196ce5df3b681d2091c664c1f553c315fbb78d4bbd53a53385714fa9` | No: the update does not write it; origin not examined |
| `recovery` | 100,663,296 | `bae1dcad…6bca25` | Yes |
| `vbmeta`, `vbmetabak` | 65,536 | `d95232d8…3877a` | Yes |
| `vbmeta_system` | 65,536 | `1aa3d01a…792bad` | Yes |

## Evidence logs

All were produced on the test unit.

| File | What it shows |
|---|---|
| `01-recovery-diagnostic-log.txt` | The recovery environment, read by a read-only payload |
| `02-hook-install-log.txt` | The hook being installed (`result ok=1`) |
| `03-hook-start-log.txt` | The hook starting as root in Android |
| `04-root-proof-run-log.txt` | A script run through the drop-box as `uid=0` |
| `05-magisk-installer-log.txt` | The Magisk installer run: files set up, app installed, hook updated |
| `updater-script.txt` | The vendor's OTA install script |
| `init.gen.rc.txt` | The service definition the hook relies on |
| `sepolicy-blink-rules.txt`, `file_contexts-blink.txt` | Policy and labels for the `blink` domain |
| `vendor-fstab.qcom.txt`, `recovery.fstab.txt` | How `/oem`, USB and the other partitions are mounted |
| `recovery-prop.default.txt` | The recovery's default properties |
| `06-boot-and-magisk-check-log.txt` | Partition hashes and verified-boot state after the Magisk installation (serial number removed) |

Not recorded: which partitions the Magisk app changed and the bootloader's verified-boot state.
`magisk/check_boot.sh` collects both.

## Known unknowns

- The `bootbak` partition does not match the stock boot image. Nothing in this repository reads or
  writes it.
- Something in Android replaced `/oem/bin/blink` after the firmware update. The source was not
  identified.
- The unit has no SD card slot; the SD-card branches of the loader were never exercised.
- adb over the network requires the connecting computer's key to be authorized, because the
  vendor half of the firmware sets `ro.adb.secure=1`.
- What happens when the boot image fails to boot was not tested.
