"""Plays the songs in songs.py on synthesized instruments, as stereo OGGs in
assets/sounds/music.

    pip install numpy scipy soundfile
    python tools/sound/make_music.py [name ...]

Everything is made from waves and noise, so the music is ours to use. Loops are
rendered in a circle: a note, or its echo, that rings past the end goes on at
the start, so there is no seam. After uploading, put the ids in
src/client/UI/SongIds.luau (tools/sound/upload.py does it).
"""

import functools
import pathlib
import re
import sys
import zlib

import numpy as np
import soundfile

from songs import SONGS
from synth import *  # noqa: F403

OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "sounds" / "music"
RMS = 0.13  # how loud every song is, before the peaks are rounded off
CEILING = 0.8

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SIGNS = {"#": 1, "b": -1, "": 0}
SHAPES = {"": (0, 4, 7), "m": (0, 3, 7), "maj": (0, 4, 7, 11)}


def pitch(name):
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", name).groups()
    return NAMES[letter] + SIGNS[sign] + 12 * (int(octave) + 1)


def chord(name):
    root, sign, shape = re.fullmatch(r"([A-G])([#b]?)(maj|m)?", name).groups()
    return (NAMES[root] + SIGNS[sign]) % 12, SHAPES[shape or ""]


# --- The players. Each takes a midi note, how long it is held and some dice.


def held(sec, attack, release, sag=0.75, sink=0.4):
    """Up, down to a level while the note is held, then away."""
    x = t(sec + release)
    body = sag + (1 - sag) * np.exp(-x / sink)
    return np.minimum(1, x / attack) * body * np.clip((sec + release - x) / release, 0, 1) ** np.where(x > sec, 1.5, 0)


def stack(midi, size, dice, shape, spread, count):
    """The same note several times, slightly out of tune with itself."""
    offs = np.linspace(-spread, spread, count)
    return sum(reed(np.full(size, hertz(midi) * 2 ** (off / 1200)), shape, dice) for off in offs) / count**0.5


def closing(raw, bright, dark, time):
    """A filter that snaps shut: bright at the front, dark after `time`."""
    open_ = np.exp(-np.arange(len(raw)) / RATE / time)
    return band(raw, high=bright) * open_ + band(raw, high=dark) * (1 - open_)


def pluck(midi, sec, dice):
    env = held(sec, 0.002, 0.18, 0.12, 0.12)
    return 0.9 * closing(stack(midi, len(env), dice, "saw", 9, 3), min(8000, hertz(midi) * 9), hertz(midi) * 1.6, 0.045) * env


def bell(midi, sec, dice):
    return 0.75 * glass(midi, max(0.9, sec + 0.5), 0.26)


def lead(midi, sec, dice):
    # The big one: seven saws, a hard front and a little grit.
    env = held(sec, 0.004, 0.12, 0.7, 0.2)
    raw = stack(midi, len(env), dice, "saw", 17, 7) + 0.4 * stack(midi + 12, len(env), dice, "saw", 12, 3)
    return 0.55 * drive(closing(raw, 9000, 4200, 0.12) * env, 1.5)


def hard(midi, sec, dice):
    # A narrow, angry one for riffs.
    env = held(sec, 0.002, 0.05, 0.6, 0.09)
    raw = stack(midi, len(env), dice, "pulse", 7, 2) + 0.6 * stack(midi - 12, len(env), dice, "saw", 9, 2)
    return 0.6 * drive(closing(raw, 7000, 2200, 0.06) * env, 3.5)


def arp(midi, sec, dice):
    env = held(sec, 0.002, 0.06, 0.2, 0.05)
    return 0.7 * closing(stack(midi, len(env), dice, "pulse", 5, 2), 7000, 1600, 0.03) * env


def pad(midi, sec, dice):
    env = held(sec, 0.12, 0.4, 0.95)
    return 0.6 * band(stack(midi, len(env), dice, "saw", 15, 5), high=1900) * env


