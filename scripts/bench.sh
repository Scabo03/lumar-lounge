#!/usr/bin/env bash
# bench.sh — the END-TO-END BENCH (D-114).
#
# Plays real sessions of all seven games through the real app, with VoiceOver on
# where the system can run it, on two simulator runtimes — iOS 18 (the minimum)
# and iOS 27 (the current) — and, on request, on the connected iPhone. Then pulls
# the diagnostic traces the app wrote and has `trace-check` judge them.
#
# Two verdicts are combined:
#   1. the UI tests' own assertions (focus landings, the game advancing, a double
#      press acting once, stable subtrees, the accessibility audit);
#   2. the trace judge's (no important line lost, re-posts that arrive, the game
#      waiting for the ear, no box opening over speech).
#
# Usage:
#   scripts/bench.sh                      # both runtimes, every game
#   scripts/bench.sh --ios 27             # one runtime
#   scripts/bench.sh --only blackjack,texas
#   scripts/bench.sh --device             # ALSO the connected iPhone
#   scripts/bench.sh --ios none --device  # ONLY the connected iPhone
#   scripts/bench.sh --shards 4           # at most this many simulators per runtime (default 2)
#   scripts/bench.sh --first-sim 2        # use the simulators from number 2 on, so that another
#                                         # run on the same runtime can go on beside this one
#   scripts/bench.sh --long               # the soak: many more hands per session
#   scripts/bench.sh --sound              # leave the Mac's speakers on (the run mutes them)
#   BENCH_SEED=123456 scripts/bench.sh    # deal the same cards as an earlier run
#
# Every run deals from a seed of its own, printed at the top and written in the
# log, so a failure can be replayed with the cards it happened on. Any BENCH_*
# variable in the environment reaches the tests (BENCH_ROUNDS, BENCH_DECISIONS,
# BENCH_TURNS, …). Results land in bench-runs/<run id>/, which is git-ignored: the
# traces stay out of the repo, only their analysis goes in. NOT in build/: publishing
# empties that folder, and took the traces of every earlier run with it (D-125).
#
# The simulators it uses are its own ("Lumar Bench · …"). It creates them if they
# are missing and NEVER touches any other simulator: no `shutdown all`, no
# `delete unavailable`. Other projects' simulators may be running tests of their own.
#
# Nor does it take the Mac over (D-124). Two simulators per runtime, because what weighs is
# BOOTING one, not playing on it: two at play leave four fifths of the CPU free, while each
# boot takes nearly all of it for a minute or two. They are added one at a time, each only
# if there is room left for it; the tests start one simulator after another on the same
# condition; the load is recorded for the whole run (load.csv) and, if it gets out of
# hand, the run is stopped. The speakers are muted until the end.
set -uo pipefail
{   # Read WHOLE before anything runs: bash reads a script as it goes, and one edited while
    # it is running — by a person or by an agent — would break halfway through.

cd "$(git rev-parse --show-toplevel)" || exit 2

IOS="all"; DEVICE=0; ONLY=""; SHARDS=2; FIRST_SIM=1; BUILD=1; MUTE="${LUMAR_MUTE:-1}"
while [ $# -gt 0 ]; do
  case "$1" in
    --ios)      IOS="${2:-all}"; shift 2 ;;
    --device)   DEVICE=1; shift ;;
    --only)     ONLY="${2:-}"; shift 2 ;;
    --shards)   SHARDS="${2:-2}"; shift 2 ;;
    --first-sim) FIRST_SIM="${2:-1}"; shift 2 ;;
    --no-build) BUILD=0; shift ;;
    --sound)    MUTE=0; shift ;;
    --mute)     MUTE=1; shift ;;     # the default since D-124; still accepted
    --long)     # The soak: sessions several times longer, to reach the rarer states —
                # showdowns, split pots, an opponent going out, the end of a session.
                export BENCH_DECISIONS="${BENCH_DECISIONS:-18}" BENCH_ROUNDS="${BENCH_ROUNDS:-10}" \
                       BENCH_TURNS="${BENCH_TURNS:-8}" BENCH_SPINS="${BENCH_SPINS:-8}"
                shift ;;
    -h|--help)  sed -n '2,44p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "bench: unknown option $1" >&2; exit 2 ;;
  esac
done

