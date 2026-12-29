#!/usr/bin/env bash
# check-docs.sh — keep the persistent documentation honest (D-113).
#
# Five cheap checks, run in the fast test tier:
#   1. CLAUDE.md stays under 200 lines. It is loaded whole at every session start;
#      past that length it costs context and its rules get less attention.
#   2. Every path-scoped rule in .claude/rules/ has parseable `paths:` frontmatter
#      and stays under the on-demand size limit. A rule whose frontmatter does not
#      parse is silently loaded in EVERY session — the opposite of the intent.
#   3. The decision index matches the decision files.
#   4. Every relative Markdown link in the docs points at a file that exists.
#   5. The tutorial strings are what the tutorial scripts say (D-148): the scripts in
#      docs/tutorial/ are the source, and the app must not drift from them.
#
# Usage:  scripts/check-docs.sh
set -uo pipefail

cd "$(git rev-parse --show-toplevel)" || exit 2
problems=0
note() { printf '  ✗ %s\n' "$1"; problems=$((problems + 1)); }

# 1 ── CLAUDE.md length ───────────────────────────────────────────────────────
MAX_CLAUDE_LINES=200
n="$(wc -l < CLAUDE.md | tr -d ' ')"
[ "$n" -le "$MAX_CLAUDE_LINES" ] \
  || note "CLAUDE.md is $n lines (limit $MAX_CLAUDE_LINES): move module-specific text to .claude/rules/, explanation to docs/conventions/"

# 2 ── path-scoped rules ──────────────────────────────────────────────────────
MAX_RULE_CHARS=40000
for f in .claude/rules/*.md; do
  [ -e "$f" ] || continue
  [ "$(sed -n '1p' "$f")" = "---" ] || { note "$f: no frontmatter — it would load in every session"; continue; }
  # The frontmatter block is lines 2…(second '---' − 1).
  end="$(awk 'NR > 1 && $0 == "---" { print NR; exit }' "$f")"
  [ -n "$end" ] || { note "$f: frontmatter is not closed"; continue; }
  fm="$(sed -n "2,$((end - 1))p" "$f")"
  printf '%s\n' "$fm" | sed -n '1p' | grep -qx 'paths:' || note "$f: frontmatter must start with 'paths:'"
  bad="$(printf '%s\n' "$fm" | tail -n +2 | grep -vE '^  - "[^"]+"$' || true)"
  [ -z "$bad" ] || note "$f: every path must be written as:   - \"glob\"   (found: $(printf '%s' "$bad" | head -1))"
  # Every glob must match at least one tracked file, or the rule can never load.
  while IFS= read -r glob; do
    [ -n "$glob" ] || continue
    pattern="${glob#/}"
    if [ "$glob" != "$pattern" ]; then
      hits="$(git ls-files -- ":(glob)$pattern" | grep -vc '/' || true)"   # leading "/" = top level only
    else
      hits="$(git ls-files -- ":(glob)$pattern" | wc -l | tr -d ' ')"
    fi
    [ "${hits:-0}" -gt 0 ] || note "$f: path \"$glob\" matches no tracked file"
  done < <(printf '%s\n' "$fm" | tail -n +2 | sed -E 's/^  - "(.*)"$/\1/')
  chars="$(wc -m < "$f" | tr -d ' ')"
  [ "$chars" -le "$MAX_RULE_CHARS" ] || note "$f is $chars characters (on-demand limit $MAX_RULE_CHARS): the tail would be dropped"
done

# 3 ── decision index ─────────────────────────────────────────────────────────
scripts/decisions-index.sh --check >/dev/null 2>&1 \
  || note "docs/decisions/README.md is out of date or the log is malformed — run scripts/decisions-index.sh"

# 4 ── relative links ─────────────────────────────────────────────────────────
# Tracked Markdown, plus anything staged or new. Fenced code blocks are skipped:
# a `](path)` inside one is an example, not a link.
while IFS= read -r -d '' f; do
  [ -f "$f" ] || continue
  dir="$(dirname "$f")"
  while IFS= read -r target; do
    target="${target%%#*}"                      # drop the anchor
    [ -n "$target" ] || continue
    case "$target" in
      http://*|https://*|mailto:*) continue ;;
    esac
    [ -e "$dir/$target" ] || note "$f links to a missing file: $target"
  done < <(awk '/^```/ { fence = !fence; next } !fence' "$f" \
           | grep -oE '\]\([^) ]+\)' | sed -E 's/^\]\((.*)\)$/\1/')
done < <(git ls-files -z --cached --others --exclude-standard -- '*.md')

# 5 ── the tutorial scripts and the strings made from them ─────────────────────
if ! python3 -I docs/tutorial/strumenti/stringhe.py --verifica > /dev/null 2>&1; then
  note "the tutorial strings are not what docs/tutorial/copione-*.md say — run: python3 -I docs/tutorial/strumenti/stringhe.py"
fi

if [ "$problems" -gt 0 ]; then
  echo; echo "docs: $problems problem(s)."
  exit 1
fi
echo "docs: clean (CLAUDE.md $n lines; $(ls .claude/rules/*.md 2>/dev/null | wc -l | tr -d ' ') rules; $(ls docs/decisions/D-[0-9][0-9][0-9].md | wc -l | tr -d ' ') decisions; links resolve)"
