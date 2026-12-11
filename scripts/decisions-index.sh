#!/usr/bin/env bash
# decisions-index.sh — keep docs/decisions/README.md's index in step with the
# decision files, and check the log is well-formed (D-113).
#
# The decision log lives in docs/decisions/, one file per decision (D-NNN.md).
# The index is GENERATED from the files' own headings: nobody retypes a title,
# so the index cannot drift from the decision it points to.
#
# Usage:
#   scripts/decisions-index.sh           # rewrite the generated block in README.md
#   scripts/decisions-index.sh --check   # fail if README.md is out of date (fast tier)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
DIR="docs/decisions"
README="$DIR/README.md"
BEGIN="<!-- BEGIN GENERATED INDEX — scripts/decisions-index.sh -->"
END="<!-- END GENERATED INDEX -->"

problems=0
note() { echo "  ✗ $1" >&2; problems=$((problems + 1)); }

generate() {
  local f id expected n=0 first rest title
  for f in "$DIR"/D-[0-9][0-9][0-9].md; do
    n=$((n + 1))
    id="$(basename "$f" .md)"
    expected="$(printf 'D-%03d' "$n")"
    [ "$id" = "$expected" ] || note "numbering gap: found $id where $expected was expected"

    first="$(head -1 "$f")"
    case "$first" in
      "### $id — "*) title="${first#"### $id — "}" ;;
      *) note "$f does not open with '### $id — …'"; title="$first" ;;
    esac
    printf -- '- [%s](%s.md) — %s\n' "$id" "$id" "$title"

    # Addenda, closures and lesson blocks filed under this decision.
    while IFS= read -r rest; do
      [ -n "$rest" ] || continue
      printf -- '  - ↳ %s\n' "${rest#"### "}"
    done < <(tail -n +2 "$f" | grep -E '^### ' || true)
  done
  [ "$n" -gt 0 ] || note "no decision files found in $DIR"
}

block="$(generate)"
[ "$problems" -eq 0 ] || { echo "decision log: $problems problem(s)." >&2; exit 1; }

grep -qF "$BEGIN" "$README" && grep -qF "$END" "$README" \
  || { echo "decision log: markers missing in $README" >&2; exit 1; }

new="$(awk -v b="$BEGIN" -v e="$END" -v blockfile=/dev/stdin '
  BEGIN { while ((getline line < blockfile) > 0) block = block line "\n" }
  $0 == b { print; printf "%s", block; skip = 1; next }
  $0 == e { skip = 0 }
  !skip { print }
' "$README" <<< "$block")"

if [ "${1:-}" = "--check" ]; then
  if [ "$new" != "$(cat "$README")" ]; then
    echo "decision log: $README is out of date — run scripts/decisions-index.sh" >&2
    exit 1
  fi
  echo "decision log: index in step ($(ls "$DIR"/D-[0-9][0-9][0-9].md | wc -l | tr -d ' ') decisions)"
else
  printf '%s\n' "$new" > "$README"
  echo "decision log: index rewritten ($(ls "$DIR"/D-[0-9][0-9][0-9].md | wc -l | tr -d ' ') decisions)"
fi
