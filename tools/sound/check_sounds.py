"""Measures every sound and song, since a script can't listen to them.

    pip install numpy soundfile
    python tools/sound/check_sounds.py

Prints two tables. The first is measured from the files and fails on: clipping, a wrong peak or loudness, clicks at the
start, the end or the seam of a loop, silence inside, lopsided spectra, and
sounds that a phone speaker would lose. `phone` is how much quieter it gets
there; `game` is how loud it is in the game, at its volume in SoundIds.
The second is read from the notes in world_songs.py and fails on: tunes that miss
the chord on strong beats or rub against it, long runs of one note, bars that repeat
too often, tunes too high or low to follow, and two songs with the same hook.
Passing means nothing is broken. It doesn't mean it sounds good: listen before
uploading.
"""

import pathlib
import re
import sys

import numpy as np
import soundfile

from notes import bars, chord, pitch
from world_songs import SONGS

ROOT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "sounds"
ONCE = {"victory", "defeat"}
CLIENT = ROOT.parents[1] / "src" / "client"
SMALL_SPEAKER = 400  # Hz; a phone plays little below this
RESTARTS = {"blank"}  # goes back to an empty page on purpose
# How well-known old tunes begin, in halftones from note to note. Ours may not
# hold any of them. A list can't know every tune: a person has to listen for that.
KNOWN = {
    "Westminster chimes": (-4, -2, -5),
    "Dies irae": (-1, 1, -3, 2, -4),
    "Drunken Sailor": (0, 0, 0, 0, 0, -7, 3, 4),
    "Hall of the Mountain King": (2, 1, 2, 2, -3, 3),
    "Sakura": (0, 2, 0, 0, 2),
    "Ode to Joy": (0, 1, 2, 0, -2, -1, -2),
    "Toreador": (2, -2, -3, 0, 0, -2),
    "Ride of the Valkyries": (-5, 5, 3, 0),
    "Korobeiniki": (-5, 1, 2, -2, -1, -2),
    "Greensleeves": (3, 2, 2, 1, -1),
    "Wellerman": (0, 0, 0, 3, 4, 0, 0),
    "Twinkle": (0, 7, 0, 2, 0, -2),
    "Funeral march": (0, 0, 0, 3, -1, 0, -2, 0),
}


def db(x):
    return 20 * np.log10(max(x, 1e-9))


def loudness(data, rate):
    """LUFS as in ITU-R BS.1770, with its two filters applied as curves."""
    size = len(data)
    f = np.fft.rfftfreq(size, 1 / rate)
    s = 1j * np.tan(np.pi * np.minimum(f, rate / 2 - 1) / rate)
    k, q, gain = np.tan(np.pi * 1681.97 / rate), 0.7072, 10 ** (3.99984 / 20)
    shelf = (gain * s**2 + gain**0.4997 * k / q * s + k * k) / (s**2 + k / q * s + k * k)
    k, q = np.tan(np.pi * 38.135 / rate), 0.5003
    high = s**2 / (s**2 + k / q * s + k * k)
    weighted = np.fft.irfft(np.fft.rfft(data, axis=0) * (shelf * high)[:, None], size, axis=0)
    block, hop = int(0.4 * rate), int(0.1 * rate)
    if size < block:
        weighted, size = np.pad(weighted, ((0, block - size), (0, 0))), block
    power = np.array([(weighted[i : i + block] ** 2).mean(axis=0).sum() for i in range(0, size - block + 1, hop)])
    level = -0.691 + 10 * np.log10(power + 1e-12)
    loud = power[level > -70]
    if not len(loud):
        return -99.0
    gate = -0.691 + 10 * np.log10(loud.mean()) - 10
    return -0.691 + 10 * np.log10(power[level > max(gate, -70)].mean())


