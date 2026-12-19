#!/usr/bin/env bash
# check-repo-hygiene.sh — this repository is PUBLIC (D-111).
#
# Fails if something that must never be published is tracked, or is about to be:
# keys, device identifiers, raw diagnostic traces, build products, or a stray
# file dropped in the repo root by a mistyped command.
#
# Why it exists: on 2026-07-19 a file literally named "-" (a tool's output
# redirected to the wrong place) holding two device UDIDs was swept into a commit
# by a blanket `git add`, and sat in the public repo for five months. Nothing
# looked at what was being added. Now something does, twice: as a pre-commit hook
# (blocks the commit) and as the first step of the fast test tier (catches a
# clone where the hook was never installed).
#
# Usage:
#   scripts/check-repo-hygiene.sh             # every tracked file (fast tier)
#   scripts/check-repo-hygiene.sh --staged    # only what is staged (pre-commit)
#   scripts/check-repo-hygiene.sh --self-test # prove the detectors still detect
#
# Install the hook once per clone:  git config core.hooksPath .githooks
set -uo pipefail

cd "$(git rev-parse --show-toplevel)" || exit 2

MODE="tracked"
case "${1:-}" in
  --staged)    MODE="staged" ;;
  --self-test) MODE="selftest" ;;
  "")          ;;
  *) echo "usage: $0 [--staged|--self-test]" >&2; exit 2 ;;
esac

# ── 1. The root is a closed set ──────────────────────────────────────────────
# Every top-level entry is listed here on purpose. A new one is a deliberate act
# (edit this list in the same commit), never a side effect of a command that
# wrote its output to the wrong place.
ROOT_ALLOWED=(
  .claude .githooks .gitignore
  App Audio GameEngine GameWorld UI
  Tests LumarLoungeUITests Resources Tools
  LumarLounge.xcodeproj Package.swift
  Gemfile Gemfile.lock fastlane scripts
  docs README.md CLAUDE.md CONVENTIONS.md ROADMAP.md
)

# ── 2. Paths that are never committed, whatever they contain ─────────────────
# (.gitignore already covers most of these; a forced `git add -f` does not get
# past this list.)
FORBIDDEN_PATHS='(^|/)(diagnostics-traces|bench-runs|audio_incoming|DerivedData|\.build)/|\.(jsonl|xcresult|xcarchive|ipa|p8|p12|cer|mobileprovision|trace)$|(^|/)\.env($|\.)'
FORBIDDEN_PATH_EXCEPTIONS='(^|/)\.env\.example$'

# ── 3. Content that is never committed ───────────────────────────────────────
# Each entry: "label<TAB>extended regex". Hex boundaries are spelled out because
# `\b` is not portable across grep engines.
H='0-9A-Fa-f'
# Every Apple .p8 starts with the same base64 bytes. The prefix is assembled from
# two halves so this file does not contain the very literal it looks for.
P8_PREFIX='MIGTAgEAMBMGByq''GSM49'
CONTENT_RULES=(
  "iOS device UDID	(^|[^${H}])[${H}]{8}-[${H}]{16}([^${H}-]|\$)"
  "40-hex identifier (legacy UDID; write commit hashes in short form)	(^|[^${H}])[${H}]{40}([^${H}]|\$)"
  "UUID (CoreDevice / simulator identifier, App Store Connect issuer)	(^|[^${H}-])[${H}]{8}-[${H}]{4}-[${H}]{4}-[${H}]{4}-[${H}]{12}([^${H}-]|\$)"
  "PEM private key	-----BEGIN [A-Z ]*PRIVATE KEY-----"
  "base64 PKCS#8 EC private key (an Apple .p8)	${P8_PREFIX}"
  "App Store Connect key file name (it carries the Key ID)	AuthKey_[A-Z0-9]{10}([^A-Z0-9]|\$)"
  "App Store Connect Key ID assigned in clear	API_KEY_ID[\"']?[[:space:]]*[=:][[:space:]]*[\"']?[A-Z0-9]{10}([^A-Z0-9]|\$)"
)

failures=0
fail() { printf '  ✗ %s\n' "$1"; failures=$((failures + 1)); }

# The files under examination, NUL-separated on stdout.
list_files() {
  if [ "$MODE" = "staged" ]; then
    git diff --cached --name-only -z --diff-filter=ACMR
  else
    git ls-files -z
  fi
}

check_paths() {
  local path top allowed a
  while IFS= read -r -d '' path; do
    top="${path%%/*}"
    allowed=0
    for a in "${ROOT_ALLOWED[@]}"; do
      [ "$top" = "$a" ] && { allowed=1; break; }
    done
    [ "$allowed" = 1 ] || fail "unexpected entry in the repo root: '$top' (from '$path'). If it belongs there, add it to ROOT_ALLOWED in $0."

    if printf '%s' "$path" | grep -qE "$FORBIDDEN_PATHS" \
       && ! printf '%s' "$path" | grep -qE "$FORBIDDEN_PATH_EXCEPTIONS"; then
      fail "forbidden path: '$path' (traces, keys and build products stay out of the repo)."
    fi
  done < <(list_files)
}

