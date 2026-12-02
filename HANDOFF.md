# Handoff: a LineageOS ROM with working car functions for the QZD G6 head unit

You are taking over an ongoing project. Read this whole document before doing anything. It is your
starting prompt: it says what exists, what is known, what must not be done, and what to deliver.

## 1. Your task

Find out whether a LineageOS-based ROM that keeps the unit's car functions working can be built
for the head unit described below, and take the project as far as is safe.

Deliver three things:

1. **A feasibility report** with a verdict for each car function (likely to work, uncertain, or
   needs vendor sources), each backed by evidence from the unit or the firmware.
2. **A tested, reversible route to the first custom boot**, which normally means a full backup, a
   verified way to restore, and a test boot of a generic system image.
3. **Updates to this repository**: scripts, evidence logs and documentation, in the same style as
   what is already here.

Do not write to any partition until the backups described in section 7 exist, their restore has
been verified, and the user has approved that specific write.

## 2. Where everything is

| What | Where |
|---|---|
| This repository | `~/Projects/idoing-g6-root` |
| Read first | `README.md`, then `docs/01-how-the-root-works.md` and `docs/06-reference.md` |
| Vendor firmware package | `~/Projects/idoing-firmware/QZD_公版经典01海外_G6_20250607_美欧通/` |
| Update package inside it | `update_car.zip` (signed OTA, Android 10) |
| Evidence logs from the unit | `docs/evidence/` |
| Partition sizes and layout | section 5 below |
| The unit itself | network adb at `10.0.1.101:7088` |

The vendor package is the user's. Read it, but do not modify or move anything in it.

### Running commands on the unit

The unit's own computer account for adb is the unprivileged `shell` user. Root is available through
a "drop-box": a hook installed on the unit runs any script named `run.sh` in the `qzd_root` folder
of internal storage as root, and writes the output to `run.log` in the same folder. The helper
`tools/root-shell.sh` wraps this:

```sh
cd ~/Projects/idoing-g6-root
tools/root-shell.sh --serial 10.0.1.101:7088 id
tools/root-shell.sh --serial 10.0.1.101:7088 < some-script.sh     # run a local script as root
```

The helper prints the script's output and returns its exit status. `adb` is not on the path of the
shell used by agents on this machine. Either install it or run through nix:

```sh
nix-shell -p android-tools --run 'ADB=adb tools/root-shell.sh --serial 10.0.1.101:7088 id'
```

That shell is zsh: do not store a command with options in a variable and run it unquoted, because
zsh will not split it into words. Write the command out, or use a function.

To copy files off the unit, copy them to `/sdcard/` with a root script and then use `adb pull`.
Internal storage is ext4, so files larger than 4 GB can be copied this way.

If the unit is not reachable, it is probably off or on another network. Ask the user; do not guess
an address.

## 3. State of the unit

All of this was verified on the unit.

| Item | State |
|---|---|
| Hardware | QZD (趣智达) "G6" car head unit, sold under the iDoing name. Qualcomm SM6125, codename `trinket`. No SD card slot; USB only. |
| Firmware | Build `QKQ1.200816.002`, Android 10, API level 29. The vendor advertises Android 12; that does not match this firmware. |
| Kernel | `4.14.117-perf`, vendor build. The vendor's kernel source is not available. |
| Bootloader | Unlocked. `ro.boot.verifiedbootstate=orange`, `ro.boot.vbmeta.device_state=unlocked`. |
| System verification | `ro.boot.veritymode=enforcing`: the system, vendor and product partitions are verified. |
| SELinux | Permissive for the whole system: the kernel command line contains `selinux=0`. |
| Root | Two independent methods, both working: the drop-box hook in `/oem/bin/blink.sh`, and Magisk v30.7 installed normally. |
| Boot partition | Patched by the Magisk app. All other partitions that were checked match the stock images. |
| adb | Works over the network on port 7088. This computer's adb key is authorized. |
| Partitions | Non-A/B, with a separate recovery partition. System, vendor and product are dynamic partitions inside `super`. |

The stock recovery is intact. It runs a file named `carupdate` from a USB stick as root on every
boot into the recovery, which is how the root hook was installed and how partitions can be
restored or written without fastboot. See `docs/01-how-the-root-works.md`.

## 4. What "car support" is made of