def bright(midi, sec, dice):
    env = held(sec, 0.02, 0.3, 0.9)
    return 0.55 * band(stack(midi, len(env), dice, "saw", 18, 7), high=6500) * env


def air(midi, sec, dice):
    # Voices with no words, far back.
    env = held(sec, 0.16, 0.45, 0.95)
    raw = stack(midi + 12, len(env), dice, "saw", 18, 5)
    return (sum(a * band(raw, f * 0.86, f * 1.14, 1) for f, a in ((720, 1), (1150, 0.7), (2800, 0.4))) + 0.3 * band(raw, high=500)) * env


def stab(midi, sec, dice):
    env = held(sec, 0.002, 0.09, 0.35, 0.07)
    return 0.8 * closing(stack(midi, len(env), dice, "saw", 14, 5), 8000, 1500, 0.06) * env


def sub(midi, sec, dice):
    env = held(sec, 0.006, 0.05, 0.85, 0.3)
    return 0.8 * drive(osc(hertz(midi), len(env) / RATE + 0.001)[: len(env)] * env, 1.8)


def bass(midi, sec, dice):
    # A sine for the weight and saws for the bite, so a phone still plays a bass line.
    env = held(sec, 0.003, 0.04, 0.7, 0.1)
    low = osc(hertz(midi), len(env) / RATE + 0.001)[: len(env)]
    bite = closing(stack(midi + 12, len(env), dice, "saw", 11, 3), 4200, 1100, 0.07)
    return 0.7 * drive((0.8 * low + 0.75 * bite) * env, 2.2)


def reese(midi, sec, dice):
    # Two saws grinding against each other over a clean low sine.
    env = held(sec, 0.008, 0.06, 0.95)
    x = np.arange(len(env)) / RATE
    raw = stack(midi + 12, len(env), dice, "saw", 24, 4)
    turn = 0.5 + 0.5 * np.sin(2 * np.pi * 0.9 * x + dice.uniform(0, 6))
    growl = band(raw, high=800) * (1 - turn) + band(raw, high=2600) * turn
    low = osc(hertz(midi), len(env) / RATE + 0.001)[: len(env)]
    return 0.6 * drive((0.7 * low + 0.9 * growl) * env, 2.8)


# voice: (player, loudness, how much echo of the room, delay)
VOICES = {
    "pluck": (pluck, 0.5, 0.28, 0.22), "bell": (bell, 0.28, 0.40, 0.25), "lead": (lead, 0.34, 0.22, 0.18),
    "hard": (hard, 0.27, 0.12, 0.12), "arp": (arp, 0.17, 0.18, 0.20), "pad": (pad, 0.15, 0.30, 0.0),
    "bright": (bright, 0.11, 0.30, 0.0), "air": (air, 0.15, 0.45, 0.0), "stab": (stab, 0.17, 0.22, 0.14),
    "sub": (sub, 0.17, 0.0, 0.0), "bass": (bass, 0.13, 0.02, 0.0), "reese": (reese, 0.14, 0.03, 0.0),
}

# --- Drums. Each is made three times, so no two in a row are quite the same.


