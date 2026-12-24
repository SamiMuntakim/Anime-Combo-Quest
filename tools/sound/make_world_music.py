"""Plays the songs in songs.py on small synthesized instruments, as stereo OGGs
in assets/sounds/music.

    pip install numpy soundfile
    python tools/sound/make_world_music.py [name ...]

Everything is made from waves and noise, so the music is ours to use. Loops are
rendered in a circle: a note that rings past the end goes on at the start, so
there is no seam. The mix is made by measuring: in every part the tune, the
chords, the bass and the drums are set to the loudness in BALANCE, as an ear
would weigh them. After uploading, put the ids in src/client/UI/SongIds.luau.
"""

import functools
import multiprocessing
import pathlib
import sys
from dataclasses import dataclass
from typing import Callable

import numpy as np
import soundfile

from check_sounds import loudness
from notes import bars, chord, pitch
from world_songs import SONGS

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "sounds" / "music"
LOUDNESS = -15.5  # LUFS of every song
CEILING = 0.82  # leaves room for what the compression adds
TABLE = 2048
# dB against the tune, in every part.
BALANCE = {"tune": 0, "counter": -5, "band": -4, "bass": -6.5, "drums": -4}

dice = np.random.default_rng(3)
HISS = dice.uniform(-1, 1, RATE * 2)


def hertz(note):
    return 440 * 2 ** ((note - 69) / 12)


def band(signal, low, high):
    """Keeps what is between two frequencies, with soft edges."""
    f = np.fft.rfftfreq(len(signal), 1 / RATE)
    keep = 1 / (1 + (f / high) ** 4) * (f**2 / (f**2 + low**2))
    return np.fft.irfft(np.fft.rfft(signal) * keep, len(signal))


###############################################################################
# Instruments
###############################################################################


@dataclass
class Voice:
    strength: Callable | None = None  # of partial n, at frequency f
    limit: float = 6000  # Hz; partials get weaker above it
    attack: float = 0.006
    held: float = 0.0  # how much of it stays while the note is held; 0 rings out
    release: float = 0.1
    decay: float = 7
    spread: tuple = (0,)  # cents: several players, never quite together; the one at 0 leads
    bite: float = 0  # seconds until it is as bright as it gets, like brass
    breath: float = 0
    vibrato: float = 1
    tones: tuple = ()  # (times the pitch, strength, times the decay): bells and bars
    string: tuple = ()  # (seconds it rings, brightness 0-1): a plucked string
    level: float = 1


def listed(**strengths):
    table = {int(k[1:]): v for k, v in strengths.items()}
    return lambda n, f: table.get(n, 0)


def saw(n, f):
    return 1 / n


def throat(n, f):
    """An "ah": the voice is strong where the mouth rings."""
    return (0.12 + sum(a * np.exp(-(((n * f - at) / wide) ** 2)) for at, wide, a in ((650, 260, 1), (1100, 260, 0.7), (2700, 500, 0.25)))) / n**0.4