The car functions are not part of Android. They are closed-source vendor pieces. A custom ROM
replaces the `system` partition, so everything listed as "system" below would be lost and must be
carried over deliberately.

| Function | Vendor piece | Lives in |
|---|---|---|
| Link to the MCU: ignition, CAN bus, steering-wheel buttons, backlight, touch, reverse trigger | `halservice`, a native daemon started by `/init.gen.rc` | `system` (`/system/bin`) |
| Bluetooth, CarPlay, Android Auto | `blink`, `z-link`, `z-mdnsd`, `LinkSDKServer` and the ZLink app | `/oem/bin` and preloaded apps |
| Vendor extensions to the Android framework | `oem-services.jar`, `VendorPropExt.jar`, `ActivityExt.jar`, `ConnectivityExt.jar`, `audiosphere.jar`, `qmapbridge.jar`, `tcmclient.jar` | `system` (`/system/framework`) |
| Vendor launcher, Settings and system UI | Preloaded privileged apps | `/oem/priv-app` |
| Car settings apps | `CanSteer`, `CarModelShop`, `ArCamera`, `LogoSet` and others | Preloaded apps |
| Radio tuner and audio | Broadcastradio HAL, Si479xx radio chip support | `vendor` and `/oem` |
| Stored car configuration | Configuration files | `/extdata` |
| Car drivers | The `gen-plat` driver and related drivers | Stock kernel |

Facts that help, both verified or read from the firmware:

- The stock `framework.jar` and `services.jar` contain no reference to the car stack. It is
  layered on top of Android, not patched into it.
- `halservice` links only standard Android libraries and talks to the hardware through device
  nodes (`/dev/ttyHS7`, `/dev/smd8`, `/dev/gen-gpio`, `/dev/i2c-*`, `/dev/spidev0.0`,
  `/dev/tsevent`) and a few sysfs files. It reads and writes configuration under `/extdata`.

What is not known: whether these pieces run correctly on a different system image, and which of the
vendor apps depend on the vendor framework extensions.

## 5. Hard constraints

- **Android version.** The `vendor` partition is Android 10. A custom `system` image must be
  Android 10 as well, which means LineageOS 17.1. LineageOS 17.1 is end of life. A newer version
  needs the vendor HALs rebuilt, which is not realistic without the vendor's sources.
- **Verified system partitions.** Verification is enforced for `system`, `vendor` and `product`.
  A modified `system` will not boot unless the verification flags are turned off in the
  `vbmeta_system` (and possibly `vbmeta`) images first. The bootloader is unlocked, so it accepts
  images that are not validly signed. The Magisk installation did not change any `vbmeta` image, so
  this step has never been done on the unit. Back up both images before touching them.
- **Space.** `super` is 2,415,919,104 bytes and is nearly full:

  | Dynamic partition | Size in bytes |
  |---|---|
  | `system` | 884,133,888 |
  | `vendor` | 549,142,528 |
  | `product` | 866,770,944 |

  A LineageOS `system` will probably not fit in the stock `system` slot. Space would have to come
  from `product`, whose contents have not been examined.
- **Kernel.** Keep the stock kernel: it holds the car drivers, and its source is unavailable.
- **Recovery.** Keep the stock recovery. It is the only way back if Android does not start.
- **Partition sizes in bytes** (device nodes are under `/dev/block/by-name/`):

  | Partition | Size | Partition | Size |
  |---|---|---|---|
  | `super` | 2,415,919,104 | `oem` | 1,879,048,192 |
  | `boot` | 67,108,864 | `extdata` | 268,435,456 |
  | `bootbak` | 67,108,864 | `userdata` | 115,134,574,592 (about 93 GB free) |
  | `recovery` | 100,663,296 | `persist` | 33,554,432 |
  | `vbmeta` | 65,536 | `misc` | 1,048,576 |
  | `vbmeta_system` | 65,536 | `dtbo` | 25,165,824 |

- **Tools on the unit.** `lpdump` is present. `lpmake`, `lpadd`, `lpresize` and `avbctl` are not on
  the Android side. The recovery contains `fastbootd`, but it has never been entered from this
  unit.
- **A generic system image for this unit** must be 64-bit ARM and use the system-as-root layout.
  Start with an Android 10 image, because the vendor half is Android 10.

## 6. What was tried, and rules learned the hard way

Every rule below comes from a failure on this unit.

