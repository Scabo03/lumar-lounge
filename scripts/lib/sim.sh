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

# ── Room on the Mac, and its load watched for the whole run ──────────────────
# This is its owner's only computer, and other agents work on it at the same time
# (D-124). So: simulators are added one at a time and only while there is room for
# another; and the load is watched until the run ENDS, not just while it starts. If
# it gets out of hand the run is stopped first and looked into afterwards.

MAC_CORES="$(sysctl -n hw.ncpu 2>/dev/null || echo 8)"

# The one-minute load average, as a whole number.
mac_load() { sysctl -n vm.loadavg 2>/dev/null | awk '{ gsub(",", ".", $2); print int($2 + 0.5) }'; }

# How much memory is free for use, as a whole percentage.
mac_memory_free() { memory_pressure -Q 2>/dev/null | awk -F': ' '/free percentage/ { gsub(/[^0-9]/, "", $2); print $2 + 0 }'; }

# How many simulators are up on the whole Mac, whoever they belong to.
sim_booted_count() { xcrun simctl list devices booted 2>/dev/null | grep -c '(Booted)' || true; }

# Whether there is room for one more simulator: fewer than three up on the whole Mac —
# another project's count too, and may be about to start its own tests — at least half of
# the CPU idle, and a fifth of the memory free. The CPU that is idle NOW is what says so.
# The load average does not: it carries the last simulator's boot for a minute after the
# boot is over (measured: 54 with 82% of the CPU idle), so it only serves as a brake here,
# at a level an ordinary boot does not reach.
MAC_MAX_SIMULATORS="${MAC_MAX_SIMULATORS:-3}"
mac_has_room() {
  [ "$(sim_booted_count)" -lt "$MAC_MAX_SIMULATORS" ] && [ "$(sim_cpu_idle)" -ge 50 ] \
    && [ "$(mac_memory_free)" -ge 20 ] && [ "$(mac_load)" -lt $((MAC_CORES * 6)) ]
}

# Waits until there is room to start at all: whoever else is using the Mac may be in the
# middle of something heavy. Says so, and after <max seconds> goes ahead anyway — with the
# one simulator a run cannot do without.
mac_wait_for_room() {   # [max seconds, default 600]
  mac_has_room && return 0
  local max="${1:-600}" began; began=$(date +%s)
  echo "  the Mac is busy ($(sim_booted_count) simulator(s) up, $(sim_cpu_idle)% of the CPU idle): waiting for room, $((max / 60)) minutes at most"
  while [ $(( $(date +%s) - began )) -lt "$max" ]; do
    sleep 8
    mac_has_room && return 0
  done
  echo "  still busy: going ahead with one simulator"
  return 0
}

# Starts watching. Writes one line every few seconds to <csv> until load_watch_end.
# OUT OF HAND means: less than <3>% of the CPU idle AND a load average above eight per
# core, on every look for about half a minute. Then every process whose command line
# contains <pattern> — this run's own xcodebuilds — is stopped, and the csv says so.
LOAD_WATCH_PID=""; LOAD_WATCH_CSV=""
load_watch_begin() {   # csv file, pattern identifying this run's own processes
  LOAD_WATCH_CSV="$1"
  local pattern="$2" began; began=$(date +%s)
  echo "seconds,load_average,cpu_idle_percent,memory_free_percent" > "$LOAD_WATCH_CSV"
  (
    bad=0
    while :; do
      idle="$(sim_cpu_idle)"; load="$(mac_load)"; memory="$(mac_memory_free)"
      echo "$(( $(date +%s) - began )),$load,$idle,$memory" >> "$LOAD_WATCH_CSV"
      if [ "${idle:-100}" -lt 3 ] && [ "${load:-0}" -gt $((MAC_CORES * 8)) ]; then bad=$((bad + 1)); else bad=0; fi
      if [ "$bad" -ge 6 ]; then
        echo "# STOPPED: load average $load, $idle% of the CPU idle for half a minute" >> "$LOAD_WATCH_CSV"
        pkill -f -- "$pattern"
        exit 0
      fi
      sleep 3
    done
  ) &
  LOAD_WATCH_PID=$!
}

