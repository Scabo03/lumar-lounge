"""Count the characters of the croupier's phrases in a tutorial script (docs/tutorial/copione-*.md).

On ElevenLabs every character sent is a credit, so the script's own numbers come from here and
not from an estimate. A phrase is whatever stands between « and » on a quoted line that opens
with one of the three markers below; nothing else in the document is counted (the educational
labels of the dimmed buttons are said by VoiceOver, not by the croupier).

Usage:  python3 -I docs/tutorial/strumenti/conta.py docs/tutorial/copione-texas.md [--frasi]
        python3 -I docs/tutorial/strumenti/conta.py docs/tutorial/copione-texas.md --scrivi

`--scrivi` rewrites the script's own count, the block between its two `conteggio` markers.

A step is a letter and a number: T00 Texas, D00 Draw, B00 Blackjack, O00 Omaha, S00 Stud, M00 Machiavelli.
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
        heading = re.match(r"^### ([A-Z]\d+)", line)
        if heading:
            step = heading.group(1)
        for marker, kind in MARKERS.items():
            if line.startswith(marker):
                text = re.search(r"«(.*)»", line)
                if not text:
                    raise SystemExit(f"{path}: {step}: marker without a phrase: {line.strip()}")
                yield step, kind, text.group(1)


NAMES = {"texas": "Il Texas", "draw": "Il Draw", "blackjack": "Il Blackjack", "omaha": "L'Omaha",
         "stud": "Lo Stud", "machiavelli": "Il Machiavelli"}
KINDS = [("dice", "dicono soltanto"), ("premi", "chiedono di premere"), ("trova", "di trovare"),
         ("scegli", "di scegliere"), ("regola", "di regolare")]
ROWS = [("principale", "Frasi principali"), ("prima ripetizione", "Prime ripetizioni"),
        ("seconda ripetizione", "Seconde ripetizioni")]


def thousands(n):
    return f"{n:,}".replace(",", ".")


def block(path):
    """The script's count as it is written in the script itself."""
    game = re.search(r"copione-(\w+)\.md$", path).group(1)
    totals, counts, longest = {}, {}, (0, "", "")
    for step, kind, text in phrases(path):
        totals[kind] = totals.get(kind, 0) + len(text)
        counts[kind] = counts.get(kind, 0) + 1
        if len(text) > longest[0]:
            longest = (len(text), step, kind)
    kinds = {}
    for line in open(path, encoding="utf-8"):
        heading = re.match(r"^### [A-Z]\d+ · (\w+) · ", line)
        if heading:
            kinds[heading.group(1)] = kinds.get(heading.group(1), 0) + 1
    lines = [f"### {NAMES[game]}, contato", "", "| | Frasi | Caratteri | Media |", "|---|---|---|---|"]
    for kind, label in ROWS:
        lines.append(f"| {label} | {counts[kind]} | {thousands(totals[kind])} | {totals[kind] / counts[kind]:.0f} |")
    lines.append(f"| **In tutto** | **{sum(counts.values())}** | **{thousands(sum(totals.values()))}** | |")
    which = {"principale": "la frase principale", "prima ripetizione": "la prima ripetizione",
             "seconda ripetizione": "la seconda ripetizione"}[longest[2]]
    parts = ", ".join(f"{kinds[k]} {label}" for k, label in KINDS if kinds.get(k))
    lines += ["", f"I passi sono {sum(kinds.values())}: {parts}. La frase più lunga ha {longest[0]} caratteri "
                  f"({which} di {longest[1]}). Le etichette dei pulsanti oscurati non sono contate: le dice "
                  "VoiceOver e non costano crediti."]
    return "\n".join(lines)


def write(path):
    begin, end = "<!-- conteggio:inizio -->", "<!-- conteggio:fine -->"
    text = open(path, encoding="utf-8").read()
    if begin not in text or end not in text:
        raise SystemExit(f"{path}: no conteggio markers")
    head, _, rest = text.partition(begin)
    _, _, tail = rest.partition(end)
    # The count is taken BEFORE the file is opened for writing: opening it empties it.
    counted = block(path)
    with open(path, "w", encoding="utf-8") as out:
        out.write(head + begin + "\n" + counted + "\n" + end + tail)


def main():
    path = sys.argv[1]
    if "--scrivi" in sys.argv:
        write(path)
        return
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
