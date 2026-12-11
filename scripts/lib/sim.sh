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
sim_ensure() {
  local udid; udid="$(sim_udid "$1")"
  if [ -z "$udid" ]; then
    udid="$(xcrun simctl create "$1" com.apple.CoreSimulator.SimDeviceType.iPhone-15 "$2" 2>/dev/null)" || return 1
  fi
  printf '%s' "$udid"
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
