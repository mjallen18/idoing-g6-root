#!/system/bin/sh
# Use as qzd_root/run.sh. Read-only: reports what the Magisk app changed and how the bootloader verifies boot.
R=/data/media/0/qzd_root
echo "=== boot partition check $(date) ==="
echo "running as: $(id)"
echo "--- bootloader / verified boot properties"
getprop | grep -E '\[ro\.boot\.(verifiedbootstate|flash\.locked|vbmeta\.|veritymode|avb|secure|warranty|selinux|bootdevice|dynamic_partitions)' 
echo "--- kernel command line"
cat /proc/cmdline
echo "--- partitions (size, sha256 of the part the update image fills)"
for p in boot bootbak recovery vbmeta vbmetabak vbmeta_system; do
  d=/dev/block/by-name/$p
  [ -e "$d" ] || { echo "$p: no such partition"; continue; }
  sz=$(blockdev --getsize64 "$d" 2>/dev/null)
  case "$p" in
    boot|bootbak) n=16384 ;;
    recovery) n=24576 ;;
    vbmeta|vbmetabak) n=2 ;;
    *) n=1 ;;
  esac
  h=$(dd if="$d" bs=4096 count=$n 2>/dev/null | sha256sum | cut -c1-64)
  echo "$p size=$sz blocks4096=$n sha256=$h"
done
echo "--- stock for comparison:"
echo "boot        fddc67a4696258e14a922c2ca57fb67737c0b546e0eb98d69fcfb06306e8ea0a"
echo "recovery    bae1dcadea31fa52663575ade0568f47d66457a6f7e039ce67e8ef67206bca25"
echo "vbmeta      d95232d8891177d5f2d2e50cb6fb1d7542fcba56eaebfd9ecc4059662763877a"
echo "vbmeta_sys  1aa3d01a728885e03035512071fcd997dedc7db6c843c49c36a81aa71f792bad"
echo "--- Magisk state"
echo "magiskd pid: $(pidof magiskd 2>/dev/null || echo none)"
ls -la /data/adb /data/adb/magisk 2>&1 | head -30
echo "config: $(cat /data/adb/magisk/config 2>/dev/null | tr '\n' ' ')"
ls -la /data/adb/modules 2>&1 | head -8
for f in /cache/magisk.log /data/cache/magisk.log /data/adb/magisk.log /data/adb/magisk/install.log; do
  [ -f "$f" ] && { echo "--- $f (last 40 lines)"; tail -40 "$f"; }
done
echo "--- boot.log from the hook (last 12 lines)"
tail -12 "$R/boot.log" 2>/dev/null
echo "CHECK_DONE"
