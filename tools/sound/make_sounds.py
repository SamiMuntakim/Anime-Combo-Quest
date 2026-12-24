"""Makes every sound effect, as 16-bit WAVs in assets/sounds.

    pip install numpy scipy
    python tools/sound/make_sounds.py [name ...]

The style is a modern hero shooter: hard metal ticks, crunch packed into the
first instant, short clean bells, and deep drops with a hole before them.
Combat sounds are damage, never melody; only chases and rewards carry a note,
and those keep to C major, which fits the songs.

Everything is made from waves and noise, so the sounds are ours to use.
tools/sound/upload.py puts them on Roblox.
"""

import pathlib
import sys
import wave
import zlib

import numpy as np

from synth import *  # noqa: F403

OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "sounds"
PEAK = 0.85
STEEL = [(1, 0.5, 0.3), (1.34, 0.4, 0.22), (1.79, 0.45, 0.2), (2.41, 0.4, 0.15), (3.13, 0.3, 0.1), (3.98, 0.2, 0.07)]

SOUNDS = {}


def sound(loud=1.0):
    """Registers a sound. `loud` above 1 packs it tighter, so it seems louder at the same peak."""

    def keep(make):
        SOUNDS[make.__name__] = (make, loud)
        return make

    return keep


def size(sec):
    return int(RATE * sec)


# --- Parts


def click(d):
    return band(hiss(0.006, d), low=2500) * fall(0.006, 0.0009) * 3


def punch(high=300, low=62, time=0.014, body=0.05, sec=0.2):
    return drive(osc(slide(sec, high, low, time)) * fall(sec, body, 0.0006), 2.4)


def sub(sec, high, low, time):
    return drive(osc(slide(sec, high, low, time)) * fall(sec, sec * 0.35, 0.002), 2.6)


def dink(f, d, ring=0.05, grit=1.0):
    """The headshot: a hard metal tick with crunch packed into the first 50 ms."""
    metal = modes(f, 0.4, [(1, 1, ring), (1.504, 0.75, ring * 0.7), (2.31, 0.6, ring * 0.45), (3.17, 0.4, ring * 0.3), (4.6, 0.25, ring * 0.2)], 0.0003)
    x = t(0.09)
    snap = np.sin(2 * np.pi * f * 0.5 * x + 5 * np.exp(-x / 0.012) * np.sin(2 * np.pi * f * 1.41 * x)) * fall(0.09, 0.016, 0.0004)
    crunch = crush(band(hiss(0.1, d), 1200, 9000) * 2.2, 5, 3) * fall(0.1, 0.014)
    return mix(
        (0, click(d)), (0, 0.75 * metal), (0, 0.6 * snap), (0, grit * 2.0 * crunch),
        (0, grit * 1.1 * band(hiss(0.03, d), low=6500) * fall(0.03, 0.005)),
        (0.018, grit * 1.1 * crush(band(hiss(0.05, d), 2500, 10000) * 2, 4, 3) * fall(0.05, 0.009)),
    )


def grit(sec, time, d, low=900, high=9000, hold=4, bits=3):
    return crush(band(hiss(sec, d), low, high) * 2, hold, bits) * fall(sec, time)


def whoosh(sec, path, d, peak=0.5, q=1.6, sharp=2.0):
    """Air. `path` is where its pitch goes, as evenly spaced points."""
    x = np.linspace(0, 1, size(sec))
    cutoff = np.exp(np.interp(x, np.linspace(0, 1, len(path)), np.log(path)))
    return sweep(hiss(sec, d), cutoff, q) * hump(sec, peak, sharp) * 2


def laser(sec, a, b, q=2):
    return sweep(osc(slide(sec, a, b), shape="saw"), slide(sec, a * 3, min(b * 4, 14000)), q, "low")


def riser(sec, d, top=11000):
    x = t(sec) / sec
    y = np.stack([sweep(hiss(sec, d), slide(sec, 500, top), 1.6) for _ in (0, 1)], 1)
    return y * (x**2.4 * np.minimum(1, (1 - x) * sec / 0.006))[:, None] * 1.8


def cymbal(sec, time, d, low=4500):
    metal = sum(osc(f, sec, "square", d.uniform()) for f in (2130, 3170, 4090, 5430, 6310, 7870))
    return band(hiss(sec, d) + 0.25 * metal, low=low) * fall(sec, time, 0.002)


def crash(d, sec=1.8):
    return pan(cymbal(sec, sec * 0.24, d, 3200), -0.3) + pan(cymbal(sec, sec * 0.2, d, 4200), 0.3)


def shatter(d, sec=0.5, count=26):
    parts = [(0, pan(0.9 * band(hiss(0.05, d), low=3500) * fall(0.05, 0.01), 0))]
    for _ in range(count):
        at = sec * d.uniform(0, 1) ** 2.2
        bit = modes(d.uniform(2600, 7800), 0.12, [(1, 1, 0.02), (1.47, 0.6, 0.014), (2.1, 0.3, 0.008)])
        parts.append((at, pan(bit * d.uniform(0.25, 0.9) * (1 - at / sec * 0.7), d.uniform(-0.9, 0.9))))
    return mix(*parts)


def glitter(sec, count, d, notes):
    parts = []
    for i in range(count):
        note = notes[d.integers(len(notes))]
        at = sec * i / count + d.uniform(0, 0.03)
        bell = modes(hertz(note), 0.5, [(1, 1, 0.12), (2.76, 0.3, 0.05)])
        parts.append((at, pan(bell * d.uniform(0.3, 1) * (1 - 0.65 * i / count), d.uniform(-0.9, 0.9))))
    return mix(*parts)


