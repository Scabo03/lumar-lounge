"""Automatic checks for the opponents' short sounds (D-132). Run on every cleaned sample
BEFORE it reaches the user's ear: a sample with a measurable defect is discarded.

Usage:
  python3 -I controlla.py campioni.json CARTELLA [FILE.mp3 ...]
      measures the cleaned files in CARTELLA (all those named in campioni.json, or the
      ones given) and prints a verdict per file; exit status 1 if any is discarded.
  python3 -I controlla.py --regole campioni.json
      only lints the requests (production rules), without audio.

Pure Python + ffmpeg, no numpy. Every threshold below comes from the first series of 23
samples judged by the user in December 2026 (docs/reports/2026-12-voci-in-gioco/README.md):
it separates the 9 approved from the 10 rejected, and the margins are written next to it.
"""
import json
import math
import re
import subprocess
import sys

SR = 44100
FRAME = int(0.010 * SR)
HOP = int(0.005 * SR)

# --- Thresholds (with the measured margins of the first series) --------------------
STRONG_DB = 10.0        # an event within 10 dB of the clip's peak is "strong"
REPEAT_GAP = 0.20       # s between two strong events = a repetition ("loop"). Rejected: 0.205-0.69; approved max 0.16 (E2b)
NOISY_ZCR = 0.08        # zero-crossing rate of a breathy/noisy event
NOISY_LONG = 0.60       # s: a noisy event this long with 2+ peaks is a broken repetition (D1 1.46, C2 0.92; approved D2 0.86 with 1 peak)
EXTRA_SYLLABLES = 1     # peaks allowed above the syllables the letters ask for
MAX_SPAN = 1.40         # s of sound from first to last event. Rejected 1.42-1.61; approved max 1.24 (E2b)
HUM_RUN = 0.35          # s of continuous voicing = a sustained, sung hum. Rejected 0.40-0.65; approved max 0.25
MALE_F0_MAX = 190.0     # Hz median pitch of a voiced sample by a male voice. Rejected 212-251; approved max 162
LEVEL_RANGE = (-23.5, -17.5)   # LUFS after cleaning (impulsive sounds sit low, D-131)
TP_MAX = -1.5           # dBTP
GAIN_WARN = 15.0        # dB of cleaning gain: the noise floor came up too (warning)
ACTION_WARN = 0.80      # s: longer than this delays an action's attribution (warning)

VERSE_TAGS = {"grunts", "grunt", "scoffs", "scoff", "sighs", "sigh", "chuckles", "chuckle", "laughs",
              "laugh", "giggles", "giggle", "giggles nervously", "snorts", "snort", "exhales", "exhale",
              "gasps", "gasp", "clears throat", "coughs", "cough", "swallows", "gulps", "inhales",
              "breathes", "hums", "groans", "groan", "tsks", "under his breath"}


# --- Production rules (lint of a request, before spending credits) -------------------
def lint(sample):
    """Return the list of broken production rules for one request (D-132)."""
    errs = []
    text = sample.get("text", "")
    st = sample.get("stability")
    if sample.get("route", "tts") == "tts" and st is not None and not (0.5 <= st <= 0.9):
        errs.append(f"stabilita {st} fuori da 0,5-0,9")
    tags = re.findall(r"\[([^\]]+)\]", text)
    rest = re.sub(r"\[[^\]]+\]", "", text).strip()
    if len(tags) > 1:
        errs.append("piu di un tag")
    if tags:
        tag = tags[0].strip().lower()
        if tag in VERSE_TAGS:
            if rest.strip(". ") != "":
                errs.append(f"tag di verso [{tag}] seguito da lettere: vietato (doppio evento)")
        else:
            words = [w for w in re.split(r"\s+", rest.strip()) if w.strip(".!?,")]
            if len(words) != 1:
                errs.append(f"tag di tono [{tag}] ammesso solo su una parola")
    return errs


def expected_syllables(text):
    rest = re.sub(r"\[[^\]]+\]", "", text)
    toks = [t for t in re.split(r"\s+", rest) if re.sub(r"[^\w]", "", t)]
    if not toks:
        return None
    n = 0
    for t in toks:
        groups = re.findall(r"[aeiouyàèéìòù]+", t.lower())
        n += max(1, len(groups))
    return n