VOICES = {
    "lead": Voice(lambda n, f: np.sin(np.pi * n * 0.25) / n, 7000, 0.006, 0.62, 0.09),
    "flute": Voice(listed(n1=1, n2=0.28, n3=0.12, n4=0.04), 6000, 0.03, 0.85, 0.12),
    "bell": Voice(listed(n1=1, n2=0.35, n4=0.4, n7=0.12, n10=0.05), 9000, 0.003, 0, 1.6, 3.2),
    "soft": Voice(lambda n, f: 1 / n**1.3 * (n % 2 + 0.3), 1500, 0.09, 0.85, 0.35),
    "pluck": Voice(lambda n, f: np.sin(np.pi * n * 0.125) / n, 4500, 0.003, 0, 0.1, 11),
    "bass": Voice(lambda n, f: np.sin(np.pi * n * 0.5) / n + 0.25 / n**2, 1700, 0.004, 0.7, 0.05),
    # Reeds, pipes and voices
    "accordion": Voice(lambda n, f: 1 / n**0.8, 3200, 0.025, 0.92, 0.06, spread=(-7, 0, 9)),
    "whistle": Voice(listed(n1=1, n2=0.18, n3=0.06), 6000, 0.018, 0.9, 0.08, breath=0.05),
    "bamboo": Voice(listed(n1=1, n2=0.3, n3=0.2, n4=0.05), 6000, 0.05, 0.8, 0.16, breath=0.12, vibrato=1.8),
    "clarinet": Voice(lambda n, f: (1 if n % 2 else 0.12) / n, 3500, 0.02, 0.9, 0.08),
    "organ": Voice(listed(n1=1, n2=0.7, n3=0.4, n4=0.5, n6=0.25, n8=0.2), 5000, 0.012, 1, 0.14, spread=(-3, 0, 3), vibrato=0),
    "choir": Voice(throat, 5000, 0.12, 0.95, 0.32, spread=(-11, 0, 9), breath=0.03),
    "theremin": Voice(listed(n1=1, n2=0.3, n3=0.12), 5000, 0.07, 1, 0.12, vibrato=2.4),
    "steam": Voice(tones=((1, 1, 0), (1.5, 0.8, 0), (2, 0.6, 0), (3.02, 0.2, 0)), attack=0.09, held=1, release=0.25, breath=0.2, vibrato=0),
    # Bows
    "fiddle": Voice(lambda n, f: (1 + 0.7 * np.cos(n * 1.7)) / n, 4200, 0.03, 0.9, 0.08, vibrato=1.3),
    "strings": Voice(saw, 3400, 0.06, 0.95, 0.22, spread=(-8, 0, 7)),
    "staccato": Voice(saw, 3800, 0.008, 0, 0.09, 9, spread=(-7, 0, 6)),
    # Brass
    "trumpet": Voice(lambda n, f: 1 / n**0.7, 4200, 0.02, 0.88, 0.08, bite=0.05, spread=(-4, 0, 5)),
    "horn": Voice(lambda n, f: 1 / n**0.8, 2000, 0.035, 0.92, 0.14, bite=0.1, spread=(-6, 0, 5)),
    "brass": Voice(lambda n, f: 1 / n**0.7, 3600, 0.015, 0.8, 0.1, bite=0.05, spread=(-7, 0, 6)),
    # Struck and plucked
    "piano": Voice(lambda n, f: 1 / n**1.1 * (1 if n % 7 else 0.2), 2600, 0.004, 0, 0.4, 1.7, spread=(0, 2)),
    "tubular": Voice(tones=((1, 1, 1), (2, 0.6, 1.2), (3.01, 0.3, 1.8), (4.17, 0.22, 2.6), (5.43, 0.12, 4)), attack=0.003, release=1.8, decay=1.4),
    "musicbox": Voice(tones=((1, 1, 1), (2, 0.25, 1.4), (4.02, 0.3, 2.5), (6.7, 0.1, 5)), attack=0.002, release=0.9, decay=3.2),
    "marimba": Voice(tones=((1, 1, 1), (3.93, 0.35, 2.5), (9.3, 0.1, 6)), attack=0.002, release=0.12, decay=8),
    "harp": Voice(string=(2.2, 0.35), release=0.7),
    "koto": Voice(string=(1.6, 0.75), release=0.35),
    "harpsichord": Voice(string=(1.3, 1), release=0.12),
    "pizz": Voice(string=(0.4, 0.3), release=0.12),
    # Electric
    "saw": Voice(saw, 5000, 0.006, 0.8, 0.09, spread=(-9, 0, 8)),
    "guitar": Voice(saw, 6000, 0.004, 0.75, 0.05, 5),  # note() makes it a power chord and overdrives it
}


