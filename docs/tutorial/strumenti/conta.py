"""Count the characters of the croupier's phrases in a tutorial script (docs/tutorial/copione-*.md).

On ElevenLabs every character sent is a credit, so the script's own numbers come from here and
not from an estimate. A phrase is whatever stands between « and » on a quoted line that opens
with one of the three markers below; nothing else in the document is counted (the educational
labels of the dimmed buttons are said by VoiceOver, not by the croupier).

Usage:  python3 -I docs/tutorial/strumenti/conta.py docs/tutorial/copione-texas.md [--frasi]

A step is T00, D00 or B00: Texas, Draw, Blackjack.
"""
import re
import sys

MARKERS = {
    "> **Croupier:**": "principale",
    "> **Prima ripetizione:**": "prima ripetizione",
    "> **Seconda ripetizione:**": "seconda ripetizione",
}


def phrases(path):
    step = None
    for line in open(path, encoding="utf-8"):
        heading = re.match(r"^### ([TDB]\d+)", line)
        if heading:
            step = heading.group(1)
        for marker, kind in MARKERS.items():
            if line.startswith(marker):
                text = re.search(r"«(.*)»", line)
                if not text:
                    raise SystemExit(f"{path}: {step}: marker without a phrase: {line.strip()}")
                yield step, kind, text.group(1)


def main():
    path = sys.argv[1]
    show = "--frasi" in sys.argv
    totals, counts, longest, steps = {}, {}, (0, ""), set()
    for step, kind, text in phrases(path):
        n = len(text)
        totals[kind] = totals.get(kind, 0) + n
        counts[kind] = counts.get(kind, 0) + 1
        steps.add(step)
        if n > longest[0]:
            longest = (n, f"{step} ({kind})")
        if show:
            print(f"{step}\t{kind}\t{n}\t{text}")
    print(f"passi con almeno una frase: {len(steps)}")
    for kind in MARKERS.values():
        if kind in totals:
            print(f"{kind:20s} {counts[kind]:3d} frasi  {totals[kind]:6d} caratteri  "
                  f"(media {totals[kind] / counts[kind]:.0f})")
    total, number = sum(totals.values()), sum(counts.values())
    print(f"{'in tutto':20s} {number:3d} frasi  {total:6d} caratteri")
    print(f"la frase più lunga: {longest[0]} caratteri, {longest[1]}")


if __name__ == "__main__":
    main()
