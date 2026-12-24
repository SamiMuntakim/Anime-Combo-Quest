"""Makes the sounds of story scenes, of battles from chapter 3 on and of the bigger
rewards, as 16-bit mono WAVs in assets/sounds. All others are in make_sounds.py.

    python tools/sound/make_story_sounds.py

Everything is generated from noise and simple waves, so the sounds are ours to
use. After uploading them to Roblox, put the asset ids in
src/client/Battle/SoundIds.luau.
"""

import pathlib
import wave

import numpy as np

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "sounds"
rng = np.random.default_rng(7)


def t(sec):
    return np.arange(int(RATE * sec)) / RATE


def env(sec, attack=0.002, decay=6.0):
    x = t(sec)
    return np.minimum(1, x / attack) * np.exp(-decay * x / sec) * np.minimum(1, (sec - x) / 0.004)


def tone(sec, start, end, shape="square", curve=1.0):
    """A pitch slide from `start` to `end` Hz."""
    x = t(sec) / sec
    phase = np.cumsum(start + (end - start) * x**curve) / RATE
    if shape == "sine":
        return np.sin(2 * np.pi * phase)
    if shape == "tri":
        return 2 * np.abs(2 * (phase % 1) - 1) - 1
    return np.where(phase % 1 < 0.5, 1.0, -1.0) * 0.6


def noise(sec, start, end):
    """Crunchy console noise: random steps, held longer at lower rates (Hz)."""
    x = t(sec) / sec
    steps = np.cumsum(start + (end - start) * x) / RATE
    return rng.uniform(-1, 1, int(steps[-1]) + 2)[steps.astype(int)]


def mix(*parts):
    """Layers (delay seconds, signal) pairs."""
    size = max(int(d * RATE) + len(s) for d, s in parts)
    out = np.zeros(size)
    for d, s in parts:
        i = int(d * RATE)
        out[i : i + len(s)] += s
    return out


def bell(freq, sec, over=((1, 0.8), (2.76, 0.3), (5.4, 0.12)), decay=4):
    """A struck bell: a pure note with a high ring on top."""
    return mix(*[(0, part * tone(sec, freq * n, freq * n, "sine") * env(sec, 0.003, decay)) for n, part in over])


def swell(sec, start, end):
    """Rises and gets louder, for something about to happen."""
    x = t(sec) / sec
    return tone(sec, start, end, "tri", 2) * x**1.5 * np.minimum(1, (1 - x) / 0.03)


def notes(freqs, step, sec, shape="square"):
    return mix(*[(i * step, tone(sec, f, f, shape) * env(sec, decay=4)) for i, f in enumerate(freqs)])


