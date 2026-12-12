# sim.sh — simulator helpers shared by the test scripts (D-114). Source it.
#
# Everything here acts ONLY on simulators named "Lumar Bench · …". Other projects
# keep simulators on this Mac and may be running tests on them: nothing in these
# scripts shuts down, erases or deletes a simulator it did not create, and no
# command that acts on all simulators at once is ever used.
#
# Since Xcode 27 there is no Simulator app (Device Hub replaced it): simulators
# are driven with `xcrun simctl` and `xcodebuild` destinations only (D-112).

# The newest installed runtime of an iOS major version, as "<version> <identifier>".
sim_runtime_for() {
  xcrun simctl list runtimes 2>/dev/null \
    | awk -v major="$1" '$1 == "iOS" && index($2, major ".") == 1 { v = $2; id = $NF } END { if (v != "") print v, id }'
}

# The UDID of the simulator with exactly this name, or nothing.
sim_udid() {
  xcrun simctl list devices 2>/dev/null | grep -F "    $1 (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/'
}

# Creates the named simulator on the given runtime if it does not exist; prints its UDID.
#
# A simulator created here is booted ONCE, alone, left to finish its first-boot
# housekeeping, and shut down again before anything else happens. A new simulator's
# first minutes are by far its heaviest: after the boot is reported complete it
# goes on rendering wallpapers, indexing and migrating data at full CPU. Measured
# on a 15-core Mac: four new simulators doing that at once, with tests already
# running, took the load average past 300, made the Mac's audio crackle, and is
# the reason VoiceOver stays silent for minutes on a new simulator. So the first
# boot must not coincide with a test, nor with another first boot: callers ensure
# ALL their simulators first, one after the other, and only then start testing.
sim_ensure() {   # name, runtime identifier, [device type, default iPhone 15]
  local udid; udid="$(sim_udid "$1")"
  if [ -z "$udid" ]; then
    udid="$(xcrun simctl create "$1" "com.apple.CoreSimulator.SimDeviceType.${3:-iPhone-15}" "$2" 2>/dev/null)" || return 1
    echo "   preparing new simulator «$1» (first boot, once)…" >&2
    xcrun simctl bootstatus "$udid" -b > /dev/null 2>&1   # boots it and waits until the boot is complete
    sim_settle 300 20                                     # …and until its housekeeping has died down
    xcrun simctl shutdown "$udid" > /dev/null 2>&1        # this one simulator, never "all"
  fi
  printf '%s' "$udid"
}

# Boots one simulator and waits for the Mac to be calm again before returning.
# The scripts boot their simulators ONE AT A TIME with this, and only then start
# the tests on all of them: four simulators booting at once is a storm of several
# thousand threads (measured: a load average above 800 for three minutes), which
# makes the Mac unusable meanwhile and has the first tests run starved of CPU.
# A simulator booted here is left running; the caller shuts it down when done.
sim_boot_calmly() {   # udid
  xcrun simctl bootstatus "$1" -b > /dev/null 2>&1
  sim_settle 120 3
}

# Shuts down the given simulators — these and no others.
sim_shutdown() { local u; for u in "$@"; do xcrun simctl shutdown "$u" > /dev/null 2>&1; done; return 0; }

# How much of the CPU is idle right now, as a whole percentage.
sim_cpu_idle() {
  top -l 2 -n 0 2>/dev/null | awk '/CPU usage/ { v = $(NF-1) } END { gsub(/[^0-9.]/, "", v); print int(v) }'
}

# Waits until the Mac is calm: at least half of the CPU idle on two looks in a row.
# Gives up after <max seconds> (default 300): something else may be keeping the
# machine busy, and a test script must not wait for ever.
sim_settle() {   # [max seconds] [seconds to wait before the first look]
  local max="${1:-300}" calm=0 waited=0
  sleep "${2:-5}"
  while [ "$waited" -lt "$max" ]; do
    if [ "$(sim_cpu_idle)" -ge 50 ]; then calm=$((calm + 1)); else calm=0; fi
    [ "$calm" -ge 2 ] && return 0
    sleep 4; waited=$((waited + 6))
  done
  return 0
}

# ── The Mac's speakers ────────────────────────────────────────────────────────
# The simulators play the app's audio through the Mac's output: several games at
# once during a run. `mac_quiet_begin` mutes the output for the length of a run
# and `mac_quiet_end` puts it back exactly as it was. Opt-in (--mute, or
# LUMAR_MUTE=1): a test script does not touch someone's volume unasked. Muting
# changes nothing for the tests — VoiceOver is read through an API, not heard, and
# every player keeps its timing. Safe to nest: an inner script finds the output
# already muted and leaves it to the outer one to restore.
MAC_WAS_MUTED=""
mac_quiet_begin() {
  MAC_WAS_MUTED="$(osascript -e 'output muted of (get volume settings)' 2>/dev/null)"
  [ "$MAC_WAS_MUTED" = "false" ] && osascript -e 'set volume with output muted' > /dev/null 2>&1
  return 0
}
mac_quiet_end() {
  [ "$MAC_WAS_MUTED" = "false" ] && osascript -e 'set volume without output muted' > /dev/null 2>&1
  MAC_WAS_MUTED=""
  return 0
}

# The conventional name of bench simulator <n> on runtime <version>.
sim_name() { printf 'Lumar Bench · iOS %s · %s' "$1" "$2"; }

# Builds the app and the UI-test bundle for the simulator into <derived data>;
# prints the path of the resulting .xctestrun. Returns non-zero if the build fails.
sim_build_for_testing() {   # derived data dir, log file
  xcodebuild build-for-testing -project LumarLounge.xcodeproj -scheme LumarLounge \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath "$1" > "$2" 2>&1 || return 1
  ls "$1"/Build/Products/*iphonesimulator*.xctestrun 2>/dev/null | head -1
}
