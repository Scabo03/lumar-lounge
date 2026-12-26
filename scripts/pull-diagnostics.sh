#!/usr/bin/env bash
# pull-diagnostics.sh — retrieve the D-107 diagnostic traces from the connected
# iPhone over the cable, with NO user intervention. Run by Claude Code at the end
# of (or during) the observed session; the user only plays.
#
# The app writes JSON Lines traces to its Documents/LumarDiagnostics/ container.
# `devicectl` reads an installed app's appDataContainer over USB (developer mode
# on the paired device) — no Finder, no export, no file handling by the user.
#
# ⚠️ TEMPORANEO (D-107): dev tooling for the rhythm-diagnosis session.
#
# Usage:  scripts/pull-diagnostics.sh [output-dir]
set -euo pipefail

BUNDLE_ID="com.scabo.lumarlounge"
OUT="${1:-diagnostics-traces/$(date +%Y%m%d-%H%M%S)}"

# Pick the paired PHYSICAL iPhone. Since Xcode 27.3 `devicectl list devices` also
# lists the simulators, and prints a phone under its UDID instead of its CoreDevice
# UUID: reading the table picked a switched-off simulator, and the copy failed with
# "Transfer Files is not supported by this device". The JSON says which is which.
LIST="$(mktemp)"
trap 'rm -f "$LIST"' EXIT
xcrun devicectl list devices --json-output "$LIST" >/dev/null 2>&1 || true
DEV="$(/usr/bin/python3 -I - "$LIST" <<'PY' || true
import json, sys
for device in json.load(open(sys.argv[1]))["result"]["devices"]:
    hardware = device.get("hardwareProperties", {})
    paired = device.get("connectionProperties", {}).get("pairingState") == "paired"
    if hardware.get("reality") == "physical" and hardware.get("deviceType") == "iPhone" and paired:
        print(device["identifier"])
        break
PY
)"
if [ -z "${DEV:-}" ]; then
  echo "No available iPhone found. Is it connected, paired, and in developer mode?" >&2
  exit 1
fi
echo "device: found"
mkdir -p "$OUT"

echo "pulling Documents/LumarDiagnostics → $OUT ..."
xcrun devicectl device copy from --device "$DEV" \
  --domain-type appDataContainer --domain-identifier "$BUNDLE_ID" \
  --source Documents/LumarDiagnostics --destination "$OUT" 2>&1 | tail -3

echo
echo "=== traces retrieved ==="
found=0
while IFS= read -r f; do
  found=1
  printf "  %-40s %6s records\n" "$(basename "$f")" "$(wc -l < "$f" | tr -d ' ')"
done < <(find "$OUT" -name '*.jsonl' 2>/dev/null | sort)
[ "$found" = 0 ] && echo "  (none — has the recording build been opened at least once?)"
echo "output: $OUT"