def voices(notes, sec, d):
    """People on an "ah"."""
    x = t(sec + 0.6)
    raw = np.zeros(len(x))
    for f in [hertz(n) for n in notes]:
        for _ in range(3):
            drift = f * d.uniform(0.995, 1.005) * (1 + 0.004 * np.sin(2 * np.pi * d.uniform(4.5, 6) * x + d.uniform(0, 6)))
            raw += osc(drift, shape="saw", phase=d.uniform())
    out = sum(a * band(raw, f * 0.88, f * 1.12, 1) for f, a in ((750, 1), (1150, 0.7), (2800, 0.35)))
    out = (out + 0.12 * band(raw, high=500)) / len(notes) * 0.6
    return out * np.minimum(1, x / 0.05) * np.clip((sec + 0.6 - x) / 0.6, 0, 1)


def both(make):
    """Made twice, once for each ear."""
    return np.stack([make(), make()], 1)


def roar(sec, d, a, b, time, amount=3):
    """Torn-up noise closing down: the body of an explosion."""
    return both(lambda: drive(sweep(hiss(sec, d), slide(sec, a, b), 0.7, "low") * fall(sec, time, 0.0008) * 1.6, amount))


def boom(sec, high, low, time, body, amount=4):
    deep = osc(slide(sec, high, low, time)) * fall(sec, body, 0.0008)
    return drive(deep + 0.3 * osc(slide(sec, high * 2.02, low * 2.02, time)) * fall(sec, body * 0.5, 0.0008), amount)


def tear(sec, a, b, d, peak=0.12):
    """Steel through something: a comb-toothed rip falling in pitch."""
    raw = hiss(sec, d) * (0.55 + 0.45 * osc(slide(sec, 95, 45), shape="saw"))
    cutoff = slide(sec, a, b)
    return drive((sweep(raw, cutoff, 2.2) + 0.5 * sweep(raw, cutoff * 1.7, 3)) * hump(sec, peak, 1.1) * 2, 2.2)


def debris(sec, count, d, low=350, high=2600):
    parts = []
    for _ in range(count):
        at, f = sec * d.uniform(0, 1) ** 1.7, d.uniform(low, high)
        bit = modes(f, 0.09, [(1, 1, 0.014), (1.73, 0.7, 0.009), (2.9, 0.4, 0.005)])
        bit = bit + 0.6 * band(hiss(0.09, d), f * 0.8, min(f * 3, 9000), 1) * fall(0.09, 0.01)
        parts.append((at, pan(bit * d.uniform(0.3, 1) * (1 - at / sec) ** 1.2, d.uniform(-0.9, 0.9))))
    return mix(*parts)


# --- Fighting. Quick ones are dry and very short, because dozens play in one chain.


@sound(1.8)
def hit(d):
    return mix(
        (0, 1.0 * click(d)), (0, 0.6 * punch(460, 150, 0.008, 0.018, 0.08)),
        (0, 3.4 * crush(band(hiss(0.05, d), 1300, 6000) * 2, 4, 4) * fall(0.05, 0.008)),
        (0, 0.35 * modes(1450, 0.07, [(1, 1, 0.012), (1.6, 0.6, 0.008)])),
    )


@sound(2.0)
def heavy(d):
    # The hit marker again, with a body behind it.
    body = mix(
        (0, 1.2 * click(d)), (0, 0.8 * boom(0.28, 330, 66, 0.018, 0.055, 3)), (0, 3.0 * grit(0.14, 0.02, d, 700, 7000)),
        (0, 0.6 * drive(osc(slide(0.12, 900, 200, 0.016), shape="saw") * fall(0.12, 0.022), 3)),
        (0.004, 0.9 * roar(0.24, d, 5000, 400, 0.04)),
    )
    return wet(body, room(0.25, d, 7000), 0.08)


@sound(1.9)
def crit(d):
    # Also a star landing on the results screen.
    y = mix(
        (0, 1.1 * dink(2349, d, 0.055)), (0, 0.6 * punch(360, 80, 0.012, 0.035, 0.18)),
        (0.004, 0.45 * dink(3520, d, 0.03, 0.5)), (0.045, 0.5 * glass(100, 0.45, 0.11)),
    )
    return wet(mix((0, y), (0.045, 0.22 * wide(glass(107, 0.35, 0.08)))), room(0.22, d, 11000), 0.07)


@sound(1.7)
def launch(d):
    return mix(
        (0, 0.8 * click(d)), (0, 0.8 * punch(260, 110, 0.012, 0.03, 0.12)), (0, 1.6 * grit(0.06, 0.012, d)),
        (0.01, 1.5 * whoosh(0.3, (700, 3200, 9000), d, 0.3, 1.8, 1.6)),
        (0.01, 0.45 * laser(0.22, 160, 900, 1.6) * hump(0.22, 0.2, 1.2)),
    )


@sound(2.2)
def slam(d):
    body = mix(
        (0, 1.0 * click(d)), (0, 0.8 * boom(0.6, 280, 48, 0.03, 0.12)), (0, 2.6 * grit(0.2, 0.03, d, 500, 7000, 5)),
        (0.004, 1.2 * roar(0.45, d, 5500, 250, 0.08)), (0.03, 0.8 * debris(0.45, 24, d, 300, 2200)),
    )
    return wet(body, room(0.4, d, 5000), 0.12)


@sound(2.0)
def blast(d):
    # Knocked across the arena: a shot, and the air behind it.
    body = mix(
        (0, 1.3 * click(d)), (0, 2.6 * grit(0.1, 0.016, d, 900, 9000)), (0, 0.7 * boom(0.25, 360, 85, 0.02, 0.05)),
        (0.012, 1.3 * wide(whoosh(0.4, (6000, 2600, 700), d, 0.12, 1.4, 1.5), 7)),
    )
    return wet(body, room(0.3, d, 7000), 0.1)