def seam(mono, loop):
    """The jump where the sound starts again (or starts and ends), next to its usual steps."""
    usual = np.percentile(np.abs(np.diff(mono)), 99.5) + 1e-4
    jump = abs(mono[0] - mono[-1]) if loop else max(abs(mono[0]), abs(mono[-1]))
    return jump / usual


def shares(mono, rate):
    power = np.abs(np.fft.rfft(mono)) ** 2
    f = np.fft.rfftfreq(len(mono), 1 / rate)
    total = power[f > 20].sum()
    return [power[(f >= a) & (f < b)].sum() / total for a, b in ((20, 200), (200, 2000), (2000, 8000), (8000, 23000))]


def quiet(mono, rate):
    """The longest silence before the last sound, in seconds."""
    step = int(0.02 * rate)
    on = [np.abs(mono[i : i + step]).max() > 0.004 for i in range(0, len(mono), step)]
    last = max((i for i, x in enumerate(on) if x), default=0)
    longest = run = 0
    for x in on[: last + 1]:
        run = 0 if x else run + 1
        longest = max(longest, run)
    return longest * 0.02


def phone(data, rate):
    """The same sound without what a phone speaker can't play."""
    spectrum = np.fft.rfft(data, axis=0)
    f = np.fft.rfftfreq(len(data), 1 / rate)
    return np.fft.irfft(spectrum / (1 + (SMALL_SPEAKER / np.maximum(f, 1)) ** 4)[:, None], len(data), axis=0)


def volumes(path):
    found = re.findall(r"(\w+) = \{ id = \d+, volume = ([\d.]+)", (CLIENT / path).read_text(encoding="utf8"))
    return {name: float(volume) for name, volume in found}


def seam_step(mono, rate):
    """The change in dB from the last half second to the first, and the usual one at the song's bar lines."""
    size = rate // 2
    level = [db(np.sqrt((mono[i : i + size] ** 2).mean())) for i in range(0, len(mono) - size + 1, size)]
    return abs(level[0] - level[-1]), np.percentile(np.abs(np.diff(level)), 95)


def score(song):
    """What the notes say: [name, how much, too much?]"""
    count, held = song.get("count", 4), song.get("held", 1)
    strong = fits = rubs = leaps = run = longest = 0
    tune, seen, repeated, before = [], [], 0, None
    for part in song["parts"]:
        for notes, chords in zip(bars(part["tune"], count), part["chords"].split()):
            halves = [chord(c) for c in chords.split("/")]
            at = 0.0
            for name, beats in notes:
                if name != "-":
                    midi = pitch(name)
                    # Everything that sounds on the first and the middle beat.
                    for beat in (0,) if count == 3 else (0, count / 2):
                        if at <= beat < at + beats:
                            root, shape = halves[int(beat > 0) if len(halves) > 1 else 0]
                            inside = (midi - root) % 12 in shape
                            strong, fits = strong + 1, fits + inside
                            # A long note a halftone above one of the chord's.
                            if not inside and beats >= held and (midi - root - 1) % 12 in shape:
                                rubs += 1
                    run = run + 1 if tune and tune[-1] == midi else 1
                    longest = max(longest, run)
                    leaps = max(leaps, abs(midi - tune[-1]) if tune else 0)
                    tune.append(midi)
                at += beats
            repeated = max(repeated, 1 + (seen[-1:] == [notes]) * repeated)
            seen.append(notes)
    fresh = len({str(b) for b in seen}) / len(seen)
    steps = tuple(b - a for a, b in zip(tune, tune[1:]))
    return {
        "bars": len(seen), "fit": fits / strong, "rubs": rubs, "same": longest, "twice": repeated,
        "fresh": fresh, "low": min(tune), "high": max(tune), "leap": leaps, "steps": steps,
    }


def holds(steps, piece):
    return any(steps[i : i + len(piece)] == piece for i in range(len(steps) - len(piece) + 1))


