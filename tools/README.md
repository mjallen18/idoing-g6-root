# Tools

| Tool | Purpose |
|---|---|
| `prepare_kit.sh` | Assembles the USB kit into `kit/`, verifying the stock images and the Magisk APK against known hashes |
| `build.sh` | Rebuilds every `carupdate` file and generated script from its source |
| `make_carupdate.py` | Builds `carupdate` files and re-implements the recovery's checks (`build`, `render`, `check`) |
| `root-shell.sh` | Runs a command as root on the unit over adb through the drop-box |

```sh
tools/prepare_kit.sh                                  # default output: ./kit
tools/prepare_kit.sh /mnt/usb --zip /path/update_car.zip --magisk-apk Magisk-v30.7.apk
tools/make_carupdate.py check recovery/*/carupdate
tools/root-shell.sh --serial 10.0.1.101:7088 id            # run a command as root on the unit
tools/root-shell.sh --serial 10.0.1.101:7088 < script.sh  # run a local script as root
```

`prepare_kit.sh` needs `unzip`, `sha256sum` and `curl`, and a copy of the vendor's
`update_car.zip`. It looks for it in `~/Projects/idoing-firmware/*/` by default.

The vendor package and the Magisk APK are not stored in this repository.
