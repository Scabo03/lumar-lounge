"""Clean the raw samples like the project's voice files: trim head/tail silence, bring the
loudness to the croupier target (EBU R128 I = -18 LUFS, true peak <= -1.5 dBTP, D-069), and
encode as the bundled voices are (mp3, 44.1 kHz, mono, 128 kbps CBR).

Usage: LC_ALL=C python3 -I ripulisci.py RAWDIR OUTDIR   (needs ffmpeg)
"""
import json
import pathlib
import re
import subprocess
import sys

TARGET_I = -18.0
TARGET_TP = -1.5
HEAD_KEEP = 0.015   # s of silence kept before the first sound
TAIL_KEEP = 0.060   # s kept after the last sound (natural decay)
THRESH = "-50dB"


def run(args):
    return subprocess.run(args, capture_output=True, text=True, check=False)


def measure(path):
    # Measured with 0.3 s of silence on each side: a short sound (a "tsk" is under the
    # 0.4 s gating block of EBU R128) would otherwise have no integrated loudness at all.
    # The silence itself is gated out; the same padding is used for every sample.
    r = run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af",
             "adelay=300,apad=pad_dur=0.3,ebur128=peak=true", "-f", "null", "-"])
    i = re.findall(r"I:\s+(-?[\d.]+) LUFS", r.stderr)
    tp = re.findall(r"Peak:\s+(-?[\d.]+) dBFS", r.stderr)
    d = run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)])
    return float(i[-1]), float(tp[-1]), float(d.stdout.strip())


def main():
    raw = pathlib.Path(sys.argv[1])
    out = pathlib.Path(sys.argv[2])
    tmp = out / "_tmp"
    tmp.mkdir(parents=True, exist_ok=True)
    report = {}
    trim = (f"silenceremove=start_periods=1:start_threshold={THRESH}:start_duration=0.005:"
            f"start_silence={HEAD_KEEP},areverse,"
            f"silenceremove=start_periods=1:start_threshold={THRESH}:start_duration=0.005:"
            f"start_silence={TAIL_KEEP},afade=t=in:d=0.025,areverse")
    for src in sorted(raw.glob("*.mp3")):
        name = src.stem
        trimmed = tmp / f"{name}.wav"
        run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(src), "-ac", "1",
             "-ar", "44100", "-af", trim, "-c:a", "pcm_f32le", str(trimmed)])
        i0, tp0, _ = measure(trimmed)
        gain = TARGET_I - i0
        chain = f"volume={gain:.2f}dB"
        limited = tp0 + gain > TARGET_TP - 0.5
        if limited:
            # Peaks would pass the ceiling: a transparent limiter catches only them
            # (sample ceiling -2 dBFS leaves room for the mp3's inter-sample peaks).
            chain += ",alimiter=limit=0.794:attack=1:release=50:level=disabled"
        final = out / f"{name}.mp3"
        run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(trimmed), "-af", chain,
             "-ac", "1", "-ar", "44100", "-c:a", "libmp3lame", "-b:a", "128k", str(final)])
        i1, tp1, d1 = measure(final)
        report[name] = {"raw_I": i0, "raw_TP": tp0, "gain_dB": round(gain, 2), "limiter": limited,
                        "I": i1, "TP": tp1, "duration": round(d1, 3)}
        print(f"{name:60s} {d1:5.2f}s  I {i0:6.1f} -> {i1:6.1f}  TP {tp1:5.1f}  gain {gain:+5.1f}"
              f"{'  +limiter' if limited else ''}")
    (out / "_tmp").joinpath("levels.json").write_text(json.dumps(report, indent=1))


if __name__ == "__main__":
    main()