@functools.lru_cache(None)
def table(name, frequency, limit):
    x = np.arange(TABLE + 1) / TABLE
    out = np.zeros(TABLE + 1)
    for n in range(1, int(min(40, 15000 // frequency)) + 1):  # nothing above what the rate can hold
        out += VOICES[name].strength(n, frequency) / (1 + (n * frequency / limit) ** 2) * np.sin(2 * np.pi * n * x)
    return out / np.abs(out).max()


def plucked(frequency, size, rings, brightness):
    """Karplus-Strong: a burst of noise that goes round and wears smooth."""
    period = round(RATE / frequency)
    f = np.fft.rfftfreq(period, 1 / RATE)
    burst = np.random.default_rng(period).uniform(-1, 1, period)
    burst = np.fft.irfft(np.fft.rfft(burst) / (1 + (f / (1200 + 7000 * brightness)) ** 2), period)
    burst -= burst.mean()
    keep = 10 ** (-3 * period / RATE / rings)
    rounds = []
    for _ in range(size // period + 3):
        rounds.append(burst)
        burst = keep * (0.5 * burst + 0.5 * np.roll(burst, 1))
    wave = np.concatenate(rounds)
    # Smoothing makes each round half a sample longer; this puts it in tune again.
    wave = np.interp(np.arange(size) * frequency * (period + 0.5) / RATE, np.arange(len(wave)), wave)
    return wave / np.abs(wave).max()


@functools.lru_cache(None)
def note(name, midi, seconds, vibrato=0.0):
    voice = VOICES[name]
    frequency = hertz(midi)
    size = int((seconds + voice.release) * RATE)
    t = np.arange(size) / RATE
    fade = np.clip((seconds + voice.release - t) / voice.release, 0, 1) ** 2
    if voice.string:
        return plucked(frequency, size, *voice.string) * fade * np.minimum(1, t / 0.002)
    bend = vibrato * voice.vibrato * np.sin(2 * np.pi * 5.4 * t) * np.clip((t - 0.18) / 0.2, 0, 1)
    turns = np.cumsum(frequency * 2 ** (bend / 12)) / RATE
    wave = np.zeros(size)
    body = voice.held + (1 - voice.held) * np.exp(-t * voice.decay)
    if voice.tones:
        for times, strength, faster in voice.tones:
            if frequency * times < 16000:
                wave += strength * np.sin(2 * np.pi * turns * times) * np.exp(-t * voice.decay * (faster - 1) * (faster > 0))
    elif name == "guitar":
        for times in (1, 1.4983, 2):
            wave += np.interp(turns * times % 1 * TABLE, np.arange(TABLE + 1), table(name, frequency * times, voice.limit))
        wave = band(np.tanh(3 * wave), 90, 3200)
    else:
        for i, cents in enumerate(voice.spread):
            phase = (turns * 2 ** (cents / 1200) + i * 0.37) % 1 * TABLE
            full = np.interp(phase, np.arange(TABLE + 1), table(name, frequency, voice.limit))
            if voice.bite:
                dull = np.interp(phase, np.arange(TABLE + 1), table(name, frequency, voice.limit / 5))
                bright = np.minimum(1, t / voice.bite) * (0.65 + 0.35 * np.exp(-t * 3))
                full = dull + (full - dull) * bright
            # Equal voices would silence each other several times a second.
            wave += full * (1 if cents == 0 else 0.33)
    if voice.breath:
        wave = wave / np.abs(wave).max() + voice.breath * band(np.resize(HISS, size), frequency, frequency * 3) * 3
    end = np.where(t > seconds, fade, 1.0) if voice.held else fade
    return wave * np.minimum(1, t / voice.attack) * body * end


@functools.lru_cache(None)
def evened(name):
    """What makes this instrument as loud as the others, for an ear, at the same number."""
    at = {"bass": 40, "guitar": 45}.get(name, 69)
    return 10 ** ((-20 - loudness(note(name, at, 0.45)[:, None], RATE)) / 20)


###############################################################################
# Drums
###############################################################################


def bright(signal, times=1):
    for _ in range(times):
        signal = np.diff(signal, prepend=0) * 0.6
    return signal


def struck(seconds, base, drop, speed, decay):
    """A skin: the pitch falls to `base` Hz while it rings out."""
    x = np.arange(int(seconds * RATE)) / RATE
    return np.sin(2 * np.pi * (base * x + drop * (1 - np.exp(-x * speed)))) * np.exp(-x * decay) * np.minimum(1, (seconds - x) / 0.02)


def rush(seconds, low, high, decay, attack=0.001):
    """A breath of noise between two frequencies."""
    x = np.arange(int(seconds * RATE)) / RATE
    noise = band(HISS[: len(x) + 400], low, high)[200:-200]
    return noise / np.abs(noise).max() * np.exp(-x * decay) * np.minimum(1, x / attack) * np.minimum(1, (seconds - x) / 0.01)


def layered(*parts):
    out = np.zeros(max(int(at * RATE) + len(s) for at, s in parts))
    for at, s in parts:
        out[int(at * RATE) : int(at * RATE) + len(s)] += s
    return out


def metal(seconds, tones, decay):
    x = np.arange(int(seconds * RATE)) / RATE
    ring = sum(np.sin(2 * np.pi * f * x) for f in tones) / len(tones)
    return ring * np.exp(-x * decay) * np.minimum(1, (seconds - x) / 0.01) * np.minimum(1, x / 0.0005)


KIT = {
    "kick": layered((0, struck(0.2, 48, 5.2, 34, 15)), (0, 0.12 * rush(0.02, 800, 4000, 150))),
    "snare": layered((0, rush(0.17, 900, 7000, 24)), (0, 0.5 * struck(0.17, 190, 0.3, 40, 32))),
    "hat": bright(HISS[5000 : 5000 + int(0.05 * RATE)], 2) * np.exp(-np.arange(int(0.05 * RATE)) / RATE * 80),
    "tom": struck(0.26, 92, 2.2, 20, 12),
    "crash": bright(HISS[: int(1.3 * RATE)], 2) * np.exp(-np.arange(int(1.3 * RATE)) / RATE * 4) * np.linspace(1, 0, int(1.3 * RATE)),
    # A big drum has to be heard on a phone too, so the stick and the skin's second note are strong.
    "taiko": layered((0, struck(0.55, 62, 2.6, 22, 7)), (0, 0.5 * struck(0.25, 168, 1.6, 30, 14)), (0, 0.35 * rush(0.05, 500, 2600, 70))),
    "stomp": layered((0, struck(0.18, 70, 2.5, 30, 18)), (0, 0.5 * rush(0.09, 200, 1500, 40))),
    "clap": layered(*[(d, rush(0.12 if d > 0.02 else 0.012, 900, 3200, 30 if d > 0.02 else 90)) for d in (0, 0.011, 0.022)]),
    "shaker": rush(0.07, 4000, 10000, 45, 0.02),
    "rim": layered((0, metal(0.06, (1650, 840), 70)), (0, 0.4 * rush(0.01, 1500, 6000, 200))),
    "tamb": layered((0, 0.7 * rush(0.14, 5000, 12000, 26)), (0, 0.3 * metal(0.14, (5200, 6870, 8130), 30))),
    "ride": layered((0, 0.4 * rush(0.4, 4000, 12000, 9)), (0, 0.4 * metal(0.4, (3170, 4290, 5530), 10))),
    "brush": rush(0.08, 1000, 6000, 38, 0.008),
    "rail": layered(*[(d, a * metal(0.12, (523, 787, 1310, 2090), 34)) for d, a in ((0, 1), (0.055, 0.7))]),
    "tick": layered((0, metal(0.03, (2600, 3900), 160)), (0, 0.3 * rush(0.008, 2000, 8000, 300))),
    "tock": layered((0, metal(0.035, (1750, 2620), 130)), (0, 0.3 * rush(0.008, 1500, 6000, 300))),
    "snip": layered((0, 0.7 * rush(0.1, 3000, 9000, 20, 0.06)), (0.08, metal(0.09, (3300, 4710, 6100), 50))),
    # Strokes on paper.
    "pencil": layered(*[(i * 0.06, a * rush(0.07, 1800, 6500, 18, 0.02)) for i, a in enumerate((0.7, 1, 0.6, 0.9))]),
}
KIT_LEVEL = {
    "kick": 0.8, "snare": 0.6, "hat": 0.75, "tom": 0.55, "crash": 0.3, "taiko": 0.85, "stomp": 0.7, "clap": 0.45,
    "shaker": 0.16, "rim": 0.3, "tamb": 0.2, "ride": 0.25, "brush": 0.3, "rail": 0.28, "tick": 0.35, "tock": 0.35, "snip": 0.35,
    "pencil": 0.35,
}
SIDE = {"hat": 0.2, "shaker": -0.3, "tamb": 0.35, "rim": -0.25, "ride": -0.3, "crash": -0.25, "snip": 0.4, "tick": -0.2, "tock": 0.2}

# "X" is a loud hit, "o" a soft one. Sixteen steps to a bar, unless the song says otherwise.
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
    "sneak": {"rim": "x..x..x...x.x...", "shaker": "..x...x...x...x.", "kick": "x.........x....."},
    "creep": {"hat": "....x.......x...", "tom": "..............xx"},
    "dash": {"kick": "x..x..x.x..x..x.", "rim": "..x.x.x...x.x.x.", "snare": "....x.......x...", "hat": "xoxoxoxoxoxoxoxo"},
    "toll": {"kick": "x.......x.......", "tamb": "....x.......x..."},
    "slow": {"snare": "........x.......", "hat": "x.x.x.x.x.x.x.x."},
    "duel": {"kick": "x..x..x.x..x..x.", "snare": "....x.......x.x.", "hat": "x.x.x.x.x.x.x.x.", "taiko": "x.......x......."},
    "train": {"brush": "Xoxxxoxxxoxxxoxx", "kick": "x.......x.......", "snare": "....x.......x..."},
    "rail": {"rail": "x...........x..."},
    "war": {"taiko": "X..x..x.X.x.x.x."},
    "charge": {"taiko": "X.xxx.xxX.xxx.xx", "snare": "....x.......x...", "hat": "x.x.x.x.x.x.x.x."},
    "sprint": {"kick": "x.x...x.x.x...x.", "snare": "....x.......x...", "hat": "x.x.x.x.x.x.x.x.", "ride": "x...x...x...x..."},
    "storm": {"kick": "x.xxx.xxx.xxx.xx", "snare": "....x.......x...", "ride": "x.x.x.x.x.x.x.x."},
    "three": {"kick": "x..x..x.x..x..x.", "snare": "......x.......x.", "hat": "x..x..x.x..x..x."},
    "feast": {"taiko": "X..x..x.X..x..x.", "rim": "..x.x.x...x.x.xx", "tamb": "....x.......x..."},
    "clap": {"clap": "....x.......x..."},
    "tamb": {"tamb": "..x...x...x...x."},
    "snip": {"snip": "..x.......x....."},
    "ticking": {"tick": "x...x...x...x...", "tock": "..x...x...x...x."},
    "pencil": {"pencil": "x.......x.x....."},
    "beat": {"kick": "X.x............."},
    # Six steps: a jig, or a heavy slow turn.
    "jig": {"stomp": "x.....", "rim": "...x..", "shaker": "xoxxox", "tamb": "..x..x"},
    "stomp": {"stomp": "x..x..", "clap": "...x.."},
    "doom": {"taiko": "X.....", "snare": "...x..", "hat": "x.xx.x"},
    "run": {"kick": "x.xx.x"},
    # Twelve: a waltz.
    "clock": {"tick": "x...........", "tock": "....x...x..."},
    "waltz": {"kick": "x...........", "brush": "....x...x..."},
    "whirl": {"kick": "x.....x.....", "snare": "....x...x...", "hat": "x.x.x.x.x.x."},
}
FILLS = {
    "roll": {"snare": "............x.x.", "tom": ".............x.x"},
    "snare": {"snare": "........o.oxoxxx"},
    "toms": {"tom": "........x.xx..xx", "snare": "............xx.."},
    "jig": {"stomp": "x.xx.x", "tamb": "xxxxxx"},
    "six": {"tom": "..xx.x", "snare": "....x."},
    "waltz": {"snare": "....x.x.xxxx"},
}
# Step, length in steps, how far above the chord's root.
BASS = {
    "none": [],
    "stroll": [(0, 3, 0), (4, 2, 7), (8, 3, 0), (12, 2, 7), (14, 2, 12)],
    "long": [(0, 14, 0)],
    "drive": [(i, 1.6, 12 if i in (6, 14) else 0) for i in range(0, 16, 2)],
    "gallop": [(b + s, 0.9, 0) for b in range(0, 16, 4) for s in (0, 2, 3)],
    "stab": [(0, 2, 0), (3, 2, 0), (6, 1.6, 12), (10, 2, 0), (13, 2, 7)],
    "hits": [(0, 3, 0), (4, 3, 0), (8, 3, 0), (12, 3, 0)],
    "tiptoe": [(0, 2, 0), (6, 1.5, 7), (8, 2, 0), (14, 1.5, 7)],
    "heart": [(0, 6, 0), (8, 6, 0)],
    "walk": [(0, 3.4, 0), (4, 3.4, 7), (8, 3.4, 12), (12, 3.4, 7)],
    "three": [(0, 2.5, 0), (3, 2.5, 0), (6, 1.8, 12), (8, 2.5, 0), (11, 2.5, 0), (14, 1.8, 7)],
    "oompah": [(0, 2.2, 0), (3, 2.2, 7)],
    "march6": [(0, 2.7, 0), (3, 2.7, 0)],
    "run6": [(i, 0.85, 12 if i == 5 else 0) for i in range(6)],
    "waltz": [(0, 6, 0), (8, 3, 7)],
}
ARPS = {"up": ("pluck", 1, "updown", 72, 1), "shimmer": ("bell", 2, "updown", 72, 1)}


###############################################################################
# The band
###############################################################################


class Mix:
    def __init__(self, size, circle):
        self.size, self.circle = size, circle
        self.sides = np.zeros((size, 2))

    def add(self, seconds, signal, level, pan=0.0):
        at = round(seconds * RATE)
        gains = np.array([1 - max(0, pan), 1 + min(0, pan)]) * level
        while len(signal):
            if at >= self.size:
                if not self.circle:
                    return
                at %= self.size
            part = signal[: self.size - at]
            self.sides[at : at + len(part)] += part[:, None] * gains
            signal, at = signal[len(part) :], at + len(part)

    def later(self, sides, shift):
        out = np.roll(sides, shift, axis=0)
        if not self.circle:
            out[:shift] = 0
        return out

    def echo(self, seconds, amount):
        """Crosses sides on the way back, and goes round with the loop."""
        dry, shift = self.sides.copy(), round(seconds * RATE)
        for k in range(1, 4):
            back = self.later(dry, shift * k)
            self.sides += (back[:, ::-1] if k % 2 else back) * amount**k

    def hall(self, amount, send):
        """A room: every sound comes back as a cloud of itself, darker the later."""
        size = int(1.9 * RATE)
        t = np.arange(size) / RATE
        noise = np.random.default_rng(11).normal(size=(size, 2))
        early = np.stack([band(noise[:, i], 350, 6000) for i in (0, 1)], axis=1)
        late = np.stack([band(noise[:, i], 350, 2200) for i in (0, 1)], axis=1)
        room = (early * np.exp(-t * 9)[:, None] + late * np.exp(-t * 3.2)[:, None]) * np.minimum(1, t / 0.012)[:, None]
        room /= np.sqrt((room**2).sum(axis=0))
        full = self.size if self.circle else self.size + size
        source = send.mean(axis=1)[:, None] * 0.5 + send * 0.5
        wet = np.fft.irfft(np.fft.rfft(source, full, axis=0) * np.fft.rfft(self.wrapped(room, full), full, axis=0), full, axis=0)
        self.sides += wet[: self.size] * amount

    @staticmethod
    def wrapped(room, full):
        out = np.zeros((full, 2))
        for at in range(0, len(room), full):
            part = room[at : at + full]
            out[: len(part)] += part
        return out


def grid(text, steps):
    """(step, length, loudness) for every hit of a pattern."""
    assert len(text) == steps, f"{text} isn't {steps} steps"
    out = []
    for s, mark in enumerate(text):
        if mark in "xXo":
            long = 1
            while s + long < steps and text[s + long] == "-":
                long += 1
            out.append((s, long, {"x": 1, "X": 1.3, "o": 0.45}[mark]))
    return out


def ladder(order, rungs, k):
    n = len(rungs)
    if order == "up":
        return rungs[k % n]
    if order == "roll":  # low, high, middle, high
        return rungs[(0, n - 1, 1, n - 1)[k % 4]]
    k %= 2 * n - 2  # up and down again
    return rungs[k if k < n else 2 * n - 2 - k]


def render(song):
    beat, count, steps = 60 / song["bpm"], song.get("count", 4), song.get("steps", 16)
    step, held = count * beat / steps, song.get("held", 1)
    shift, swing = song.get("shift", 0), song.get("swing", 0.5)
    parts = song["parts"]
    total = sum(len(bars(part["tune"], count)) for part in parts)
    circle = not song.get("once")
    size = round(total * count * beat * RATE)
    stems = {name: Mix(size, circle) for name in BALANCE}

    def when(bar, at):
        """Seconds; `at` in beats. Swing moves the middle of a beat."""
        whole, rest = divmod(at, 1)
        rest = rest * 2 * swing if rest < 0.5 else swing + (rest - 0.5) * 2 * (1 - swing)
        return (bar * count + whole + rest) * beat

    def play(stem, voice, midi, seconds, long, level, pan=0.0, vibrato=0.0):
        signal = note(voice, midi + shift, round(long, 4), vibrato)
        stems[stem].add(seconds, signal, level * evened(voice), pan)

    def sing(stem, voice, tune, bar, chord_at, second, pan):
        at = 0.0
        for name, beats in tune:
            if name != "-":
                midi = pitch(name)
                long = beats * beat * (0.9 if beats >= held else 0.82)
                if not circle and beats == count:
                    long = beats * beat * 0.8
                level = (1 if at in (0, count / 2) else 0.9) * (1 if beats >= held / 2 else 0.88)
                wave = 0.16 if beats >= held else 0
                play(stem, voice, midi, when(bar, at), long, level, pan, wave)
                if second and beats >= held / 2:
                    # A second voice: the nearest chord note at least a third below.
                    root, shape = chord_at(at * steps / count)
                    below = next(m for m in range(midi - 3, midi - 14, -1) if (m - root) % 12 in shape)
                    play(stem, "soft" if voice == "bell" else voice, below, when(bar, at), long, level * 0.42, 0.35, wave)
            at += beats

    start, borders = 0, []
    for part in parts:
        tune, chords = bars(part["tune"], count), part["chords"].split()
        counter = bars(part["counter"], count) if part.get("counter") else None
        assert len(tune) == len(chords) == len(counter or tune), "one chord for every bar"
        names = part["drums"].split()
        fill = part.get("fill") or ("roll" if names[0] in ("rock", "heavy", "break", "march", "stroll") else None)
        for i, notes in enumerate(tune):
            bar, last = start + i, i == len(tune) - 1
            halves = [chord(c) for c in chords[i].split("/")]
            resting = not circle and all(n == "-" for n, _ in notes)
            stop = part.get("stop", steps) if last else steps

            def chord_at(s):
                return halves[int(s >= steps / 2) if len(halves) > 1 else 0]

            sing("tune", part.get("lead", "lead"), notes, bar, chord_at, part.get("second"), -0.08)
            if counter:
                sing("counter", part["counter_voice"], counter[i], bar, chord_at, False, 0.3)
            if resting:
                continue
            for k, (root, shape) in enumerate(halves):
                span = count / len(halves)
                pad = part.get("pad", "soft")
                for j, step_up in enumerate(shape if pad else ()):
                    midi = 55 + (root + step_up - 55) % 12
                    play("band", pad, midi, when(bar, k * span), span * beat * 0.92 * stop / steps, 0.3, (-0.5, 0.5, 0, 0.25)[j])
            for s, long, up in BASS[part["bass"]]:
                root, shape = chord_at(s)
                if s < stop:
                    low = 33 + (root - 33) % 12
                    up = shape[-1] if up == 7 and shape[2:] == (6,) else up
                    play("bass", part.get("bass_voice", "bass"), low + up, when(bar, s * count / steps), long * step, 1)
            arp = part.get("arp", "off")
            if arp != "off":
                voice, every, order, lowest, level = (ARPS[arp] if isinstance(arp, str) else (*arp, 1))
                for s in range(0, stop, every):
                    root, shape = chord_at(s)
                    rungs = sorted({lowest + (root + u - lowest) % 12 for u in shape})
                    midi = ladder(order, rungs + [rungs[0] + 12], s // every)
                    play("band", voice, midi, when(bar, s * count / steps), step * every * 0.8, 0.42 * level, 0.55 if s // every % 2 else -0.55)
            if part.get("comp"):
                voice, pattern, level = (*part["comp"], 1)[:3]
                for s, long, loud in grid(pattern, steps):
                    root, shape = chord_at(s)
                    if s >= stop:
                        continue
                    if voice == "guitar":  # one hand holds root and fifth
                        play("band", voice, 40 + (root - 40) % 12, when(bar, s * count / steps), (long - 0.3) * step, 0.8 * level, -0.35)
                        continue
                    for j, step_up in enumerate(shape):
                        midi = 60 + (root + step_up - 60) % 12
                        play("band", voice, midi, when(bar, s * count / steps), (long - 0.25) * step, 0.42 * level * loud, (0.4, 0.2, 0.5, 0.3)[j])
            hits = {}
            for pattern in [DRUMS[name] for name in names] + ([FILLS[fill]] if last and fill else []):
                for piece, marks in pattern.items():
                    for s, _, loud in grid(marks, steps):
                        if piece == "hat" and s % 4:
                            loud *= 0.7
                        hits[piece, s] = max(loud, hits.get((piece, s), 0))
            if i == 0 and names[0] not in ("none", "pulse") and part.get("crash", True):
                hits["crash", 0] = 1
            for (piece, s), loud in hits.items():
                if s < stop:
                    stems["drums"].add(when(bar, s * count / steps), KIT[piece], KIT_LEVEL[piece] * loud, SIDE.get(piece, 0))
        borders.append((round(start * count * beat * RATE), round((start + len(tune)) * count * beat * RATE)))
        start += len(tune)

    # The balance, part by part, with short ramps in between.
    for name, stem in stems.items():
        gain = np.zeros(size)
        for part, (a, b) in zip(parts, borders):
            now = loudness(stem.sides[a:b], RATE)
            goal = -20 + BALANCE[name] + part.get("level", 0) + part.get("mix", {}).get(name, 0)
            gain[a:b] = 10 ** ((goal - now) / 20) if now > -60 else 0
        ramp = int(0.03 * RATE)
        smooth = np.convolve(np.concatenate([gain[-ramp:], gain, gain[:ramp]]), np.ones(ramp) / ramp, "same")[ramp:-ramp]
        stem.sides *= (smooth if circle else gain)[:, None]
    wet, out = Mix(size, circle), Mix(size, circle)
    for name in ("tune", "counter", "band"):
        wet.sides += stems[name].sides
    wet.echo(beat * (0.75 if count == 4 else 1.5), 0.24)
    out.sides = wet.sides + stems["bass"].sides + stems["drums"].sides
    if song.get("hall"):
        out.hall(song["hall"], wet.sides + 0.5 * stems["drums"].sides)
    return master(out.sides, circle), stems, borders


def master(sides, circle):
    sides = sides - sides.mean(axis=0)
    loud = 1.0
    for _ in range(4):  # rounding the peaks off costs a little loudness
        out = np.tanh(sides * loud * 1.15) / 1.15
        loud *= 10 ** ((LOUDNESS - loudness(out, RATE)) / 20)
    out = np.tanh(sides * loud * 1.15) / 1.15
    out *= min(1, CEILING / np.abs(out).max())
    if not circle:
        tail = int(0.6 * RATE)
        out[-tail:] *= np.linspace(1, 0, tail)[:, None] ** 2
    return out


def make(name):
    data, _, _ = render(SONGS[name])
    path = OUT / f"{name}.ogg"
    with soundfile.SoundFile(path, "w", RATE, 2, "VORBIS", format="OGG", compression_level=0.82) as f:
        for i in range(0, len(data), RATE):  # libsndfile chokes on long single writes
            f.write(data[i : i + RATE])
    return f"{name}: {len(data) / RATE:.1f} s, {path.stat().st_size // 1024} KB"


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    with multiprocessing.Pool(4) as pool:
        for line in pool.imap(make, sys.argv[1:] or list(SONGS)):
            print(line, flush=True)


if __name__ == "__main__":
    main()