@sound(1.2)
def dash(d):
    return mix(
        (0, whoosh(0.17, (1500, 7000, 3200), d, 0.45, 2.2, 1.8)),
        (0, 0.2 * laser(0.12, 240, 700, 1.5) * hump(0.12, 0.4)), (0, 0.25 * click(d)),
    )


@sound(1.2)
def dodge(d):
    # Air closing where someone was, and a blip that falls away.
    return mix(
        (0, whoosh(0.2, (9000, 4200, 1300), d, 0.15, 2.6, 1.6)),
        (0.01, 0.28 * osc(slide(0.14, 1900, 620)) * fall(0.14, 0.05)),
        (0.05, 0.12 * osc(slide(0.14, 1900, 620)) * fall(0.14, 0.05)),
    )


@sound(1.8)
def chase(d):
    # One clear C, which the game steps up link by link.
    y = mix(
        (0, 0.55 * dink(2093, d, 0.03, 0.8)), (0, 0.95 * punch(300, 65, 0.014, 0.05, 0.18)),
        (0.006, 0.95 * glass(84, 0.6, 0.15)), (0.006, 0.35 * glass(96, 0.45, 0.09)), (0, 0.35 * laser(0.09, 400, 1600) * fall(0.09, 0.04)),
    )
    return wet(mix((0, y), (0.006, 0.25 * wide(glass(91, 0.5, 0.12)))), room(0.35, d, 11000), 0.1)


@sound(1.9)
def ko(d):
    # The last hit: dink, a hole, then the weight, with two notes that say "that's it".
    y = mix(
        (0, 1.0 * dink(2093, d, 0.06)), (0, 1.0 * punch(360, 60, 0.014, 0.05, 0.2)), (0.09, 0.75 * sub(1.0, 240, 46, 0.05)),
        (0.09, 2.0 * crush(band(hiss(0.3, d), 500, 7000) * 1.6, 6, 4) * fall(0.3, 0.05)), (0.09, 0.6 * shatter(d, 0.4, 22)),
        (0.09, 0.8 * glass(79, 0.7, 0.2)), (0.2, 1.0 * glass(84, 1.1, 0.32)), (0.2, 0.45 * wide(glass(96, 0.9, 0.22))), (0.2, 0.35 * glass(91, 0.9, 0.25)),
    )
    return wet(y, room(0.8, d, 9000), 0.16)


# --- Ultimates. `ult` is the threat as the move starts. The blow itself is one of three kinds
# (Battle/UltSounds says whose), and lands `go` seconds into its file. That is its `lead` in Battle/SoundIds: change both.


@sound(1.8)
def ult(d):
    # Locked on, twice, and something heavy starts to turn.
    x = t(0.75)
    growl = sum(osc(f, 0.75, "saw") for f in (55, 55.6, 82.4)) * (0.6 + 0.4 * osc(slide(0.75, 14, 34)))
    growl = sweep(growl, slide(0.75, 260, 2600), 1.6, "low") * hump(0.75, 0.6, 1.2)
    y = mix(
        (0, 0.9 * dink(1568, d, 0.05)), (0, 1.0 * punch(380, 70, 0.014, 0.05, 0.2)),
        (0.09, 0.8 * dink(2093, d, 0.05)), (0.09, 0.7 * punch(420, 80, 0.012, 0.04, 0.15)),
        (0.02, 0.5 * drive(growl, 2)), (0.05, 0.5 * whoosh(0.7, (400, 3500), d, 0.7, 1.4, 1.6)),
    )
    return wet(y, room(0.4, d, 7000), 0.12)


@sound(2.6)
def ult_slash(d):
    # Two fast cuts, then one that goes all the way through.
    parts = []
    for at, side, g in ((0, -0.6, 0.6), (0.12, 0.6, 0.7)):
        parts += [
            (at, pan(g * tear(0.16, 8500, 2200, d), side)), (at, g * 0.8 * click(d)),
            (at, pan(g * 0.35 * modes(2700, 0.3, STEEL), side)), (at + 0.01, g * 0.35 * punch(300, 90, 0.012, 0.03, 0.12)),
        ]
    go = 0.36
    parts += [
        (go - 0.1, 0.6 * riser(0.1, d, 9000)), (go, 1.5 * wide(tear(0.42, 9500, 350, d, 0.05), 7)), (go, 0.8 * boom(0.9, 260, 40, 0.035, 0.2)),
        (go, 1.0 * roar(0.6, d, 6500, 250, 0.1)), (go, 1.4 * crush(band(hiss(0.2, d), 900, 9000) * 2, 4, 3) * fall(0.2, 0.03)),
        (go, 0.4 * wide(modes(1180, 1.0, STEEL))), (go + 0.05, 0.8 * roar(0.35, d, 2200, 300, 0.07)), (go + 0.07, 0.9 * debris(0.7, 34, d, 500, 3500)),
    ]
    y = wet(mix(*parts), room(0.7, d, 6500), 0.16)
    return ride(y, [(0, 0.6), (go - 0.04, 0.55), (go - 0.035, 0.15), (go - 0.002, 0.15), (go, 1), (3, 1)])


