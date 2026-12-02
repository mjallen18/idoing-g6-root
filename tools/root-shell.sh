#!/usr/bin/env bash
# Run a command as root on the head unit over adb, using the root hook's drop-box.
#
#   tools/root-shell.sh [--serial IP:PORT] [--timeout SECONDS] -- command [args...]
#   tools/root-shell.sh < script.sh          (read the script from standard input instead)
#
# The script is pushed to qzd_root/run.sh, the hook runs it as root a few seconds later,
# and run.log is printed. The exit status is the script's exit status.
# Needs adb access to the unit (docs/07-adb.md) and the root hook installed.
# Use ADB=/path/to/adb if adb is not on PATH.
set -euo pipefail
ADB=${ADB:-adb}
SERIAL=()
TIMEOUT=60
while [ $# -gt 0 ]; do
  case "$1" in
    --serial) SERIAL=(-s "$2"); shift 2 ;;
    --timeout) TIMEOUT=$2; shift 2 ;;
    --) shift; break ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) break ;;
  esac
done
TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
if [ $# -gt 0 ]; then printf '%s\n' "$*" > "$TMP"; else cat > "$TMP"; fi
[ -s "$TMP" ] || { echo "nothing to run"; exit 2; }
TARGET=/sdcard/qzd_root
"$ADB" "${SERIAL[@]}" shell "ls -d $TARGET" >/dev/null 2>&1 || { echo "qzd_root not found: is the unit reachable and the hook installed?"; exit 1; }
"$ADB" "${SERIAL[@]}" shell "rm -f $TARGET/run.sh $TARGET/run.log"
"$ADB" "${SERIAL[@]}" push "$TMP" "$TARGET/run.sh" >/dev/null
i=0
while [ "$i" -lt "$TIMEOUT" ]; do
  if "$ADB" "${SERIAL[@]}" shell "cat $TARGET/run.log 2>/dev/null" | grep -qE ' exit=[0-9]+$'; then break; fi
  sleep 1; i=$((i+1))
done
LOG=$("$ADB" "${SERIAL[@]}" shell "cat $TARGET/run.log 2>/dev/null")
printf '%s\n' "$LOG" | sed '$d'
STATUS=$(printf '%s\n' "$LOG" | tail -1 | sed -n 's/.*exit=\([0-9]*\)$/\1/p')
[ -n "$STATUS" ] || { echo "root-shell: no result within ${TIMEOUT}s" >&2; exit 1; }
exit "$STATUS"