def check_notes():
    failed = []
    print(f"\n{'':18}{'bars':>5}{'on chord':>10}{'rubs':>6}{'same note':>11}{'new bars':>10}{'range':>9}{'leap':>6}")
    scores = {name: score(song) for name, song in SONGS.items()}
    for name, s in scores.items():
        print(
            f"{name:18}{s['bars']:5}{s['fit']:10.0%}{s['rubs']:6}{s['same']:11}{s['fresh']:10.0%}"
            f"{s['low']:5}-{s['high']}{s['leap']:6}"
        )
        checks = {
            "the tune misses the chords": s["fit"] < 0.85 and name not in ONCE,
            "the tune rubs against a chord": s["rubs"] > 0,
            "one note too often in a row": s["same"] > 4,
            "the same bar more than twice in a row": s["twice"] > 2,
            "too little that is new": s["fresh"] < 0.4,
            "out of range": s["low"] < 52 or s["high"] > 91,
            "a leap nobody can sing": s["leap"] > 14,
        }
        failed += [f"{name}: {what}" for what, bad in checks.items() if bad]
        failed += [f"{name}: goes like {known}" for known, piece in KNOWN.items() if holds(s["steps"], piece)]
        for other, against in scores.items():
            if other < name and holds(against["steps"], s["steps"][:8]):
                failed.append(f"{name}: begins like something in {other}")
    return failed


def main():
    failed = []
    levels = {".wav": volumes("Battle/SoundIds.luau"), ".ogg": volumes("UI/SongIds.luau")}
    print(f"{'':18}{'sec':>6}{'KB':>6}{'peak':>7}{'LUFS':>7}{'phone':>7}{'game':>7}{'seam':>6}{'gap':>6}   <200  -2k  -8k  >8k")
    for path in sorted(ROOT.glob("*.wav")) + sorted((ROOT / "music").glob("*.ogg")):
        data, rate = soundfile.read(path, always_2d=True)
        song, mono = path.suffix == ".ogg", data.mean(axis=1)
        loop = song and path.stem not in ONCE
        peak, loud, jump = db(np.abs(data).max()), loudness(data, rate), seam(mono, loop)
        low, mid, high, top = shares(mono, rate)
        gap = quiet(mono, rate)
        lost = loudness(phone(data, rate), rate) - loud
        step, usual = seam_step(mono, rate) if loop else (0, 0)
        written = SONGS.get(path.stem) if song else None
        length = sum(len(p["chords"].split()) for p in written["parts"]) * written.get("count", 4) * 60 / written["bpm"] if written else 0
        game = loud + db(levels[path.suffix].get(path.stem, 0))
        print(
            f"{path.stem:18}{len(data) / rate:6.2f}{path.stat().st_size // 1024:6}{peak:7.1f}{loud:7.1f}{lost:7.1f}{game:7.1f}{jump:6.2f}{gap:6.2f}"
            f"   {low:4.0%} {mid:4.0%} {high:4.0%} {top:4.0%}"
        )
        checks = {
            "clips": peak > -0.2,
            "peak": not (-7 if song else -1.6) <= peak,
            "loudness": song and not -19 <= loud <= -13,
            "click": jump > 1.5,
            "silence inside": gap > 0.35,
            "length": song and loop and not 30 <= len(data) / rate <= 90,
            "not made from today's notes": written and abs(length - len(data) / rate) > 0.05,
            "drops at the seam": loop and path.stem not in RESTARTS and step > max(6, usual * 1.5),
            "too big": song and path.stat().st_size > 900 * 1024,
            "muddy": song and low > 0.75,
            "harsh": song and high + top > 0.35,
            "lost on a phone": lost < -10,
            "offset": song and abs(mono.mean()) > 0.01,
        }
        failed += [f"{path.stem}: {what}" for what, bad in checks.items() if bad]
    failed += [f"{name}: has no file" for name in SONGS if not (ROOT / "music" / f"{name}.ogg").exists()]
    failed += check_notes()
    print("\n" + "\n".join(failed) if failed else "\nNothing is broken. A person still has to listen.")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
