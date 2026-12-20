"""The whole production round for the opponents' sounds (D-132): for every request of a
spec, generate → clean → check, and regenerate with another seed (+1000, at most twice)
when a check fails. Only samples that pass reach the delivery folder; the others go to
`scartati-dai-controlli/` with the reason, and are never handed to the user's ear.

Usage: ELEVENLABS_KEY_FILE=<private file> LC_ALL=C python3 -I produci.py SPEC OUTDIR [FILE ...]
Writes OUTDIR/<group>/<file>.mp3, OUTDIR/<group>/originali-non-ripuliti/, OUTDIR/scartati-dai-controlli/,
and OUTDIR/esito.json (requests, seeds, credits, measures, verdicts).
"""
import importlib.util
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent


def load(name):
    spec = importlib.util.spec_from_file_location(name, HERE / f"{name}.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


genera, ripulisci, controlla = load("genera"), load("ripulisci"), load("controlla")


def request_body(spec, s, seed):
    return {"text": s["text"], "model_id": spec.get("model_id", "eleven_v4"), "seed": seed,
            "voice_settings": {"stability": s["stability"], "similarity_boost": spec.get("similarity_boost", 0.75),
                               "use_speaker_boost": spec.get("use_speaker_boost", True)}}


def main():
    spec = json.loads(pathlib.Path(sys.argv[1]).read_text())
    out = pathlib.Path(sys.argv[2])
    only = set(sys.argv[3:])
    key = genera.KEY_FILE.read_text().strip()
    rejected_dir = out / "scartati-dai-controlli"
    results = json.loads((out / "esito.json").read_text()) if (out / "esito.json").exists() else {}
    for s in spec["samples"]:
        if only and s["file"] not in only:
            continue
        if s["file"] in results and results[s["file"]].get("delivered"):
            continue
        errs = controlla.lint(s)
        if errs:
            print(f"REFUSED {s['file']}: {'; '.join(errs)}")
            continue
        voice = spec["voices"][s["who"]]
        attempts = []
        delivered = None
        for k in range(3):
            seed = s["seed"] + 1000 * k
            name = s["file"].replace(f"seme-{s['seed']}", f"seme-{seed}")
            url = f"{genera.API}/v1/text-to-speech/{voice['voice_id']}?output_format={spec.get('output_format', 'mp3_44100_128')}"
            status, headers, data = genera.post(url, request_body(spec, s, seed), key)
            cost = int({k2.lower(): v for k2, v in headers.items()}.get("character-cost", 0) or 0)
            raw_dir = out / s["group"] / "originali-non-ripuliti"
            raw_dir.mkdir(parents=True, exist_ok=True)
            if status != 200:
                attempts.append({"seed": seed, "status": status, "credits": cost, "error": data[:200].decode(errors="replace")})
                print(f"FAIL    {name}: HTTP {status}")
                break
            raw = raw_dir / f"{name}.mp3"
            raw.write_bytes(data)
            (raw_dir / f"{name}.json").write_text(json.dumps({"request": request_body(spec, s, seed),
                                                              "voice": voice, "credits": cost}, indent=1, ensure_ascii=False))
            final = out / s["group"] / f"{name}.mp3"
            levels = ripulisci.clean_one(raw, final, out / "_tmp")
            m = controlla.measure(str(final))
            fails, warns = controlla.verdict(s, m, levels["gain_dB"], voice.get("gender", "male") == "male")
            attempts.append({"seed": seed, "file": name, "credits": cost, "levels": levels, "measures": m,
                             "fails": fails, "warnings": warns})
            if not fails:
                delivered = name
                print(f"OK      {name}  ({cost} cr){'  ~ ' + '; '.join(warns) if warns else ''}")
                break
            rejected_dir.mkdir(parents=True, exist_ok=True)
            final.rename(rejected_dir / f"{name}.mp3")
            (rejected_dir / f"{name}.txt").write_text("\n".join(fails) + "\n")
            print(f"SCARTO  {name}  ({cost} cr): {'; '.join(fails)}")
        results[s["file"]] = {"request": s, "voice": voice, "attempts": attempts, "delivered": delivered}
        (out / "esito.json").write_text(json.dumps(results, indent=1, ensure_ascii=False))
    total = sum(a.get("credits", 0) for r in results.values() for a in r["attempts"])
    ok = sum(1 for r in results.values() if r["delivered"])
    print(f"{ok}/{len(results)} consegnati, {total} crediti in tutto")


if __name__ == "__main__":
    main()