RUN_ID="${BENCH_RUN_ID:-$(date +%Y%m%d-%H%M%S)}"
OUT="bench-runs/$RUN_ID"
DD="build/bench/dd"                # derived data: a build product, so it does live in build/
mkdir -p "$OUT/logs" "$OUT/traces"
STARTED=$(date +%s)

# game:TestClass:scenarios — heaviest first, so the shards come out even. The last three
# play nothing: they walk the tables with VoiceOver, and look at them at every text size.
# `rules` walks the Rules section the same way, and looks at it too (D-152).
# The `tutorial…` rows play the tutorials from the offer to the exit: the Riverwood's three
# (D-150), the Skypool's Omaha (D-158), the ClockTower's Stud and Machiavelli (D-159, D-160).
ALL_GAMES="machiavelli:MachiavelliBenchTests:session,doublePress
stud:StudBenchTests:session,doublePress
draw:DrawBenchTests:session,doublePress,colour
omaha:OmahaBenchTests:session,doublePress,colour
texas:TexasBenchTests:session,doublePress,colour,raiseBurst
blackjack:BlackjackBenchTests:session,doublePress,quickWager
roulette:RouletteBenchTests:session,doublePress
tutorialtexas:TexasTutorialBenchTests:lesson,idle,explore
tutorialdraw:DrawTutorialBenchTests:lesson
tutorialblackjack:BlackjackTutorialBenchTests:lesson
tutorialomaha:OmahaTutorialBenchTests:lesson
tutorialstud:StudTutorialBenchTests:lesson
tutorialmachiavelli:MachiavelliTutorialBenchTests:lesson
screens:ScreensBenchTests:audit
readingorder:ReadingOrderBenchTests:
rules:RulesBenchTests:pages,walk
textsizepoker:PokerTextSizeBenchTests:
textsize:TextSizeBenchTests:"

GAMES=""
while IFS= read -r row; do
  game="${row%%:*}"
  if [ -z "$ONLY" ] || printf ',%s,' "$ONLY" | grep -q ",$game,"; then GAMES="$GAMES$row
"; fi
done <<< "$ALL_GAMES"
GAMES="$(printf '%s' "$GAMES" | sed '/^$/d')"
[ -n "$GAMES" ] || { echo "bench: --only matched no game" >&2; exit 2; }

say() { printf '%s\n' "$*"; }
hr()  { say "────────────────────────────────────────────────────────────────"; }

. scripts/lib/sim.sh

# Whatever way this ends — even stopped from outside — nothing of it is left behind: its
# tests end with it, the watch stops, the simulators it booted are shut down, and the
# speakers go back as they were.
udids=""
# shellcheck disable=SC2086
trap 'pkill -f -- "-resultBundlePath $OUT/logs/"; load_watch_end > /dev/null 2>&1; sim_shutdown $udids; mac_quiet_end' EXIT
trap 'exit 130' INT TERM
if [ "$MUTE" = 1 ]; then mac_quiet_begin; fi

WANTED=""
case "$IOS" in
  all)  WANTED="18 27" ;;
  none) WANTED="" ;;
  *)    WANTED="$IOS" ;;
esac

# ── Build once ────────────────────────────────────────────────────────────────
if [ -n "$WANTED" ]; then
  mac_wait_for_room
  if [ "$BUILD" = 1 ]; then
    say "building the app and the bench for the simulator…"
    XCTESTRUN="$(sim_build_for_testing "$DD" "$OUT/logs/build-simulator.log")" || {
      say "bench: the simulator build FAILED — see $OUT/logs/build-simulator.log"
      grep -E "error:" "$OUT/logs/build-simulator.log" | head -10
      exit 1
    }
  else
    XCTESTRUN="$(ls "$DD"/Build/Products/*iphonesimulator*.xctestrun 2>/dev/null | head -1)"
  fi
  [ -n "$XCTESTRUN" ] || { say "bench: no simulator .xctestrun in $DD — run without --no-build"; exit 1; }
fi

# One seed for the whole run: random, but written down, so the run can be replayed.
export BENCH_SEED="${BENCH_SEED:-$(( (RANDOM << 15 | RANDOM) + 1 ))}"
say "run $RUN_ID — seed $BENCH_SEED (replay with BENCH_SEED=$BENCH_SEED)"
printf '%s\n' "$BENCH_SEED" > "$OUT/seed.txt"