- **Back up before writing, and prove the restore.** `recovery/restore-partitions/` restores the
  stock `boot`, `recovery` and `vbmeta` images from a USB stick. It is tested locally only.
- **The vendor's whole firmware folder is a factory flash.** It contains the vendor's own
  `carupdate`, which erases user data. Never copy that folder to a stick.
- **Never put a payload on the stick that you have not tested locally first.** Emulate scripts
  with relocated paths before running them on the unit.
- **Recovery payloads have traps.** The recovery shell cannot use here-documents. Plain `cp` is a
  vendor wrapper with different behaviour; call `/system/bin/toybox cp`. `/oem` is not mounted
  when a payload starts. A payload must reboot the unit itself. Read
  `docs/05-troubleshooting.md` before writing one.
- **One file named `carupdate` per stick**, in the stick's root, and the stick should be FAT32.
- **Do not disable or remove the root hook or Magisk** unless the user asks. They are the tools.
- **Git commits are signed with the user's GPG key** and need the user's PIN. An agent cannot
  commit. Leave changes staged and tell the user; do not turn off signing.
- **Do not record the unit's serial number** in the repository. Logs added to `docs/evidence/`
  must have it removed.

## 7. Suggested order of work

Each phase has a result that the next phase depends on. Stop and report if a phase fails.

### Phase 0: backups

Write a script that copies every partition needed to rebuild the unit to internal storage, then
pull the copies to this computer and verify their hashes. At minimum: `super`, `boot`, `bootbak`,
`recovery`, `vbmeta`, `vbmetabak`, `vbmeta_system`, `oem`, `extdata`, `persist`, `misc`, `dtbo`
and the bootloader partitions. The bootloader partitions (`xbl_a`, `xblbak`, `xbl_config`,
`abl` and the firmware partitions) sit on separate storage LUNs, visible as `sdb` to `sdf`; copy
them from their `/dev/block/by-name/` names. About 93 GB is free on the unit, and `super` alone is
2.25 GB.

Then prove that a restore works end to end, on a partition where a mistake is harmless: for
example, write the stock `boot` image back with the stock image in place and confirm the hash and
a normal boot afterwards.

### Phase 1: map the car stack

Use `tools/root-shell.sh` to answer, with evidence:

- Which processes and services make up the car stack, and what starts them.
- Which libraries, framework extension jars, device nodes and configuration files each needs.
- Which apps depend on the vendor framework extensions.
- What breaks on the running system when one of them is stopped, to learn what each piece does.

Produce a table: function, pieces it needs, where they live, and a first verdict.

### Phase 2: first custom boot

Test whether a generic Android 10 system image boots with the stock vendor, product and kernel:

1. Work out how to disable verification for `system`: which flags, in which images, and how to
   write them safely from the recovery or with root.
2. Build a `super` image that contains the test system and the stock vendor and product. The
   tools for this (`lpunpack`, `lpmake`) are not on the unit; find or build them for this
   computer.
3. Write it, boot, and record what works: display, touch, audio, Wi-Fi, Bluetooth, USB, and the
   car pieces from Phase 1.
4. Restore the stock `super` and verification images, and confirm a normal boot.

Stop here and report if the generic image does not boot. That result would mean a custom ROM is
impractical for this unit.

### Phase 3: LineageOS 17.1

If Phase 2 succeeds, set up a LineageOS 17.1 build for this chip that reuses the stock kernel and
vendor, and boot it. Expect the space limit in `super` to be the first problem.

### Phase 4: car functions, one at a time

Add the pieces from Phase 1 to the build in order of importance and test each. Keep a table of
what works. A function that depends on something that cannot be moved goes in the report as
needing vendor sources.

## 8. Open questions

- Which partitions, if any, does the bootloader fall back to when `boot` fails? This decides how
  risky each experiment is. It has never been tested.
- `bootbak` does not contain the stock boot image. Its origin was not examined.
- Something in Android replaced the vendor's Bluetooth daemon binary after the firmware update.
  The source was not identified.
- Whether the vendor's apps run without the vendor's Settings, launcher and system UI.

## 9. How to report

- Label every statement: **[verified]** on the unit, **[firmware]** read from the firmware, or
  **[not verified]**.
- Put logs from the unit in `docs/evidence/` with the serial number removed.
- Tell the user plainly what is proven, what is inferred, and what failed.
- Ask before any write to a partition, and say what could go wrong and how it would be recovered.