@sound(2.8)
def ult_blast(d):
    # Air gets sucked in, one crack, and it all comes apart.
    go = 0.3
    x = t(go) / go
    parts = [
        (0, 0.8 * both(lambda: sweep(hiss(go, d), slide(go, 300, 5000), 1.2) * x**2) * 1.6), (0, 0.8 * drive(osc(slide(go, 60, 210)) * x**1.5, 3)),
        (go, 1.6 * crush(band(hiss(0.05, d), 1500, 12000) * 2.5, 3, 3) * fall(0.05, 0.008)), (go, 1.5 * boom(1.4, 320, 34, 0.045, 0.3, 5)),
        (go + 0.004, 1.6 * roar(1.3, d, 9000, 180, 0.2, 4)), (go + 0.09, 1.0 * roar(0.9, d, 3000, 150, 0.16, 4)), (go + 0.09, 0.8 * boom(0.7, 150, 42, 0.04, 0.15)),
        (go + 0.2, 0.6 * roar(0.8, d, 1400, 120, 0.17, 3)), (go + 0.05, 1.2 * debris(1.1, 60, d)),
    ]
    y = wet(mix(*parts), room(1.0, d, 4500), 0.2)
    return ride(y, [(0, 0.6), (go - 0.03, 0.6), (go - 0.025, 0.06), (go - 0.002, 0.06), (go, 1), (3, 1)])


@sound(2.6)
def ult_smash(d):
    # Three body blows, each heavier, and the last goes through the floor.
    parts = []

    def blow(at, g, low, last=False):
        k = 1.8 if last else 1
        parts.extend([
            (at, g * click(d)), (at, g * 0.75 * boom(0.35 * k, 300, low, 0.022, 0.07 * k, 5)),
            (at, g * 3.6 * crush(band(hiss(0.16, d), 500, 7000) * 2, 5, 3) * fall(0.16, 0.022 * k)),
            (at, g * 0.8 * drive(osc(slide(0.2, 820, 160, 0.02), shape="saw") * fall(0.2, 0.03), 3)),
            (at, g * 0.6 * modes(410, 0.25, [(1, 0.7, 0.03), (1.63, 0.8, 0.025), (2.72, 0.6, 0.018), (4.4, 0.4, 0.01)])),
            (at + 0.006, g * 0.8 * roar(0.3 * k, d, 4500, 250, 0.05 * k)),
        ])

    go = 0.4
    blow(0, 0.55, 85)
    blow(0.15, 0.68, 75)
    blow(go, 1.15, 42, True)
    parts.extend([(go + 0.02, 0.55 * boom(1.0, 170, 36, 0.05, 0.24)), (go + 0.045, 1.1 * roar(0.7, d, 2600, 160, 0.13)), (go + 0.05, 1.4 * debris(0.95, 60, d, 250, 1800))])
    y = wet(mix(*parts), room(0.7, d, 4000), 0.15)
    return ride(y, [(0, 0.7), (0.3, 0.55), (go - 0.03, 0.1), (go - 0.002, 0.1), (go, 1), (3, 1)])


@sound(2.3)
def ult_aura(d):
    # For the ones that protect instead of hurting: winds up and opens into light.
    go = 0.55
    x = t(go) / go
    up = sum(laser(go, f, f * 4, 1.6) for f in (130.8, 131.7, 196)) / 3 * x**1.8
    y = mix(
        (0, 0.7 * dink(1568, d, 0.05, 0.4)), (0, 0.7 * punch(300, 70, 0.014, 0.05, 0.2)), (0, 0.8 * up), (0, 0.7 * riser(go, d, 13000)),
        (go, 0.8 * sub(1.1, 240, 48, 0.05)), (go, 0.5 * crash(d, 1.6)), (go, 1.4 * supersaw((48, 60, 67, 72, 76, 84), 0.9, d, 8000, 2500, 0.004, 0.8)),
        (go, 0.5 * voices((72, 76, 79), 0.9, d)), (go, 0.7 * wide(glass(84, 1.3, 0.35))), (go + 0.08, 0.5 * wide(glass(91, 1.2, 0.3))),
        (go + 0.05, 0.5 * glitter(1.0, 20, d, (91, 96, 100, 103))),
    )
    y = wet(y, room(1.1, d, 10000), 0.2)
    return ride(y, [(0, 0.55), (0.15, 0.4), (go - 0.04, 0.6), (go - 0.035, 0.15), (go - 0.002, 0.12), (go, 1), (4, 1.2)])


# --- Conditions


@sound(1.7)
def burn(d):
    sparks = [(at, 2.5 * grit(0.02, 0.003, d, 2200, 10000, 3) * d.uniform(0.3, 1)) for at in np.sort(d.uniform(0.05, 0.42, 16))]
    return mix(
        (0, 0.6 * click(d)), (0, 1.5 * whoosh(0.45, (500, 2600, 900), d, 0.12, 0.9, 1.4)),
        (0, 0.5 * punch(240, 80, 0.02, 0.05, 0.2)), *sparks,
    )


@sound(1.6)
def poison(d):
    # Acid: a hiss that eats, and thick drops.
    drops = [
        (at, a * osc(f * (1 + 1.6 * (t(0.07) / 0.07) ** 2)) * hump(0.07, 0.2, 1))
        for at, f, a in ((0, 420, 0.8), (0.08, 610, 0.6), (0.15, 380, 0.7), (0.24, 720, 0.45), (0.3, 520, 0.35))
    ]
    fizz = 1 + 0.6 * np.sign(osc(slide(0.42, 70, 25)))
    return mix((0, 0.7 * crush(whoosh(0.42, (3800, 5200, 2600), d, 0.12, 1.5, 1.3), 5, 4) * fizz), (0, 0.4 * punch(260, 100, 0.015, 0.03, 0.12)), *drops)


