# Magisk

Two routes are documented in [Magisk](../docs/03-magisk.md).

| File | Route | Use |
|---|---|---|
| `install_app.sh` | Both | As `qzd_root/run.sh`, with the APK in `qzd_root`: installs the Magisk app |
| `check_boot.sh` | Both | As `qzd_root/run.sh`: read-only record of partition hashes and verified-boot properties |
| `install_magisk.sh` | Manual start | As `qzd_root/run.sh`, with the APK and `boot.sh` in `qzd_root`: sets up Magisk's files, installs the app and updates the hook |
| `boot.sh` | Manual start | Run by the hook at every boot to start Magisk's daemon by hand |

The manual-start route follows the recipe in `Skorpion96/mi_nobl_magisk` and was exercised only up
to its installer on the test unit.
