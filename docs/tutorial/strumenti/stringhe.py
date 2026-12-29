"""From the tutorial scripts (docs/tutorial/copione-*.md) to what the app and the voice need.

A script is the single source of every word the croupier says in a tutorial and of every
educational label on a dimmed button. This tool reads the scripts and writes, from them alone:

  * the tutorial block of Resources/it.lproj/Localizable.strings — phrases, repetitions, labels,
    the text shown at the two choices, and which clip says each phrase;
  * the same block of Resources/en.lproj/Localizable.strings, from the translations in
    docs/tutorial/traduzioni-en.json (keyed by the Italian text, so a phrase that changes loses its
    translation and the tool says so);
  * the production recipes of the voice, docs/audio/riverwood-croupier/frasi-<game>.json: one
    request per DISTINCT phrase, with its file name and its seed (D-146).

EVERY TEXT HAS THREE WRITINGS (docs/tutorial/meccanismo.md, §11), and the script holds the one the
voice says:

  * the VOICE text — the script as written — goes to ElevenLabs;
  * the SHOWN text — subtitles, the card of a dimmed button — is the script with the names the
    screen shows: at Blackjack "Carta" is written Hit, "Resa" Surrender, "Puntata massima" Max;
  * the SAID text — what VoiceOver reads when there is no clip, and every label — is the script in
    the phonetic spellings the game already uses (cek, col, fohld, ol-in, …).

In the strings a key holds the SHOWN text and `<key>.say` the SAID one, only where they differ.
`<key>.clip` names the audio file; it exists in Italian only, so in English a phrase is always
synthesised (meccanismo, §15).

Usage:
  python3 -I docs/tutorial/strumenti/stringhe.py             # write everything
  python3 -I docs/tutorial/strumenti/stringhe.py --verifica  # exit 1 if anything would change
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[3]
GAMES = ["texas", "draw", "blackjack"]
SEED_BASE = {"texas": 5000, "draw": 15000, "blackjack": 25000}
KINDS = {"> **Croupier:**": ("main", "m", 0),
         "> **Prima ripetizione:**": ("rep1", "r1", 1),
         "> **Seconda ripetizione:**": ("rep2", "r2", 2)}
BEGIN = "/* tutorial:inizio — scritto da docs/tutorial/strumenti/stringhe.py: non modificare a mano */"
END = "/* tutorial:fine */"

# The few phrases that carry a tone tag, in front of the whole phrase (D-146): the three welcomes.
# This croupier stays rather neutral; a tag is spent only where it is really needed.
TAGS = {("texas", "T01", "main"): "warm", ("draw", "D01", "main"): "warm", ("blackjack", "B01", "main"): "warm"}

# What the screen shows where the voice says something else (Blackjack, D-095).
SHOWN = {"blackjack": [(r"\bPuntata massima\b", "Max"), (r"\bCarta\b", "Hit"), (r"\bResa\b", "Surrender")]}

# The phonetic spellings VoiceOver's Italian voice needs (docs/conventions/fonetica.md). Raise,
# Stand, Double, Split and blackjack are read well as they are written (D-060, D-095).
SAID = [(r"\bCheck\b", "cek"), (r"\bCall\b", "col"), (r"\bFold\b", "fohld"), (r"\bBet\b", "bett"),
        (r"\bAll-in\b", "Ol-in"), (r"\ball-in\b", "ol-in"),
        (r"\bfoldare\b", "fouldare"), (r"\bfolderebbe\b", "foulderebbe"), (r"\bfoldano\b", "fouldano"),
        (r"\bShowdown\b", "Sciodaun"), (r"\bshowdown\b", "sciodaun"),
        (r"\bsmall blind\b", "smòl blaind"), (r"\bbig blind\b", "big blaind"), (r"\bturn\b", "tern")]

# The names a script gives to the controls of a dimmed-label list, and the ids the app knows.
CONTROLS = {
    "Check": "checkcall", "Call": "checkcall", "Check o Call": "checkcall", "Fold": "fold",
    "Raise": "raise", "Bet": "bet", "All-in": "allin", "Annulla": "cancel",
    "La conferma": "confirm", "La conferma, sotto 110": "confirm.low", "La conferma, sopra 110": "confirm.high",
    "La conferma, con un'altra selezione": "confirm",
    "I due re": "keep", "I quattro cuori": "keep",
    "Carta": "hit", "Stand": "stand", "Double": "double", "Split": "split", "Resa": "surrender",
    "Meno": "minus", "Più": "plus", "Puntata massima": "max",
    "Punta, sotto 40": "confirm.low", "Punta, sopra 40": "confirm.high",
}


def apply(rules, text):
    for pattern, replacement in rules:
        text = re.sub(pattern, replacement, text)
    return text


def quoted(line, where):
    found = re.search(r"«(.*)»", line)
    if not found:
        raise SystemExit(f"{where}: no «…» in: {line.strip()}")
    return found.group(1)


def split_names(names, where):
    """'Meno, Più, Puntata massima' → the three; 'La conferma, sotto 110' → itself."""
    if names in CONTROLS:
        return [names]
    parts = [p.strip() for p in names.split(",")]
    for part in parts:
        if part not in CONTROLS:
            raise SystemExit(f"{where}: unknown control «{part}» in a dimmed-label list")
    return parts


def read(game):
    """A script as data: its state labels and its steps, in order."""
    path = ROOT / "docs" / "tutorial" / f"copione-{game}.md"
    sets, steps, step, in_dimmed = {}, [], None, False
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.rstrip()
        row = re.match(r"^\| `([a-z-]+)` \| «(.*)» \|$", line)
        if row:
            sets[row.group(1)] = row.group(2)
            continue
        heading = re.match(r"^### ([TDB]\d+) · (\w+) · (.+)$", line)
        if heading:
            step = {"id": heading.group(1), "kind": heading.group(2), "name": heading.group(3),
                    "phrases": {}, "labels": [], "choice": None}
            steps.append(step)
            in_dimmed = False
            continue
        if line.startswith("## "):
            step, in_dimmed = None, False
            continue
        if step is None:
            continue
        where = f"{path.name}: {step['id']}"
        for marker, (kind, _, _) in KINDS.items():
            if line.startswith(marker):
                step["phrases"][kind] = quoted(line, where)
        if line.startswith("**Sullo schermo.**"):
            step["choice"] = quoted(line, where)
        if line.startswith("**Oscurati.**"):
            in_dimmed = True
            continue
        if in_dimmed and line.startswith("- "):
            names, _, rest = line[2:].partition(": «")
            if not rest:
                raise SystemExit(f"{where}: a dimmed-label line needs «…»: {line}")
            text = quoted(line, where)
            for name in split_names(names.strip(), where):
                step["labels"].append((CONTROLS[name], text))
        elif in_dimmed and line and not line.startswith("- "):
            in_dimmed = False
    for step in steps:
        if "main" not in step["phrases"]:
            raise SystemExit(f"{path.name}: {step['id']} has no phrase")
    return sets, steps


def build():
    """Everything the scripts say: strings (Italian), the texts to translate, the recipes."""
    italian, voice_texts, recipes = [], [], {}
    clips = {}                      # voice text → the clip that says it, shared by the three games
    for game in GAMES:
        sets, steps = read(game)
        shown = lambda t, g=game: apply(SHOWN.get(g, []), t)

        def entry(key, text):
            show, say = shown(text), apply(SAID, text)
            italian.append((key, show))
            if say != show:
                italian.append((key + ".say", say))
            voice_texts.append((key, text))

        italian.append((None, f"--- {game} ---"))
        for name, text in sets.items():
            entry(f"tutorial.{game}.label.{name}", text)
        samples = []
        for step in steps:
            sid = step["id"].lower()
            number = int(step["id"][1:])
            for marker, (kind, short, offset) in KINDS.items():
                text = step["phrases"].get(kind)
                if text is None:
                    continue
                key = f"tutorial.{game}.{sid}.{kind}"
                entry(key, text)
                if text not in clips:
                    clips[text] = f"tut_rw_{game}_{sid}_{short}"
                    tag = TAGS.get((game, step["id"], kind))
                    samples.append({"file": clips[text], "key": key, "step": step["id"], "kind": kind,
                                    "seed": SEED_BASE[game] + 10 * number + offset,
                                    "text": f"[{tag}] {text}" if tag else text})
                italian.append((key + ".clip", clips[text]))
            if step["choice"]:
                italian.append((f"tutorial.{game}.{sid}.choice", step["choice"]))
                voice_texts.append((f"tutorial.{game}.{sid}.choice", step["choice"]))
            for control, text in step["labels"]:
                entry(f"tutorial.{game}.{sid}.{control}", text)
        recipes[game] = samples
    return italian, voice_texts, recipes


def escape(text):
    return text.replace("\\", "\\\\").replace('"', '\\"')


def block(entries):
    lines = [BEGIN]
    for key, value in entries:
        lines.append(f"/* {value} */" if key is None else f'"{key}" = "{escape(value)}";')
    lines.append(END)
    return "\n".join(lines)


def spliced(path, text):
    """The strings file with its tutorial block replaced (or appended, the first time)."""
    old = path.read_text(encoding="utf-8")
    if BEGIN in old:
        head, _, rest = old.partition(BEGIN)
        _, _, tail = rest.partition(END)
        return head + text + tail
    return old.rstrip("\n") + "\n\n" + text + "\n"


def main():
    check = "--verifica" in sys.argv
    italian, voice_texts, recipes = build()

    translations_path = ROOT / "docs" / "tutorial" / "traduzioni-en.json"
    translations = json.loads(translations_path.read_text(encoding="utf-8")) if translations_path.exists() else {}
    english, missing = [], []
    for key, text in voice_texts:
        if text in translations:
            english.append((key, translations[text]))
        else:
            missing.append(text)
    stale = sorted(set(translations) - {text for _, text in voice_texts})
    if missing:
        unique = list(dict.fromkeys(missing))
        print(f"stringhe: {len(unique)} text(s) have no English translation in {translations_path.name}:")
        for text in unique[:400]:
            print("  " + json.dumps(text, ensure_ascii=False))
    for text in stale:
        print(f"stringhe: translation of a text no script has any more: {text[:70]}")

    outputs = {
        ROOT / "Resources" / "it.lproj" / "Localizable.strings": None,
        ROOT / "Resources" / "en.lproj" / "Localizable.strings": None,
    }
    it_path, en_path = list(outputs)
    outputs[it_path] = spliced(it_path, block(italian))
    outputs[en_path] = spliced(en_path, block(english))
    spec_dir = ROOT / "docs" / "audio" / "riverwood-croupier"
    for game, samples in recipes.items():
        spec = {"_": f"Le frasi del tutorial di {game} del croupier del Riverwood: una richiesta per ogni "
                     "frase distinta. Scritto da docs/tutorial/strumenti/stringhe.py dal copione: non "
                     "modificare a mano. Voce e impostazioni: docs/audio/Riverwood_croupier_ricetta_voce.md.",
                "ricetta": "riverwood-croupier-v1", "samples": samples}
        outputs[spec_dir / f"frasi-{game}.json"] = json.dumps(spec, indent=1, ensure_ascii=False) + "\n"

    changed = [p for p, text in outputs.items() if not p.exists() or p.read_text(encoding="utf-8") != text]
    distinct = sum(len(s) for s in recipes.values())
    characters = sum(len(x["text"]) for s in recipes.values() for x in s)
    print(f"stringhe: {sum(1 for k, _ in italian if k)} Italian strings, {len(english)} English, "
          f"{distinct} distinct phrases to voice, {characters} characters")
    for game, samples in recipes.items():
        print(f"  {game}: {len(samples)} clips of its own, {sum(len(x['text']) for x in samples)} characters")
    if check:
        for path in changed:
            print(f"stringhe: {path.relative_to(ROOT)} is not what the scripts say — run stringhe.py")
        sys.exit(1 if changed or missing or stale else 0)
    for path in changed:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(outputs[path], encoding="utf-8")
        print(f"stringhe: wrote {path.relative_to(ROOT)}")
    sys.exit(1 if missing or stale else 0)


if __name__ == "__main__":
    main()
