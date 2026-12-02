#!/system/bin/sh
# Magisk installer for the QZD root hook. Use it as qzd_root/run.sh in internal storage,
# together with Magisk-v30.7.apk and boot.sh in the same qzd_root folder.
# It: 1) sets up /data/adb/magisk from the APK  2) installs the Magisk app  3) updates the root
# hook so that qzd_root/boot.sh (which starts the Magisk daemon) runs at every boot.
TMPDIR=/data/local/tmp
export TMPDIR
R=/data/media/0/qzd_root
MAGISKBIN=/data/adb/magisk
WORK=/data/local/tmp/magisk_setup
APK="$R/Magisk-v30.7.apk"
TOYBOX=/system/bin/toybox
HOOK_B64=IyEvc3lzdGVtL2Jpbi9zaAojIFFaRCByb290IGhvb2sgKGluc3RhbGxlZCB0aHJvdWdoIHJlY292ZXJ5KS4gV3JhcHMgdGhlIHN0b2NrIGJsaW5rIGVudHJ5IHBvaW50LgojICAtIHJ1bnMgdGhlIHZlbmRvciBkYWVtb24gL29lbS9iaW4vYmxpbmsgdW5kZXIgc3VwZXJ2aXNpb24sIGFzIHRoZSBzdG9jayBzY3JpcHQgZGlkCiMgIC0gcnVucyBxemRfcm9vdC9ib290LnNoIGF0IGV2ZXJ5IGJvb3QgKHVzZWQgdG8gc3RhcnQgTWFnaXNrKQojICAtIHJ1bnMgcXpkX3Jvb3QvcnVuLnNoIGFzIHJvb3Qgd2hlbmV2ZXIgaXQgYXBwZWFycwojICAtIHJlc3RvcmVzIGl0c2VsZiBpZiAvb2VtL2Jpbi9ibGluay5zaCBpcyBldmVyIHJlcGxhY2VkCmV4cG9ydCBMRF9MSUJSQVJZX1BBVEg9L3N5c3RlbS9hcGV4L2NvbS5hbmRyb2lkLnJ1bnRpbWUucmVsZWFzZS9saWI2NDovb2VtL2xpYjY0OiRMRF9MSUJSQVJZX1BBVEgKUj0vZGF0YS9tZWRpYS8wL3F6ZF9yb290ClRPWUJPWD0vc3lzdGVtL2Jpbi90b3lib3gKKAogICAgd2hpbGUgdHJ1ZTsgZG8KICAgICAgICAvb2VtL2Jpbi9ibGluawogICAgICAgIHJjPSQ/CiAgICAgICAgZWNobyAiJChkYXRlKSBibGluayBleGl0ZWQgcmM9JHJjIiA+PiAkUi9ob29rLmxvZyAyPi9kZXYvbnVsbAogICAgICAgIHNsZWVwIDUKICAgIGRvbmUKKSAmCm49MAp3aGlsZSBbICEgLXcgL2RhdGEvbWVkaWEvMCBdICYmIFsgJG4gLWx0IDkwIF07IGRvIHNsZWVwIDI7IG49JCgobisxKSk7IGRvbmUKbWtkaXIgLXAgJFIgMj4vZGV2L251bGwKZWNobyAiJChkYXRlKSByb290IGhvb2sgc3RhcnRlZCB1aWQ9JChpZCAtdSkgY3R4PSQoY2F0IC9wcm9jL3NlbGYvYXR0ci9jdXJyZW50KSIgPj4gJFIvaG9vay5sb2cgMj4vZGV2L251bGwKKAogICAgd2hpbGUgdHJ1ZTsgZG8KICAgICAgICBzbGVlcCA2MAogICAgICAgIGlmIFsgLWYgL29lbS9iaW4vYmxpbmsuaG9vayBdICYmICEgZ3JlcCAtcSAnUVpEIHJvb3QgaG9vaycgL29lbS9iaW4vYmxpbmsuc2ggMj4vZGV2L251bGw7IHRoZW4KICAgICAgICAgICAgaWYgbW91bnQgLW8gcncscmVtb3VudCAvb2VtIDI+L2Rldi9udWxsOyB0aGVuCiAgICAgICAgICAgICAgICAkVE9ZQk9YIGNwIC9vZW0vYmluL2JsaW5rLmhvb2sgL29lbS9iaW4vYmxpbmsuc2gudG1wICYmIG12IC1mIC9vZW0vYmluL2JsaW5rLnNoLnRtcCAvb2VtL2Jpbi9ibGluay5zaAogICAgICAgICAgICAgICAgY2hvd24gMDoyMDAwIC9vZW0vYmluL2JsaW5rLnNoOyBjaG1vZCAwNzc3IC9vZW0vYmluL2JsaW5rLnNoOyBjaGNvbiB1Om9iamVjdF9yOmJsaW5rX2V4ZWM6czAgL29lbS9iaW4vYmxpbmsuc2gKICAgICAgICAgICAgICAgIHN5bmM7IG1vdW50IC1vIHJvLHJlbW91bnQgL29lbQogICAgICAgICAgICAgICAgZWNobyAiJChkYXRlKSBibGluay5zaCB3YXMgY2hhbmdlZCBhbmQgaGFzIGJlZW4gcmVzdG9yZWQiID4+ICRSL2hvb2subG9nCiAgICAgICAgICAgIGZpCiAgICAgICAgZmkKICAgIGRvbmUKKSAmCmlmIFsgLWYgJFIvYm9vdC5zaCBdOyB0aGVuCiAgICBlY2hvICIkKGRhdGUpIHJ1bm5pbmcgYm9vdC5zaCIgPj4gJFIvaG9vay5sb2cgMj4vZGV2L251bGwKICAgIHNoICRSL2Jvb3Quc2ggPiAkUi9ib290LmxvZyAyPiYxICYKZmkKd2hpbGUgdHJ1ZTsgZG8KICAgIGlmIFsgLWYgJFIvcnVuLnNoIF07IHRoZW4KICAgICAgICBzbGVlcCAxCiAgICAgICAgbXYgLWYgJFIvcnVuLnNoICRSL3J1bi5sYXN0LnNoIDI+L2Rldi9udWxsCiAgICAgICAgc2ggJFIvcnVuLmxhc3Quc2ggPiAkUi9ydW4ubG9nIDI+JjEKICAgICAgICByYz0kPwogICAgICAgIGVjaG8gIiQoZGF0ZSkgZXhpdD0kcmMiID4+ICRSL3J1bi5sb2cKICAgIGZpCiAgICBzbGVlcCAyCmRvbmUK
echo "=== Magisk installer $(date) ==="
echo "running as: $(id)  selinux: $(getenforce)  abi: $(getprop ro.product.cpu.abi)"
[ -f "$APK" ] || { echo "FATAL: $APK not found in qzd_root"; exit 1; }
[ -f "$R/boot.sh" ] || { echo "FATAL: $R/boot.sh not found in qzd_root"; exit 1; }
echo "--- 1) setting up Magisk files"
rm -rf "$WORK"
mkdir -p "$WORK" || { echo "FATAL: cannot create $WORK"; exit 1; }
# The unit's unzip is Android's own tool: "-d DIR" goes BEFORE the archive and FILE names are exact (no wildcards).
unzip -o -q -d "$WORK" "$APK" lib/arm64-v8a/libbusybox.so lib/arm64-v8a/libinit-ld.so lib/arm64-v8a/libmagisk.so lib/arm64-v8a/libmagiskboot.so lib/arm64-v8a/libmagiskinit.so lib/arm64-v8a/libmagiskpolicy.so assets/stub.apk assets/addon.d.sh assets/boot_patch.sh assets/util_functions.sh assets/chromeos/futility assets/chromeos/kernel.keyblock assets/chromeos/kernel_data_key.vbprivk 2>&1 | tail -3
if [ ! -f "$WORK/lib/arm64-v8a/libmagisk.so" ] || [ ! -f "$WORK/assets/util_functions.sh" ]; then
    echo "selective unzip extracted nothing; extracting the whole APK instead"
    rm -rf "$WORK"
    mkdir -p "$WORK"
    unzip -o -q -d "$WORK" "$APK" 2>&1 | tail -3
