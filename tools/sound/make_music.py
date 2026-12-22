"""Plays the songs in songs.py on small synthesized instruments, as stereo OGGs
in assets/sounds/music.

    pip install numpy soundfile
    python tools/sound/make_music.py [name ...]

Everything is made from waves and noise, so the music is ours to use. Loops are
rendered in a circle: a note that rings past the end goes on at the start, so
there is no seam. After uploading, put the ids in src/client/UI/SongIds.luau.
"""

import pathlib
import re
import sys

import numpy as np
import soundfile

from songs import SONGS

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "sounds" / "music"
RMS = 0.13  # how loud every song is, before the peaks are rounded off
CEILING = 0.89
TABLE = 2048

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SHAPES = {"": (0, 4, 7), "m": (0, 3, 7), "maj": (0, 4, 7, 11)}


def pitch(name):
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", name).groups()
    return NAMES[letter] + {"#": 1, "b": -1, "": 0}[sign] + 12 * (int(octave) + 1)


def chord(name):
    root, sign, shape = re.fullmatch(r"([A-G])([#b]?)(m|maj)?", name).groups()
    return (NAMES[root] + {"#": 1, "b": -1, "": 0}[sign]) % 12, SHAPES[shape or ""]


def hertz(note):
    return 440 * 2 ** ((note - 69) / 12)


# name: strength of partial n, brightness limit in Hz, attack, how much is held, release
VOICES = {
    "lead": (lambda n: np.sin(np.pi * n * 0.25) / n, 7000, 0.006, 0.62, 0.09),
    "flute": (lambda n: {1: 1, 2: 0.28, 3: 0.12, 4: 0.04}.get(n, 0), 6000, 0.03, 0.85, 0.12),
    "bell": (lambda n: {1: 1, 2: 0.35, 4: 0.4, 7: 0.12, 10: 0.05}.get(n, 0), 9000, 0.003, 0.0, 1.6),
    "soft": (lambda n: 1 / n**1.3 * (n % 2 + 0.3), 1500, 0.09, 0.85, 0.35),
    "pluck": (lambda n: np.sin(np.pi * n * 0.125) / n, 4500, 0.003, 0.0, 0.1),
    "bass": (lambda n: np.sin(np.pi * n * 0.5) / n + 0.25 / n**2, 1700, 0.004, 0.7, 0.05),
}