@sound(1.2)
def heal(d):
    y = mix(
        (0, 0.25 * click(d)), *[(i * 0.06, 0.6 * glass(n, 0.6, 0.17)) for i, n in enumerate((76, 79, 84))],
        (0.12, 0.3 * wide(glass(91, 0.6, 0.16))), (0, 0.3 * whoosh(0.4, (3000, 9000), d, 0.4, 1.4)),
    )
    return wet(y, room(0.5, d, 10000), 0.18)


@sound(1.6)
def shield(d):
    # A plate of energy snapping into place.
    hum = sweep(osc(98, 0.4, "saw") + osc(98.9, 0.4, "saw"), slide(0.4, 3500, 400), 1.6, "low") * fall(0.4, 0.13)
    y = mix(
        (0, 0.9 * click(d)), (0, 0.8 * punch(280, 85, 0.016, 0.05, 0.2)), (0, 1.0 * grit(0.05, 0.01, d)), (0.01, 0.4 * hum),
        (0.03, 0.4 * wide(modes(1568, 0.5, [(1, 0.8, 0.13), (1.5, 0.5, 0.1), (2.76, 0.3, 0.05)]))), (0.03, 0.25 * laser(0.12, 300, 1500) * fall(0.12, 0.05)),
    )
    return wet(y, room(0.35, d, 9000), 0.12)


@sound(2.0)
def victory(d):
    parts = []
    for at, notes, sec in ((0, (60, 67, 72), 0.12), (0.16, (62, 69, 74), 0.12), (0.32, (65, 72, 77), 0.14), (0.54, (48, 60, 67, 72, 76, 84), 1.1)):
        last = sec > 1
        parts += [
            (at, 1.2 * supersaw(notes, sec, d, 9000, 3000, 0.003, 0.8 if last else 0.08)), (at, 0.7 * dink(hertz(notes[-1]) * 2, d, 0.05, 0.6)),
            (at, 0.8 * punch(300, 60, 0.016, 0.06, 0.25)), (at, 0.5 * wide(glass(notes[-1] + 12, 1.0 if last else 0.3, 0.3 if last else 0.08))),
        ]
    parts += [(0.54, 0.6 * crash(d, 1.5)), (0.54, 0.6 * sub(0.9, 220, 65, 0.05)), (0.6, 0.45 * glitter(1.0, 18, d, (91, 96, 100, 103)))]
    y = wet(mix(*parts), room(1.0, d, 9000), 0.18)
    return ride(y, [(0, 0.6), (0.5, 0.7), (0.535, 0.4), (0.54, 1), (4, 1.2)])


@sound(1.7)
def defeat(d):
    # Power going out.
    down = sum(osc(slide(1.3, f, f * 0.5), shape="saw") for f in (220, 221.2, 261.6))
    y = mix(
        (0, 0.9 * punch(260, 50, 0.03, 0.1, 0.4)), (0, 0.9 * grit(0.1, 0.02, d, 400, 5000, 7)),
        (0, 0.45 * wide(sweep(down, slide(1.3, 3200, 180), 1.5, "low") * fall(1.3, 0.5, 0.01))),
        (0.02, 0.5 * glass(76, 0.6, 0.18)), (0.26, 0.5 * glass(72, 0.6, 0.18)), (0.52, 0.7 * glass(69, 1.1, 0.32)),
        (0.52, 0.8 * sub(1.0, 140, 41, 0.06)),
    )
    return wet(y, room(1.1, d, 5000), 0.22)


# --- Menus. Small and exact; players hear these all day.


@sound(1.0)
def tap(d):
    return mix((0, 0.5 * click(d)), (0, 0.5 * modes(1960, 0.045, [(1, 1, 0.007), (2.3, 0.4, 0.004)])), (0, 0.4 * punch(420, 210, 0.005, 0.009, 0.035)))


@sound(1.0)
def back(d):
    return mix((0, 0.4 * click(d)), (0, 0.45 * glass(76, 0.07, 0.015)), (0.04, 0.6 * glass(69, 0.12, 0.025)), (0.04, 0.3 * punch(300, 150, 0.006, 0.012, 0.05)))


@sound(1.0)
def tab(d):
    return mix((0, 0.45 * whoosh(0.04, (3000, 8000), d, 0.7, 1.4)), (0.022, 0.6 * click(d)), (0.022, 0.5 * glass(88, 0.07, 0.014)))


@sound(1.4)
def confirm(d):
    return mix(
        (0, 0.7 * click(d)), (0, 0.5 * punch(500, 200, 0.006, 0.015, 0.05)), (0, 0.45 * glass(79, 0.16, 0.03)),
        (0.045, 0.7 * glass(86, 0.25, 0.055)), (0.045, 0.3 * click(d)),
    )


@sound(1.2)
def error(d):
    # Two short, flat buzzes: no.
    buzz = sweep(osc(196, 0.075, "saw") + osc(207.6, 0.075, "saw"), np.full(size(0.075), 1500.0), 1.2, "low") * np.minimum(1, (0.075 - t(0.075)) / 0.02)
    return mix((0, 0.6 * buzz), (0, 0.3 * click(d)), (0.1, 0.75 * buzz), (0.1, 0.3 * click(d)))


@sound(1.5)
def claim(d):
    y = mix(
        (0, 0.7 * dink(2093, d, 0.03, 0.5)), (0, 0.6 * punch(300, 90, 0.012, 0.035, 0.14)),
        *[(i * 0.05, 0.6 * glass(n, 0.5, 0.12)) for i, n in enumerate((79, 84, 88))], (0.15, 0.95 * glass(91, 0.9, 0.24)),
        (0.15, 0.4 * wide(glass(96, 0.8, 0.2))), (0.15, 0.35 * wide(glass(103, 0.6, 0.12))), (0.17, 0.35 * glitter(0.4, 9, d, (96, 100, 103))),
    )
    return wet(y, room(0.6, d, 10000), 0.16)


