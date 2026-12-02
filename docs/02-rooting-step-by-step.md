# Rooting, step by step

This is the procedure as it was carried out on the test unit, in the order that is safest.

## What you need

- A USB stick. FAT32 is the safe format; the recovery can also mount NTFS but not exFAT.
- A computer with `unzip`, `sha256sum` and (for the Magisk download) `curl`.
- The vendor firmware package, for the stock images used by the restore payload:
  `QZD_公版经典01海外_G6_20250607_美欧通/update_car.zip`.
- A way to copy files between the USB stick and the unit's internal storage. The test unit's own
  file manager can do it.

## Step 0: build the USB kit

```sh
tools/prepare_kit.sh
```

This creates `kit/` with numbered folders. Each step below uses one of them.

## Step 1: update the firmware (recommended)

The payloads were built against build `QKQ1.200816.002`. The loader they rely on has probably
existed for years, but it has only been checked in that build. Updating first also means a later
vendor update cannot silently remove the root.

1. Format the stick as FAT32 and copy **only** `update_car.zip` from the vendor package to its
   root. Do not copy the rest of the package: see the warning below.
2. Insert the stick while the unit is running and wait. The unit's update app checks the stick
   after a delay of 5 to 20 seconds, then offers the update. Accept it.
   If nothing happens, open the unit's local-update screen, or wait longer. On the test unit the
   prompt took noticeably longer than the zip took to copy.
3. Keep the power on during the install. It writes the bootloader partitions, and losing power
   part-way can leave the unit unusable. The unit reboots by itself when done; the first boot can
   take a while.
4. Confirm the build number in Settings is `QKQ1.200816.002`.
5. Delete `update_car.zip` from the stick. Otherwise every trip into the recovery reinstalls it.

**Warning: do not copy the whole firmware folder to the stick.** It contains the vendor's own
`carupdate`, which is the factory flash. If that file is in the stick's root, the recovery runs
the factory installer, which erases apps, data and settings.

The update itself does not erase `/data`. The install script reformats only `/oem` **[firmware]**.

## Step 2: look at the recovery (optional)

`recovery/diagnostic/carupdate` changes nothing. It records what the recovery looks like and
writes `carupdate_log.txt` to the stick. Run it if you want to confirm the loader works before
installing anything.

1. Copy `kit/30-recovery-check/carupdate` to the root of the stick.
2. Insert the stick into the unit and accept the update prompt, as in Step 1.
3. The unit reboots into the recovery, runs the file, deletes it from the stick and reboots back
   into Android. This takes well under a minute.
4. Open `carupdate_log.txt` on a computer. It should contain
   `uid=0(root) gid=0(root) groups=0(root) context=u:r:recovery:s0`.

The diagnostic log from the test unit is in `docs/evidence/01-recovery-diagnostic-log.txt`.

## Step 3: install the root hook

1. Copy `kit/10-install-root-hook/carupdate` to the root of the stick.
2. Insert the stick into the unit and accept the update prompt.
3. The unit reboots twice: into the recovery to run the payload, then back into Android.
4. The payload writes `carupdate_root_log.txt` to the stick. It should end with `result ok=1`, and
   the listing should show `blink.sh` and `blink.hook` of 1696 bytes next to `blink.sh.orig` of
   168 bytes.

What the payload does, in order:

1. Runs as root in the recovery.
2. Mounts `/dev/block/by-name/oem` read-write at `/oem`. Nothing else in the recovery mounts it.
3. Saves the original `blink.sh` as `blink.sh.orig`.
4. Writes the hook to `blink.sh` from an embedded, encoded copy, and checks that the result is the
   intended script before reporting success. If the check fails, it restores the original.
5. Copies the hook to `blink.hook` and sets owner, mode and SELinux label to match the original.
6. Unmounts `/oem`, deletes `carupdate` from the stick and reboots.

If the log ends with `result ok=0`, read the `FATAL:` line in it. The unit is unmodified in that
case, because the payload only replaces `blink.sh` after its own checks pass.

## Step 4: confirm root

1. After the unit has booted, a folder named `qzd_root` exists in internal storage. It contains
   `hook.log` with a line like
   `root hook started uid=0 ctx=u:r:blink:s0`.
2. Copy `kit/50-drop-box-scripts/run_root_check.sh` into `qzd_root` under the name `run.sh`
   (rename it if your file manager keeps the old name).
3. Within a few seconds the file is renamed `run.last.sh` and `run.log` appears.
4. `run.log` should contain `uid=0(root) gid=0(root) groups=0(root) context=u:r:blink:s0`.

The unit is now rooted: any script placed in `qzd_root/run.sh` runs as root. The test unit's logs
are in `docs/evidence/03-hook-start-log.txt` and `docs/evidence/04-root-proof-run-log.txt`.

## Step 5: check that Bluetooth still works

The hook wraps the vendor's Bluetooth daemon and keeps it running. Pair a phone as usual. In
`hook.log`, repeated `blink exited rc=…` lines would mean the daemon keeps stopping, which was not
seen on the test unit.

## Next

Continue with [Magisk](03-magisk.md). When you no longer want root, see
[Returning to stock](04-returning-to-stock.md).
