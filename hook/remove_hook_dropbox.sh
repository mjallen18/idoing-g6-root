#!/system/bin/sh
# Remove the root hook through the drop-box (use as qzd_root/run.sh) and restore the stock
# blink.sh. Reboot the unit afterwards.
TOYBOX=/system/bin/toybox
STOCK_B64='IyEvc3lzdGVtL2Jpbi9zaAoKZXhwb3J0IExEX0xJQlJBUllfUEFUSD0vc3lzdGVtL2FwZXgvY29tLmFuZHJvaWQucnVudGltZS5yZWxlYXNlL2xpYjY0Oi9vZW0vbGliNjQ6JExEX0xJQlJBUllfUEFUSAoKL29lbS9iaW4vYmxpbmsKCmVjaG8gImJsaW5rLnNoIGV4aXQhIiA+IC9kZXYva21zZwoK'
mount -o rw,remount /oem || { echo "FATAL: cannot remount /oem read-write"; exit 1; }
if [ -s /oem/bin/blink.sh.orig ]; then
  $TOYBOX cp /oem/bin/blink.sh.orig /oem/bin/blink.sh.tmp && echo "using saved blink.sh.orig"
else
  printf '%s' "$STOCK_B64" | $TOYBOX base64 -d > /oem/bin/blink.sh.tmp && echo "using the embedded stock blink.sh"
fi
if [ -s /oem/bin/blink.sh.tmp ] && ! grep -q 'QZD root hook' /oem/bin/blink.sh.tmp && grep -q '/oem/bin/blink' /oem/bin/blink.sh.tmp; then
  mv -f /oem/bin/blink.sh.tmp /oem/bin/blink.sh
  rm -f /oem/bin/blink.hook /oem/bin/blink.sh.orig
  chown 0:2000 /oem/bin/blink.sh; chmod 0777 /oem/bin/blink.sh; chcon u:object_r:blink_exec:s0 /oem/bin/blink.sh
  sync
  echo "root hook removed; stock blink.sh restored"
else
  rm -f /oem/bin/blink.sh.tmp
  echo "FATAL: could not restore blink.sh; nothing was changed"
fi
ls -laZ /oem/bin | grep blink
mount -o ro,remount /oem 2>/dev/null
echo "reboot the unit to finish"
