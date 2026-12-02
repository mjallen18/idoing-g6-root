#!/system/bin/sh
# Use as qzd_root/run.sh with the connecting computer's adb public key in qzd_root/adbkey.pub
# (on the computer: ~/.android/adbkey.pub). Authorizes the key so adb connects without the
# confirmation dialog, which this unit does not show.
KEY=/data/media/0/qzd_root/adbkey.pub
KEYS=/data/misc/adb/adb_keys
[ -s "$KEY" ] || { echo "FATAL: $KEY not found in qzd_root"; exit 1; }
mkdir -p /data/misc/adb
printf '%s\n' "$(head -1 "$KEY" | tr -d ' \t')" > /data/local/tmp/adbkey.pub
if grep -qF "$(cut -c1-40 /data/local/tmp/adbkey.pub)" "$KEYS" 2>/dev/null; then
  echo "key was already authorized"
else
  cat /data/local/tmp/adbkey.pub >> "$KEYS"
  echo "key added to $KEYS"
fi
chown system:shell /data/misc/adb "$KEYS" 2>/dev/null
chmod 770 /data/misc/adb
chmod 640 "$KEYS"
chcon u:object_r:adb_keys_file:s0 "$KEYS" 2>/dev/null
rm -f /data/local/tmp/adbkey.pub
echo "keys authorized: $(wc -l < "$KEYS")"
stop adbd
sleep 1
start adbd
sleep 3
echo "adbd pid: $(pidof adbd 2>/dev/null || echo none)"
echo "ro.adb.secure: $(getprop ro.adb.secure)"
netstat -tln 2>/dev/null | grep -E ':7088 ' || echo "nothing is listening on port 7088"
