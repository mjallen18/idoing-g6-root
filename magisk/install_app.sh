#!/system/bin/sh
# Use as qzd_root/run.sh with Magisk-v30.7.apk in the same qzd_root folder.
# Installs the Magisk app with pm, so no "unknown sources" prompt is needed.
APK=/data/media/0/qzd_root/Magisk-v30.7.apk
[ -f "$APK" ] || { echo "FATAL: $APK not found in qzd_root"; exit 1; }
cp "$APK" /data/local/tmp/magisk_install.apk && chmod 644 /data/local/tmp/magisk_install.apk || { echo "FATAL: cannot stage the APK"; exit 1; }
pm install -r /data/local/tmp/magisk_install.apk 2>&1 | tail -3
echo "magisk app: $(pm path com.topjohnwu.magisk 2>&1)"
rm -f /data/local/tmp/magisk_install.apk
