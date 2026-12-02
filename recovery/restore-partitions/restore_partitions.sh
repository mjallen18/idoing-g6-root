#!/system/bin/sh
# QZDMKTIME:20250607-120000
# Recovery restore: writes the stock boot, recovery and vbmeta images from the USB stick back to
# their partitions. For use if Android no longer starts after the Magisk app wrote to the boot
# partition. Put stock boot.img, recovery.img and vbmeta.img in the root of the USB stick.

SRC="${1:-/storage/sdcard1}"
LOG=""$SRC/carupdate_restore_log.txt""
ok=0
{
echo "=== stock partition restore ==="
id; getenforce
check() {
  [ -f "$SRC/$1" ] || { echo "MISSING: $SRC/$1"; return 1; }
  h=$(sha256sum "$SRC/$1" | cut -c1-64)
  if [ "$h" = "$2" ]; then echo "$1: source hash OK"; return 0; fi
  echo "$1: SOURCE HASH MISMATCH ($h)"; return 1
}
if check boot.img fddc67a4696258e14a922c2ca57fb67737c0b546e0eb98d69fcfb06306e8ea0a && check recovery.img bae1dcadea31fa52663575ade0568f47d66457a6f7e039ce67e8ef67206bca25 && check vbmeta.img d95232d8891177d5f2d2e50cb6fb1d7542fcba56eaebfd9ecc4059662763877a; then
  echo "--- writing stock images"
  dd if="$SRC/boot.img" of=/dev/block/by-name/boot bs=4194304; echo "boot write rc=$?"
  dd if="$SRC/recovery.img" of=/dev/block/by-name/recovery bs=4194304; echo "recovery write rc=$?"
  dd if="$SRC/vbmeta.img" of=/dev/block/by-name/vbmeta bs=4096; echo "vbmeta write rc=$?"
  sync
  echo "--- verifying by reading the partitions back"
  echo "boot     now $(dd if=/dev/block/by-name/boot bs=4096 count=16384 2>/dev/null | sha256sum | cut -c1-64)"
  echo "recovery now $(dd if=/dev/block/by-name/recovery bs=4096 count=24576 2>/dev/null | sha256sum | cut -c1-64)"
  echo "vbmeta   now $(dd if=/dev/block/by-name/vbmeta bs=4096 count=2 2>/dev/null | sha256sum | cut -c1-64)"
  echo "expected boot     fddc67a4696258e14a922c2ca57fb67737c0b546e0eb98d69fcfb06306e8ea0a"
  echo "expected recovery bae1dcadea31fa52663575ade0568f47d66457a6f7e039ce67e8ef67206bca25"
  echo "expected vbmeta   d95232d8891177d5f2d2e50cb6fb1d7542fcba56eaebfd9ecc4059662763877a"
  ok=1
else
  echo "FATAL: source images missing or not the stock ones; nothing was written"
fi
echo "result ok=$ok"
} > "$LOG" 2>&1
sync
[ "$ok" = 1 ] && rm -f "$SRC/carupdate"
sync
/sbin/busybox reboot -f