# Every BENCH_* variable is forwarded to the test runner.
RUNNER_ENV=("TEST_RUNNER_BENCH_RUN_ID=$RUN_ID")
while IFS='=' read -r name value; do
  case "$name" in BENCH_RUN_ID) ;; BENCH_*) RUNNER_ENV+=("TEST_RUNNER_$name=$value") ;; esac
done < <(env)

FAILED=0
DESTINATIONS=""     # "<label>|<trace dir>|<expects…>" per destination, for the judge

run_shard() {   # label, destination spec, xctestrun, classes…
  local label="$1" destination="$2" testrun="$3"; shift 3
  local only=() cls
  for cls in "$@"; do only+=("-only-testing:LumarLoungeUITests/$cls"); done
  local began; began=$(date +%s)
  env "${RUNNER_ENV[@]}" xcodebuild test-without-building -xctestrun "$testrun" \
      -destination "$destination" "${only[@]}" \
      -resultBundlePath "$OUT/logs/$label.xcresult" > "$OUT/logs/$label.log" 2>&1
  echo "$? $(( $(date +%s) - began ))" > "$OUT/logs/$label.status"
}

# ── Simulator runs, one runtime at a time ─────────────────────────────────────
[ -n "$WANTED" ] && load_watch_begin "$OUT/load.csv" "-resultBundlePath $OUT/logs/"
for major in $WANTED; do
  read -r version runtime <<< "$(sim_runtime_for "$major")"
  if [ -z "${runtime:-}" ]; then
    say "bench: no iOS $major simulator runtime is installed — skipped."
    say "       (runtimes older than iOS 26 install from Xcode → Settings → Components; see D-112)"
    FAILED=1
    continue
  fi
  hr; say "iOS $version — up to $SHARDS simulator(s)"
  expects=""; classes_left=0
  while IFS= read -r row; do
    game="${row%%:*}"; rest="${row#*:}"; classes_left=$((classes_left + 1))
    for scenario in $(printf '%s' "${rest#*:}" | tr ',' ' '); do expects="$expects --expect $game|$scenario"; done
  done <<< "$GAMES"

  # Every simulator exists, has had its first boot, and is up BEFORE any test starts —
  # one at a time, and the next one only while the Mac has room for it (see sim.sh).
  udids=""; count=0
  while [ "$count" -lt "$SHARDS" ] && [ "$count" -lt "$classes_left" ]; do
    if [ "$count" -gt 0 ] && ! mac_has_room; then
      say "  the Mac has no room for simulator $((count + 1)) ($(sim_booted_count) up on the whole Mac, $(sim_cpu_idle)% of the CPU idle, $(mac_memory_free)% of memory free): going on with $count"
      break
    fi
    name="$(sim_name "$version" "$((count + FIRST_SIM))")"
    if udid="$(sim_ensure "$name" "$runtime")"; then
      sim_boot_calmly "$udid"; eval "UDID_$count=\$udid"; udids="$udids $udid"; count=$((count + 1))
    else
      say "bench: could not create simulator «$name»"; FAILED=1; break
    fi
  done
  if [ "$count" = 0 ]; then FAILED=1; continue; fi

  # Distribute the classes round-robin over the simulators there are.
  i=0; n=0
  while [ "$n" -lt "$count" ]; do eval "SHARD_$n=''"; n=$((n + 1)); done
  while IFS= read -r row; do
    rest="${row#*:}"; cls="${rest%%:*}"
    slot=$((i % count)); eval "SHARD_$slot=\"\$SHARD_$slot $cls\""; i=$((i + 1))
  done <<< "$GAMES"

  # Start them one after another. A simulator that is testing costs much more than one
  # that is merely up, so each start waits until the ones before it have shown what they
  # leave free; with nothing to spare it waits for one of them to finish.
  n=0
  while [ "$n" -lt "$count" ]; do
    eval "classes=\$SHARD_$n"; eval "udid=\$UDID_$n"
    if [ "$n" -gt 0 ]; then
      sleep 12
      while [ "$(sim_cpu_idle)" -lt 30 ] && [ "$(ls "$OUT/logs/ios$version-"*.status 2>/dev/null | wc -l)" -lt "$n" ]; do sleep 5; done
    fi
    say "  simulator $((n + 1)):$classes"
    # shellcheck disable=SC2086
    run_shard "ios$version-$((n + 1))" "platform=iOS Simulator,id=$udid" "$XCTESTRUN" $classes &
    SHARD_PIDS="${SHARD_PIDS:-} $!"
    n=$((n + 1))
  done
  # Not a bare `wait`: the load watch is a background job too, and never ends by itself.
  # shellcheck disable=SC2086
  wait $SHARD_PIDS; SHARD_PIDS=""
  # shellcheck disable=SC2086
  sim_shutdown $udids
  used="$udids"; udids=""

  # The traces live in each app container, readable from disk whether or not the
  # simulator is still booted (xcodebuild shuts it down at the end of a run).
  tdir="$OUT/traces/ios$version"; mkdir -p "$tdir"
  for udid in $used; do
    for trace in "$HOME"/Library/Developer/CoreSimulator/Devices/"$udid"/data/Containers/Data/Application/*/Documents/LumarDiagnostics/*.jsonl; do
      [ -f "$trace" ] || continue
      head -1 "$trace" | grep -qF "\"label\":\"$RUN_ID|" && cp "$trace" "$tdir/$(basename "$trace" .jsonl)-${udid:0:8}.jsonl"
    done
  done
  DESTINATIONS="$DESTINATIONS
iOS $version (simulatore)|$tdir|$expects"
done

# ── The phone ─────────────────────────────────────────────────────────────────
if [ "$DEVICE" = 1 ]; then
  hr; say "connected iPhone"
  PHONE="$(xcrun devicectl list devices 2>/dev/null | grep -i 'iPhone' | grep -i 'physical' | grep -viE 'unavailable' \
           | grep -oiE '[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}' | head -1)"
  if [ -z "$PHONE" ]; then
    say "bench: no connected iPhone found (connected, paired, developer mode on?) — skipped."; FAILED=1
  else
    say "building for the device (needs a development signing identity for the team)…"
    if xcodebuild build-for-testing -project LumarLounge.xcodeproj -scheme LumarLounge \
         -destination "platform=iOS,id=$PHONE" -derivedDataPath "$DD-device" \
         -allowProvisioningUpdates DEVELOPMENT_TEAM="${APPLE_TEAM_ID:-D2KQYQ8YU8}" > "$OUT/logs/build-device.log" 2>&1; then
      DEVRUN="$(ls "$DD-device"/Build/Products/*iphoneos*.xctestrun 2>/dev/null | head -1)"
      classes=""; expects=""
      while IFS= read -r row; do
        game="${row%%:*}"; rest="${row#*:}"; classes="$classes ${rest%%:*}"
        for scenario in $(printf '%s' "${rest#*:}" | tr ',' ' '); do expects="$expects --expect $game|$scenario"; done
      done <<< "$GAMES"
      # shellcheck disable=SC2086
      run_shard "device" "platform=iOS,id=$PHONE" "$DEVRUN" $classes
      tdir="$OUT/traces/device"; mkdir -p "$tdir/all"
      xcrun devicectl device copy from --device "$PHONE" --domain-type appDataContainer \
        --domain-identifier com.scabo.lumarlounge --source Documents/LumarDiagnostics \
        --destination "$tdir/all" > "$OUT/logs/device-pull.log" 2>&1
      # Only this run's traces are judged; the player's own recordings are left alone.
      find "$tdir/all" -name '*.jsonl' | while IFS= read -r trace; do
        head -1 "$trace" | grep -qF "\"label\":\"$RUN_ID|" && cp "$trace" "$tdir/"
      done
      rm -rf "$tdir/all"
      DESTINATIONS="$DESTINATIONS
iPhone (dispositivo)|$tdir|$expects"
    else
      say "bench: the device build FAILED — see $OUT/logs/build-device.log"
      grep -E "error:" "$OUT/logs/build-device.log" | head -6
      FAILED=1
    fi
  fi
fi

# ── What it cost the Mac ──────────────────────────────────────────────────────
if [ -n "$WANTED" ]; then hr; say "load"; load_watch_end | tee "$OUT/load.txt"; [ "${PIPESTATUS[0]}" = 0 ] || FAILED=1; fi

# ── Verdict 1: the UI tests ───────────────────────────────────────────────────
hr; say "UI tests"
grep -ah "BENCHLOG|$RUN_ID|" "$OUT"/logs/*.log 2>/dev/null | sed -E 's/^.*BENCHLOG\|//' > "$OUT/benchlog.txt"
for status in "$OUT"/logs/*.status; do
  [ -f "$status" ] || continue
  label="$(basename "$status" .status)"; read -r code seconds < "$status"
  log="$OUT/logs/$label.log"
  passed=$(grep -ac "^Test Case .* passed" "$log" || true); failed=$(grep -ac "^Test Case .* failed" "$log" || true)
  printf '  %-14s %2s passed  %2s failed  %4ss\n' "$label" "$passed" "$failed" "$seconds"
  if [ "$code" != 0 ] || [ "$failed" != 0 ]; then
    FAILED=1
    grep -a -E "error: -\[" "$log" | sed -E 's#^.*/LumarLoungeUITests/##' | cut -c1-260 | sed 's/^/      ✗ /' | head -12
    [ "$passed$failed" = "00" ] && { say "      (no test ran — see $log)"; tail -5 "$log" | sed 's/^/        /'; }
  fi