# --- Measures -----------------------------------------------------------------------
def decode(path, sr):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(sr),
                          "-f", "s16le", "-"], capture_output=True, check=True).stdout
    return [int.from_bytes(raw[2 * i:2 * i + 2], "little", signed=True) / 32768.0 for i in range(len(raw) // 2)]


def envelope(x):
    out = []
    for start in range(0, max(1, len(x) - FRAME), HOP):
        seg = x[start:start + FRAME]
        e = sum(v * v for v in seg) / len(seg)
        db = 10 * math.log10(e) if e > 1e-12 else -120.0
        zc = sum(1 for a, b in zip(seg, seg[1:]) if (a >= 0) != (b >= 0)) / len(seg)
        out.append((start / SR, db, zc))
    db = [f[1] for f in out]
    sm = [sum(db[max(0, i - 2):i + 3]) / len(db[max(0, i - 2):i + 3]) for i in range(len(db))]
    return [f[0] for f in out], sm, [f[2] for f in out]


def peaks(d, prom=6.0):
    n, rising, lo, top = 0, True, d[0], d[0]
    for v in d[1:]:
        if rising:
            if v > top:
                top = v
            elif top - v >= prom and top - lo >= prom:
                n, rising, lo = n + 1, False, v
        else:
            if v < lo:
                lo = v
            elif v - lo >= prom:
                rising, top = True, v
    if rising and top - lo >= prom:
        n += 1
    return max(1, n)


def events(t, db, zc, rel=30.0, min_gap=0.05, min_ev=0.03):
    thr = max(db) - rel
    segs, cur = [], None
    for i, d in enumerate(db):
        if d >= thr:
            cur = [i, i] if cur is None else [cur[0], i]
        elif cur is not None:
            segs.append(cur)
            cur = None
    if cur is not None:
        segs.append(cur)
    merged = []
    for s in segs:
        if merged and t[s[0]] - t[merged[-1][1]] < min_gap:
            merged[-1][1] = s[1]
        else:
            merged.append(list(s))
    ev = []
    for a, b in merged:
        dur = t[b] - t[a] + FRAME / SR
        if dur < min_ev:
            continue
        z = zc[a:b + 1]
        ev.append({"start": t[a], "end": t[b] + FRAME / SR, "dur": dur, "peak": max(db[a:b + 1]),
                   "zcr": sum(z) / len(z), "voiced": sum(1 for q in z if q < 0.08) / len(z),
                   "peaks": peaks(db[a:b + 1])})
    return ev


def pitch(path, sr=11025, frame=0.04, hop=0.01, fmin=60, fmax=450):
    x = decode(path, sr)
    n, h = int(frame * sr), int(hop * sr)
    lmin, lmax = int(sr / fmax), int(sr / fmin)
    top = max((abs(v) for v in x), default=1) or 1
    track = []
    for s in range(0, len(x) - n, h):
        seg = x[s:s + n]
        if sum(v * v for v in seg) / n < (top * 0.05) ** 2:
            track.append(None)
            continue
        best, bl = 0.0, 0
        for lag in range(lmin, min(lmax, n - 1)):
            c = sum(seg[i] * seg[i + lag] for i in range(0, n - lag, 2))
            if c > best:
                best, bl = c, lag
        e0 = sum(seg[i] * seg[i] for i in range(0, n - bl, 2)) or 1
        track.append(sr / bl if bl and best / e0 > 0.55 else None)
    voiced = [f for f in track if f]
    run = cur = 0
    for f in track:
        cur = cur + 1 if f else 0
        run = max(run, cur)
    return (sorted(voiced)[len(voiced) // 2] if len(voiced) >= 3 else None), run * hop


def loudness(path):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af",
                        "adelay=300,apad=pad_dur=0.3,ebur128=peak=true", "-f", "null", "-"],
                       capture_output=True, text=True)
    i = re.findall(r"I:\s+(-?[\d.]+) LUFS", r.stderr)
    tp = re.findall(r"Peak:\s+(-?[\d.]+) dBFS", r.stderr)
    return float(i[-1]), float(tp[-1])


def measure(path):
    t, db, zc = envelope(decode(path, SR))
    ev = events(t, db, zc)
    peak = max(e["peak"] for e in ev) if ev else -120
    strong = [e for e in ev if e["peak"] >= peak - STRONG_DB]
    f0, run = pitch(path)
    lufs, tp = loudness(path)
    voiced = (sum(e["voiced"] * e["dur"] for e in ev) / sum(e["dur"] for e in ev)) if ev else 0
    return {"events": len(ev), "strong": len(strong),
            "strong_gaps": [round(b["start"] - a["end"], 3) for a, b in zip(strong, strong[1:])],
            "span": round(ev[-1]["end"] - ev[0]["start"], 3) if ev else 0,
            "peaks": sum(e["peaks"] for e in ev),
            "noisy_broken": [round(e["dur"], 2) for e in ev
                             if e["zcr"] >= NOISY_ZCR and e["dur"] >= NOISY_LONG and e["peaks"] >= 2],
            "f0": round(f0) if f0 else None, "voiced": round(voiced, 2), "hum_run": round(run, 2),
            "lufs": lufs, "tp": tp}


def verdict(sample, m, gain=None, male=True):
    fails, warns = [], []
    if m["strong_gaps"] and max(m["strong_gaps"]) >= REPEAT_GAP:
        fails.append(f"ripetizione: due eventi forti a {max(m['strong_gaps']):.2f} s l'uno dall'altro")
    if m["noisy_broken"]:
        fails.append(f"rumore spezzato: un soffio di {m['noisy_broken'][0]:.2f} s con piu picchi")
    exp = expected_syllables(sample.get("text", ""))
    if exp is not None and m["peaks"] > exp + EXTRA_SYLLABLES:
        fails.append(f"sillabe in piu: {m['peaks']} picchi per {exp} attese")
    if m["span"] > MAX_SPAN:
        fails.append(f"troppo lungo: {m['span']:.2f} s di suono")
    if m["hum_run"] >= HUM_RUN:
        fails.append(f"ronzio tenuto: {m['hum_run']:.2f} s di voce continua")
    if male and m["f0"] and m["voiced"] >= 0.6 and m["f0"] > MALE_F0_MAX:
        fails.append(f"voce alta: {m['f0']} Hz di mediana")
    if not (LEVEL_RANGE[0] <= m["lufs"] <= LEVEL_RANGE[1]):
        fails.append(f"livello {m['lufs']} LUFS fuori forbice")
    if m["tp"] > TP_MAX:
        fails.append(f"picco vero {m['tp']} dBTP")
    if gain is not None and gain > GAIN_WARN:
        warns.append(f"fondo alzato: +{gain:.1f} dB in ripulitura")
    if m["span"] > ACTION_WARN:
        warns.append(f"{m['span']:.2f} s: solo dove non ritarda un'informazione")
    return fails, warns


def main():
    if sys.argv[1] == "--regole":
        spec = json.load(open(sys.argv[2]))
        bad = 0
        for s in spec["samples"]:
            for e in lint(s):
                bad += 1
                print(f"REGOLA  {s['file']}: {e}")
        print(f"{len(spec['samples'])} richieste, {bad} violazioni")
        sys.exit(1 if bad else 0)
    spec = json.load(open(sys.argv[1]))
    folder = sys.argv[2]
    names = [a.rsplit("/", 1)[-1].removesuffix(".mp3") for a in sys.argv[3:]] or [s["file"] for s in spec["samples"]]
    by = {s["file"]: s for s in spec["samples"]}
    voices = spec.get("voices", {})
    failed = 0
    for name in names:
        s = by.get(name, {"file": name})
        m = measure(f"{folder}/{name}.mp3")
        male = voices.get(s.get("who"), {}).get("gender", "male") == "male"
        fails, warns = verdict(s, m, s.get("gain_dB"), male)
        failed += bool(fails)
        print(("SCARTO  " if fails else "OK      ") + name)
        for f in fails:
            print("        - " + f)
        for w in warns:
            print("        ~ " + w)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
