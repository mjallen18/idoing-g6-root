#!/system/bin/sh

export LD_LIBRARY_PATH=/system/apex/com.android.runtime.release/lib64:/oem/lib64:$LD_LIBRARY_PATH

/oem/bin/blink

echo "blink.sh exit!" > /dev/kmsg