@sound(1.2)
def coins(d):
    # Rewards count up quickly, so it is one coin, not a bag of them.
    coin = [(1, 0.8, 0.06), (1.52, 0.5, 0.045), (2.41, 0.3, 0.03)]
    return mix((0, 0.4 * click(d)), (0, 0.6 * modes(2637, 0.1, coin)), (0.04, 0.9 * modes(3136, 0.26, coin)))


@sound(1.7)
def purchase(d):
    y = mix(
        (0, 0.8 * dink(1568, d, 0.04, 0.8)), (0, 0.9 * punch(320, 65, 0.014, 0.05, 0.2)), (0.05, 0.4 * whoosh(0.13, (1500, 8000), d, 0.85)),
        (0.17, 0.6 * dink(2637, d, 0.05, 0.4)), (0.17, 0.8 * glass(84, 0.9, 0.24)), (0.17, 0.6 * glass(91, 0.9, 0.22)),
        (0.17, 0.35 * wide(glass(100, 0.7, 0.16))), (0.17, 0.7 * supersaw((60, 67, 72), 0.3, d, 7000, 1500, 0.004, 0.4)), (0.17, 0.6 * punch(260, 65, 0.014, 0.06, 0.25)),
        (0.22, 0.35 * glitter(0.5, 10, d, (96, 100, 103))),
    )
    return wet(y, room(0.6, d, 9000), 0.15)


@sound(1.9)
def levelup(d):
    go = 0.27
    parts = [(0, 0.8 * riser(go, d, 12000))]
    for i, n in enumerate((72, 76, 79)):
        parts += [(i * 0.075, 0.6 * dink(hertz(n) * 2, d, 0.03, 0.5)), (i * 0.075, 0.6 * glass(n, 0.3, 0.08)), (i * 0.075, 0.4 * punch(300 + 40 * i, 90, 0.01, 0.025, 0.1))]
    parts += [
        (go, 0.7 * dink(2093, d, 0.07)), (go, 1.1 * supersaw((48, 60, 67, 72, 76, 84), 0.55, d, 9000, 2500, 0.003, 0.6)), (go, 0.9 * punch(320, 55, 0.018, 0.08, 0.3)),
        (go, 0.5 * crash(d, 1.0)), (go, 0.7 * wide(glass(84, 1.0, 0.28))), (go + 0.07, 0.5 * wide(glass(91, 0.9, 0.24))), (go + 0.05, 0.4 * glitter(0.7, 14, d, (96, 100, 103))),
    ]
    y = wet(mix(*parts), room(0.8, d, 9000), 0.16)
    return ride(y, [(0, 0.6), (go - 0.02, 0.6), (go - 0.015, 0.3), (go, 1), (3, 1.1)])


@sound(2.0)
def upgrade(d):
    # A part locks in: ratchet, clamp, charge.
    parts = [(i * 0.045, (0.35 + 0.12 * i) * dink(1800 + 220 * i, d, 0.012, 0.7)) for i in range(4)]
    parts += [
        (0.21, 1.0 * dink(988, d, 0.12)), (0.21, 0.9 * boom(0.4, 300, 58, 0.02, 0.08)), (0.21, 1.8 * grit(0.12, 0.02, d, 600, 8000)),
        (0.21, 0.35 * wide(modes(640, 0.6, STEEL))), (0.27, 0.45 * laser(0.26, 200, 1568, 1.8) * hump(0.26, 0.85, 1.3)),
        (0.52, 0.8 * glass(88, 0.8, 0.22)), (0.52, 0.4 * wide(glass(95, 0.7, 0.18))),
    ]
    return wet(mix(*parts), room(0.6, d, 8000), 0.15)


# --- Summoning. Each rarity keeps what the one below has and adds something.


@sound(1.7)
def charge(d):
    # Exactly as long as the light gathers (BURST in Summon/Reveal), then cut: the drop follows.
    sec = 0.5
    x = t(sec) / sec
    end = np.minimum(1, (1 - x) * sec / 0.006)
    gate = 1 - 0.6 * ((np.cumsum(10 + 34 * x**2) / RATE) % 1 > 0.5)
    up = sum(laser(sec, f, f * 6, 1.8) for f in (98, 98.7, 146.8)) / 3
    y = mix(
        (0, 0.7 * dink(1568, d, 0.04)), (0, 0.7 * punch(300, 60, 0.016, 0.06, 0.2)), (0, 0.9 * wide(up * x**1.5 * gate * end, 5)),
        (0, 1.0 * riser(sec, d, 14000)), (0, 0.3 * osc(slide(sec, 523, 3136)) * x**2.2 * end),
    )[: size(sec)]
    return y * np.minimum(1, (sec - np.arange(len(y)) / RATE) / 0.006)[:, None]


@sound(1.5)
def reveal_rare(d):
    y = mix(
        (0, 0.7 * dink(1568, d, 0.05, 0.7)), (0, 0.7 * punch(300, 70, 0.014, 0.05, 0.18)), (0, 0.6 * glass(79, 0.5, 0.13)),
        (0.08, 0.9 * glass(84, 0.8, 0.22)), (0.08, 0.35 * wide(glass(96, 0.7, 0.16))),
    )
    return wet(y, room(0.5, d, 10000), 0.16)


