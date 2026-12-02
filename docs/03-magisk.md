# Magisk

There are two routes. The first is the normal Magisk installation and is what the test unit runs
now. The second leaves the boot image untouched and is there for a unit whose bootloader refuses a
patched boot image.

## Route A: normal installation (used on the test unit)

The Magisk app patches the boot image and writes it to the boot partition. On the test unit the
bootloader accepted it, the unit rebooted, and the Magisk app reported Magisk as running
**[verified]**.

This route changes the boot partition. The recovery is a separate partition that the Magisk app
does not touch, so `recovery/restore-partitions/` can undo it if Android no longer starts. Keep the
contents of `kit/40-restore-stock-partitions/` on a USB stick before you begin.

### 1. Install the Magisk app

Either install `Magisk-v30.7.apk` the way you install any app on the unit, or use the root hook:
copy the APK into the `qzd_root` folder in internal storage, and copy
`magisk/install_app.sh` there as `run.sh`. The script installs the APK with `pm install` and
reports the result in `run.log`.

`tools/prepare_kit.sh` downloads the APK from the official GitHub release and checks its hash.

### 2. Rename `boot.sh`, if it exists

If `qzd_root` contains a file named `boot.sh` (it is only created by Route B), rename it before
rebooting. It starts a second Magisk daemon by hand, which would fight with the one Magisk now
starts itself.

### 3. Install from the app

1. Open the Magisk app. It shows that Magisk is not installed and offers **Install**.
2. Choose **Direct Install (Recommended)**.
3. Let it finish and reboot when it asks.

Do not choose "Install to Inactive Slot"; this unit has no inactive slot. "Select and Patch a
File" only produces an image and does not install anything.

### 4. Confirm

- The unit boots into Android.
- The Magisk app shows Magisk as installed and running.
- An app that asks for root gets the Magisk superuser prompt. A terminal emulator running `su`
  is a quick test.

### What the installation changed on the test unit

`magisk/check_boot.sh` records partition hashes and the bootloader's verified-boot state. Its
log is `docs/evidence/06-boot-and-magisk-check-log.txt` **[verified]**:

- The bootloader reports `unlocked` / `orange`, so it accepts a modified boot image.
- Only the `boot` partition differs from the stock image. The recovery, `vbmeta`, `vbmetabak` and
  `vbmeta_system` partitions are still byte-identical to stock.
- Magisk's daemon is started by its own init at boot and runs normally.

To repeat the check, run `tools/root-shell.sh < magisk/check_boot.sh` or copy the script into
`qzd_root` as `run.sh`. It is read-only.

## Route B: start the daemon by hand (boot image untouched)

Use this only if Route A leaves the unit unable to boot Android. In that case first put the stock
boot image back (see [Returning to stock](04-returning-to-stock.md)), then come back here.

Magisk's own command-line help lists `magisk --daemon` for starting its daemon manually. The
public project `Skorpion96/mi_nobl_magisk` uses this to run Magisk on a phone with a locked
bootloader, and `magisk/boot.sh` follows its recipe. That project tested the recipe with Magisk
v30.7 and requires permissive SELinux, which this unit has.

On the test unit the installer part of this route ran successfully (Magisk files set up, app
installed) **[verified]**. The daemon start itself was never exercised in a boot, so the route as a
whole is **[not verified]**.

### 1. Run the installer

Copy `Magisk-v30.7.apk`, `boot.sh` and `install_magisk.sh` from
`kit/60-magisk/` into the `qzd_root` folder, renaming `install_magisk.sh` to
`run.sh`. Copy the APK and `boot.sh` first: the hook runs `run.sh` as soon as it appears, and the
installer stops if the other two files are not there yet.

The installer:

1. sets up `/data/adb/magisk` from the APK;
2. installs the Magisk app with `pm install`;
3. replaces the hook with the version that runs `boot.sh` at every boot.

`run.log` should end with `INSTALL_DONE`. The test unit's log is
`docs/evidence/05-magisk-installer-log.txt`.

### 2. Reboot and check

After the reboot, `qzd_root/boot.log` should end with `BOOT_DONE`. Then open the Magisk app.

If `boot.log` contains `DAEMON_FAILED`, the log lines above it show why.

### Limits of Route B

- Do not use **Install** inside the Magisk app while on this route.
- Zygisk-dependent modules may not work, because the daemon may start after the app process has
  already started.
- To stop Magisk from starting, rename or delete `boot.sh`.

## After a vendor update

A vendor update rewrites the boot partition, which removes Magisk, and reformats `/oem`, which
removes the root hook. To get both back:

1. Install the root hook again (Step 3 of [Rooting, step by step](02-rooting-step-by-step.md)).
2. On Route A, repeat the installation from the Magisk app.

Magisk app updates that ask to re-patch the boot image should work for the same reason Route A
worked, but that has not been tried on the test unit.

## Removing Magisk

See [Returning to stock](04-returning-to-stock.md).
