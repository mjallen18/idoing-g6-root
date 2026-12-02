# Recovery payloads

Each folder holds a script and the `carupdate` file built from it. The stock recovery runs a file
named `carupdate` from the root of a USB stick as root on every boot into the recovery. See
[How the root works](../docs/01-how-the-root-works.md).

| Folder | `carupdate` changes | Purpose |
|---|---|---|
| `diagnostic/` | nothing | Records the recovery environment to `carupdate_log.txt` on the stick |
| `install-hook/` | `/oem/bin/blink.sh`, adds `blink.hook`, `blink.sh.orig` | Installs the root hook |
| `remove-hook/` | `/oem/bin/blink.sh`, removes `blink.hook`, `blink.sh.orig` | Removes the hook |
| `restore-partitions/` | `boot`, `recovery`, `vbmeta` partitions | Writes the stock images back; needs the images on the stick |

The scripts are the sources. `install_hook.sh` and `remove_hook.sh` contain a placeholder that
`tools/build.sh` fills from `hook/blink.sh.wrapper` and `hook/stock/blink.sh`.

After editing a script, run `tools/build.sh` from the repository root. It rebuilds every
`carupdate` file and runs the recovery's header checks on them.

Only one file named `carupdate` can be in the stick's root at a time.
