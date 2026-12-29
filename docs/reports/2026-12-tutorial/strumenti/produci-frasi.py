"""Produce croupier PHRASES with ElevenLabs — the long-sentence sibling of the opponents'
`produci.py` (D-132), for the tutorials (D-144).

For every request of a spec: lint → generate → clean → measure. The request and the cleaning
are the ones the project already uses (`genera.post`, `ripulisci.clean_one`, loaded from
docs/reports/2026-12-voci-avversari/strumenti): same endpoint, same body, same loudness target.
What changes is what suits a sentence instead of a one-second sound:

  * the LINT (`lint_phrase`): a tone tag is allowed in front of a whole phrase, a verse tag never;
  * the CHECKS (`verdict`): speaking rate, the longest silence inside the phrase, level, and the
    median pitch — reported, so that the constancy of a voice across clips can be read;
  * a CREDIT CEILING: nothing is requested once the run would pass it.

Usage:
  ELEVENLABS_KEY_FILE=<private file> LC_ALL=C python3 -I produci-frasi.py SPEC OUTDIR \
      [--tetto N] [--gia-spesi N] [--solo FILE ...]
  python3 -I produci-frasi.py SPEC --regole          # lint and count only: no request, no credit
  LC_ALL=C python3 -I produci-frasi.py SPEC OUTDIR --rimisura   # measure again what is on disk

Writes OUTDIR/<file>.mp3 (cleaned), OUTDIR/originali-non-ripuliti/, OUTDIR/scartati-dai-controlli/
and OUTDIR/esito.json (requests, seeds, credits, measures, verdicts). The key is read from a file
outside the repo and never printed.

A spec that names a RECIPE ("ricetta": …, D-146) takes voice, model and settings from the
`ricetta.json` that lies next to it: that is how the files of docs/audio/riverwood-croupier/ are
written, one request per phrase and nothing repeated. A request marked "breve" — an announcement of
a word or two — is judged with the thresholds of a short clip. `--riassunto FILE` writes what came
out (seed used, credits, measures, warnings, rejected takes) in a form that goes in the repo.
"""
import importlib.util
import json
import math
import pathlib
import re
import sys
import time

HERE = pathlib.Path(__file__).resolve().parent
SHARED = HERE.parent.parent / "2026-12-voci-avversari" / "strumenti"


