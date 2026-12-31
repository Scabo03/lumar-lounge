"""Produces the lots of the Skypool's and the ClockTower's voices, one after the other, inside
ONE credit ceiling (D-155, D-156) — the tutorials' phrases first, the tables' announcements last
and only with what is left.

It is a thin driver around docs/reports/2026-12-tutorial/strumenti/produci-frasi.py, which does
the requests, the cleaning and the checks. What this adds is the accounting BETWEEN lots:

  * before each lot, what has been spent so far is read back from the outcomes on disk (the
    credits the service charged, not an estimate) and the lot is started only if its whole text
    still fits under the ceiling;
  * a lot that ends with a request refused by the service, or with more rejected takes than
    `MAX_REJECTED`, stops the chain: somebody looks before more credits go;
  * a request with "copia_di" is not produced: it is the named file, copied.

Usage:
  ELEVENLABS_KEY_FILE=<private file> LC_ALL=C python3 -I produci-lotti.py WORKDIR \
      --tetto 26000 --gia-spesi 1859 [--solo-frasi] [--conta]

WORKDIR is outside the repo (the takes, the originals and the rejected ones stay there). `--conta`
only prints the plan and what the outcomes on disk say: no request, no credit. The key is read by
produci-frasi.py from a file outside the repo and never printed.
"""
import json
import pathlib
import subprocess
import sys

REPO = pathlib.Path(__file__).resolve().parents[4]
TOOL = REPO / "docs/reports/2026-12-tutorial/strumenti/produci-frasi.py"
AUDIO = REPO / "docs/audio"
MAX_REJECTED = 8

# (folder of the voice, spec, working folder, kind) — in the order they are made.
LOTS = [
    ("skypool-croupier", "frasi-omaha.json", "lumar-lounge-croupier-skypool/tutorial-omaha", "frasi"),
    ("clocktower-custode", "frasi-stud.json", "lumar-lounge-custode-clocktower/tutorial-stud", "frasi"),
    ("clocktower-custode", "frasi-machiavelli.json", "lumar-lounge-custode-clocktower/tutorial-machiavelli", "frasi"),
    ("skypool-croupier", "annunci-tavolo.json", "lumar-lounge-croupier-skypool/annunci-tavolo", "annunci"),
    ("clocktower-custode", "annunci-tavolo.json", "lumar-lounge-custode-clocktower/annunci-tavolo", "annunci"),
]


def outcome(work):
    path = work / "esito.json"
    return json.loads(path.read_text()) if path.exists() else {}


def charged(results):
    return sum(a.get("credits", 0) for r in results.values() for a in r["attempts"])


def state(base):
    """For every lot: what it asks for, what is delivered, what it has cost so far."""
    rows = []
    for folder, spec, sub, kind in LOTS:
        samples = [s for s in json.loads((AUDIO / folder / spec).read_text())["samples"] if "copia_di" not in s]
        results = outcome(base / sub)
        delivered = {f for f, r in results.items() if r.get("delivered")}
        todo = [s for s in samples if s["file"] not in delivered]
        rejected = sum(1 for r in results.values() for a in r["attempts"] if a.get("fails"))
        refused = sum(1 for r in results.values() for a in r["attempts"] if not a.get("file"))
        rows.append({"folder": folder, "spec": spec, "work": base / sub, "kind": kind, "requests": len(samples),
                     "delivered": len(delivered), "left": sum(len(s["text"]) for s in todo),
                     "charged": charged(results), "rejected": rejected, "refused": refused})
    return rows


def main():
    args = sys.argv[1:]
    base = pathlib.Path(args[0]).expanduser()
    ceiling = int(args[args.index("--tetto") + 1])
    before = int(args[args.index("--gia-spesi") + 1])
    for row in state(base):
        if "--solo-frasi" in args and row["kind"] != "frasi":
            continue
        spent = before + sum(r["charged"] for r in state(base))
        label = f"{row['folder']}/{row['spec']}"
        if row["left"] == 0:
            print(f"FATTO    {label}: {row['delivered']} di {row['requests']}, {row['charged']} crediti")
            continue
        if spent + row["left"] > ceiling:
            print(f"TETTO    {label}: spesi {spent}, il lotto ne chiede ancora {row['left']}, il tetto è {ceiling}. "
                  f"Non lo comincio: resta alla sintesi.")
            break
        print(f"LOTTO    {label}: spesi {spent}, il lotto ne chiede {row['left']}, ne resteranno {ceiling - spent - row['left']}")
        if "--conta" in args:
            continue
        sys.stdout.flush()
        solo = [s["file"] for s in json.loads((AUDIO / row["folder"] / row["spec"]).read_text())["samples"] if "copia_di" not in s]
        command = [sys.executable, "-I", str(TOOL), str(AUDIO / row["folder"] / row["spec"]), str(row["work"]),
                   "--tetto", str(ceiling), "--gia-spesi", str(spent - row["charged"]), "--solo", *solo]
        subprocess.run(command, check=False)
        after = next(r for r in state(base) if r["work"] == row["work"])
        print(f"ESITO    {label}: {after['delivered']} di {after['requests']}, {after['charged']} crediti, "
              f"{after['rejected']} prese scartate, {after['refused']} richieste rifiutate")
        if after["left"] or after["refused"] or after["rejected"] > MAX_REJECTED:
            print("FERMO    il lotto non è completo, o ha avuto troppi scarti: guardare prima di proseguire")
            break
    total = before + sum(r["charged"] for r in state(base))
    print(f"SPESI    {total} crediti su {ceiling}: ne restano {ceiling - total}")


if __name__ == "__main__":
    main()