done

# ── The accessibility audit: what failed, and the declared debt ───────────────
hr; say "accessibility audit"
# LC_ALL=C: in an Italian locale `sort -u` takes «8♠» and «8♥» for the same line.
grep -E '\|audit-(fail|debt)\|' "$OUT/benchlog.txt" | sed -E 's/^.*\|audit-(fail|debt)\|/\1|/' | LC_ALL=C sort -u > "$OUT/audit.txt"
# fields: fail-or-debt | screen | kind | element | description
say "  enforced kinds (element description, trait, hit region of controls): $(grep -c '^fail|' "$OUT/audit.txt" || true) finding(s)"
say "  recorded as declared debt, distinct findings per kind:"
grep '^debt|' "$OUT/audit.txt" | awk -F'|' '{ n[$3]++ } END { for (k in n) printf "    %-20s %d\n", k, n[k] }' | sort

# ── Known defects: seen again, or not ─────────────────────────────────────────
# Defects the project knows about and has not decided to fix (ROADMAP.md). Checked
# on every run and printed here, so they are neither forgotten nor a red herring.
if grep -q '|known-defect|' "$OUT/benchlog.txt"; then
  hr; say "known defects (reported, not failed — see ROADMAP.md)"
  grep '|known-defect|' "$OUT/benchlog.txt" | sed -E 's/^.*\|known-defect\|//' \
    | awk -F'|' '{ total[$1]++; if ($2 == "seen") seen[$1]++ } END { for (k in total) printf "  %-42s seen in %d of %d check(s)\n", k, seen[k] + 0, total[k] }' | sort
