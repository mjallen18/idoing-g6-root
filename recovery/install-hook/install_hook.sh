#!/system/bin/sh
# QZDMKTIME:20250607-120000
# Stage 3: install the root hook into /oem/bin/blink.sh.
# No here-documents: Android's shell needs a temp dir for those, absent in recovery.
TMPDIR=/tmp
export TMPDIR
SRC="${1:-/storage/sdcard1}"
LOG="$SRC/carupdate_root_log.txt"
TOYBOX=/system/bin/toybox
HOOK_B64='__WRAPPER_B64__'
{
echo "=== stage3 root payload ==="
id; getenforce
ok=0
mkdir -p /oem
if ! grep -q ' /oem ' /proc/mounts; then
  mount -t ext4 -o rw /dev/block/by-name/oem /oem
  echo "mount rc=$?"
fi
if grep ' /oem ' /proc/mounts | grep -q ' rw,'; then
  echo "--- /oem/bin before"; ls -laZ /oem/bin
  if [ ! -s /oem/bin/blink.sh.orig ] && [ -s /oem/bin/blink.sh ]; then
    $TOYBOX cp /oem/bin/blink.sh /oem/bin/blink.sh.orig
    echo "saved stock blink.sh as blink.sh.orig rc=$?"
  fi
  printf '%s' "$HOOK_B64" | $TOYBOX base64 -d > /oem/bin/blink.sh
  echo "write rc=$? size=$(wc -c < /oem/bin/blink.sh)"
  if [ -s /oem/bin/blink.sh ] && grep -q 'QZD root hook' /oem/bin/blink.sh; then
    $TOYBOX cp /oem/bin/blink.sh /oem/bin/blink.hook
    for f in blink.sh blink.hook blink.sh.orig; do
      [ -e /oem/bin/$f ] || continue
      $TOYBOX chown 0:2000 /oem/bin/$f; $TOYBOX chmod 0777 /oem/bin/$f; chcon u:object_r:blink_exec:s0 /oem/bin/$f
    done
    sync
    ok=1
  else
    echo "FATAL: hook was not written correctly; restoring the stock script"
    if [ -s /oem/bin/blink.sh.orig ]; then
      $TOYBOX cp /oem/bin/blink.sh.orig /oem/bin/blink.sh; sync
      echo "restore rc=$? size=$(wc -c < /oem/bin/blink.sh)"
    fi
  fi
  echo "--- /oem/bin after"; ls -laZ /oem/bin
  echo "--- blink.sh as installed"; cat /oem/bin/blink.sh
  sync
  umount /oem
else
  echo "FATAL: could not mount /oem read-write"
  grep ' /oem ' /proc/mounts
fi
echo "result ok=$ok"
} > "$LOG" 2>&1
sync
rm -f "$SRC/carupdate"
sync
/sbin/busybox reboot -f
