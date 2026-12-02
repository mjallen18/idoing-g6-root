#!/system/bin/sh
# Root check. Copy this into internal storage as qzd_root/run.sh.
# The root hook runs it within a few seconds and writes the output to qzd_root/run.log.
echo "=== root hook proof ==="
date
id
echo "selinux context: $(cat /proc/self/attr/current)"
echo "getenforce: $(getenforce)"
echo "build: $(getprop ro.build.fingerprint)"
echo "--- /oem/bin"; ls -laZ /oem/bin
echo "--- processes"; ps -A | grep -iE 'blink|qzd' 
