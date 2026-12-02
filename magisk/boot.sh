#!/system/bin/sh
# Started at every boot by the root hook. Starts Magisk's daemon without a patched boot image.
# Based on the "Magisk on a locked bootloader" recipe by Skorpion96 (tested with Magisk v30.7).
MAGISKBIN=/data/adb/magisk
MAGISKTMP=/debug_ramdisk
R=/data/media/0/qzd_root
echo "=== magisk start $(date) ==="
echo "running as: $(id)"
echo "context: $(cat /proc/self/attr/current 2>/dev/null)  selinux: $(getenforce)"
echo "kernel: $(uname -r)  abi: $(getprop ro.product.cpu.abi)"
[ -f "$MAGISKBIN/magisk64" ] || { echo "FATAL: $MAGISKBIN/magisk64 not found: run the installer first"; exit 1; }
if [ -n "$BOOTCLASSPATH" ]; then echo "BOOTCLASSPATH: set"; else echo "WARNING: BOOTCLASSPATH not set in this environment"; fi
echo "u:r:su:s0" > /proc/self/attr/current 2>/dev/null
if pidof magiskd > /dev/null 2>&1; then
    echo "stopping stale magiskd: $(pidof magiskd)"
    kill -9 $(pidof magiskd) 2>/dev/null
    sleep 1
fi
rm -f "$MAGISKTMP/.magisk/device/.socket" /dev/.magisk.sock 2>/dev/null
mkdir -p "$MAGISKTMP"
if ! grep -q " $MAGISKTMP " /proc/mounts; then
    mount -t tmpfs -o mode=755 magisk "$MAGISKTMP" || { echo "FATAL: tmpfs mount failed"; exit 1; }
fi
chcon u:object_r:magisk_file:s0 "$MAGISKTMP" 2>/dev/null
mkdir -p "$MAGISKTMP/.magisk/busybox" "$MAGISKTMP/.magisk/mirror" "$MAGISKTMP/.magisk/block" "$MAGISKTMP/.magisk/modules" "$MAGISKTMP/.magisk/device"
chmod 755 -R "$MAGISKTMP/.magisk"
chmod 000 "$MAGISKTMP/.magisk/mirror" "$MAGISKTMP/.magisk/block"
cp "$MAGISKBIN/config" "$MAGISKTMP/.magisk/config" 2>/dev/null
chmod 600 "$MAGISKTMP/.magisk/config"
chcon -R u:object_r:magisk_file:s0 "$MAGISKTMP/.magisk" 2>/dev/null
for f in addon.d.sh boot_patch.sh busybox init-ld magisk magisk64 magiskboot magiskinit magiskpolicy stub.apk util_functions.sh; do
    cp "$MAGISKBIN/$f" "$MAGISKTMP/$f" 2>/dev/null
    chmod 755 "$MAGISKTMP/$f"
done
"$MAGISKTMP/busybox" --install -s "$MAGISKTMP/.magisk/busybox" 2>/dev/null
echo "--- sepolicy"
"$MAGISKBIN/magiskpolicy" --live --magisk "allow dumpstate * * *" 2>&1 | head -5
"$MAGISKBIN/magiskpolicy" --magisk --live 2>&1 | head -5
echo "--- starting magiskd"
echo "magisk tmpfs path: $("$MAGISKTMP/magisk" --path 2>&1)"
"$MAGISKTMP/magisk" --daemon > "$R/magiskd.log" 2>&1 &
i=0
while [ $i -lt 15 ]; do
    pidof magiskd > /dev/null 2>&1 && break
    sleep 1
    i=$((i+1))
done
if ! pidof magiskd > /dev/null 2>&1; then
    echo "DAEMON_FAILED"
    cat "$R/magiskd.log" 2>/dev/null
    logcat -d -s Magisk 2>/dev/null | tail -15
    exit 1
fi
echo "magiskd pid: $(pidof magiskd)"
"$MAGISKTMP/magisk" --restorecon 2>&1 | head -3
echo "--- post-fs-data"
"$MAGISKTMP/magisk64" --post-fs-data 2>&1 | head -5
sleep 5
echo "--- service"
"$MAGISKTMP/magisk64" --service 2>&1 | head -5
sleep 5
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 150 ]; do sleep 2; i=$((i+1)); done
echo "--- boot-complete (sys.boot_completed=$(getprop sys.boot_completed))"
"$MAGISKTMP/magisk64" --boot-complete 2>&1 | head -5
echo "--- status"
echo "magiskd: $(pidof magiskd 2>/dev/null || echo not-running)"
echo "daemon version: $("$MAGISKTMP/magisk" -v 2>&1)"
grep -E 'magisk|debug_ramdisk' /proc/mounts | head -20
ls -la /system/bin/su /system/bin/magisk 2>&1 | head -5
echo "BOOT_DONE"