def strike(kind, d):
    if kind == "kick":
        return drive(mix((0, osc(slide(0.26, 260, 48, 0.02)) * fall(0.26, 0.075, 0.0006)), (0, 0.6 * band(hiss(0.008, d), low=2500) * fall(0.008, 0.0015))), 2.4)
    if kind == "thud":  # a soft kick
        return drive(osc(slide(0.24, 130, 50, 0.02)) * fall(0.24, 0.08, 0.003), 1.4)
    if kind == "snare":
        wires = band(hiss(0.24, d), 1500, 10000) * fall(0.24, 0.045)
        return drive(mix((0, 1.9 * wires), (0, 1.0 * osc(slide(0.14, 420, 195, 0.012)) * fall(0.14, 0.035, 0.0005)), (0, crush(band(hiss(0.05, d), 1200, 7000), 4, 4) * fall(0.05, 0.01))), 2.0)
    if kind == "hat":
        return 0.9 * band(hiss(0.05, d), low=8000) * fall(0.05, 0.01)
    if kind == "open":
        return 0.8 * band(hiss(0.24, d), low=7000) * fall(0.24, 0.07)
    if kind == "shaker":
        return 0.7 * band(hiss(0.09, d), 4500, 11000) * hump(0.09, 0.35, 1.5)
    if kind == "crash":
        return band(hiss(2.0, d), 2500, 14000) * fall(2.0, 0.5, 0.003)
    if kind == "tick":  # the hit marker's little sister
        return modes(2100 * d.uniform(0.98, 1.02), 0.06, [(1, 1, 0.012), (1.5, 0.7, 0.008), (2.31, 0.5, 0.005)], 0.0003)
    if kind == "impact":
        return mix((0, drive(osc(slide(1.4, 200, 38, 0.06)) * fall(1.4, 0.4), 3)), (0, 0.5 * band(hiss(1.0, d), 200, 3000) * fall(1.0, 0.16)))
    if kind == "rise":  # air going up into the next part
        sec = 1.2
        return sweep(hiss(sec, d), slide(sec, 500, 9000), 1.4) * (t(sec) / sec) ** 2.2 * np.minimum(1, (sec - t(sec)) / 0.006)
    hands = [(at, band(hiss(0.14, d), 1000, 7000) * fall(0.14, 0.006 if at < 0.02 else 0.038)) for at in (0, 0.009, 0.02)]
    return 1.3 * mix(*hands)  # clap


# loudness, side, how much room
KIT = {
    "kick": (0.36, 0, 0.02), "thud": (0.28, 0, 0.03), "snare": (0.38, 0.03, 0.14), "hat": (0.34, 0.3, 0.02), "open": (0.24, -0.25, 0.04),
    "shaker": (0.26, -0.35, 0.05), "crash": (0.22, -0.3, 0.1), "tick": (0.2, 0.4, 0.2), "impact": (0.34, 0, 0.2), "rise": (0.30, 0, 0.1), "clap": (0.30, -0.1, 0.18),
}

# Sixteen steps to a bar: X hard, x normal, o soft. Bars take turns where there is a "|".
DRUMS = {
    "lounge": {"thud": "X......x..x.....|X......x..x...o.", "clap": "....x.......x...", "hat": "..x...x...x...xo"},
    "shaker": {"shaker": "x.o.X.o.x.o.X.o."},
    "ticks": {"tick": "x..o..x...o.x...|..x..o..x..x..o."},
    "drive": {"kick": "X..x..x.X..x..x.|X..x..x.X.x...x.", "snare": "....X.......X...|....X.......X..o", "hat": "x.o.x.o.x.o.x.oo"},
    "four": {"kick": "X...X...X...X...", "open": "..x...x...x...x.", "clap": "....X.......X..."},
    "half": {"kick": "X..x......x.....|X..x......x..x..", "snare": "........X.......", "hat": "x.o.x.o.x.ooxooo"},
    "stomp": {"kick": "X..X..X.....x.x.", "snare": "........X.......|........X.....xx", "hat": "x...x...x...x...", "tick": "..x..x....x..x.."},
    "break": {"kick": "X.........x.....|X.x.......x.....", "snare": "....X..o.o..X..o", "hat": "x.x.x.x.x.x.x.x."},
    "build": {"kick": "X...X...X...X...", "clap": "....x.......x...|..x...x...x.x.x."},
    "pulse": {"thud": "x.....o.x.....o."},
    "fanfare": {"kick": "X..X..X.X.X.X...", "clap": "....X.......X.xx"},
}
FORCE = {"X": 1.0, "x": 0.75, "o": 0.42}

