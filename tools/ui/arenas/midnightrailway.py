"""Midnight Railway: on the roof of a night train that curves through snowy mountains."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, blend, noise

NOTE = "Midnight Railway: a train roof, a lit steam train on a viaduct, snow peaks and a big moon."
SEED, FRAMES, MS = 14, 4, 170
# Snow, blown back along the train.
DRIFT = {"count": 26, "colors": ["dfe9ff", "a9bfe6", "7d95c9"], "size": 2, "fall": 26, "side": -58, "sway": 5}

SKY = ["0a0d28", "0e1233", "131a42", "1a2452", "243263", "324476", "465b8a"]
LAMP = ["8a4a30", "c9793c", "f0b45c", "ffe3a0"]
RAIL = 146  # top of the viaduct


def peaks(seed, base, tall, wide):
    """A skyline of sharp peaks, as one height per column, and which side of a peak it is."""
    dice = Random(seed)
    top, side = np.full(W, float(base)), np.zeros(W)
    x = -wide
    while x < W + wide:
        high, half = tall * dice.uniform(0.45, 1), wide * dice.uniform(0.6, 1)
        away = np.abs(np.arange(W) - x)
        line = base - high * (1 - away / half)
        mine = line < top
        top[mine], side[mine] = line[mine], np.sign(np.arange(W) - x)[mine]
        x += int(wide * dice.uniform(0.45, 0.8))
    rough = (noise(seed + 3, 9, 900)[0] - 0.5) * 9 + (noise(seed + 4, 4, 900)[0] - 0.5) * 4
    return top + rough, side


def mountains(c, seed, base, tall, wide, rock, dark, snow, shade, line):
    top, side = peaks(seed, base, tall, wide)
    body = (YY >= top[None, :]) & (YY < FLOOR)
    c.fill(body, rock)
    # Light from the moon in the middle: the far side of every peak is darker.
    away = np.sign(np.arange(W) - 296) * side > 0
    c.fill(body & away[None, :], dark)
    # Snow down to a ragged line, with tongues in the gullies.
    ragged = line + (noise(seed + 7, 7, 900)[0] - 0.5) * 34
    white = body & (YY < np.maximum(ragged, top + 3)[None, :])
    c.fill(white, snow)
    c.fill(white & away[None, :], shade)


def fir(c, x, foot, tall, dark, snow):
    c.rect(x - 1, foot - 6, x + 1, foot, "141a30")
    rows = max(4, tall // 11)
    for i in range(rows):
        y = foot - 4 - (rows - i) * (tall - 4) / rows
        half = 3 + (i + 1) * tall * 0.27 / rows
        drop = (tall / rows) * 1.35
        c.poly([(x, y), (x + half, y + drop), (x - half, y + drop)], dark)
        c.poly([(x, y), (x - half, y + drop), (x - half * 0.35, y + drop * 0.72)], snow)


def viaduct(c):
    stone, edge, gap = "2c3860", "46568a", "1a2348"
    c.rect(0, RAIL, W, FLOOR, stone)
    seams = noise(51, 11, 4)
    c.fill((YY > RAIL + 4) & (YY < FLOOR) & (seams > 0.66), "323f69")
    for x in range(-14, W + 20, 46):  # arches, open to the valley mist
        hole = (np.abs(XX - x) < 16) & (YY > RAIL + 12) & (YY < FLOOR)
        round_top = (XX - x) ** 2 + (YY - (RAIL + 27)) ** 2 < 17**2
        hole &= round_top | (YY > RAIL + 27)
        c.fill(hole, gap)
        c.fill(hole & (YY > FLOOR - 16), "25305a")
    c.rect(0, RAIL, W, RAIL + 2, edge)
    c.line(0, RAIL, W, RAIL, "a9bde4")  # snow on the ledge
    c.line(0, RAIL + 5, W, RAIL + 5, "202a52")


def wheel(c, x, y, r, spokes=4, turn=0.0):
    c.disc(x, y, r, "0f1328")
    c.disc(x, y, r - 1, "6d3a3e")
    c.disc(x, y, max(1, r - 3), "1a1e38")
    for k in range(spokes):
        a = math.pi * (k + turn) / spokes
        c.line(x - (r - 2) * math.cos(a), y - (r - 2) * math.sin(a), x + (r - 2) * math.cos(a), y + (r - 2) * math.sin(a), "8a4c48")
    c.dot(x, y, "e0a860")


def carriage(c, x, w, sleeper=False):
    foot = RAIL - 5
    top = foot - 29
    body, dark, trim = ("2f3a70", "252d59", "c99a56") if sleeper else ("6b2c40", "521f36", "d9a85c")
    c.rect(x, top + 5, x + w, foot, body)
    c.rect(x, foot - 8, x + w, foot, dark)
    c.line(x, foot - 9, x + w, foot - 9, trim)
    c.line(x, top + 8, x + w, top + 8, trim)
    c.rect(x - 2, top + 1, x + w + 2, top + 5, "232a4a")
    c.rect(x + 4, top - 2, x + w - 4, top + 1, "2d3558")
    c.line(x - 1, top, x + w + 1, top, "c3d2f0")
    c.line(x + 4, top - 3, x + w - 4, top - 3, "e4ecfc")
    n = w // 13
    for i in range(n):
        a = x + 5 + i * (w - 8) // n
        ramp = ["35447c", "5b6ea6"] if sleeper and i % 3 == 1 else LAMP[1:]
        c.rect(a - 1, top + 10, a + 8, top + 19, dark)
        c.rect(a, top + 11, a + 7, top + 18, ramp[0])
        c.rect(a + 1, top + 12, a + 6, top + 18, ramp[1])
        if len(ramp) > 2:
            c.rect(a + 2, top + 13, a + 5, top + 16, ramp[2])
            if i % 2:  # somebody nodding off against the glass
                c.rect(a + 2, top + 15, a + 4, top + 18, "8a4a30")
    for k in (x + 9, x + 19, x + w - 19, x + w - 9):
        wheel(c, k, RAIL - 4, 4, 2, c.phase * 2)
    c.rect(x + w, foot - 5, x + w + 5, foot - 3, "10142c")


def engine(c, x):
    """x is the back of the cab; it runs to the right."""
    foot = RAIL - 5
    black, mid, lit, brass = "171c36", "28304f", "4d5b85", "d9a85c"
    # Tender behind, cab, boiler, smokebox.
    c.rect(x - 30, foot - 18, x - 3, foot, mid)
    c.line(x - 30, foot - 18, x - 3, foot - 18, lit)
    c.poly([(x - 28, foot - 18), (x - 22, foot - 24), (x - 10, foot - 23), (x - 5, foot - 18)], "0d1024")
    c.rect(x, foot - 34, x + 21, foot, "6b2c40")
    c.rect(x + 4, foot - 28, x + 16, foot - 17, LAMP[1])
    c.rect(x + 5, foot - 27, x + 15, foot - 18, LAMP[2])
    c.rect(x - 4, foot - 38, x + 25, foot - 34, black)
    c.line(x - 4, foot - 39, x + 25, foot - 39, "d5e0f6")
    c.rect(x + 21, foot - 25, x + 74, foot - 5, mid)
    c.rect(x + 21, foot - 24, x + 74, foot - 21, lit)
    c.rect(x + 21, foot - 9, x + 74, foot - 5, black)
    for k in (x + 34, x + 50):
        c.rect(k, foot - 26, k + 2, foot - 5, brass)
    c.rect(x + 66, foot - 28, x + 80, foot - 3, black)
    c.line(x + 66, foot - 28, x + 80, foot - 28, lit)
    c.rect(x + 40, foot - 32, x + 48, foot - 25, brass)
    c.disc(x + 44, foot - 32, 4, "f0c880")
    # Chimney.
    c.rect(x + 69, foot - 42, x + 76, foot - 28, black)
    c.poly([(x + 65, foot - 50), (x + 80, foot - 50), (x + 76, foot - 41), (x + 69, foot - 41)], mid)
    c.line(x + 65, foot - 50, x + 80, foot - 50, brass)
    # Head lamp and the snow plough.
    c.rect(x + 80, foot - 26, x + 85, foot - 19, brass)
    c.rect(x + 82, foot - 25, x + 85, foot - 20, "fff0c0")
    c.poly([(x + 80, foot - 4), (x + 86, foot - 4), (x + 96, foot + 4), (x + 78, foot + 4)], "6b2c40")
    c.line(x + 86, foot - 4, x + 96, foot + 4, brass)
    for k in (x + 27, x + 43, x + 59):
        wheel(c, k, RAIL - 8, 8, 4, c.phase * 2)
    wheel(c, x + 75, RAIL - 4, 4, 2, c.phase * 2)
    for k in (x - 24, x - 10):
        wheel(c, k, RAIL - 4, 4, 2, c.phase * 2)
    s = 3 * math.sin(2 * math.pi * c.phase)
    k = 3 * math.cos(2 * math.pi * c.phase)
    c.line(x + 27 + k, RAIL - 8 + s, x + 67, RAIL - 8 + s / 2, "aeb9d6", 2)


def smoke(c, x0, y0, x1):
    """Steam from the chimney, blown back over the carriages. In one loop every puff
    moves two places on, so big and small ones can take turns."""
    count = 32
    puffs = []
    for i in range(count):
        t = (i + 2 * c.phase) / count
        odd = 1 if i % 2 else -1
        x = x0 + (x1 - x0) * t
        y = y0 - 34 * t**0.5 + 5 * math.sin(t * 8) + odd * 4 * t**0.5
        r = (3 + 17 * t**0.75) * (1 if odd > 0 else 0.72) * min(1, (1 - t) * 3.2)
        puffs.append((x, y, r, t))
    for color, dx, dy, less in (("4a5988", 0, 3, 0), ("7180aa", 1, 0, 2.5), ("9aa9cc", 3, -4, 7)):
        for x, y, r, t in reversed(puffs):
            if r - less > 1:
                c.disc(x + dx, y + dy, r - less, blend(color, "2b3a6c", max(0, t - 0.3) * 0.8), 0.7)


def roof(c):
    """The carriage under our feet: boards to a vanishing point, iron ribs across."""
    vanish, count = 88, 13
    dice = Random(5)
    ramp = ["343a5e", "383f64", "3c4369", "363c61"]
    tones = [dice.choice(ramp) for _ in range(80)]
    for y in range(FLOOR, H):
        step = W / count * (y - vanish) / (H - vanish) * 1.2
        first = int(-288 / step) - 1
        for k in range(first, -first + 1):
            a, b = 288 + k * step, 288 + (k + 1) * step
            c.line(a, y, b, y, tones[(k * 7) % 80])
            c.dot(round(a), y, "262b4c")
            c.dot(round(a) + 1, y, "454d76")
    for _ in range(190):  # worn boards
        y, x = dice.randrange(FLOOR + 6, H), dice.randrange(W)
        lean, long = (x - 288) / (y - vanish), 4 + (y - FLOOR) // 8
        c.line(x, y, x + lean * long, y + long, dice.choice(["31375a", "3f466d"]))
    y, gap = FLOOR + 15, 25.0
    while y < H:
        c.rect(0, y, W, y + 3 + (y - FLOOR) // 50, "2a3054")
        c.line(0, y, W, y, "535d88")
        step = W / count * (y - vanish) / (H - vanish) * 1.2
        for k in range(-12, 13):
            c.dot(288 + (k + 0.5) * step, y + 2, "7f8bb5")
            c.dot(288 + (k + 0.5) * step + 1, y + 2, "7f8bb5")
        y, gap = y + int(gap), gap * 1.45
    # Snow blown against the edges, thinner towards the middle where people walk.
    drift = noise(61, 64, 17, 2)
    out = np.abs(XX - 288) / 288
    deep = drift + out * 0.42 - (YY - FLOOR) / 900
    c.fill((YY > FLOOR + 3) & (deep > 0.96), "7384b0")
    c.fill((YY > FLOOR + 3) & (deep > 1.0), "93a4cc")
    c.rect(0, FLOOR, W, FLOOR + 2, "7f90bd")
    c.line(0, FLOOR, W, FLOOR, "c3d2f0")
    c.line(0, FLOOR + 3, W, FLOOR + 3, "1d2342")


def railing(c):
    for x in range(20, W, 67):
        c.rect(x - 1, 160, x + 1, FLOOR, "5e4238")
        c.line(x - 1, 160, x - 1, FLOOR, "a87848")
        c.rect(x - 2, 158, x + 2, 160, "d9a85c")
    for y, color in ((163, "a87848"), (164, "4a343a"), (171, "7a5644")):
        c.line(0, y, W, y, color)


def signal_lamp(c, x):
    c.rect(x - 2, 128, x + 2, FLOOR + 1, "1f2542")
    c.line(x - 2, 128, x - 2, FLOOR + 1, "53608c")
    c.rect(x - 8, 104, x + 8, 126, "1a1f3a")
    c.rect(x - 6, 107, x + 6, 124, LAMP[1])
    c.rect(x - 4, 109, x + 4, 122, LAMP[2])
    c.rect(x - 2, 111, x + 2, 120, LAMP[3])
    c.line(x, 105, x, 125, "8a4a30")
    c.poly([(x - 11, 104), (x - 4, 96), (x + 4, 96), (x + 11, 104)], "2a3158")
    c.line(x - 10, 103, x - 4, 96, "dfe9ff")
    c.line(x - 4, 95, x + 4, 95, "dfe9ff")
    c.rect(x - 9, 126, x + 9, 128, "d9a85c")


def draw(c):
    c.bands(YY < FLOOR, YY / 150, SKY)
    for _ in range(130):
        x, y = c.rng.randrange(W), int(96 * c.rng.random() ** 1.25)
        c.dot(x, y, c.rng.choice(["39477c", "6f82b8", "b9c8ee"]))
    c.glow(296, 62, 118, "b9c6f0", 0.05, above=FLOOR)
    c.disc(296, 62, 45, "cfd3e2")
    c.disc(295, 61, 43, "f1eedd")
    for x, y, r in ((280, 46, 9), (312, 70, 11), (290, 82, 6), (318, 44, 4), (268, 68, 4), (300, 56, 3)):
        c.disc(x, y, r, "dcdad3")

    mountains(c, 23, 152, 104, 96, "33447a", "2a396c", "93a7d6", "5f74ac", 92)
    c.tint((YY < FLOOR) & (YY > 96), "465b8a", 0.16)
    mountains(c, 37, 158, 66, 74, "253262", "1f2a56", "6a7fb6", "42558e", 118)
    mist = noise(71, 90, 9, 2) - np.abs(YY - 134) / 60
    c.fill((mist > 0.38) & (YY < RAIL), "3d5086")

    viaduct(c)
    for x, w, sleeper in ((-52, 96, False), (52, 96, True), (156, 96, False)):
        carriage(c, x, w, sleeper)
    engine(c, 296)
    smoke(c, 368, 88, 60)
    # The head lamp's beam and the light of the windows on the snow.
    beam = (XX > 381) & (np.abs(YY - 119) < 3 + (XX - 381) * 0.09) & (YY < RAIL)
    c.tint(beam, "ffe3a0", 0.13)
    c.tint(beam & (XX < 470), "ffe3a0", 0.1)
    c.tint((YY < FLOOR) & (YY > 100), "1a2452", 0.14)

    for x, foot, tall in ((14, 186, 92), (44, 184, 64), (520, 184, 72), (552, 188, 108), (498, 182, 46)):
        fir(c, x, foot, tall, "17203f", "7f93c4")
    roof(c)
    railing(c)
    for x in (87, 489):
        signal_lamp(c, x)
        c.glow(x, 115, 46, "ffb860", 0.04, above=FLOOR)
        c.glow(x, FLOOR + 12, 96, "ffb060", 0.045, squash=0.22)
    c.glow(288, 262, 240, "a9bfe6", 0.02, squash=0.25)
