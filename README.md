# Rooting and unrooting the QZD G6 Android head unit

Everything needed to get root on a QZD (趣智达) "G6" Android 10 head unit, install Magisk, and
return the unit to stock. It was developed and tested against one unit running firmware
`QZD_公版经典01海外_G6_20250607_美欧通` (build `QKQ1.200816.002`).

The method needs no bootloader unlock, no fastboot, and no vendor signing key. It uses an
unsigned update loader that the vendor's own recovery runs on every boot into recovery.

## Where to start

| I want to… | Read |
|---|---|
| Understand why this works and what it changes | [How the root works](docs/01-how-the-root-works.md) |
| Root the unit | [Rooting, step by step](docs/02-rooting-step-by-step.md) |
| Install Magisk | [Magisk](docs/03-magisk.md) |
| Undo everything | [Returning to stock](docs/04-returning-to-stock.md) |
| Fix something that went wrong | [Troubleshooting](docs/05-troubleshooting.md) |
| Look up a hash, partition or address | [Reference](docs/06-reference.md) |
| Use adb over the network | [Enabling adb over the network](docs/07-adb.md) |
| Continue the LineageOS investigation | [Handoff](HANDOFF.md) |

## What was done on the test unit, and what is proven

| Step | Result |
|---|---|
| Updated firmware with the vendor's `update_car.zip` | Worked, through the unit's own update app |
| Ran a diagnostic payload from the recovery | Ran as root; confirmed the loader and the environment |
| Installed the persistent root hook | Works: runs as `uid=0` at every boot |
| Verified root from Android | `run.log` shows `uid=0(root) … context=u:r:blink:s0` |
| Magisk | Installed through the Magisk app; the unit rebooted and Magisk reports it is running |
| Record partitions and verified-boot state | Bootloader reports unlocked (orange); only the boot partition differs from stock, changed by Magisk |
| Run commands as root from this computer over adb | Works through the drop-box (`tools/root-shell.sh`) |
| Remove the hook again | Scripts written and tested locally only, not run on the unit |
| Restore stock partitions after a bad Magisk install | Script written and tested locally only, not run on the unit |

Throughout the docs, statements are labelled:

- **[verified]**: observed on the test unit. Logs are in `docs/evidence/`.
- **[firmware]**: read from the vendor firmware package (recovery binary, system image, policy).
- **[not verified]**: expected to be true but never exercised on the unit.

## The short version

1. Update the unit with the vendor's `update_car.zip` (optional, but it is the version this was built against).
2. Put `recovery/install-hook/carupdate` on a USB stick, insert it, and accept the update prompt.
   The recovery runs the file as root and installs a hook.
3. The hook runs as root at every boot. Any script named `run.sh` placed in the `qzd_root` folder of
   internal storage is executed as root a few seconds later.
4. Install the Magisk app and use its normal "Direct Install". The bootloader on the test unit
   accepted the patched boot image.
5. To go back, use the scripts in [Returning to stock](docs/04-returning-to-stock.md).

## Repository layout

```
README.md                     this file
docs/                         documentation and evidence logs
  usb-quick-reference.txt     plain-text instructions that tools/prepare_kit.sh copies onto the stick
recovery/                     payloads run by the recovery's carupdate loader
  diagnostic/                 read-only check of the recovery environment
  install-hook/               installs the root hook into /oem
  remove-hook/                removes the hook (works even if Android will not start)
  restore-partitions/         writes stock boot/recovery/vbmeta images back (needs the images on the stick)
hook/                         the hook itself and scripts used from inside Android
  blink.sh.wrapper            source of the hook script
  run_root_check.sh           example drop-box script that proves root
  remove_hook_dropbox.sh      removes the hook from inside Android
  enable_network_adb.sh       starts adbd (network adb on TCP port 7088)
  authorize_adb_key.sh         authorizes a computer's adb key so it can connect
  stock/blink.sh              the vendor's original script
magisk/                       Magisk install scripts and checks
tools/                        builder, kit assembler and a root-shell helper
```

## Building the USB kit

```sh
tools/prepare_kit.sh                 # creates ./kit from the vendor package in ~/Projects/idoing-firmware
tools/prepare_kit.sh /path/to/dir --zip /path/to/update_car.zip --magisk-apk Magisk-v30.7.apk
```

The kit contains numbered folders. Copy the contents of **one folder at a time** to the root of a
FAT32 USB stick. Only one file named `carupdate` may be in the stick's root at once.

`prepare_kit.sh` extracts the stock images from `update_car.zip` and checks them against the hashes
in the reference, and does the same for the Magisk APK. Large vendor files are deliberately not
stored in this repository.

## Things to know before starting

- **The vendor's full package is a factory flash.** Copying the whole firmware folder to a stick,
  including the vendor's own `carupdate`, erases user data and all settings. Copy only what these
  docs tell you to.
- **A vendor update removes both root methods.** It rewrites the boot partition and reformats the
  `/oem` partition. See [Returning to stock](docs/04-returning-to-stock.md) for the reverse
  procedure, which is the same set of tools.
- **Any app with storage permission can use the drop-box** to run commands as root. Remove the
  hook when you no longer need it.
- **SELinux is permissive on this unit in normal operation**, with or without this repository.
  That is how the vendor ships it **[verified]**.
- Use this on your own hardware. Modifying the unit can void its warranty, and a failed flash of
  the boot or recovery partitions can leave it unusable.