# Step, length in steps, how far above the chord's root.
BASS = {
    "long": [(0, 14, 0)],
    "lazy": [(0, 5, 0), (7, 2, 0), (10, 4, 0)],
    "eighths": [(i, 1.6, 12 if i in (6, 14) else 0) for i in range(0, 16, 2)],
    "threes": [(0, 2.6, 0), (3, 2.6, 0), (6, 1.7, 12), (8, 2.6, 0), (11, 2.6, 0), (14, 1.7, 12)],
    "sixteens": [(i, 0.8, 12 if i in (3, 11, 14) else 0) for i in range(16) if i % 4],
    "stomp": [(0, 2.6, 0), (3, 2.6, 0), (6, 3.6, 0), (12, 1.7, 0), (14, 1.7, 1)],
    "roll": [(0, 6, 0), (7, 2.6, 0), (10, 5.6, 0)],
    "quarters": [(0, 3, 0), (4, 3, 0), (8, 3, 0), (12, 3, 0)],
}
# The same for chords played in rhythm.
CHOP = {
    "offbeat": [(b + 2, 1.5, 0.9) for b in range(0, 16, 4)],
    "threes": [(0, 2.2, 1), (3, 2.2, 0.85), (6, 1.5, 0.9), (8, 2.2, 0.95), (11, 2.2, 0.85), (14, 1.5, 0.9)],
    "lazy": [(3, 2.5, 0.8), (10, 3, 0.7)],
    "stabs": [(0, 2, 1), (6, 1.5, 0.8), (10, 2, 0.9)],
}


class Mix:
    """A stereo tape. With `circle`, what runs off the end comes in at the start."""

    def __init__(self, size, circle):
        self.size, self.circle = size, circle
        self.tape = np.zeros((size, 2))

    def add(self, at, signal, level, side=0.0):
        at = int(at)
        x = (pan(signal, side) if signal.ndim == 1 else signal) * level
        while len(x):
            if at >= self.size:
                if not self.circle:
                    return
                at -= self.size
            part = x[: self.size - at]
            self.tape[at : at + len(part)] += part
            x, at = x[len(part) :], at + len(part)

    def through(self, impulse):
        """What this tape sounds like in a room, or through a delay."""
        size = self.size if self.circle else self.size + len(impulse)
        if self.circle and len(impulse) > size:
            raise ValueError("the echo is longer than the song")
        both = np.fft.rfft(self.tape, size, axis=0) * np.fft.rfft(impulse, size, axis=0)
        return np.fft.irfft(both, size, axis=0)[: self.size]


def bars(text):
    out = []
    for i, bar in enumerate(text.split("|")):
        notes = [(n, float(beats)) for n, beats in (word.rsplit(":", 1) for word in bar.split())]
        assert abs(sum(b for _, b in notes) - 4) < 1e-6, f"bar {i + 1} has {sum(b for _, b in notes)} beats: {bar}"
        out.append(notes)
    return out


def delay(seconds, back=0.42):
    """Repeats that cross from side to side, each a little darker."""
    shift = int(seconds * RATE)
    out = np.zeros((shift * 5, 2))
    for k in range(1, 5):
        tap = band(np.r_[1.0, np.zeros(400)], high=5000 / k, order=1)
        out[shift * k : shift * k + 401, k % 2] += tap[: len(out) - shift * k] * back ** (k - 1)
        out[shift * k : shift * k + 401, 1 - k % 2] += 0.35 * tap[: len(out) - shift * k] * back ** (k - 1)
    return out


