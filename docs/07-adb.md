# Enabling adb over the network

The unit's firmware is set up for network adb, but adb is never started by default
**[firmware]**:

| Property | Value | Effect |
|---|---|---|
| `service.adb.tcp.port` | `7088` | adbd listens on TCP port 7088 once it runs |
| `ro.adb.secure` | `1` (set by the vendor half of the firmware; it overrides a `0` in the system half) | A connecting computer must be authorized |
| `persist.sys.usb.config` | `none` | adbd is not started at boot |

So it takes three things: starting adbd, authorizing the connecting computer, and knowing the
unit's address. On the test unit adbd listened on port 7088 after being started and asked the
computer to authenticate **[verified]**.

## Authorize the computer

When a computer connects for the first time, Android normally shows an "Allow USB debugging?"
prompt on the unit. The vendor's system UI appears not to contain that dialog **[firmware]**, and
on the test unit the computer only reported `failed to authenticate` **[verified]**. The way
around it is to add the computer's public key to the unit's authorized keys through the root hook.

1. Copy `hook/authorize_adb_key.sh` into the `qzd_root` folder in internal storage under the name
   `run.sh`, and copy the computer's `~/.android/adbkey.pub` into the same folder as `adbkey.pub`.
2. A few seconds later `run.log` should say `key added to /data/misc/adb/adb_keys`. The script
   then restarts adbd.
3. Connect again.

`adbkey.pub` is the computer's public key. It is safe to copy; never copy `adbkey`, which is the
private half. Without a public key file, the adb client on the computer creates a new pair, which
the unit will not know.

## Start adbd

### Option 1: the Settings switch

In Settings, open Developer options (tap the build number seven times in the About screen) and turn
on **USB debugging**. That makes Android start adbd and keep it running across reboots.

### Option 2: through the root hook

1. Copy `hook/enable_network_adb.sh` into the `qzd_root` folder in internal storage under the
   name `run.sh`.
2. A few seconds later `run.log` lists the unit's IP addresses and the port adbd is listening on.
3. To have adbd started at every boot as well, create a file named `boot.sh` in `qzd_root`
   containing the single line `start adbd`. The hook runs it at every boot.

If `run.log` shows no adbd process, Android may have stopped it again when it re-applied its USB
settings. Use Option 1 in that case.

## Connect

```sh
adb connect <unit-ip>:7088
adb devices
adb shell id
```

The unit's address is whatever `run.log` or the network settings show, for example on the unit's
own Wi-Fi hotspot or the network it is joined to. On the test unit it was `10.0.1.101`, so the
command was `adb connect 10.0.1.101:7088`.

The shell you get is the unprivileged `shell` user, as usual for adb. With Magisk installed, `su`
inside that shell asks for permission on the unit's screen, or through the Magisk app.

## Running commands as root from the computer

Once adb works, scripts no longer need to be copied on the unit:

```sh
tools/root-shell.sh --serial <unit-ip>:7088 id
tools/root-shell.sh --serial <unit-ip>:7088 < magisk/check_boot.sh
```

The helper pushes the script to `qzd_root/run.sh`, waits for the root hook to run it and prints
`run.log`. If `adb` is not on the path, set `ADB=/path/to/adb`.

## Security

- Any computer whose key is authorized can open a shell on the unit at any time, with no password.
- Only authorize your own computers. Keys can be removed from `/data/misc/adb/adb_keys` with root.
- On a network you do not control, turn it off again: disable USB debugging, or run `stop adbd`
  with root.

## More information

See [Troubleshooting](05-troubleshooting.md) for other ways to reach the recovery through adb.
