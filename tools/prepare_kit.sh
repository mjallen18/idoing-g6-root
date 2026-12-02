#!/usr/bin/env bash
# Assemble everything that goes on a USB stick into ./kit (or a directory you name).
#
#   tools/prepare_kit.sh [OUTPUT_DIR] [--zip PATH/to/update_car.zip] [--magisk-apk FILE] [--skip-magisk]
#
# The stock boot/recovery/vbmeta images are extracted from the vendor's update_car.zip and checked
# against the hashes recorded in docs/reference.md. The Magisk APK is downloaded from the official
# GitHub release and checked the same way (or copied from --magisk-apk).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=""
ZIP=""
APK=""
SKIP_MAGISK=0
while [ $# -gt 0 ]; do
  case "$1" in
    --zip) ZIP=$2; shift 2 ;;
    --magisk-apk) APK=$2; shift 2 ;;
    --skip-magisk) SKIP_MAGISK=1; shift ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) [ -z "$OUT" ] && { OUT=$1; shift; } || { echo "unexpected argument: $1"; exit 2; } ;;
  esac
done
OUT=${OUT:-$ROOT/kit}
[ -n "$ZIP" ] || ZIP=$(ls -d "$HOME"/Projects/idoing-firmware/*/update_car.zip 2>/dev/null | head -1 || true)
[ -f "$ZIP" ] || { echo "update_car.zip not found; pass --zip PATH"; exit 1; }

# sha256 of the images exactly as the vendor package installs them
BOOT_SHA=fddc67a4696258e14a922c2ca57fb67737c0b546e0eb98d69fcfb06306e8ea0a
RECOVERY_SHA=bae1dcadea31fa52663575ade0568f47d66457a6f7e039ce67e8ef67206bca25
VBMETA_SHA=d95232d8891177d5f2d2e50cb6fb1d7542fcba56eaebfd9ecc4059662763877a
MAGISK_VERSION=30.7
MAGISK_SHA=e0d32d2123532860f97123d927b1bb86c4e08e6fd8a48bfc6b5bee0afae9ebd5
MAGISK_URL="https://github.com/topjohnwu/Magisk/releases/download/v${MAGISK_VERSION}/Magisk-v${MAGISK_VERSION}.apk"

for tool in unzip sha256sum; do command -v "$tool" >/dev/null || { echo "missing tool: $tool"; exit 1; }; done
verify() { # file expected label
  local got; got=$(sha256sum "$1" | cut -c1-64)
  [ "$got" = "$2" ] || { echo "HASH MISMATCH for $3: $got"; echo "This is not the file this repo was built and tested against."; exit 1; }; }

rm -rf "$OUT"; mkdir -p "$OUT"
echo "kit: $OUT"

echo "- extracting stock images from $(basename "$(dirname "$ZIP")")/update_car.zip"
RESTORE="$OUT/40-restore-stock-partitions"; mkdir -p "$RESTORE"
unzip -o -q -d "$RESTORE" "$ZIP" boot.img recovery.img firmware-update/vbmeta.img
mv "$RESTORE/firmware-update/vbmeta.img" "$RESTORE/vbmeta.img" && rmdir "$RESTORE/firmware-update"
verify "$RESTORE/boot.img"     "$BOOT_SHA"     "boot.img"
verify "$RESTORE/recovery.img" "$RECOVERY_SHA" "recovery.img"
verify "$RESTORE/vbmeta.img"   "$VBMETA_SHA"   "vbmeta.img"
cp "$ROOT/recovery/restore-partitions/carupdate" "$RESTORE/carupdate"

mkdir -p "$OUT/10-install-root-hook"      "$OUT/20-remove-root-hook" "$OUT/30-recovery-check" "$OUT/50-drop-box-scripts" "$OUT/60-magisk"
cp "$ROOT/recovery/install-hook/carupdate"    "$OUT/10-install-root-hook/carupdate"
cp "$ROOT/recovery/remove-hook/carupdate"     "$OUT/20-remove-root-hook/carupdate"
cp "$ROOT/recovery/diagnostic/carupdate"     "$OUT/30-recovery-check/carupdate"
cp "$ROOT/hook/run_root_check.sh"   "$OUT/50-drop-box-scripts/run_root_check.sh"
cp "$ROOT/hook/remove_hook_dropbox.sh" "$OUT/50-drop-box-scripts/remove_hook.sh"
cp "$ROOT/hook/enable_network_adb.sh" "$OUT/50-drop-box-scripts/"
cp "$ROOT/hook/authorize_adb_key.sh" "$OUT/50-drop-box-scripts/"
cp "$ROOT/magisk/boot.sh" "$ROOT/magisk/install_magisk.sh" "$ROOT/magisk/install_app.sh" "$ROOT/magisk/check_boot.sh" "$OUT/60-magisk/"
cp "$ROOT/docs/usb-quick-reference.txt" "$OUT/README.txt" 2>/dev/null || true

if [ "$SKIP_MAGISK" = 0 ]; then
  APK_OUT="$OUT/60-magisk/Magisk-v${MAGISK_VERSION}.apk"
  if [ -n "$APK" ]; then
    cp "$APK" "$APK_OUT"
  else
    command -v curl >/dev/null || { echo "curl is needed to download Magisk (or pass --magisk-apk / --skip-magisk)"; exit 1; }
    echo "- downloading Magisk v${MAGISK_VERSION} from the official GitHub release"
    curl -sSL --fail -o "$APK_OUT" "$MAGISK_URL"
  fi
  verify "$APK_OUT" "$MAGISK_SHA" "Magisk APK"
fi

echo "- checking every carupdate file in the kit"
for f in "$OUT"/*/carupdate; do python3 "$ROOT/tools/make_carupdate.py" check "$f"; done
echo "done. Copy the contents of ONE numbered folder at a time to the USB stick root:"
echo "only one file named carupdate can be in the stick's root at once."
