# Returning to stock

There are four levels. "Stock" means what the vendor's `update_car.zip` leaves behind: an unpatched
boot image, the original `/oem` partition, no Magisk and no root hook.

| Level | What is removed | How |
|---|---|---|
| 1 | The root hook only | `hook/remove_hook_dropbox.sh`, or `recovery/remove-hook/carupdate` |
| 2 | Magisk only | Magisk app "Complete uninstall", or `recovery/restore-partitions/carupdate` |
| 3 | Both | Level 1 and Level 2 |
| 4 | Everything, including a unit that no longer boots Android | Reinstall `update_car.zip`, or `recovery/restore-partitions/carupdate` then Level 1 |

Only the recovery payloads and the Magisk uninstall change any partition. Everything else works on
files. The recovery payloads and the Magisk uninstall were written and tested locally, but never
run on the unit **[not verified]**.

## Before you start

Keep `kit/40-restore-stock-partitions/` on a USB stick: the stock `boot.img`, `recovery.img` and
`vbmeta.img` plus the restore payload. It is the only way back if Android stops starting.

## Level 1: remove the root hook

This restores the vendor's original `blink.sh` and deletes `blink.hook` and `blink.sh.orig`.
Magisk, if installed, keeps working.

### From inside Android

1. Copy `kit/50-drop-box-scripts/remove_hook.sh` into the `qzd_root` folder in internal storage
   under the name `run.sh`.
2. Wait a few seconds. `run.log` should say `root hook removed; stock blink.sh restored`.
3. Delete the `qzd_root` folder.
4. Reboot.

### From the recovery

Use this when Android is not running or the drop-box no longer works.

1. Copy `kit/20-remove-root-hook/carupdate` to the root of the USB stick.
2. Insert the stick and get the unit into the recovery (accept the update prompt if Android is
   running).
3. The payload writes `carupdate_remove_hook_log.txt` to the stick. It should end with
   `result ok=1`.
4. The unit reboots. Delete the `qzd_root` folder from internal storage when Android is back.

The payload restores from `blink.sh.orig` if that file exists, and otherwise from an embedded copy
of the vendor's original script (`hook/stock/blink.sh`).

## Level 2: remove Magisk

### From the Magisk app

In the Magisk app choose **Uninstall Magisk**, then **Complete uninstall**. This is expected to
write the original boot image back from the backup Magisk keeps, but it has not been tried on this
unit.

### From the recovery

1. Copy the whole contents of `kit/40-restore-stock-partitions/` to the root of the USB stick:
   `carupdate`, `boot.img`, `recovery.img`, `vbmeta.img`.
2. Insert the stick and get the unit into the recovery.
3. The payload checks that the three images are exactly the stock ones and writes them to the
   `boot`, `recovery` and `vbmeta` partitions. It records what it did in
   `carupdate_restore_log.txt` on the stick, ending with `result ok=1`.
4. The unit reboots.

The payload refuses to write anything if an image is missing or its hash does not match.

## Level 3: remove everything

Carry out Level 1 and then Level 2. Afterwards:

- `/oem/bin` contains the original `blink.sh` and no `blink.hook` or `blink.sh.orig`.
- There is no `qzd_root` folder.
- The Magisk app is gone. If it remains, uninstall it like any app.
- `/data/adb` may still contain Magisk's files. They are inert without a patched boot image or the
  hook; delete the folder with a file manager that can see it, or leave it.

## Level 4: the unit no longer boots Android

This can happen after a Magisk installation that the bootloader rejects, or after an interrupted
flash. The recovery is a separate partition, so the stock recovery is normally still intact.

### Getting into the recovery without Android

The usual way into the recovery is the unit's update app, which needs Android. Without it:

- Power the unit off and on a few times and watch the screen. Some bootloaders fall back to the
  recovery after a failed start. Whether this one does is **[not verified]**.
- Otherwise a hardware method is needed. None was found for this unit; check for a recessed
  reset or recovery button, or ask the vendor.

### Restoring

1. Put `kit/40-restore-stock-partitions/` (`carupdate`, `boot.img`, `recovery.img`,
   `vbmeta.img`) in the root of the USB stick.
2. Insert the stick before starting the recovery. The recovery mounts the stick itself; the
   Android update app is not involved.
3. The payload runs from the recovery, writes the stock images and reboots.

If the recovery starts but the payload does not run, the stick may use a filesystem the recovery
cannot mount. Use FAT32.

### Reinstalling the vendor package

Installing `update_car.zip` again also returns the unit to stock: it rewrites the boot, recovery
and verification partitions and reformats `/oem`. It needs the recovery too.

## Checking that the unit is stock

Without root there is no script to run, so check what you can see:

- Bluetooth and the other vendor features work as before.
- The `qzd_root` folder is gone, or its `hook.log` no longer gains lines after a reboot.
- The Magisk app is not installed.
- The build number is unchanged.

`magisk/check_boot.sh` records the partition hashes while the hook is still installed. Compare
them with the stock hashes in the [Reference](06-reference.md) to see exactly what differs.