@sound(1.9)
def reveal_epic(d):
    go = 0.2
    y = mix(
        (0, 0.7 * dink(1760, d, 0.05)), (0, 0.7 * glass(81, 0.4, 0.1)), (0, 0.6 * punch(300, 70, 0.014, 0.05, 0.18)), (0, 0.6 * riser(go, d, 10000)),
        (go, 0.9 * dink(2093, d, 0.07)), (go, 0.8 * sub(0.6, 260, 60, 0.04)), (go, 1.1 * supersaw((53, 60, 69, 72, 79), 0.6, d, 9000, 2500, 0.003, 0.6)),
        (go, 0.5 * crash(d, 1.0)), *[(go + i * 0.08, 0.6 * wide(glass(n, 0.9, 0.25))) for i, n in enumerate((84, 88, 91))],
        (go + 0.05, 0.4 * glitter(0.8, 14, d, (96, 100, 103))),
    )
    y = wet(y, room(0.9, d, 9500), 0.18)
    return ride(y, [(0, 0.55), (go - 0.03, 0.6), (go - 0.025, 0.2), (go - 0.002, 0.15), (go, 1), (3, 1.2)])


def drop(d, chord, sec, big):
    """The payoff: one clean wall of sound that breathes on the beat, and bells going up."""
    b = 0.2
    count = int(sec / b / 2)
    pad = mix((0, 1.3 * supersaw(chord, sec * 0.75, d, 7000, 5000, 0.003, 0.9)), (0, 0.55 * voices([m + 12 for m in chord[1:4]], sec * 0.7, d)))
    pad = pump(pad, [2 * b * k for k in range(1, count)], 0.6 if big else 0.45, 0.12)
    parts = [
        (0, 0.95 * pad), (0, 1.1 * sub(1.5 if big else 1.0, 300, hertz(chord[0] - (12 if chord[0] > 40 else 0)), 0.06)), (0, 1.0 * dink(1175, d, 0.12)),
        (0, 1.5 * crush(band(hiss(0.5, d), 300, 9000) * 1.5, 5, 4) * fall(0.5, 0.08)), (0, 0.9 * crash(d, 2.6 if big else 1.6)), (0, 0.6 * shatter(d, 0.6, 34 if big else 20)),
    ]
    for k in range(1, count):
        parts.append((2 * b * k, 0.55 * (1 - 0.1 * k) * punch(260, 58, 0.014, 0.06, 0.2)))
    top = chord[-1]
    for k, note in enumerate([top, top + 7, top + 12, top + 16, top + 19, top + 24] if big else [top, top + 7, top + 12, top + 16]):
        parts.append((0.09 * k, pan(0.6 * glass(note, 1.3, 0.35), (-1) ** k * 0.5)))
        parts.append((0.09 * k + 0.27, pan(0.2 * glass(note, 1.0, 0.3), -((-1) ** k) * 0.8)))
    parts.append((0.1, 0.55 * glitter(sec * 0.85, 44 if big else 20, d, [m + 12 for m in chord[-3:]] + [top + 24])))
    return mix(*parts)


@sound(2.6)
def reveal_legendary(d):
    # Three locks click open, each higher; a hole; the light.
    parts, gap = [], 0.17
    go = 0.12 + 3 * gap + 0.1
    for i, note in enumerate((79, 81, 84)):
        at = 0.02 + i * gap
        parts += [(at, 0.8 * dink(hertz(note) * 2, d, 0.05)), (at, 0.9 * glass(note, 0.4, 0.12)), (at, 0.8 * punch(300 + 40 * i, 65, 0.014, 0.045, 0.16))]
    parts += [(0, 1.0 * riser(go - 0.06, d, 12000)), (0, 0.6 * laser(go - 0.06, 98, 784, 1.8) * np.linspace(0, 1, size(go - 0.06)) ** 2)]
    y = wet(mix(*parts, (go, drop(d, [36, 60, 67, 72, 76, 79], 2.4, False))), room(1.4, d, 10000), 0.2)
    return ride(y, [(0, 0.38), (go - 0.1, 0.6), (go - 0.065, 0.6), (go - 0.055, 0.1), (go - 0.003, 0.06), (go, 1), (go + 1.2, 1.4), (6, 1.6)])


@sound(3.0)
def reveal_mythic(d):
    # A hit, then a streak of five, faster and higher. Silence. Everything.
    parts = [(0, 1.2 * sub(0.5, 320, 42, 0.05)), (0, 1.0 * dink(1175, d, 0.09)), (0, 0.9 * shatter(d, 0.45, 24))]
    at = 0.5
    chords = ([41, 60, 65, 69], [43, 62, 67, 71], [45, 64, 69, 72], [48, 64, 67, 72], [50, 66, 69, 74])
    for i, (note, gap) in enumerate(zip((77, 79, 81, 84, 86), (0.3, 0.27, 0.23, 0.2, 0.2))):
        level, low = 0.6 + 0.1 * i, chords[i][0]
        parts += [
            (at, level * 0.9 * dink(hertz(note) * 2, d, 0.05)), (at, level * glass(note, 0.6, 0.16)), (at, level * 0.4 * wide(glass(note + 12, 0.4, 0.1))),
            (at, level * punch(300 + 30 * i, 62, 0.014, 0.05, 0.18)), (at, level * 0.9 * supersaw(chords[i], gap * 0.85, d, 1800 + 1100 * i, 2500 + 1500 * i, 0.004, 0.05)),
            (at, level * 0.6 * sub(0.22, 160, hertz(low - 12 if low > 43 else low), 0.02)),
        ]
        at += gap
    hole = 0.16
    go = at + 0.42
    stop = go - hole
    for k in range(16):
        parts.append((at + (stop - at) * k / 16, (0.35 + 0.04 * k) * mix((0, punch(300 + 22 * k, 120 + 10 * k, 0.01, 0.015, 0.05)), (0, 0.5 * click(d)))))
    climb = laser(stop - at + 0.2, 147, 2349, 1.8)
    parts += [(0.3, 1.2 * riser(stop - 0.3, d, 14000)), (at - 0.2, 0.9 * climb * np.linspace(0, 1, len(climb)) ** 2)]
    before = wet(mix(*parts), room(0.7, d, 9000), 0.12)[: size(stop + 0.02)]
    before = ride(before, [(0, 0.62), (0.2, 0.42), (0.5, 0.34), (stop - 0.02, 0.72), (stop, 0.72), (stop + 0.018, 0)])
    after = wet(drop(d, [38, 62, 69, 74, 78, 81], 4.4, True), room(2.2, d, 10000), 0.22)
    return mix((0, before), (go, ride(after, [(0, 1), (1.6, 1.5), (7, 1.9)])))