SOUNDS = {
    # Story scenes: a soft blip every few letters, pitched for each speaker.
    "talk": lambda: 0.8 * tone(0.05, 520, 470, "tri") * env(0.05, 0.004, 5),
    "scene": lambda: mix(
        # The page opens: paper, then two notes of the Chain (songs: "blank").
        (0, 0.5 * noise(0.22, 3500, 9000) * env(0.22, 0.09, 2.5)), (0.12, 0.7 * bell(587, 0.7, decay=5)), (0.26, bell(880, 0.9, decay=5)),
    ),
    "page": lambda: mix(
        (0, 0.6 * noise(0.16, 2500, 8000) * env(0.16, 0.07, 2.5)), (0.12, noise(0.05, 7000, 2500) * env(0.05, 0.004, 5)),
    ),
    # Battle, from chapter 3 on.
    "phase": lambda: mix(
        # A boss gets serious: the air goes in, a low hit, two horns a half step apart.
        (0, 0.6 * swell(0.3, 90, 420)), (0, 0.4 * noise(0.3, 700, 7000) * (t(0.3) / 0.3) ** 2 * np.minimum(1, (0.3 - t(0.3)) / 0.02)),
        (0.29, 1.5 * tone(0.9, 140, 38, "sine", 0.4) * env(0.9, decay=4)), (0.29, 0.7 * noise(0.5, 6000, 300) * env(0.5, decay=6)),
        *[(0.33, 0.5 * tone(0.85, f, f * 0.985) * env(0.85, 0.02, 2.5)) for f in (220, 233, 440)],
    ),
    "freeze": lambda: mix(
        # Water that stops: a slide up into thin glass.
        (0, 0.5 * noise(0.2, 2500, 14000) * env(0.2, 0.12, 2)), (0, 0.5 * tone(0.18, 700, 2100, "sine", 1.6) * env(0.18, 0.03, 1.5)),
        *[(0.12 + i * 0.045, 0.45 * bell(f, 0.4, ((1, 0.7), (2.41, 0.3)), 6)) for i, f in enumerate((2093, 2489, 3136, 2960))],
    ),
    "shatter": lambda: mix(
        (0, 0.9 * noise(0.07, 15000, 6000) * env(0.07)), (0, 0.6 * tone(0.12, 330, 120, "tri") * env(0.12)),
        *[(0.02 + d, a * bell(f, 0.25, ((1, 0.7), (1.83, 0.4), (3.3, 0.2)), 7)) for d, f, a in (
            (0, 2793, 0.8), (0.03, 3520, 0.7), (0.07, 2217, 0.6), (0.1, 4186, 0.5), (0.15, 3136, 0.4), (0.21, 3729, 0.3),
        )],
    ),
    "mark": lambda: mix(
        # A stamp, and a point to aim at.
        (0, noise(0.04, 4000, 1500) * env(0.04)), (0, 0.9 * tone(0.09, 240, 140, "tri") * env(0.09)),
        (0.07, 0.6 * tone(0.06, 1319, 1319) * env(0.06, decay=3)), (0.15, 0.6 * tone(0.12, 1319, 1319) * env(0.12, decay=4)),
    ),
    "sleep": lambda: mix(
        # Three slow notes that sink, like eyelids.
        *[(i * 0.17, 0.8 * tone(0.4, f, f * 0.94, "sine") * env(0.4, 0.05, 3)) for i, f in enumerate((784, 659, 523))],
        *[(i * 0.17, 0.2 * tone(0.4, f * 2, f * 1.88, "tri") * env(0.4, 0.05, 4)) for i, f in enumerate((784, 659, 523))],
    ),
    "field": lambda: mix(
        # The place itself does something: a deep gong with a bright rim.
        (0, 0.9 * bell(165, 0.8, ((1, 0.8), (1.52, 0.5), (2.65, 0.45), (4.1, 0.3), (5.9, 0.2)), 4)),
        (0, 0.25 * noise(0.04, 6000, 2000) * env(0.04)), (0.06, 0.35 * bell(988, 0.5, decay=5)),
    ),
    "revive": lambda: mix(
        # A heartbeat, another, and up on the feet again.
        (0, 1.2 * tone(0.1, 110, 60, "sine") * env(0.1)), (0, 0.4 * tone(0.08, 330, 180, "tri") * env(0.08)),
        (0.16, 1.2 * tone(0.1, 110, 60, "sine") * env(0.1)), (0.16, 0.4 * tone(0.08, 330, 180, "tri") * env(0.08)),
        (0.3, notes([440, 587, 740, 880], 0.06, 0.3, "tri")), (0.48, 0.5 * bell(1760, 0.6)),
    ),
    # Things worth a cheer. `levelup` is the smallest of them.
    "levelcap": lambda: mix(
        # A lid pops off, and there is a higher octave behind it.
        (0, 0.7 * noise(0.05, 5000, 1200) * env(0.05)), (0, 0.9 * tone(0.12, 180, 620, "tri", 1.5) * env(0.12, decay=3)),
        (0.12, notes([392, 523, 659, 784, 1047], 0.055, 0.14)), *[(0.4, 0.5 * tone(0.6, f, f, "tri") * env(0.6, 0.005, 3)) for f in (1047, 1319, 1568)],
        (0.4, 0.35 * bell(2093, 0.6)),
    ),
    "breakthrough": lambda: mix(
        # Three blows of the hammer, the last one splits the old limit.
        *[(i * 0.15, a * mix((0, 0.6 * noise(0.04, 13000, 5000) * env(0.04)), (0, 0.8 * bell(f, 0.3, ((1, 0.7), (2.32, 0.5), (4.25, 0.3)), 7))))
          for i, (f, a) in enumerate(((523, 0.6), (587, 0.8), (698, 1)))],
        (0.3, 0.7 * noise(0.35, 9000, 700) * env(0.35, decay=6)), (0.3, 1.1 * tone(0.35, 170, 50, "sine", 0.5) * env(0.35, decay=5)),
        *[(0.42, 0.45 * tone(0.8, f, f) * env(0.8, 0.008, 3)) for f in (698, 880, 1047)], (0.42, 0.4 * bell(2093, 0.8)),
    ),
    "awaken": lambda: mix(
        # Slow light from inside, then the unit's true colour.
        (0, 0.7 * swell(0.7, 220, 880)), (0, 0.5 * swell(0.7, 330, 1320)),
        *[(0.1 + i * 0.12, 0.3 * bell(f, 0.4)) for i, f in enumerate((1175, 1397, 1760, 2093, 2349))],
        (0.69, 0.6 * noise(0.6, 12000, 700) * env(0.6, decay=5)), (0.69, 1.3 * tone(0.7, 150, 44, "sine", 0.5) * env(0.7, decay=4)),
        *[(0.71, 0.5 * tone(1.2, f, f * 1.003) * env(1.2, 0.012, 3)) for f in (587, 880, 1175)], (0.71, 0.5 * bell(2349, 1.1)),
    ),
    "chapter": lambda: mix(
        # A world is linked again: the five notes of the Chain, and the last one stays.
        *[(d, 0.7 * tone(long, f, f) * env(long, 0.006, 2)) for d, f, long in (
            (0, 440, 0.16), (0.15, 587, 0.16), (0.3, 740, 0.3), (0.55, 659, 0.14),
        )],
        *[(d, 0.4 * tone(long, f, f, "tri") * env(long, 0.006, 2)) for d, f, long in (
            (0, 294, 0.16), (0.15, 440, 0.16), (0.3, 587, 0.3), (0.55, 554, 0.14),
        )],
        *[(0.7, a * tone(1.3, f, f * 1.001) * env(1.3, 0.01, 2.5)) for f, a in ((880, 0.7), (740, 0.45), (587, 0.45), (294, 0.4))],
        (0.7, 0.35 * noise(0.9, 15000, 9000) * env(0.9, decay=5)), (0.7, tone(0.4, 130, 50, "sine") * env(0.4, decay=5)),
        *[(0.85 + i * 0.1, 0.25 * bell(f, 0.7)) for i, f in enumerate((1760, 2349, 2960))],
    ),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, make in SOUNDS.items():
        data = make()
        data = data / np.abs(data).max() * 0.85
        with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes((data * 32767).astype("<i2").tobytes())
    print(f"{len(SOUNDS)} sounds in {OUT}")


if __name__ == "__main__":
    main()
