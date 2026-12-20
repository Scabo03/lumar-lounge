"""Generate the opponent-sound test samples with ElevenLabs (Eleven v4 TTS + Sound Effects).

Usage: ELEVENLABS_KEY_FILE=<file> python3 -I genera.py campioni.json OUTDIR [ONLY_FILE ...]
The API key is read from a private file and never printed. Each raw response is saved
as OUTDIR/originali-non-ripuliti/<file>.mp3, its request and cost (response headers)
alongside as <file>.json. A sample with route "sfx" uses the Sound Effects endpoint, which
needs the sound_generation permission on the key (missing in December 2026).
"""
import json
import os
import pathlib
import sys
import urllib.error
import urllib.request

# The key file lives OUTSIDE the repo (the repo is public): its path comes from the
# environment, e.g.  ELEVENLABS_KEY_FILE=<private file> python3 -I genera.py ...
KEY_FILE = pathlib.Path(os.environ["ELEVENLABS_KEY_FILE"])
API = "https://api.elevenlabs.io"


def post(url, body, key):
    req = urllib.request.Request(
        url, data=json.dumps(body).encode(), method="POST",
        headers={"xi-api-key": key, "Content-Type": "application/json", "Accept": "audio/mpeg"})
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return r.status, dict(r.headers.items()), r.read()
    except urllib.error.HTTPError as e:
        return e.code, dict(e.headers.items()), e.read()


def production_rules():
    """The lint of controlla.py (D-132), loaded by path: `python3 -I` does not put the
    script's folder on sys.path."""
    import importlib.util
    spec = importlib.util.spec_from_file_location("controlla", pathlib.Path(__file__).with_name("controlla.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.lint


def main():
    specs = json.loads(pathlib.Path(sys.argv[1]).read_text())
    out = pathlib.Path(sys.argv[2])
    only = set(sys.argv[3:])
    # A request that breaks a production rule (D-132) is refused before spending credits.
    # The first series (D-131) predates the rules: regenerate it only by name, knowingly.
    lint = production_rules()
    broken = {s["file"]: lint(s) for s in specs["samples"] if (not only or s["file"] in only) and lint(s)}
    if broken and not specs.get("before_rules"):
        for f, errs in broken.items():
            print(f"REFUSED {f}: {'; '.join(errs)}")
        sys.exit(2)
    raw = out / "originali-non-ripuliti"
    raw.mkdir(parents=True, exist_ok=True)
    key = KEY_FILE.read_text().strip()
    for s in specs["samples"]:
        if only and s["file"] not in only:
            continue
        if s["route"] == "tts":
            v = specs["voices"][s["who"]]
            url = f"{API}/v1/text-to-speech/{v['voice_id']}?output_format=mp3_44100_128"
            body = {"text": s["text"], "model_id": "eleven_v4", "seed": s["seed"],
                    "voice_settings": {"stability": s["stability"], "similarity_boost": 0.75,
                                       "use_speaker_boost": True}}
        else:
            url = f"{API}/v1/sound-generation?output_format=mp3_44100_128"
            body = {"text": s["text"], "model_id": "eleven_text_to_sound_v3",
                    "duration_seconds": s["duration"], "prompt_influence": s["prompt_influence"]}
        status, headers, data = post(url, body, key)
        keep = {k: v for k, v in headers.items()
                if k.lower() in ("character-cost", "x-character-count", "request-id", "content-type",
                                 "history-item-id", "x-credits-used", "credits-used")}
        meta = {"status": status, "headers": keep, "request": body}
        (raw / f"{s['file']}.json").write_text(json.dumps(meta, indent=1, ensure_ascii=False))
        if status == 200 and headers.get("Content-Type", headers.get("content-type", "")).startswith("audio"):
            (raw / f"{s['file']}.mp3").write_bytes(data)
            print(f"OK   {s['file']}  cost={keep}")
        else:
            print(f"FAIL {s['file']}  status={status}  body={data[:300]!r}")


if __name__ == "__main__":
    main()