def load(name):
    spec = importlib.util.spec_from_file_location(name, SHARED / f"{name}.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


controlla = load("controlla")

# --- Thresholds. First guesses for sentences: nobody has judged a phrase yet (December 2026).
# They fail only what is grossly wrong and WARN on the rest; they are to be set again on the
# samples the user judges, as the opponents' were (D-132).
RATE_FAIL = (8.0, 24.0)      # characters spoken per second: outside, the text was not what was said
RATE_WARN = (11.0, 19.0)
GAP_FAIL = 1.5               # s of silence inside a phrase: a break, or a tag acted as a pause
GAP_WARN = 0.9
LEVEL_RANGE = (-19.5, -16.5)  # LUFS after cleaning: speech lands on the -18 target, sounds did not
TP_MAX = -1.5                # dBTP
GAIN_WARN = 15.0             # dB of cleaning gain: the noise floor came up too
MAX_CHARS = 220              # a phrase longer than this is two phrases (docs/tutorial/meccanismo.md)
# A SHORT announcement ("Flop.", "Tocca a te."): one word lasts half a second however it is said,
# so characters per second mean little. The rate only catches a clip that says something else,
# and the length catches one that drags or adds words (D-146).
SHORT_RATE_FAIL = (3.0, 24.0)
SHORT_MAX_SECONDS = 3.0


def spoken(text):
    """The text without its tag: what is actually said."""
    return re.sub(r"\[[^\]]+\]", "", text).strip()


def lint_phrase(sample):
    """The production rules of D-132 as they apply to a sentence (D-144)."""
    errs = []
    text = sample.get("text", "")
    st = sample.get("stability")
    if st is None or not (0.5 <= st <= 0.9):
        errs.append(f"stabilita {st} fuori da 0,5-0,9")
    tags = re.findall(r"\[([^\]]+)\]", text)
    if len(tags) > 1:
        errs.append("piu di un tag")
    if tags:
        if not text.lstrip().startswith("["):
            errs.append("il tag va in testa alla frase, mai in mezzo")
        if tags[0].strip().lower() in controlla.VERSE_TAGS:
            errs.append(f"tag di verso [{tags[0]}] davanti a delle parole: vietato")
    said = spoken(text)
    if not said:
        errs.append("nessuna parola dopo il tag")
    if "..." in said or "…" in said:
        errs.append("puntini di sospensione: allungano e fanno esitare la voce")
    if "!" in said:
        errs.append("punto esclamativo: spinge la voce in alto, e questo croupier e asciutto")
    if len(said) > MAX_CHARS:
        errs.append(f"{len(said)} caratteri: una frase cosi lunga sono due frasi")
    return errs


def longest_gap(path):
    """Seconds of the longest silence strictly inside the clip (35 dB under its peak)."""
    t, db, _ = controlla.envelope(controlla.decode(path, controlla.SR))
    thr = max(db) - 35.0
    loud = [i for i, d in enumerate(db) if d >= thr]
    if not loud:
        return 0.0
    gap = cur = 0
    for d in db[loud[0]:loud[-1] + 1]:
        cur = cur + 1 if d < thr else 0
        gap = max(gap, cur)
    return gap * controlla.HOP / controlla.SR


def pitch_stats(path, sr=6000, frame=0.045, hop=0.02, fmin=60, fmax=400):
    """Median pitch and its spread (10th-90th percentile, in semitones) over the voiced frames.

    A NORMALISED autocorrelation, and the SHORTEST lag that comes within a tenth of the best one.
    The plain correlation of the opponents' checks counts more products at the short lags, so on a
    sentence it drifts an octave up; and the best lag alone can be two periods instead of one.
    """
    x = controlla.decode(path, sr)
    n, h = int(frame * sr), int(hop * sr)
    lmin, lmax = int(sr / fmax), int(sr / fmin)
    top = max((abs(v) for v in x), default=1) or 1
    voiced = []
    for s in range(0, len(x) - n - lmax, h):
        seg = x[s:s + n + lmax]
        if sum(v * v for v in seg[:n]) / n < (top * 0.05) ** 2:
            continue
        e0 = sum(seg[i] * seg[i] for i in range(0, n, 2)) or 1e-12
        scores = []
        for lag in range(lmin, lmax + 1):
            c = sum(seg[i] * seg[i + lag] for i in range(0, n, 2))
            e1 = sum(seg[i + lag] * seg[i + lag] for i in range(0, n, 2)) or 1e-12
            scores.append(c / math.sqrt(e0 * e1))
        best = max(scores)
        if best < 0.6:
            continue
        # the first local maximum that is nearly as good as the best: one period, not two
        for k in range(1, len(scores) - 1):
            if scores[k] >= 0.9 * best and scores[k] >= scores[k - 1] and scores[k] >= scores[k + 1]:
                voiced.append(sr / (lmin + k))
                break
    if len(voiced) < 5:
        return None, None
    voiced.sort()
    med = voiced[len(voiced) // 2]
    lo, hi = voiced[len(voiced) // 10], voiced[(len(voiced) * 9) // 10]
    return round(med), round(12 * math.log2(hi / lo), 1)


def measure(path, text, duration):
    lufs, tp = controlla.loudness(path)
    f0, spread = pitch_stats(path)
    return {"duration": duration, "rate": round(len(spoken(text)) / duration, 1) if duration else 0,
            "gap": round(longest_gap(path), 2), "lufs": lufs, "tp": tp,
            "f0": f0, "f0_spread_st": spread}


def verdict(m, gain, short=False):
    fails, warns = [], []
    if short:
        if not (SHORT_RATE_FAIL[0] <= m["rate"] <= SHORT_RATE_FAIL[1]):
            fails.append(f"ritmo {m['rate']} caratteri al secondo: il testo detto non e quello scritto")
        if m["duration"] > SHORT_MAX_SECONDS:
            fails.append(f"dura {m['duration']:.2f} s: un annuncio breve non supera {SHORT_MAX_SECONDS:.0f} s")
    elif not (RATE_FAIL[0] <= m["rate"] <= RATE_FAIL[1]):
        fails.append(f"ritmo {m['rate']} caratteri al secondo: il testo detto non e quello scritto")
    elif not (RATE_WARN[0] <= m["rate"] <= RATE_WARN[1]):
        warns.append(f"ritmo {m['rate']} caratteri al secondo")
    if m["gap"] >= GAP_FAIL:
        fails.append(f"silenzio di {m['gap']:.2f} s dentro la frase")
    elif m["gap"] >= GAP_WARN:
        warns.append(f"pausa di {m['gap']:.2f} s dentro la frase")
    if not (LEVEL_RANGE[0] <= m["lufs"] <= LEVEL_RANGE[1]):
        fails.append(f"livello {m['lufs']} LUFS fuori forbice")
    if m["tp"] > TP_MAX:
        fails.append(f"picco vero {m['tp']} dBTP")
    if gain > GAIN_WARN:
        warns.append(f"fondo alzato: +{gain:.1f} dB in ripulitura")
    return fails, warns


def request_body(spec, s, seed):
    body = {"text": s["text"], "model_id": s.get("model_id", spec.get("model_id", "eleven_v4")), "seed": seed,
            "voice_settings": {"stability": s["stability"],
                               "similarity_boost": spec.get("similarity_boost", 0.75),
                               "use_speaker_boost": spec.get("use_speaker_boost", True)}}
    if "speed" in s:        # sent only where a sample asks for it: the other requests stay as the project's
        body["voice_settings"]["speed"] = s["speed"]
    return body


def with_recipe(spec, path):
    """A spec that names a recipe gets voice, model and settings from ricetta.json beside it."""
    if "ricetta" not in spec:
        return spec
    recipe = json.loads((pathlib.Path(path).resolve().parent / "ricetta.json").read_text())
    if recipe["ricetta"] != spec["ricetta"]:
        raise SystemExit(f"{path}: asks for recipe {spec['ricetta']}, ricetta.json is {recipe['ricetta']}")
    merged = {k: v for k, v in recipe.items() if k not in ("_", "stability", "who")}
    merged.update(spec)
    for s in merged["samples"]:
        s.setdefault("who", recipe["who"])
        s.setdefault("stability", recipe["stability"])
    return merged


def summary(results, spec_name):
    """What came out, in a form for the repo: no raw audio, no request bodies beyond the text."""
    rows = []
    for name, r in results.items():
        good = next((a for a in r["attempts"] if a.get("file") and not a.get("fails")), None)
        rows.append({
            "file": name, "text": r["request"]["text"], "seed": good["seed"] if good else None,
            "delivered": bool(r["delivered"]),
            "credits": sum(a.get("credits", 0) for a in r["attempts"]),
            "takes": len(r["attempts"]),
            "rejected": [{"seed": a["seed"], "why": a.get("fails") or [a.get("error", "")]}
                         for a in r["attempts"] if a.get("fails") or a.get("error")],
            "measures": good["measures"] if good else None,
            "warnings": good["warnings"] if good else [],
        })
    return {"_": f"Esito della produzione di {spec_name}: per ogni file il seme che lo rigenera, i crediti, "
                 "le misure e le prese scartate. Scritto da produci-frasi.py --riassunto.",
            "files": len(rows), "delivered": sum(1 for r in rows if r["delivered"]),
            "credits": sum(r["credits"] for r in rows),
            "retaken": [r["file"] for r in rows if r["takes"] > 1], "samples": rows}


def main():
    args = sys.argv[1:]
    spec = with_recipe(json.loads(pathlib.Path(args[0]).read_text()), args[0])
    samples = spec["samples"]
    broken = {s["file"]: lint_phrase(s) for s in samples if lint_phrase(s)}
    planned = sum(len(s["text"]) for s in samples)
    if "--regole" in args:
        for f, errs in broken.items():
            print(f"REGOLA  {f}: {'; '.join(errs)}")
        print(f"{len(samples)} richieste, {len(broken)} fuori regola, {planned} caratteri in tutto")
        sys.exit(1 if broken else 0)

    def option(flag, default):
        return int(args[args.index(flag) + 1]) if flag in args else default

    out = pathlib.Path(args[1])
    if "--rimisura" in args:        # measure again what is already there: no request, no credit
        results = json.loads((out / "esito.json").read_text())
        for r in results.values():
            for a in r["attempts"]:
                if a.get("file") and (out / f"{a['file']}.mp3").exists():
                    a["measures"] = measure(str(out / f"{a['file']}.mp3"), r["request"]["text"], a["levels"]["duration"])
                    a["fails"], a["warnings"] = verdict(a["measures"], a["levels"]["gain_dB"], r["request"].get("breve", False))
                    m = a["measures"]
                    print(f"{a['file']:60s} {m['duration']:5.2f} s  {m['rate']:4.1f} car/s  pausa {m['gap']:.2f}  "
                          f"f0 {m['f0']} Hz  ±{m['f0_spread_st']} st  {m['lufs']} LUFS  {m['tp']} dBTP"
                          f"{'  SCARTO ' + '; '.join(a['fails']) if a['fails'] else ''}"
                          f"{'  ~ ' + '; '.join(a['warnings']) if a['warnings'] else ''}")
        (out / "esito.json").write_text(json.dumps(results, indent=1, ensure_ascii=False))
        return
    ceiling, already = option("--tetto", 2000), option("--gia-spesi", 0)
    only = set(args[args.index("--solo") + 1:]) if "--solo" in args else set()
    if "--riassunto" in args:        # only write what is already known: no request, no credit
        results = json.loads((out / "esito.json").read_text())
        target = pathlib.Path(args[args.index("--riassunto") + 1])
        target.write_text(json.dumps(summary(results, pathlib.Path(args[0]).name), indent=1, ensure_ascii=False) + "\n")
        print(f"riassunto: {target}")
        return
    if broken:
        for f, errs in broken.items():
            print(f"REFUSED {f}: {'; '.join(errs)}")
        sys.exit(2)

    genera, ripulisci = load("genera"), load("ripulisci")
    key = genera.KEY_FILE.read_text().strip()
    raw_dir, rejected = out / "originali-non-ripuliti", out / "scartati-dai-controlli"
    results = json.loads((out / "esito.json").read_text()) if (out / "esito.json").exists() else {}

    def spent():
        return already + sum(a.get("credits", 0) for r in results.values() for a in r["attempts"])

    for s in samples:
        if only and s["file"] not in only:
            continue
        if results.get(s["file"], {}).get("delivered"):
            continue
        voice = spec["voices"][s["who"]]
        attempts = results.get(s["file"], {}).get("attempts", [])
        delivered = None
        # The seed moves on only with a TAKE that was judged: a request the service refused or
        # that never arrived is asked again with the same seed, in this run or in the next.
        takes = sum(1 for a in attempts if a.get("file"))
        for k in range(takes, 1 + s.get("retries", spec.get("retries", 1))):
            if spent() + len(s["text"]) > ceiling:
                print(f"TETTO   {s['file']}: {spent()} crediti spesi, la richiesta ne costa "
                      f"{len(s['text'])}, il tetto e {ceiling}. Mi fermo.")
                break
            seed = s["seed"] + 1000 * k
            name = s["file"].replace(f"seme-{s['seed']}", f"seme-{seed}")
            body = request_body(spec, s, seed)
            url = (f"{genera.API}/v1/text-to-speech/{voice['voice_id']}"
                   f"?output_format={spec.get('output_format', 'mp3_44100_128')}")
            status, headers, data = 0, {}, b""
            for wait in (0, 5, 20, 60):          # a busy service or a dropped line: wait and ask again
                time.sleep(wait)
                try:
                    status, headers, data = genera.post(url, body, key)
                except OSError as error:         # no answer at all: nothing was spent
                    status, headers, data = 0, {}, str(error).encode()
                if status == 200 or status not in (0, 429, 500, 502, 503, 504):
                    break
            cost = int({h.lower(): v for h, v in headers.items()}.get("character-cost", 0) or 0)
            if status != 200:
                attempts.append({"seed": seed, "status": status, "credits": cost,
                                 "error": data[:300].decode(errors="replace")})
                print(f"FAIL    {name}: HTTP {status}  {data[:200]!r}")
                break
            raw_dir.mkdir(parents=True, exist_ok=True)
            (raw_dir / f"{name}.mp3").write_bytes(data)
            (raw_dir / f"{name}.json").write_text(json.dumps(
                {"request": body, "voice": voice, "credits": cost}, indent=1, ensure_ascii=False))
            final = out / f"{name}.mp3"
            levels = ripulisci.clean_one(raw_dir / f"{name}.mp3", final, out / "_tmp")
            m = measure(str(final), s["text"], levels["duration"])
            fails, warns = verdict(m, levels["gain_dB"], s.get("breve", False))
            attempts.append({"seed": seed, "file": name, "credits": cost, "levels": levels,
                             "measures": m, "fails": fails, "warnings": warns})
            if not fails:
                delivered = name
                print(f"OK      {name}  ({cost} cr)  {m['duration']:.2f} s  {m['rate']} car/s  "
                      f"f0 {m['f0']} Hz{'  ~ ' + '; '.join(warns) if warns else ''}")
                break
            rejected.mkdir(parents=True, exist_ok=True)
            if "seme-" not in name:              # the next take has the same name: keep this raw one apart
                (raw_dir / f"{name}.mp3").rename(raw_dir / f"{name}_seme-{seed}.mp3")
                (raw_dir / f"{name}.json").rename(raw_dir / f"{name}_seme-{seed}.json")
            final.rename(rejected / f"{name}_seme-{seed}.mp3")
            (rejected / f"{name}_seme-{seed}.txt").write_text("\n".join(fails) + "\n")
            print(f"SCARTO  {name}  ({cost} cr): {'; '.join(fails)}")
        results[s["file"]] = {"request": s, "voice": voice, "attempts": attempts, "delivered": delivered}
        out.mkdir(parents=True, exist_ok=True)
        (out / "esito.json").write_text(json.dumps(results, indent=1, ensure_ascii=False))
    ok = sum(1 for r in results.values() if r["delivered"])
    print(f"{ok}/{len(results)} consegnati, {spent() - already} crediti in questo giro, "
          f"{spent()} con quelli gia spesi (tetto {ceiling})")


if __name__ == "__main__":
    main()
