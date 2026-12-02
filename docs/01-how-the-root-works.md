# How the root works

This explains the chain from a stock unit to root, and why the usual approaches do not apply.

## 1. The firmware package cannot be modified

The vendor's update package `update_car.zip` is a complete, signed OTA **[firmware]**:

- It is signed by a vendor certificate (`CN=release, OU=Zhantang, O=Zhantang, L=SH, ST=SH, C=CN`,
  RSA-2048, SHA1withRSA). The recovery checks the signature before installing anything, and the
  matching certificate is also in `/system/etc/security/otacerts.zip`. The private key is not in
  the package, so a modified package cannot be re-signed.
- Android Verified Boot is enabled. `vbmeta.img` and `vbmeta_system.img` have both flags set to
  zero (verification and hashtree checks on), the boot and recovery images carry AVB footers, and
  the system, vendor and product partitions are mounted with AVB checks.
- The system is a production build (`ro.build.type=user`, `ro.debuggable=0`, `ro.secure=1`) with no
  usable `su`.

So the package itself offers no way in. The way in is a feature of the recovery that installs it.

## 2. The vendor recovery runs an unsigned file as root

The recovery in the firmware package is a heavily customised version of the Android recovery. On
every normal boot into recovery it performs the vendor's "run an executable from USB" step
**[firmware]**, before it looks for an update package:

1. It forces the USB port into host mode by writing `host` to `/sys/gen-plat/usb/host_dev`.
2. It looks for USB mass storage (entries starting with `host` or `target` in
   `/sys/bus/scsi/devices`) and for an SD card.
3. It mounts each block device whose name starts with `sd` (or `mmcblk1`) at `/storage/sdcard1` as
   VFAT, falling back to NTFS. On the test unit the stick was `/dev/block/sdg1` **[verified]**.
4. It looks for a file named `carupdate` in three places: `/storage/sdcard1/`,
   `/data/media/0/fota/`, and under `/osbackup/`.
5. If the file passes a short header check, its payload is copied to `/tmp/installbin` with mode
   0755 and started with `execv()` as root. The recovery process runs as `u:r:recovery:s0`, and
   SELinux is permissive in the recovery **[verified]**.
6. The recovery then waits forever, so the payload has to reboot the unit itself.

This step exists for the factory. The vendor's own `carupdate` (in the firmware folder) is a
build of the same recovery program, carrying a make-time trailer; it contains the same loader and
installer code as the recovery binary **[firmware]**. When the recovery re-runs that file in its
"factory" mode it erases `/data`, `/oem`, `/cache` and `/extdata` and reinstalls everything. The
only difference between that file and ours is the payload: the header check looks at a magic
number and a length field, nothing more.

### The `carupdate` file format

| Offset | Size | Content |
|---|---|---|
| 0 | 4 | Magic `0x55CC77FF`, little-endian (bytes `FF 77 CC 55`) |
| 4 | 4 | Payload length, little-endian; must equal file size minus 12 |
| 8 | 4 | Ignored |
| 12 | … | Payload: an ELF program, or any script with a `#!` line |

The whole file must be larger than 1023 bytes. The recovery opens the file read-write, so the USB
stick must be mounted writable.

If the system property `ro.gen.product.hwid` equals 1, the payload must also contain the text
`QZDMKTIME:` followed by a date later than `20190920-120000`. The test unit reports
`ro.gen.product.hwid=7`, so the check is skipped there **[verified]**. Every payload in this
repository includes such a line anyway, so it works in both cases.

`tools/make_carupdate.py` builds files in this format and re-implements the recovery's checks.

## 3. Android starts a script from an unprotected partition as root

A payload run from the recovery only runs once. For root that survives a reboot, the payload
changes one file on the `/oem` partition **[firmware]**:

- `/oem` is a separate ext4 partition. It is not covered by the verified-boot metadata, the vendor's
  own update reformats it, and Android mounts it read-only.
- `/system/init.gen.rc` (imported by `/init.rc`) contains:

  ```
  service blink /oem/bin/blink.sh
      class core
      user root
      group root
  ```

- The SELinux policy marks the `blink` domain permissive and lets `init` switch into it when it
  executes a file labelled `blink_exec`. Both `/oem/bin/blink` and `/oem/bin/blink.sh` carry that
  label.
- `/oem/bin/blink` is the vendor's Bluetooth/BLE daemon. The original `blink.sh` simply runs it.

The install payload backs up `blink.sh` as `blink.sh.orig` and replaces `blink.sh` with a wrapper
(`hook/blink.sh.wrapper`) that:

1. runs the vendor daemon under supervision, exactly as before;
2. waits for internal storage, creates the folder `/data/media/0/qzd_root` (shown as `qzd_root` in
   the file manager), and executes any script named `run.sh` there as root, writing the output to
   `run.log`;
3. optionally runs a script named `boot.sh` from that folder at every boot (used only by the
   manual Magisk route);
4. checks once a minute whether `blink.sh` has been replaced and restores itself if so.

Because `init` executes the wrapper through a file labelled `blink_exec`, it runs in the permissive
`blink` domain as root **[verified]**. SELinux is permissive for the whole system because the
vendor puts `selinux=0` on the kernel command line **[verified]**. The first `hook.log` line on the test unit was
`root hook started uid=0 ctx=u:r:blink:s0`.

This gives persistent root command execution without changing any signed partition.

## 4. Magisk

With root available, Magisk can be installed normally. The Magisk app patches the boot image and
writes it to the boot partition. On the test unit the bootloader accepted that image and the unit
rebooted into Android with Magisk running **[verified]**.

The unit's bootloader reports its device state as `unlocked` and its verified-boot state as
`orange` **[verified]**, which is why it accepts a modified boot image. The same properties show
`veritymode=enforcing`, so the system partitions are still verified and must stay unmodified.

The boot partition is the one place where a failed write can stop Android from starting, which is
why `recovery/restore-partitions/` exists: the recovery itself is a separate partition that the
Magisk app does not touch, so the recovery's `carupdate` loader can put the stock boot image back.
After the Magisk installation, the recovery, `vbmeta` and `vbmeta_system` partitions were still
byte-identical to stock, and only `boot` had changed **[verified]**.

For a unit where the bootloader does reject a patched boot image, `magisk/boot.sh` offers a
different route: it starts Magisk's daemon by hand from the root hook, without modifying the boot
image. That route is implemented but was not needed on the test unit and is **[not verified]** end
to end.

## Summary of what changes on the unit

| Change | Made by | Removed by |
|---|---|---|
| `/oem/bin/blink.sh` replaced (original kept as `blink.sh.orig`) | install-hook payload | remove-hook payload, or a vendor update |
| `/oem/bin/blink.hook` (copy for self-restore) | install-hook payload | remove-hook payload |
| `/data/media/0/qzd_root/` folder | the hook | delete the folder |
| Boot image patched | Magisk app | Magisk "Complete uninstall", or restore-partitions payload |
| `/data/adb/` Magisk files and the Magisk app | Magisk | Magisk uninstall |

No other partition is modified by anything in this repository except the restore payload, which
writes the stock boot, recovery and vbmeta images back.
