#!/usr/bin/env bash
# Regenerate every derived file in this repo from its source. Run after editing any source.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PY="python3 $ROOT/tools/make_carupdate.py"
cd "$ROOT"
$PY build recovery/diagnostic/diagnose.sh          -o recovery/diagnostic/carupdate
$PY build recovery/install-hook/install_hook.sh    -o recovery/install-hook/carupdate    --embed __WRAPPER_B64__=hook/blink.sh.wrapper
$PY build recovery/remove-hook/remove_hook.sh      -o recovery/remove-hook/carupdate      --embed __STOCK_B64__=hook/stock/blink.sh
$PY build recovery/restore-partitions/restore_partitions.sh -o recovery/restore-partitions/carupdate
$PY render hook/remove_hook_dropbox.sh.in          --embed __STOCK_B64__=hook/stock/blink.sh --output hook/remove_hook_dropbox.sh
for f in hook/blink.sh.wrapper hook/remove_hook_dropbox.sh hook/run_root_check.sh magisk/*.sh recovery/*/*.sh; do sh -n "$f"; done
echo "all scripts pass sh -n"