check_content() {
  local rule label regex hits
  # `git grep --cached` reads the INDEX, so in --staged mode it sees exactly what
  # the commit would contain, not what happens to be in the working tree.
  local -a scope=()
  if [ "$MODE" = "staged" ]; then
    while IFS= read -r -d '' p; do scope+=("$p"); done < <(list_files)
    [ "${#scope[@]}" -eq 0 ] && return 0
  fi
  for rule in "${CONTENT_RULES[@]}"; do
    label="${rule%%	*}"
    regex="${rule#*	}"
    if [ "$MODE" = "staged" ]; then
      hits="$(git grep --cached -nIE -e "$regex" -- "${scope[@]}" 2>/dev/null)"
    else
      hits="$(git grep -nIE -e "$regex" 2>/dev/null)"
    fi
    [ -z "$hits" ] && continue
    # Report file:line only — never echo the matched value back to a terminal or log.
    while IFS= read -r line; do
      fail "$label in $(printf '%s' "$line" | cut -d: -f1,2)"
    done <<< "$hits"
  done
}

self_test() {
  # Synthetic values are assembled at run time so this file never contains a
  # literal that its own rules would flag.
  local tmp ok=1 z8 z16 z4 z12 z40 sample rule label regex n=0
  z8="$(printf '%08d' 0)"; z16="$(printf '%016d' 0)"; z4="$(printf '%04d' 0)"
  z12="$(printf '%012d' 0)"; z40="$(printf '%040d' 0)"
  local -a samples=(
    "[\"${z8}-${z16}\"]"
    "udid ${z40}."
    "id ${z8}-${z4}-${z4}-${z4}-${z12} end"
    "-----BEGIN PRIVATE$(printf ' ')KEY-----"
    "MIGTAgEAMBMGByq$(printf 'GSM49')AgEG"
    "AuthKey_$(printf 'ABCDE')12345.p8"
    "APP_STORE_CONNECT_API_KEY_ID=$(printf 'ABCDE')12345"
  )
  for rule in "${CONTENT_RULES[@]}"; do
    label="${rule%%	*}"; regex="${rule#*	}"; sample="${samples[$n]}"
    if printf '%s\n' "$sample" | grep -qE -e "$regex"; then
      printf '  ✓ detects: %s\n' "$label"
    else
      printf '  ✗ MISSES: %s\n' "$label"; ok=0
    fi
    n=$((n + 1))
  done
  # Negative controls: things that legitimately live in the repo must not trip.
  local -a clean=(
    "sha256=79534185e6a777888d88628b14b6a1fdf5154a603f285f80b1753e1908e0bf48"
    "commit f18be01 fixed it"
    "content.include?(\"BEGIN PRIVATE KEY\")"
    "13B07F961A680F5B00A75B9A /* LumarLounge.app */"
    "APP_STORE_CONNECT_API_KEY_ID=<KEY_ID>"
    "AuthKey_<KEY_ID>.p8"
    "key_id = ENV[\"APP_STORE_CONNECT_API_KEY_ID\"]"
  )
  for sample in "${clean[@]}"; do
    for rule in "${CONTENT_RULES[@]}"; do
      regex="${rule#*	}"
      if printf '%s\n' "$sample" | grep -qE -e "$regex"; then
        printf '  ✗ FALSE POSITIVE on: %s\n' "$sample"; ok=0
      fi
    done
  done
  for sample in "diagnostics-traces/phase2/trace-1.jsonl" "build/export/LumarLounge.ipa" "fastlane/.env" "AuthKey_X.p8"; do
    printf '%s' "$sample" | grep -qE "$FORBIDDEN_PATHS" || { printf '  ✗ MISSES path: %s\n' "$sample"; ok=0; }
  done
  printf '%s' "fastlane/.env.example" | grep -qE "$FORBIDDEN_PATH_EXCEPTIONS" || { printf '  ✗ .env.example not exempted\n'; ok=0; }
  [ "$ok" = 1 ] && { echo "hygiene self-test: OK"; return 0; }
  echo "hygiene self-test: FAILED"; return 1
}

if [ "$MODE" = "selftest" ]; then
  self_test; exit $?
fi

check_paths
check_content

if [ "$failures" -gt 0 ]; then
  echo
  echo "repo hygiene: $failures problem(s). This repo is public — fix them before committing."
  [ "$MODE" = "staged" ] && echo "(unstage with: git restore --staged <file>)"
  exit 1
fi

if [ "$MODE" = "tracked" ] && [ "$(git config --get core.hooksPath 2>/dev/null)" != ".githooks" ]; then
  echo "repo hygiene: clean — but the pre-commit hook is NOT installed in this clone."
  echo "  run once:  git config core.hooksPath .githooks"
else
  echo "repo hygiene: clean ($MODE)"
fi
