# Troubleshooting

Everything here was hit on the test unit unless marked otherwise.

## Getting into the recovery

### Nothing happens when the stick is inserted

- Wait longer. The unit's update app checks the stick after a delay of 5 to 20 seconds, and on the
  test unit the prompt came long after the file had finished copying.
- Use FAT32. The Android side can mount exFAT and NTFS, but the recovery cannot mount exFAT.
- Try another stick. Small USB 2.0 drives are the safest; some units cannot power USB 3.0 drives.
- The update app only searches two folders, `/storage/USB` and `/storage/extsd` **[firmware]**,
  while the firmware's volume configuration names `/storage/usbotg` for USB sticks. On the test
  unit the app still reacted eventually, for reasons that were not pinned down. If it never
  reacts on another unit, use one of the methods below.

### "No storage device detected"

This message comes from the unit's own software, not from anything in this repository. It means
either that the stick was not detected at all, or that it was mounted somewhere the update screen
does not look. Check whether the unit's music or file browser can see the stick.

### Other ways into the recovery

- **adb.** Enable Developer options (tap the build number seven times in Settings), turn on USB
  debugging, then run `adb reboot recovery`. adb also works over the network on this unit; see
  [Enabling adb over the network](07-adb.md).
- **Factory reset.** The Settings app keeps the standard factory reset, which reboots into the
  recovery. It erases user data if no payload takes over first, so treat it as a last resort. With
  `carupdate` on the stick, the recovery runs the payload before it would process the reset.

Once the recovery starts, it finds the stick by itself. The update app is not needed after that.

## Recovery payloads

### `result ok=0` with "FATAL: could not mount /oem read-write"

The payload could not mount the `/oem` partition. Check that `/dev/block/by-name/oem` exists in
the log. Nothing was changed.

### `result ok=0` with a message about a backup or the hook not being written

The payload only replaces `blink.sh` after verifying its own work. Read the `FATAL:` line. The
unit is unmodified, except in one case: an early version of the payload could leave `blink.sh`
empty (see below).

### The payload ran but the unit stayed in the recovery

The recovery waits forever after starting a payload. The payload has to reboot the unit itself.
Every payload here ends with `/sbin/busybox reboot -f`. If a payload of your own does not, hold the
unit's power button to restart it.

### The payload runs again on every trip to the recovery

The payload stays on the stick unless it deletes itself. The payloads here remove `carupdate` from
the stick after success. If a payload failed, remove the file yourself before the next attempt.

## Writing your own payloads

These are the traps that caused real failures on the test unit.

- **Size.** The file must be larger than 1023 bytes. `tools/make_carupdate.py` pads it.
- **Line endings.** Use LF. A file with CRLF endings will not run.
- **Reboot at the end.** See above.
- **No here-documents.** The recovery's shell is Android's `mksh`, which stores here-documents in a
  temporary directory. That directory does not exist in the recovery, so the write fails after the
  target file has already been emptied. This left `blink.sh` empty on the test unit, which stops
  the vendor's Bluetooth service from starting until it is repaired. Embed file contents as base64
  text instead, the way `recovery/install-hook/install_hook.sh` does, or set `TMPDIR=/tmp` first.
- **`cp` is not the standard tool.** In the recovery, `cp` resolves to a vendor wrapper script in
  `/sbin` with different behaviour. Call `/system/bin/toybox cp` by its full name.
- **`/oem` is not mounted** when a payload starts. Mount it yourself:
  `mount -t ext4 -o rw /dev/block/by-name/oem /oem`, and unmount it before rebooting.
- **Verify before reporting success.** An early version of the payload reported success with an
  empty file in place.

If `blink.sh` is already empty, run `kit/10-install-root-hook/carupdate` again. It rewrites the
file from `blink.sh.orig` and verifies the result.

## The root hook

### No `qzd_root` folder after rebooting

- `carupdate_root_log.txt` must end with `result ok=1`. If it does not, the hook was not installed.
- If it does, look at `/oem/bin` in the log: `blink.sh` should be 1696 bytes.
- The folder is created on the first boot after the installation.

### `run.sh` does not run

- The file must be named exactly `run.sh` and be in `qzd_root` in internal storage, not on the USB
  stick.
- It runs a few seconds after it appears, and is renamed `run.last.sh`.

### Bluetooth stopped working

The hook starts the vendor's Bluetooth daemon. If `blink.sh` is damaged the daemon does not start.
Check `hook.log` in `qzd_root`:

- No new `root hook started` line after a reboot: the hook is not running. Run the install payload
  again.
- Repeated `blink exited rc=…` lines: the daemon keeps stopping. The hook restarts it every five
  seconds, but if this persists, remove the hook with Level 1 in
  [Returning to stock](04-returning-to-stock.md).

### The hook disappeared

A vendor update reformats `/oem`. Install the hook again.

### `mount: … Device or resource busy` when a script updates `/oem`

This line appeared while the installer updated the hook on the test unit, and the update
succeeded. The writes went through, so the message can be ignored.

## Magisk

### The installer reports that `unzip` extracted nothing

The unit's `unzip` is Android's own tool, not the usual one. Its destination option goes before
the archive name, and it takes exact file names only:

```
unzip -o -q -d DIR archive.zip path/inside/the/archive
```

`magisk/install_magisk.sh` already uses this form and falls back to extracting the whole APK.

### Android does not start after installing from the Magisk app

The bootloader rejected the patched boot image. Restore the stock images from the recovery
(Level 4 in [Returning to stock](04-returning-to-stock.md)), then use Route B in
[Magisk](03-magisk.md), which leaves the boot image alone.

### Two Magisk daemons

If `qzd_root` contains a file named `boot.sh`, it starts a daemon by hand at every boot and kills
any daemon it finds first. Rename it. Magisk then starts its own daemon from the boot image.

## Other observations

- **The clock is wrong.** The unit starts at 1970 and, without network time, drifts to odd dates.
  That is why log files carry strange timestamps. It does not affect anything here.
- **SELinux is permissive.** The vendor puts `selinux=0` on the kernel command line **[verified]**.
  It is what makes the hook and the manual Magisk route possible without changing the policy.
- **The `blink` binary changed after the update.** On the test unit, `/oem/bin/blink` was replaced
  by a different build after the firmware update. What did that was not identified. It does not
  affect the hook, which lives in `blink.sh` and restores itself if that file is replaced.
