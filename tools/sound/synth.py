"""The instruments and effects that make_sounds.py and make_music.py share.

A signal is a numpy array: (n,) for mono, (n, 2) for stereo. Times are seconds,
pitches Hz, and a `fall` is how long a sound takes to drop to about a third.
"""

import functools

import numpy as np
from scipy import signal as sp

RATE = 44100


def t(sec):
    return np.arange(int(RATE * sec)) / RATE


def fall(sec, time, attack=0.001):
    """Struck: up at once, then dying away. Reaches zero at the end."""
    x = t(sec)
    return np.minimum(1, x / attack) * np.exp(-x / time) * np.minimum(1, (sec - x) / min(0.02, sec / 4))


def hump(sec, peak=0.5, sharp=2.0):
    """Swells up to `peak` (a share of the length) and back down: something going past."""
    x = t(sec) / sec
    return np.where(x < peak, x / peak, (1 - x) / (1 - peak)) ** sharp


def slide(sec, start, end, time=None):
    """A pitch that glides from start to end; with `time`, it drops fast and settles."""
    x = t(sec)
    if time:
        return end + (start - end) * np.exp(-x / time)
    return start * (end / start) ** (x / sec)


def osc(pitch, sec=None, shape="sine", phase=0.0):
    """A wave at a fixed pitch or along a slide. Has nothing above what the rate can hold."""
    freq = np.full(int(RATE * sec), float(pitch)) if np.isscalar(pitch) else pitch
    turn = 2 * np.pi * (np.cumsum(freq) / RATE + phase)
    if shape == "sine":
        return np.sin(turn)
    out = np.zeros(len(freq))
    for n in range(1, int(min(48, 16000 / freq.min())) + 1):
        if shape == "saw":
            part = 1 / n
        elif shape == "square":
            part = n % 2 / n
        elif shape == "tri":
            part = n % 2 / n**2 * (-1) ** (n // 2)
        else:  # "pulse": a narrow one, reedy
            part = np.sin(np.pi * n * 0.2) / n
        if part:
            out += part * np.sin(n * turn) * (n * freq < 17000)
    return out * (0.6 if shape != "tri" else 0.8)


def band(x, low=None, high=None, order=2):
    """Keeps what is between low and high."""
    if low and high:
        sos = sp.butter(order, (low, high), "bandpass", fs=RATE, output="sos")
    else:
        sos = sp.butter(order, low or high, "highpass" if low else "lowpass", fs=RATE, output="sos")
    return sp.sosfilt(sos, x, axis=0)


def sweep(x, cutoff, q=1.0, kind="band"):
    """A filter whose cutoff moves (an array as long as x)."""
    g = np.tan(np.pi * np.clip(cutoff, 20, 18000) / RATE)
    k = 1 / q
    a = 1 / (1 + g * (g + k))
    one = two = 0.0
    out = [0.0] * len(x)
    pick = {"low": 0, "band": 1, "high": 2}[kind]
    for i, (v, gi, ai) in enumerate(zip(x.tolist(), g.tolist(), a.tolist())):
        v3 = v - two
        v1 = ai * one + gi * ai * v3
        v2 = two + gi * v1
        one, two = 2 * v1 - one, 2 * v2 - two
        out[i] = v2 if pick == 0 else v1 * k if pick == 1 else v - k * v1 - v2
    return np.array(out)


def modes(freq, sec, table, attack=0.0008):
    """Something solid being struck: (times freq, strength, fall) for each way it rings."""
    x = t(sec)
    out = np.zeros(len(x))
    for i, (ratio, strength, time) in enumerate(table):
        if freq * ratio < 17000:
            out += strength * np.sin(2 * np.pi * freq * ratio * x + i * 1.3) * np.exp(-x / time)
    return out * np.minimum(1, x / attack) * np.minimum(1, (sec - x) / min(0.02, sec / 4))


def hiss(sec, dice):
    return dice.uniform(-1, 1, int(RATE * sec))


def mix(*parts):
    """Layers (delay, signal) pairs. Stereo if any of them is."""
    size = max(int(d * RATE) + len(s) for d, s in parts)
    wide = any(s.ndim == 2 for _, s in parts)
    out = np.zeros((size, 2) if wide else size)
    for d, s in parts:
        i = int(d * RATE)
        out[i : i + len(s)] += s[:, None] if wide and s.ndim == 1 else s
    return out


def pan(x, side):
    """-1 is left, 1 is right."""
    angle = (side + 1) * np.pi / 4
    return np.stack([x * np.cos(angle), x * np.sin(angle)], axis=1) * np.sqrt(2)


def drive(x, amount):
    """Rounds off the peaks, which adds overtones: a deep sound can then be heard on a phone."""
    fine = sp.resample_poly(x, 4, 1, axis=0)
    return sp.resample_poly(np.tanh(fine * amount), 1, 4, axis=0)[: len(x)] / np.tanh(amount)


def room(sec, dice, bright=6000.0, early=0.012):
    """The echo of a place, as an impulse. High notes die first, and the two ears hear it differently."""
    x = t(sec)
    ears = []
    for _ in range(2):
        raw = dice.normal(0, 1, len(x))
        dull = band(raw, high=bright * 0.3)
        tail = band(raw, high=bright) * np.exp(-x * 9 / sec) + dull * np.exp(-x * 5.5 / sec)
        tail *= np.clip(x / early, 0, 1)
        for _ in range(6):
            tail[int(dice.uniform(0.004, 0.04) * RATE)] += dice.choice((-1, 1)) * 6
        ears.append(band(tail, low=180))
    out = np.stack(ears, axis=1) * np.clip((sec - x) / (sec * 0.3), 0, 1)[:, None]
    return out / np.sqrt((out**2).sum(axis=0))


def wet(x, impulse, amount):
    """x in a room, with the tail."""
    both = x if x.ndim == 2 else np.stack([x, x], axis=1)
    echo = sp.fftconvolve(both, impulse, axes=0)
    out = echo * amount
    out[: len(both)] += both
    return out


def limit(x, ceiling, hold=0.004):
    """Turns down just before a peak instead of cutting it off."""
    peak = np.abs(x).max(axis=1) if x.ndim == 2 else np.abs(x)
    size = int(hold * RATE) | 1
    gain = np.minimum(1, ceiling / np.maximum(peak, 1e-9))
    pad = np.pad(gain, size, constant_values=1)
    low = np.lib.stride_tricks.sliding_window_view(pad, size).min(axis=1)
    smooth = np.convolve(low, np.hanning(size + 2)[1:-1] / np.hanning(size + 2).sum(), "same")
    gain = np.minimum(smooth[size // 2 + 1 : size // 2 + 1 + len(x)], gain)
    return x * (gain[:, None] if x.ndim == 2 else gain)


# --- Synthesizer parts.


def hertz(note):
    return 440 * 2 ** ((note - 69) / 12)


@functools.lru_cache(None)
def table(shape, count, size=2048):
    x = np.arange(size + 1) / size
    strength = {"saw": lambda n: 1 / n, "pulse": lambda n: np.sin(np.pi * n * 0.25) / n}[shape]
    return sum(strength(n) * np.sin(2 * np.pi * n * x) for n in range(1, count + 1)) * 0.6


def reed(freq, shape, dice):
    """A band-limited wave along an array of pitches; quick enough to use in stacks."""
    wave = table(shape, int(min(60, 15000 // freq.max())))
    return np.interp((np.cumsum(freq) / RATE + dice.uniform()) % 1 * 2048, np.arange(2049), wave)


def glass(note, sec, ring=0.16):
    """A clean synthetic bell: pure on top, a little glass at the front."""
    x, f = t(sec), hertz(note)
    y = np.sin(2 * np.pi * f * x + 1.1 * np.exp(-x / 0.03) * np.sin(2 * np.pi * f * 3.5 * x)) * np.exp(-x / ring)
    y = y + 0.45 * np.sin(2 * np.pi * 2 * f * x) * np.exp(-x / (ring * 0.6))
    y = y + 0.18 * np.sin(2 * np.pi * 3 * f * x) * np.exp(-x / (ring * 0.35))
    return y * np.minimum(1, x / 0.0006) * np.clip((sec - x) / 0.03, 0, 1)


def supersaw(notes, sec, dice, start=1500, end=9000, attack=0.01, release=0.5):
    """A wall of slightly different saws, opening or closing from `start` to `end` Hz."""
    size = sec + release
    x = t(size)
    out = np.zeros((len(x), 2))
    for note in notes:
        for k in range(7):
            out += pan(reed(np.full(len(x), hertz(note + (k - 3) * 0.055)), "saw", dice), (k - 3) / 3)
    cutoff = np.interp(x, [0, sec * 0.6, size], [start, end, end * 0.35])
    y = np.stack([sweep(out[:, j], cutoff, 0.8, "low") for j in (0, 1)], 1)
    return y / len(notes) ** 0.6 * 0.2 * (np.minimum(1, x / attack) * np.clip((size - x) / release, 0, 1) ** 1.3)[:, None]


def pump(x, times, depth=0.6, time=0.11):
    """Ducks and comes back at each of `times`, as if a kick pushed it down."""
    gain = np.ones(len(x))
    for at in times:
        i = int(RATE * at)
        k = np.arange(len(x) - i) / RATE
        gain[i:] *= 1 - depth * np.exp(-k / time)
    return x * (gain[:, None] if x.ndim == 2 else gain)


def ride(x, points):
    """Moves the volume through (time, level) points. A drop needs something quiet before it."""
    gain = np.interp(np.arange(len(x)) / RATE, [a for a, _ in points], [b for _, b in points])
    return x * (gain[:, None] if x.ndim == 2 else gain)


def crush(x, hold, bits=5):
    """Held samples and few steps: digital grit."""
    steps = 2**bits
    return np.round(x[(np.arange(len(x)) // hold) * hold] * steps) / steps


def wide(x, ms=9):
    """The same thing a moment later in one ear: size without mud."""
    k = int(RATE * ms / 1000)
    return np.stack([np.r_[x, np.zeros(k)], np.r_[np.zeros(k), x]], 1)
