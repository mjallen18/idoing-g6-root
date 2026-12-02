# The root hook

`blink.sh.wrapper` is the script that the install payload writes to `/oem/bin/blink.sh`. Android
runs it as root at every boot, because `init` starts `/oem/bin/blink.sh` as a core service and the
SELinux policy makes the resulting `blink` domain permissive.

It does four things:

1. Runs the vendor daemon `/oem/bin/blink` under supervision, as the original script did.
2. Creates `/data/media/0/qzd_root` and runs any `run.sh` placed there as root, writing `run.log`.
3. Runs `boot.sh` from that folder at every boot, if present.
4. Restores itself from `/oem/bin/blink.hook` if `blink.sh` is ever replaced.

| File | Use |
|---|---|
| `blink.sh.wrapper` | Source of the hook; embedded into the install payload |
| `stock/blink.sh` | The vendor's original script; embedded into the remove payloads |
| `run_root_check.sh` | Copy into `qzd_root` as `run.sh` to confirm root |
| `remove_hook_dropbox.sh` | Copy into `qzd_root` as `run.sh` to remove the hook from inside Android |
| `enable_network_adb.sh` | Copy into `qzd_root` as `run.sh` to start adbd; see [adb](../docs/07-adb.md) |
| `authorize_adb_key.sh` | Copy into `qzd_root` as `run.sh`, with the computer's `adbkey.pub` beside it |
| `remove_hook_dropbox.sh.in` | Source of the previous file; filled in by `tools/build.sh` |

Everything here uses LF line endings and Android's `sh` syntax: no here-documents.
