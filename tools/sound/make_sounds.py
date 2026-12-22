"""Synthesizes the battle sound effects as 16-bit mono WAVs in assets/sounds.

    python tools/sound/make_sounds.py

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
    "hit": lambda: mix((0, noise(0.09, 9000, 2500) * env(0.09)), (0, tone(0.08, 420, 160, "tri") * env(0.08))),
    "heavy": lambda: mix(
        (0, noise(0.32, 7000, 600) * env(0.32, decay=7)), (0, 1.3 * tone(0.35, 190, 45, "sine", 0.5) * env(0.35, decay=5))
    ),
    "crit": lambda: mix(
        (0, 0.5 * tone(0.22, 1760, 1760) * env(0.22, decay=8)), (0.03, 0.5 * tone(0.25, 2637, 2637) * env(0.25, decay=8)),
        (0, 0.5 * noise(0.06, 14000, 9000) * env(0.06)),
    ),
    "launch": lambda: mix(
        (0, tone(0.26, 180, 1100, "square", 1.4) * env(0.26, decay=3)), (0, 0.4 * noise(0.22, 2000, 12000) * env(0.22, 0.05, 3))
    ),
    "slam": lambda: mix(
        (0, noise(0.45, 3500, 250) * env(0.45, decay=6)), (0, 1.5 * tone(0.45, 130, 34, "sine", 0.5) * env(0.45, decay=4))
    ),
    "blast": lambda: mix(
        (0, 0.8 * noise(0.3, 1500, 9000) * env(0.3, 0.01, 4)), (0, tone(0.3, 700, 120, "tri") * env(0.3, decay=4))
    ),
    "dash": lambda: noise(0.16, 3000, 13000) * env(0.16, 0.07, 2.5),
    "ult": lambda: mix(
        (0, 0.7 * tone(0.5, 110, 880, "square", 2) * env(0.5, 0.05, 1)),
        (0, 0.4 * noise(0.5, 1500, 14000) * env(0.5, 0.35, 1)),
        (0.48, notes([523, 784, 1047], 0.0, 0.6)), (0.48, 0.8 * noise(0.5, 9000, 800) * env(0.5)),
    ),
    "burn": lambda: mix(
        (0, noise(0.4, 1800, 5000) * env(0.4, 0.03, 4)),
        *[(d, 0.8 * noise(0.03, 12000, 6000) * env(0.03)) for d in (0.05, 0.12, 0.16, 0.25, 0.31)],
    ),
    "poison": lambda: mix(*[(i * 0.07, tone(0.1, f, f * 2.1, "sine") * env(0.1, 0.01, 3)) for i, f in enumerate((210, 320, 250))]),
    "heal": lambda: notes([659, 880, 1319], 0.07, 0.25, "tri"),
    "dodge": lambda: mix((0, 0.8 * noise(0.2, 12000, 3000) * env(0.2, 0.03, 4)), (0, 0.4 * tone(0.18, 1400, 500, "sine") * env(0.18))),
    "ko": lambda: mix(
        (0, 1.4 * tone(0.9, 160, 28, "sine", 0.4) * env(0.9, decay=4)), (0, noise(0.8, 8000, 200) * env(0.8, decay=6)),
        (0.02, 0.5 * tone(0.6, 900, 70) * env(0.6, decay=4)),
    ),
    "tap": lambda: 0.7 * tone(0.045, 880, 990) * env(0.045, decay=5),
    "confirm": lambda: notes([740, 1109], 0.05, 0.1),
    "victory": lambda: mix(
        (0, notes([523, 659, 784], 0.11, 0.2)), (0.36, notes([1047, 784, 1319], 0.0, 0.9)),
    ),
    "defeat": lambda: notes([392, 370, 330, 262], 0.2, 0.45, "tri"),
    # Finisher sounds: cosmetics for the 16-hit combo. None may be mistaken for
    # victory, ko, ult or heal.
    "finisher_fanfare": lambda: mix(
        # Ta-ta-ta-taaa on two brass-like voices, with a cymbal on the last note.
        *[(d, 0.8 * tone(0.1, f, f) * env(0.1, 0.004, 2)) for d in (0, 0.1, 0.2) for f in (587, 740)],
        *[(0.32, 0.9 * tone(0.7, f, f) * env(0.7, 0.006, 2.5)) for f in (880, 1109, 1480)],
        (0.32, 0.35 * noise(0.6, 16000, 11000) * env(0.6, decay=5)),
    ),
    "finisher_boom": lambda: mix(
        # A sucked-in breath, then a long low drop with an echo.
        (0, 0.35 * noise(0.22, 600, 5000) * env(0.22, 0.2, 0.5)),
        (0.22, 1.7 * tone(1.3, 95, 24, "sine", 0.35) * env(1.3, decay=3)),
        (0.22, 0.6 * noise(0.5, 1600, 150) * env(0.5, decay=5)),
        (0.62, 0.7 * tone(0.8, 60, 22, "sine", 0.4) * env(0.8, decay=4)),
    ),
    "finisher_power": lambda: mix(
        # Four switches click on, each a step higher, then a steady hum.
        *[(i * 0.11, 0.7 * tone(0.13, f, f * 1.5) * env(0.13, 0.004, 3)) for i, f in enumerate((147, 220, 330, 494))],
        *[(i * 0.11, 0.5 * noise(0.02, 14000, 9000) * env(0.02)) for i in range(4)],
        *[(0.46, 0.6 * tone(0.6, f, f * 1.01, "tri") * env(0.6, 0.02, 2.5)) for f in (494, 741, 990)],
    ),
    "finisher_chimes": lambda: mix(
        # Three soft bells, each with a high ring on top.
        *[
            (i * 0.2, part * tone(0.9, f * over, f * over, "sine") * env(0.9, 0.003, 4))
            for i, f in enumerate((1047, 1319, 988))
            for over, part in ((1, 0.8), (2.76, 0.3), (5.4, 0.12))
        ]
    ),
    # Menus.
    "back": lambda: mix((0, tone(0.05, 760, 700) * env(0.05, decay=4)), (0.05, tone(0.07, 570, 500) * env(0.07, decay=5))),
    "tab": lambda: mix((0, tone(0.05, 990, 1180, "tri") * env(0.05, decay=4)), (0, 0.25 * noise(0.015, 9000, 5000) * env(0.015))),
    "error": lambda: mix(
        *[(d, tone(0.11, f, f * 0.97) * env(0.11, 0.004, 2.5)) for d in (0, 0.13) for f in (196, 208)],
    ),
    "claim": lambda: mix(
        (0, notes([784, 988, 1175], 0.06, 0.14)), (0.18, 0.9 * bell(1568, 0.55)),
        *[(0.2 + i * 0.05, 0.16 * bell(f, 0.2)) for i, f in enumerate((3136, 2637, 3520, 3951))],
    ),
    "coins": lambda: mix(
        *[(d, a * bell(f, 0.16, ((1, 0.7), (1.51, 0.5), (3.1, 0.25)))) for d, f, a in (
            (0, 2093, 0.9), (0.045, 2349, 0.7), (0.1, 1976, 0.8), (0.15, 2489, 0.7), (0.21, 2217, 1.0),
        )],
    ),
    "purchase": lambda: mix(
        # The drawer slides, then the bell of the till.
        (0, 0.7 * noise(0.07, 5000, 9000) * env(0.07, 0.01, 3)), (0.06, 0.6 * tone(0.07, 240, 130, "tri") * env(0.07)),
        (0.1, bell(1319, 0.7)), (0.2, bell(1760, 0.8)),
    ),
    "levelup": lambda: mix(
        (0, notes([523, 659, 784, 1047], 0.07, 0.16)),
        *[(0.29, 0.5 * tone(0.6, f, f, "tri") * env(0.6, 0.005, 3)) for f in (784, 1047, 1319)],
        (0.29, 0.3 * tone(0.5, 1319, 1319) * env(0.5, 0.005, 4)),
    ),
    "upgrade": lambda: mix(
        # A hammer on metal, then the glow of the finished piece.
        (0, 0.8 * noise(0.05, 14000, 5000) * env(0.05)),
        (0, 0.8 * bell(620, 0.5, ((1, 0.7), (2.32, 0.5), (4.25, 0.35), (6.63, 0.2)), 7)),
        (0, tone(0.12, 170, 80, "sine") * env(0.12)), (0.16, 0.6 * swell(0.25, 440, 1320)), (0.4, 0.7 * bell(1320, 0.5)),
    ),
    # Summoning: the charge lasts until the light breaks (Summon/Reveal BURST); rarer is longer and fuller.
    "charge": lambda: mix(
        (0, swell(0.52, 147, 880)), (0, 0.4 * swell(0.52, 220, 1320)),
        (0, 0.3 * noise(0.52, 900, 12000) * (t(0.52) / 0.52) ** 2 * np.minimum(1, (0.52 - t(0.52)) / 0.03)),
    ),
    "reveal_rare": lambda: mix((0, 0.5 * noise(0.1, 9000, 3000) * env(0.1)), (0, notes([659, 988], 0.07, 0.3, "tri"))),
    "reveal_epic": lambda: mix(
        (0, 0.6 * noise(0.2, 9000, 2000) * env(0.2)), (0, notes([587, 880, 1175], 0.07, 0.4, "tri")), (0.14, 0.5 * bell(1760, 0.6)),
    ),
    "reveal_legendary": lambda: mix(
        (0, 0.7 * noise(0.4, 9000, 900) * env(0.4)), (0, tone(0.4, 150, 50, "sine", 0.5) * env(0.4, decay=5)),
        (0.05, notes([523, 659, 784], 0.08, 0.2)),
        *[(0.29, 0.55 * tone(1.0, f, f) * env(1.0, 0.006, 3)) for f in (784, 1047, 1319)],
        (0.29, 0.5 * bell(2093, 0.9)),
    ),
    "reveal_mythic": lambda: mix(
        (0, 0.9 * noise(0.7, 8000, 200) * env(0.7, decay=5)), (0, 1.6 * tone(1.0, 130, 30, "sine", 0.4) * env(1.0, decay=4)),
        (0.22, notes([440, 523, 659, 880], 0.09, 0.22)),
        *[(0.6, 0.45 * tone(1.7, f, f * 1.002) * env(1.7, 0.01, 3)) for f in (440, 659, 880, 1109)],
        *[(0.62 + i * 0.09, 0.3 * bell(f, 0.9)) for i, f in enumerate((1760, 2217, 2637, 3520))],
        (0.6, 0.35 * noise(1.2, 15000, 9000) * env(1.2, decay=5)),
    ),
    # Battle.
    "chase": lambda: mix(
        # Played higher for every link of a chain, so it has one clear note.
        (0, 0.45 * noise(0.1, 3000, 12000) * env(0.1, 0.04, 3)), (0.03, 0.8 * tone(0.2, 523, 523) * env(0.2, 0.003, 5)),
        (0.03, 0.5 * tone(0.22, 1047, 1047, "tri") * env(0.22, 0.003, 5)),
    ),
    "shield": lambda: mix(
        (0, 0.8 * tone(0.14, 260, 150, "tri") * env(0.14)), (0.02, 0.6 * swell(0.12, 500, 1100)),
        (0.1, 0.7 * bell(1175, 0.5, ((1, 0.7), (1.5, 0.4), (2.76, 0.25)))),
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