def table(voice, frequency):
    strength, limit = VOICES[voice][:2]
    x = np.arange(TABLE + 1) / TABLE
    out = np.zeros(TABLE + 1)
    for n in range(1, int(min(40, 15000 // frequency)) + 1):  # nothing above what the rate can hold
        out += strength(n) / (1 + (n * frequency / limit) ** 2) * np.sin(2 * np.pi * n * x)
    return out / np.abs(out).max()


def note(voice, midi, seconds, vibrato=0.0):
    _, _, attack, held, release = VOICES[voice]
    frequency = hertz(midi)
    size = int((seconds + release) * RATE)
    t = np.arange(size) / RATE
    bend = vibrato * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.18) / 0.2, 0, 1)
    phase = np.cumsum(frequency * 2 ** (bend / 12)) / RATE % 1
    wave = np.interp(phase * TABLE, np.arange(TABLE + 1), table(voice, frequency))
    body = held + (1 - held) * np.exp(-t * (7 if held else 3.2 if voice == "bell" else 11))
    fade = np.clip((seconds + release - t) / release, 0, 1) ** 2
    end = np.where(t > seconds, fade, 1.0) if held else fade
    return wave * np.minimum(1, t / attack) * body * end


dice = np.random.default_rng(3)
HISS = dice.uniform(-1, 1, RATE)


def bright(signal, times=1):
    for _ in range(times):
        signal = np.diff(signal, prepend=0) * 0.6
    return signal


def drum(kind):
    def t(seconds):
        return np.arange(int(seconds * RATE)) / RATE

    if kind == "kick":
        x = t(0.2)
        return np.sin(2 * np.pi * (48 * x + 5.2 * (1 - np.exp(-x * 34)))) * np.exp(-x * 15) * np.minimum(1, (0.2 - x) / 0.02)
    if kind == "snare":
        x = t(0.17)
        crack = bright(HISS[: len(x)]) * np.exp(-x * 24)
        return (crack + 0.5 * np.sin(2 * np.pi * 190 * x) * np.exp(-x * 32)) * np.minimum(1, (0.17 - x) / 0.02)
    if kind == "hat":
        x = t(0.05)
        return bright(HISS[5000 : 5000 + len(x)], 2) * np.exp(-x * 80) * np.minimum(1, (0.05 - x) / 0.01)
    if kind == "tom":
        x = t(0.26)
        return np.sin(2 * np.pi * (92 * x + 2.2 * (1 - np.exp(-x * 20)))) * np.exp(-x * 12) * np.minimum(1, (0.26 - x) / 0.02)
    x = t(1.3)  # crash
    return bright(np.resize(HISS, len(x)), 2) * np.exp(-x * 4) * np.minimum(1, (1.3 - x) / 0.1)


KIT = {name: drum(name) for name in ("kick", "snare", "hat", "tom", "crash")}
KIT_LEVEL = {"kick": 0.8, "snare": 0.8, "hat": 0.75, "tom": 0.55, "crash": 0.6}

# Sixteen steps to a bar.
DRUMS = {
    "none": {},
    "pulse": {"kick": "x.......x.......", "hat": "....x.......x..."},
    "light": {"kick": "x.......x.......", "hat": "..x...x...x...x."},
    "stroll": {"kick": "x.......x.x.....", "snare": "....x.......x...", "hat": "x.x.x.xxx.x.x.x."},
    "rock": {"kick": "x.....x.x.......", "snare": "....x.......x...", "hat": "x.x.x.x.x.x.x.x."},
    "break": {"kick": "x..x..x...x.....", "snare": "....x.......x..x", "hat": "xxx.xxx.xxx.xxx."},
    "heavy": {"kick": "x.xxx.x.x.xxx.x.", "snare": "....x.......x...", "hat": "x...x...x...x..."},
    "march": {"kick": "x...x...x...x...", "snare": "x..xx.x.x..xx.xx", "hat": "..x...x...x...x."},
    "fanfare": {"kick": "x...x...x...x...", "tom": "..x...x...x...x."},
}
# Step, length in steps, how far above the chord's root.
BASS = {
    "stroll": [(0, 3, 0), (4, 2, 7), (8, 3, 0), (12, 2, 7), (14, 2, 12)],
    "long": [(0, 14, 0)],
    "drive": [(i, 1.6, 12 if i in (6, 14) else 0) for i in range(0, 16, 2)],
    "gallop": [(b + s, 0.9, 0) for b in range(0, 16, 4) for s in (0, 2, 3)],
    "stab": [(0, 2, 0), (3, 2, 0), (6, 1.6, 12), (10, 2, 0), (13, 2, 7)],
    "hits": [(0, 3, 0), (4, 3, 0), (8, 3, 0), (12, 3, 0)],
}


class Mix:
    def __init__(self, seconds, circle):
        self.size = round(seconds * RATE)
        self.circle = circle
        self.left, self.right = np.zeros(self.size), np.zeros(self.size)

    def add(self, seconds, signal, level, pan=0.0):
        at = round(seconds * RATE)
        for side, gain in ((self.left, 1 - max(0, pan)), (self.right, 1 + min(0, pan))):
            if self.circle:
                np.add.at(side, np.arange(at, at + len(signal)) % self.size, signal * level * gain)
            else:
                part = signal[: max(0, self.size - at)]
                side[at : at + len(part)] += part * level * gain

    def echo(self, seconds, amount):
        """Crosses sides on the way back, and goes round with the loop."""
        shift = round(seconds * RATE)
        left, right = self.left.copy(), self.right.copy()
        for k in range(1, 4):
            a, b = np.roll(left, shift * k), np.roll(right, shift * k)
            if not self.circle:
                a[: shift * k], b[: shift * k] = 0, 0
            if k % 2:
                a, b = b, a
            self.left += a * amount**k
            self.right += b * amount**k


def bars(text):
    out = []
    for i, bar in enumerate(text.split("|")):
        notes = [(n, float(beats)) for n, beats in (word.rsplit(":", 1) for word in bar.split())]
        assert abs(sum(b for _, b in notes) - 4) < 1e-6, f"bar {i + 1} has {sum(b for _, b in notes)} beats: {bar}"
        out.append(notes)
    return out


def render(song):
    beat = 60 / song["bpm"]
    step = beat / 4
    count = sum(len(bars(part["tune"])) for part in song["parts"])
    circle = not song.get("once")
    # Tunes and chords echo; bass and drums stay dry.
    wet, dry = Mix(count * 4 * beat, circle), Mix(count * 4 * beat, circle)
    start = 0
    for part in song["parts"]:
        tune, chords = bars(part["tune"]), part["chords"].split()
        assert len(tune) == len(chords), "one chord for every bar"
        lead = part.get("lead", "lead")
        for i, notes in enumerate(tune):
            bar = (start + i) * 4 * beat
            halves = [chord(c) for c in chords[i].split("/")]
            resting = not circle and all(n == "-" for n, _ in notes)

            def chord_at(s):
                return halves[int(s >= 8) if len(halves) > 1 else 0]

            at = 0.0
            for name, beats in notes:
                if name != "-":
                    midi = pitch(name)
                    long = beats * beat * (0.9 if beats >= 1 else 0.82)
                    if not circle and beats == 4:
                        long = beats * beat * 0.8
                    wet.add(bar + at * beat, note(lead, midi, long, 0.16 if beats >= 1 else 0), 0.42, -0.08)
                    if part.get("second") and beats >= 0.5:
                        # A second voice: the nearest chord note at least a third below.
                        root, shape = chord_at(at * 4)
                        below = next(m for m in range(midi - 3, midi - 14, -1) if (m - root) % 12 in shape)
                        wet.add(bar + at * beat, note("soft" if lead == "bell" else lead, below, long), 0.17, 0.35)
                at += beats
            if resting:
                continue
            for k, (root, shape) in enumerate(halves):
                span = 4 * beat / len(halves)
                for j, step_up in enumerate(shape):
                    midi = 55 + (root + step_up - 55) % 12
                    wet.add(bar + k * span, note("soft", midi, span * 0.92), 0.1, (-0.5, 0.5, 0, 0.25)[j])
            for s, long, up in BASS[part["bass"]]:
                root, _ = chord_at(s)
                low = 33 + (root - 33) % 12
                dry.add(bar + s * step, note("bass", low + up, long * step), 0.31)
            if part["arp"] != "off":
                every, voice, level = (1, "pluck", 0.12) if part["arp"] == "up" else (2, "bell", 0.12)
                for s in range(0, 16, every):
                    root, shape = chord_at(s)
                    ladder = sorted({72 + (root + u - 72) % 12 for u in shape})
                    ladder += [ladder[0] + 12]
                    n = (s // every) % (2 * len(ladder) - 2)
                    midi = ladder[n if n < len(ladder) else 2 * len(ladder) - 2 - n]
                    wet.add(bar + s * step, note(voice, midi, step * every * 0.8), level, 0.55 if n % 2 else -0.55)
            for piece, pattern in DRUMS[part["drums"]].items():
                for s, mark in enumerate(pattern):
                    if mark == "x":
                        accent = 1 if s % 4 == 0 or piece != "hat" else 0.7
                        dry.add(bar + s * step, KIT[piece], KIT_LEVEL[piece] * accent * 0.62, 0.2 if piece == "hat" else 0)
            if i == 0 and part["drums"] not in ("none", "pulse"):
                dry.add(bar, KIT["crash"], KIT_LEVEL["crash"] * 0.5, -0.25)
            if i == len(tune) - 1 and part["drums"] in ("rock", "heavy", "break", "march", "stroll"):
                for s in (12, 13, 14, 15):  # a fill into the next part
                    dry.add(bar + s * step, KIT["tom" if s % 2 else "snare"], 0.3)
        start += len(tune)
    wet.echo(beat * 0.75, 0.3)
    out = np.stack([wet.left + dry.left, wet.right + dry.right], axis=1)
    out -= out.mean(axis=0)
    out *= RMS / np.sqrt((out**2).mean())
    out = np.tanh(out * 1.15) / 1.15
    out *= min(1, CEILING / np.abs(out).max())
    if not circle:
        tail = int(0.6 * RATE)
        out[-tail:] *= np.linspace(1, 0, tail)[:, None] ** 2
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or SONGS:
        data = render(SONGS[name])
        path = OUT / f"{name}.ogg"
        with soundfile.SoundFile(path, "w", RATE, 2, "VORBIS", format="OGG", compression_level=0.72) as f:
            for i in range(0, len(data), RATE):  # libsndfile chokes on long single writes
                f.write(data[i : i + RATE])
        print(f"{name}: {len(data) / RATE:.1f} s, {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
