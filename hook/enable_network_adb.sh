#!/system/bin/sh
# Use as qzd_root/run.sh. Starts adbd on the unit.
# The vendor's build properties make adbd listen on TCP port 7088 with no authentication
# (service.adb.tcp.port=7088, ro.adb.secure=0). To start it at every boot as well,
# put a file named boot.sh containing the single line "start adbd" into qzd_root.
start adbd
sleep 3
echo "adbd pid: $(pidof adbd 2>/dev/null || echo none)"
echo "service.adb.tcp.port: $(getprop service.adb.tcp.port)"
echo "--- TCP sockets adbd is listening on (expect 7088)"
netstat -tln 2>/dev/null | grep -E ':(7088|5555) ' || echo "no adb TCP socket found"
echo "--- IPv4 addresses of the unit"
ip -4 addr show 2>/dev/null | grep inet