else
  hr; say "known defects: none on the list"
fi

# ── Verdict 2: the traces ─────────────────────────────────────────────────────
hr; say "traces"
swift build --product trace-check > "$OUT/logs/trace-check-build.log" 2>&1 || { say "bench: trace-check did not build"; FAILED=1; }
: > "$OUT/traces.md"
while IFS='|' read -r where tdir expects; do
  [ -n "${tdir:-}" ] || continue
  say "  $where"
  # The classes that only look at the screen, or walk it, leave no session to judge.
  if [ -z "${expects// /}" ]; then say "    nothing played in this run: no trace to judge"; continue; fi
  printf '\n### %s\n\n' "$where" >> "$OUT/traces.md"
  # shellcheck disable=SC2086
  if ! swift run --skip-build trace-check --run "$RUN_ID" $expects --markdown "$OUT/traces-part.md" "$tdir" > "$OUT/logs/trace-check.txt" 2>&1; then FAILED=1; fi
  sed 's/^/    /' "$OUT/logs/trace-check.txt"
  cat "$OUT/logs/trace-check.txt" >> "$OUT/trace-check.txt"
  [ -f "$OUT/traces-part.md" ] && cat "$OUT/traces-part.md" >> "$OUT/traces.md" && rm -f "$OUT/traces-part.md"
done <<< "$DESTINATIONS"

hr
# Runs are kept until a person deletes them, so the folder says how big it has grown.
say "kept in bench-runs/: $(find bench-runs/ -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ') run(s), $(du -sh bench-runs/ | cut -f1 | tr -d ' ') — nothing deletes them by itself"
ELAPSED=$(( $(date +%s) - STARTED ))
if [ "$FAILED" = 0 ]; then say "bench: PASSED in ${ELAPSED}s — $OUT"; else say "bench: FAILED in ${ELAPSED}s — $OUT"; fi
exit "$FAILED"
}