def render(name, song):
    dice = np.random.default_rng(zlib.crc32(name.encode()))
    beat = 60 / song["bpm"]
    count = sum(len(bars(part["tune"])) for part in song["parts"])
    circle = not song.get("once")
    size = round(count * 4 * beat * RATE)
    # The kick pushes `under` down for a moment, so it is felt without being loud.
    over, under, beats_, echo, late = (Mix(size, circle) for _ in range(5))
    kicks = np.zeros(size)
    made = {kind: [strike(kind, dice) for _ in range(3)] for kind in KIT}

    @functools.lru_cache(None)
    def note(voice, midi, long, take):
        return VOICES[voice][0](midi, long, np.random.default_rng(zlib.crc32(f"{voice}{midi}{long}{take}".encode())))

    def when(bar, step):
        """Swing leans every second eighth back a little."""
        lean = song.get("swing", 0) * 2 if step % 4 == 2 else 0
        return (bar * 16 + step + lean) * beat / 4 * RATE

    def play(voice, midi, at, seconds, level, side=0.0, tape=over, loose=0.0):
        _, loud, room_, repeats = VOICES[voice]
        signal = note(voice, midi, round(seconds, 3), int(dice.integers(2)))
        at = max(0, at + dice.normal(0, loose) * RATE)
        level *= loud * dice.uniform(0.92, 1.05)
        tape.add(at, signal, level, side)
        if room_:
            echo.add(at, signal, level * room_, side * 0.5)
        if repeats:
            late.add(at, signal, level * repeats, side)

    def beat_on(kind, at, force):
        loud, side, room_ = KIT[kind]
        signal = made[kind][dice.integers(3)]
        beats_.add(at, signal, loud * force, side)
        echo.add(at, signal, loud * force * room_, side)
        if kind in ("kick", "thud") and at < size:
            kicks[int(at)] = force

    start = 0
    for part in song["parts"]:
        part = {**song["band"], **part}
        tune, chords = bars(part["tune"]), part["chords"].split()
        assert len(tune) == len(chords), "one chord for every bar"
        for i, notes in enumerate(tune):
            bar = start + i
            halves = [chord(c) for c in chords[i].split("/")]
            resting = not circle and all(n == "-" for n, _ in notes)

            def chord_at(step):
                return halves[int(step >= 8) if len(halves) > 1 else 0]

            at = 0.0
            for name_, beats in notes:
                if name_ != "-":
                    midi, step = pitch(name_), at * 4
                    long = beats * beat * (0.92 if beats >= 1 else 0.82)
                    accent = 1.0 if at % 1 == 0 else 0.88
                    for k, (voice, level) in enumerate(part["lead"]):
                        play(voice, midi, when(bar, step), long, level * accent, (0.0, 0.25)[k], loose=0.003)
                    if part["harmony"]:
                        # The nearest chord note at least a third below.
                        root, shape = chord_at(step)
                        below = next(m for m in range(midi - 3, midi - 14, -1) if (m - root) % 12 in shape)
                        voice, level = part["harmony"]
                        play(voice, below, when(bar, step), long, level * accent, -0.4, loose=0.004)
                at += beats
            if resting:
                continue
            ending = not circle and i > 0 and all(n == "-" for n, _ in tune[min(i + 1, len(tune) - 1)])
            for k, (root, shape) in enumerate(halves):
                span = 4 * beat / len(halves)
                for j, up in enumerate(shape):
                    midi = 55 + (root + up - 55) % 12
                    voice, level = part["pad"]
                    play(voice, midi, when(bar, k * 8), span * (1.6 if ending else 0.97), level, (-0.6, 0.6, 0, 0.3)[j], under)
            if ending:  # the last chord: one hit, and let it ring
                root, shape = halves[0]
                play(part["bass"][0], 33 + (root - 33) % 12, when(bar, 0), 2.6 * beat, 1.0, tape=under)
                for j, up in enumerate((*shape, 12)):
                    midi = 60 + root % 12 + up
                    play("bell", midi + 12, when(bar, 0) + j * 0.06 * RATE, 3 * beat, 0.9, (-0.5, 0.5)[j % 2])
                    if part["drums"]:
                        play(part["lead"][0][0], midi, when(bar, 0), 2.6 * beat, 0.4, (-0.4, 0.4)[j % 2])
                if part["drums"]:
                    for kind in ("impact", "crash"):
                        beat_on(kind, when(bar, 0), 1.0)
                continue
            voice, pattern = part["bass"]
            for s, long, up in BASS[pattern]:
                low = 33 + (chord_at(s)[0] - 33) % 12
                play(voice, low + up, when(bar, s), long * beat / 4, 1.0, tape=under)
            if part["chop"]:
                voice, pattern = part["chop"]
                for s, long, level in CHOP[pattern]:
                    root, shape = chord_at(s)
                    for j, up in enumerate(shape):
                        midi = 60 + (root + up - 60) % 12
                        play(voice, midi, when(bar, s), long * beat / 4, level, (-0.5, 0.5, 0, 0.3)[j], under)
            if part["arp"]:
                voice, every = part["arp"]
                for s in range(0, 16, every):
                    root, shape = chord_at(s)
                    ladder = sorted({67 + (root + up - 67) % 12 for up in shape})
                    ladder += [m + 12 for m in ladder[:2]]
                    n = (s // every) % (2 * len(ladder) - 2)
                    midi = ladder[n if n < len(ladder) else 2 * len(ladder) - 2 - n]
                    play(voice, midi, when(bar, s), beat / 4 * every * 0.8, 0.9 if s % 4 == 0 else 0.7, 0.55 if n % 2 else -0.55)
            filling = part["fill"] and i == len(tune) - 1
            for pattern in part["drums"]:
                for kind, text in DRUMS[pattern].items():
                    steps = text.split("|")
                    for s, mark in enumerate(steps[i % len(steps)]):
                        if mark != "." and not (filling and s >= 8 and kind not in ("kick", "thud")):
                            beat_on(kind, when(bar, s) + max(0, dice.normal(0, 0.002)) * RATE, FORCE[mark] * dice.uniform(0.92, 1.05))
            if filling:
                if song.get("soft"):
                    hits = ((10, "tick"), (12, "clap"), (13, "tick"), (15, "tick"))
                else:
                    hits = ((8, "snare"), (10, "snare"), (11, "snare"), (12, "snare"), (13, "snare"), (14, "snare"), (15, "snare"))
                for k, (s, kind) in enumerate(hits):
                    beat_on(kind, when(bar, s), 0.4 + 0.07 * k)
                beat_on("rise", max(0, when(bar + 1, 0) - len(made["rise"][0])), 0.4 if song.get("soft") else 0.8)
            if i == 0 and circle and part["drums"]:
                beat_on("crash", when(bar, 0), 0.2 if song.get("soft") else 0.8)
                if not song.get("soft"):
                    beat_on("impact", when(bar, 0), 0.5)
        start += len(tune)

    dip = np.zeros(size)
    if kicks.any():
        shape = np.exp(-t(0.3) / 0.07)
        dip = np.fft.irfft(np.fft.rfft(kicks) * np.fft.rfft(shape, size), size) if circle else np.convolve(kicks, shape)[:size]
    under.tape *= 1 - 0.55 * np.clip(dip, 0, 1)[:, None]
    # Everything rings in one room: a hall for slow songs, a small stage for fast ones.
    hall = room(2.4 if song["bpm"] < 110 else 1.3, dice, 6500)
    out = over.tape + under.tape + beats_.tape + echo.through(hall) + late.through(delay(beat * 0.75))

    lead_in = np.vstack([out[-RATE:], out]) if circle else out  # so the filter is already moving when a loop starts
    out = band(lead_in, low=32)
    out = (out + 0.6 * band(out, low=2500))[-size:]  # a little air on top
    out *= RMS / np.sqrt((out**2).mean())
    out = np.tanh(out * 1.3) / 1.3
    if circle:  # the limiter must see round the corner too
        edge = RATE // 10
        out = limit(np.vstack([out[-edge:], out, out[:edge]]), CEILING)[edge:-edge]
    else:
        out = limit(out, CEILING)
        tail = int(1.2 * RATE)
        out[-tail:] *= np.linspace(1, 0, tail)[:, None] ** 2
        out[:40] *= np.linspace(0, 1, 40)[:, None]
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or SONGS:
        data = render(name, SONGS[name])
        path = OUT / f"{name}.ogg"
        with soundfile.SoundFile(path, "w", RATE, 2, "VORBIS", format="OGG", compression_level=0.6) as f:
            for i in range(0, len(data), RATE):  # libsndfile chokes on long single writes
                f.write(data[i : i + RATE])
        print(f"{name}: {len(data) / RATE:.1f} s, {path.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
