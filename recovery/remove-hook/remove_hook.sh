#!/system/bin/sh
# QZDMKTIME:20250607-120000
# Recovery payload: remove the root hook and put the stock blink.sh back. Nothing else changes.
# Works even when Android does not start. Leaves no backup files behind.
SRC="${1:-/storage/sdcard1}"
LOG="$SRC/carupdate_remove_hook_log.txt"
TOYBOX=/system/bin/toybox
STOCK_B64='__STOCK_B64__'
{
echo "=== remove root hook ==="
id; getenforce
ok=0
mkdir -p /oem
if ! grep -q ' /oem ' /proc/mounts; then
  mount -t ext4 -o rw /dev/block/by-name/oem /oem
  echo "mount rc=$?"
fi
if grep ' /oem ' /proc/mounts | grep -q ' rw,'; then
  echo "--- before"; ls -laZ /oem/bin | grep blink
  if [ -s /oem/bin/blink.sh.orig ]; then
    $TOYBOX cp /oem/bin/blink.sh.orig /oem/bin/blink.sh.tmp && echo "using saved blink.sh.orig"
  else
    printf '%s' "$STOCK_B64" | $TOYBOX base64 -d > /oem/bin/blink.sh.tmp && echo "using the embedded stock blink.sh"
  fi
  if [ -s /oem/bin/blink.sh.tmp ] && ! grep -q 'QZD root hook' /oem/bin/blink.sh.tmp && grep -q '/oem/bin/blink' /oem/bin/blink.sh.tmp; then
    mv -f /oem/bin/blink.sh.tmp /oem/bin/blink.sh
    rm -f /oem/bin/blink.hook /oem/bin/blink.sh.orig
    $TOYBOX chown 0:2000 /oem/bin/blink.sh; $TOYBOX chmod 0777 /oem/bin/blink.sh; chcon u:object_r:blink_exec:s0 /oem/bin/blink.sh
    sync
    ok=1
  else
    rm -f /oem/bin/blink.sh.tmp
    echo "FATAL: could not produce the stock script; left blink.sh untouched"
  fi
  echo "--- after"; ls -laZ /oem/bin | grep blink
  echo "--- blink.sh now"; cat /oem/bin/blink.sh
  sync
  umount /oem
else
  echo "FATAL: could not mount /oem read-write"
fi
echo "result ok=$ok"
} > "$LOG" 2>&1
sync
[ "$ok" = 1 ] && rm -f "$SRC/carupdate"
sync
/sbin/busybox reboot -f