# Stops watching and says what the load was: at its peak, and at its ordinary level —
# the median over the whole run, which is what the rest of the Mac had to live with.
# Returns non-zero if the run had to be stopped.
load_watch_end() {
  [ -n "$LOAD_WATCH_PID" ] && { kill "$LOAD_WATCH_PID" 2>/dev/null; wait "$LOAD_WATCH_PID" 2>/dev/null; LOAD_WATCH_PID=""; }
  [ -s "$LOAD_WATCH_CSV" ] || return 0
  local n; n=$(grep -c '^[0-9]' "$LOAD_WATCH_CSV" || true)
  [ "${n:-0}" -gt 0 ] || return 0
  quantile() { grep '^[0-9]' "$LOAD_WATCH_CSV" | cut -d, -f"$1" | sort -n | awk -v q="$2" '{ v[NR] = $1 } END { i = int(NR * q); if (i < 1) i = 1; print v[i] }'; }
  echo "  Mac load over the run ($n looks, $MAC_CORES cores): average $(quantile 2 0.5) at its ordinary level, $(quantile 2 0.9) nine times in ten, $(quantile 2 1) at the peak"
  echo "  CPU left idle: $(quantile 3 0.5)% ordinarily, $(quantile 3 0.1)% at its busiest tenth · memory free: never below $(quantile 4 0.001)%"
  if grep -q '^# STOPPED' "$LOAD_WATCH_CSV"; then
    echo "  ✗ the run was STOPPED because the load got out of hand: $(grep '^# STOPPED' "$LOAD_WATCH_CSV" | sed 's/^# STOPPED: //')"
    return 1
  fi
  return 0
}

# ── The Mac's speakers ────────────────────────────────────────────────────────
# The simulators play the app's audio through the Mac's output: several games at
# once during a run. So an automatic run is SILENT: `mac_quiet_begin` mutes the
# output for its length and `mac_quiet_end` puts it back as it was. That is the
# default since D-124 — nobody asked for that noise — and `--sound` (or LUMAR_MUTE=0)
# turns it off. Muting changes nothing for the tests — VoiceOver is read through an
# API, not heard, and every player keeps its timing. The volume level is not touched.
# Safe to nest, and safe SIDE BY SIDE (D-125): every silent run signs in, the first one
# writes down how the speakers were, and only the last to leave puts them back. Before, the
# first to finish turned them on again over the others. A run that died without leaving is
# not waited for, and what it had written down is not lost.
MAC_QUIET_DIR="${TMPDIR:-/tmp}/lumar-quiet"; MAC_QUIET_MINE=""
mac_quiet_others() {   # how many other silent runs are alive
  local f n=0
  for f in "$MAC_QUIET_DIR"/[0-9]*; do
    [ -e "$f" ] || continue
    [ "${f##*/}" = "$$" ] && continue
    if kill -0 "${f##*/}" 2>/dev/null; then n=$((n + 1)); else rm -f "$f"; fi
  done
  echo "$n"
}
mac_quiet_begin() {
  mkdir -p "$MAC_QUIET_DIR"
  mac_quiet_others > /dev/null
  [ -s "$MAC_QUIET_DIR/was-muted" ] || osascript -e 'output muted of (get volume settings)' > "$MAC_QUIET_DIR/was-muted" 2>/dev/null
  : > "$MAC_QUIET_DIR/$$"; MAC_QUIET_MINE=1
  osascript -e 'set volume with output muted' > /dev/null 2>&1
  return 0
}
mac_quiet_end() {
  [ -n "$MAC_QUIET_MINE" ] || return 0
  rm -f "$MAC_QUIET_DIR/$$"; MAC_QUIET_MINE=""
  [ "$(mac_quiet_others)" = 0 ] || return 0
  [ "$(cat "$MAC_QUIET_DIR/was-muted" 2>/dev/null)" = "false" ] && osascript -e 'set volume without output muted' > /dev/null 2>&1
  rm -f "$MAC_QUIET_DIR/was-muted"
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