# --- Finishers for sale. They play over a 16-hit combo, and none may be mistaken for
# victory, ko, an ult or heal.


@sound(2.0)
def finisher_fanfare(d):
    # Ta-ta-ta-TAAA on hard synths.
    parts = []
    for i in range(3):
        parts += [(i * 0.09, 1.2 * supersaw((62, 69, 74), 0.05, d, 9000, 6000, 0.002, 0.04)), (i * 0.09, 0.6 * dink(2349, d, 0.02, 0.8)), (i * 0.09, 0.6 * punch(320, 90, 0.01, 0.03, 0.09))]
    parts += [
        (0.28, 1.4 * supersaw((50, 62, 69, 74, 78, 86), 0.7, d, 11000, 3500, 0.003, 0.5)), (0.28, 0.8 * dink(2349, d, 0.08)),
        (0.28, 1.0 * punch(320, 73, 0.018, 0.08, 0.3)), (0.28, 0.7 * crash(d, 1.2)), (0.28, 0.4 * wide(glass(86, 1.0, 0.3))),
    ]
    return wet(mix(*parts), room(0.7, d, 9000), 0.16)


@sound(2.6)
def finisher_boom(d):
    # A breath in, then one enormous drop. Overtones carry it through a phone.
    go = 0.24
    y = mix(
        (0, 0.9 * wide(whoosh(go, (500, 5000), d, 0.97, 1.2, 2.5))), (go, 1.2 * boom(1.7, 260, 31, 0.09, 0.5, 6)), (go, 2.2 * grit(0.3, 0.05, d, 300, 5000, 6, 4)),
        (go, 1.3 * roar(1.2, d, 4000, 140, 0.2, 4)), (go + 0.42, 0.5 * boom(0.9, 120, 38, 0.06, 0.25, 5)),
    )
    y = wet(y, room(1.5, d, 3500), 0.28)
    return ride(y, [(0, 0.5), (go - 0.02, 0.6), (go - 0.015, 0.1), (go - 0.002, 0.08), (go, 1), (4, 1)])


@sound(1.9)
def finisher_power(d):
    # Four switches, each higher, then the whole grid is on.
    parts = []
    for i, note in enumerate((45, 52, 57, 64)):
        parts += [(i * 0.1, 0.7 * dink(1200 + 350 * i, d, 0.025, 0.8)), (i * 0.1, 0.8 * laser(0.12, hertz(note), hertz(note + 12), 2.2) * fall(0.12, 0.06))]
    hum = sum(osc(hertz(n), 1.0, "saw") for n in (45, 45.08, 52, 57, 64))
    parts += [
        (0.42, 0.55 * wide(sweep(hum, slide(1.0, 9000, 400), 2.0, "low") * fall(1.0, 0.33, 0.004))), (0.42, 1.0 * punch(320, 55, 0.018, 0.09, 0.35)),
        (0.42, 1.2 * grit(0.1, 0.02, d)), *[(at, 1.2 * grit(0.015, 0.003, d, 3000, 11000, 3)) for at in (0.48, 0.53, 0.61, 0.64, 0.77)],
    ]
    return wet(mix(*parts), room(0.5, d, 9000), 0.14)


@sound(1.2)
def finisher_chimes(d):
    # Three soft glass chimes and sea air.
    y = mix(
        *[(at, pan(0.8 * glass(n, 1.4, 0.38) + 0.25 * glass(n + 12, 1.4, 0.25), side)) for at, n, side in ((0, 88, -0.5), (0.2, 91, 0.5), (0.42, 86, 0))],
        (0, 0.18 * wide(whoosh(1.4, (900, 3600, 1300), d, 0.35, 1.0))),
    )
    return wet(y, room(1.3, d, 10000), 0.32)


def finish(x, loud):
    """Cleans up, sets the level and cuts the tail where nobody can hear it."""
    x = band(x, low=35)
    x = x / np.abs(x).max()
    x = limit(x * loud, 1.0) if loud > 1 else x
    peak = np.abs(x).max(axis=1) if x.ndim == 2 else np.abs(x)
    end = min(len(x), np.nonzero(peak > 0.003)[0][-1] + int(0.01 * RATE))
    x = x[:end].copy()
    fade = min(int(0.03 * RATE), end // 5)
    out = np.linspace(1, 0, fade) ** 1.5
    x[-fade:] *= out[:, None] if x.ndim == 2 else out
    rise = np.linspace(0, 1, 12)
    x[:12] *= rise[:, None] if x.ndim == 2 else rise
    return x / np.abs(x).max() * PEAK


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[1:] or SOUNDS:
        make, loud = SOUNDS[name]
        # Each has its own dice, so changing one sound leaves the others alone.
        data = finish(make(np.random.default_rng(zlib.crc32(name.encode()))), loud)
        with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
            f.setnchannels(data.ndim)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes((data * 32767).astype("<i2").tobytes())
        print(f"{name}: {len(data) / RATE:.2f} s")


if __name__ == "__main__":
    main()