fi
if [ ! -f "$WORK/lib/arm64-v8a/libmagisk.so" ] || [ ! -f "$WORK/assets/util_functions.sh" ]; then echo "FATAL: unzip extracted nothing"; exit 1; fi
echo "unzip: $(unzip 2>&1 | head -1)"
cp "$WORK/lib/arm64-v8a/libbusybox.so" "$WORK/busybox"
cp "$WORK/lib/arm64-v8a/libinit-ld.so" "$WORK/init-ld"
cp "$WORK/lib/arm64-v8a/libmagisk.so" "$WORK/magisk"
cp "$WORK/lib/arm64-v8a/libmagisk.so" "$WORK/magisk64"
cp "$WORK/lib/arm64-v8a/libmagiskboot.so" "$WORK/magiskboot"
cp "$WORK/lib/arm64-v8a/libmagiskinit.so" "$WORK/magiskinit"
cp "$WORK/lib/arm64-v8a/libmagiskpolicy.so" "$WORK/magiskpolicy"
mkdir -p "$MAGISKBIN" /data/adb/modules /data/adb/post-fs-data.d /data/adb/service.d /data/adb/modules_update
cp -R "$WORK/assets/chromeos" "$MAGISKBIN/" || { echo "FATAL: cannot copy chromeos"; exit 1; }
for f in busybox init-ld magisk magisk64 magiskboot magiskinit magiskpolicy; do
    [ -f "$WORK/$f" ] || { echo "FATAL: $f missing after extraction"; exit 1; }
    cp "$WORK/$f" "$MAGISKBIN/$f" || { echo "FATAL: cannot copy $f"; exit 1; }
