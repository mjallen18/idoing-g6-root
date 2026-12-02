#!/system/bin/sh
# QZDMKTIME:20250607-120000
# Stage 1 diagnostic payload. Changes nothing on the head unit.
# It writes a log to the USB stick, deletes itself from the stick, and reboots.
SRC="${1:-/storage/sdcard1}"
LOG="$SRC/carupdate_log.txt"
{
echo "=== carupdate stage1: payload executed ==="
echo "argv0=$0"
echo "argv1=$1"
echo "argv2=$2"
echo "--- id"; id 2>&1
echo "--- selinux context"; cat /proc/self/attr/current 2>&1
echo "--- getenforce"; getenforce 2>&1
echo "--- enforce file"; cat /sys/fs/selinux/enforce 2>&1
echo "--- props"; getprop ro.build.fingerprint 2>&1; getprop ro.gen.product.hwid 2>&1; getprop ro.debuggable 2>&1; getprop ro.secure 2>&1
echo "--- /proc/mounts"; cat /proc/mounts 2>&1
echo "--- ls /storage"; ls -la /storage 2>&1
echo "--- ls /dev/block"; ls -la /dev/block 2>&1
echo "--- ls /dev/block/by-name"; ls -la /dev/block/by-name 2>&1
echo "--- ls /oem"; ls -la /oem 2>&1
echo "--- ls /oem/bin"; ls -la /oem/bin 2>&1
echo "--- ls -Z /oem/bin"; ls -Z /oem/bin 2>&1
echo "--- ls -laZ blink files"; ls -laZ /oem/bin/blink /oem/bin/blink.sh 2>&1
echo "--- blink.sh"; cat /oem/bin/blink.sh 2>&1
echo "--- tools"; ls -la /system/bin/sh /system/bin/toybox /sbin/busybox 2>&1
echo "--- df"; df 2>&1
echo "=== end ==="
} > "$LOG" 2>&1
sync
rm -f "$SRC/carupdate"
sync
/sbin/busybox reboot -f