done
for f in addon.d.sh boot_patch.sh stub.apk util_functions.sh; do
    [ -f "$WORK/assets/$f" ] || { echo "FATAL: assets/$f missing after extraction"; exit 1; }
    cp "$WORK/assets/$f" "$MAGISKBIN/$f" || { echo "FATAL: cannot copy $f"; exit 1; }
done
chcon -R u:object_r:magisk_file:s0 "$MAGISKBIN" 2>/dev/null || chcon -R u:object_r:system_data_file:s0 "$MAGISKBIN"
printf 'KEEPVERITY=true\nKEEPFORCEENCRYPT=true\n' > "$MAGISKBIN/config"
chmod 600 "$MAGISKBIN/config"
chmod 755 -R /data/adb
chmod 700 /data/adb
chown -R root:root /data/adb
ls -la "$MAGISKBIN"
echo "SETUP_DONE"
echo "--- 2) installing the Magisk app"
cp "$APK" /data/local/tmp/magisk_install.apk && chmod 644 /data/local/tmp/magisk_install.apk
pm install -r /data/local/tmp/magisk_install.apk 2>&1 | tail -3
echo "magisk app: $(pm path com.topjohnwu.magisk 2>&1)"
echo "--- 3) updating the root hook"
if ! mount -o rw,remount /oem; then echo "FATAL: cannot remount /oem read-write"; exit 1; fi
printf '%s' "$HOOK_B64" | $TOYBOX base64 -d > /oem/bin/blink.sh.tmp
if [ -s /oem/bin/blink.sh.tmp ] && grep -q 'QZD root hook' /oem/bin/blink.sh.tmp && grep -q 'boot.sh' /oem/bin/blink.sh.tmp; then
    mv -f /oem/bin/blink.sh.tmp /oem/bin/blink.sh
    $TOYBOX cp /oem/bin/blink.sh /oem/bin/blink.hook
    for f in blink.sh blink.hook; do
        $TOYBOX chown 0:2000 /oem/bin/$f; $TOYBOX chmod 0777 /oem/bin/$f; chcon u:object_r:blink_exec:s0 /oem/bin/$f
    done
    sync
    echo "hook updated"
else
    rm -f /oem/bin/blink.sh.tmp
    echo "FATAL: hook was not decoded correctly; hook left unchanged"
fi
mount -o ro,remount /oem
ls -laZ /oem/bin | grep blink
rm -rf "$WORK" /data/local/tmp/magisk_install.apk
echo "--- environment seen by the hook (for diagnostics)"
env | sort | cut -c1-160
echo "INSTALL_DONE (reboot the unit to start Magisk)"
