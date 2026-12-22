"""Infinite Waves: a shrine above the clouds, in the eye of a storm."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, blend, noise

NOTE = "Infinite Waves: a shrine in the eye of a storm."
SEED, FRAMES, MS = 3, 4, 240
# Rain on the wind.
DRIFT = {"count": 34, "colors": ["8ea6cc", "6d83b4"], "size": 1, "length": 7, "fall": 210, "side": -70, "sway": 0}

STONE = ["23223c", "2e2d4a", "3a3958", "484868", "5a5a7c"]


def sky(c):
    """Clouds wound around a pale opening."""
    x0, y0 = 288, 70
    dx, dy = XX - x0, (YY - y0) * 1.75
    r = np.sqrt(dx**2 + dy**2) + 1
    turn = np.arctan2(dy, dx) / (2 * math.pi)
    arms = np.zeros((H, W))
    base = noise(5, 34, 22, 3)
    for k, size in ((3, 0.6), (5, 0.4)):
        arms += size * (0.5 + 0.5 * np.sin(2 * math.pi * (turn * k + np.log(r) * 0.95 + base * 0.55)))
    light = np.clip(1.15 - r / 330, 0, 1)
    value = light * (0.22 + 0.62 * arms) + 0.16 * base
    value[r < 34] = 1
    c.bands(YY < FLOOR, value, ["0f1026", "151632", "1c1e40", "262a52", "333a68", "455080", "5d6c9c", "8494bc"])
    # The opening itself.
    for size, color in ((46, "8494bc"), (36, "a9b8d4"), (25, "d2dcea")):
        edge = size + (base - 0.5) * 26
        c.fill((r < edge) & (YY < FLOOR), color)


def island(c, x, y, w, deep, seed, lit=-1):
    """Rock hanging in the air: flat on top, ragged below."""
    rag = noise(seed, 9, 900, 2)[0]
    away = np.abs(np.arange(W) - x) / (w / 2)
    low = y + deep * np.clip(1 - away**1.6, 0, 1) * (0.55 + 0.75 * rag)
    body = (away[None, :] < 1) & (YY >= y) & (YY < low[None, :])
    grain = noise(seed + 1, 8, 26, 2)
    side = np.roll(grain, 2 * lit, axis=1) - grain
    c.bands(body, 0.45 + side * 1.8 - (YY - y) / deep * 0.3, STONE[:4])
    c.rect(x - w // 2, y - 2, x + w // 2, y, "4a5a78")
    c.line(x - w // 2, y - 2, x + w // 2, y - 2, "7088a4")
    dice = Random(seed)
    for _ in range(w // 6):  # grass over the edge
        gx = dice.randrange(x - w // 2, x + w // 2)
        c.line(gx, y, gx, y + dice.randrange(1, 5), "4a5a78")


def shrine(c, x, y, w, tiers):
    for i in range(tiers):
        a, b = x - w // 2 + i * 6, x + w // 2 - i * 6
        c.rect(a, y - 20, b, y, "2a2140")
        c.windows(a + 6, y - 14, b - a - 11, 12, max(2, (b - a) // 12), 1, ["5a6fa8", "7f9ccc", "b4d2ea"], "17132a")
        for k in (a, b - 2):
            c.rect(k, y - 20, k + 2, y, "56304e")
            c.line(k, y - 20, k, y, "7c4462")
        c.roof(x, y - 32, b - a + 26, 13, "8c5470", "33305a", "262446", "5c5c8c", "100e20")
        y -= 32
    c.line(x, y - 12, x, y, "7c6a8c")


def gate(c):
    """The great gate in the middle, hung with a rope and paper."""
    red, lit, shade = "5e2644", "8a3c56", "3c1832"
    for x in (222, 344):
        c.poly([(x, 92), (x + 10, 92), (x + 13, FLOOR), (x - 3, FLOOR)], red)
        c.line(x, 92, x - 3, FLOOR, lit, 2)
        c.line(x + 10, 92, x + 13, FLOOR, shade, 2)
        c.rect(x - 6, 168, x + 16, FLOOR, "2e2d4a")
        c.line(x - 6, 168, x + 16, 168, "5a5a7c")
    c.rect(212, 100, 364, 106, red)
    c.line(212, 100, 364, 100, lit)
    c.line(212, 106, 364, 106, shade)
    for x in range(190, 387):  # the long top beam lifts at both ends
        lift = int(13 * (abs(x - 288) / 98) ** 2.6)
        c.line(x, 78 - lift, x, 87 - lift, red)
        c.line(x, 74 - lift, x, 78 - lift, "33305a")
        c.dot(x, 73 - lift, "7070a0")
        c.dot(x, 79 - lift, lit)
        c.dot(x, 88 - lift, shade)
    c.rect(281, 88, 295, 100, shade)
    c.rect(283, 88, 293, 99, "3c3a62")
    for x in range(233, 344):
        y = 108 + round(11 * math.sin(math.pi * (x - 233) / 110))
        c.line(x, y, x, y + 4, "b9a888" if x % 6 < 3 else "85786c")
        c.dot(x, y + 5, "2a2140")
    for x in (252, 276, 300, 324):
        y = 114 + round(11 * math.sin(math.pi * (x - 233) / 110))
        s = c.wave(x / 60, 1.2)
        for k in range(3):
            a = x + (k % 2) * 3 + (s if k else 0)
            c.rect(a, y + k * 5, a + 4, y + 5 + k * 5, "c3cbe0" if k % 2 == 0 else "95a0c0")


def cloud_sea(c):
    """Rows of round clouds, each rolling in place."""
    for row, (y, r, colors) in enumerate((
        (138, 12, ("4a5788", "36406e")),
        (150, 15, ("3f4a7a", "2d3560")),
        (165, 19, ("333c69", "252b52")),
    )):
        dice = Random(50 + row)
        x = -20
        puffs = []
        while x < W + 20:
            puffs.append((x, y + dice.randrange(-3, 4), r + dice.randrange(-4, 4), dice.random()))
            x += dice.randrange(r - 4, r + 6)
        for color, dx, dy in ((colors[0], 0, 0), (colors[1], 2, 4)):
            mask = YY >= y + 6 + dy
            for px, py, pr, phase in puffs:
                sx, sy = px + dx + c.wave(phase, 2.2), py + dy + c.wave(phase + 0.25, 1.4)
                mask = mask | ((XX - sx) ** 2 + ((YY - sy) / 0.72) ** 2 <= pr * pr)
            c.fill(mask & (YY < FLOOR), color)


def ground(c):
    ramp = ["45455f", "4b4b66", "41415a", "50506c", "484862"]
    c.slabs(ramp, "2a2942", "62627f", 33, vanish=40, across=11, first=8)
    # Rings cut into the floor, filled with worn gold.
    away = np.sqrt(((XX - 288) / 1.0) ** 2 + ((YY - 246) / 0.3) ** 2)
    floor = YY > FLOOR + 3
    for r, wide, color in ((236, 5, "7d6f62"), (222, 2.4, "665c60"), (120, 3.4, "7d6f62")):
        c.fill((np.abs(away - r) < wide) & floor, color)
        c.fill((np.abs(away - r - wide) < 1.5) & floor, "2f2d46")
    for k in range(24):
        a = 2 * math.pi * k / 24
        x0, y0 = 288 + 229 * math.cos(a), 246 + 229 * 0.3 * math.sin(a)
        if y0 > FLOOR + 6:
            c.poly([(x0 - 5, y0), (x0, y0 - 2), (x0 + 5, y0), (x0, y0 + 2)], "8f7f6a")
    dice = Random(6)
    for _ in range(80):  # wet stone catching the light
        x, y = dice.randrange(W), dice.randrange(FLOOR + 10, H)
        c.line(x, y, x + dice.randrange(4, 18), y, dice.choice(["5a5c7c", "3b3b55", "666a8c"]))
    c.rect(0, FLOOR, W, FLOOR + 2, "5e5f80")
    c.line(0, FLOOR, W, FLOOR, "8488a8")
    c.line(0, FLOOR + 3, W, FLOOR + 3, "232239")


def brazier(c, x):
    """A stone lantern with a cold blue flame."""
    c.rect(x - 9, FLOOR - 6, x + 9, FLOOR + 4, "3a3958")
    c.line(x - 9, FLOOR - 6, x + 9, FLOOR - 6, "7070a0")
    c.rect(x - 4, FLOOR - 26, x + 4, FLOOR - 6, "2e2d4a")
    c.line(x - 4, FLOOR - 26, x - 4, FLOOR - 6, "5a5a7c")
    c.poly([(x - 10, FLOOR - 32), (x + 10, FLOOR - 32), (x + 5, FLOOR - 25), (x - 5, FLOOR - 25)], "484868")
    c.line(x - 10, FLOOR - 32, x + 10, FLOOR - 32, "8488a8")
    s = c.wave(x / 90, 2)
    c.poly([(x - 6, FLOOR - 33), (x + 6, FLOOR - 33), (x + 4, FLOOR - 40), (x + s, FLOOR - 48), (x - 5, FLOOR - 39)], "4f86c8")
    c.poly([(x - 3, FLOOR - 33), (x + 3, FLOOR - 33), (x + s // 2, FLOOR - 42)], "a8dcf0")


def draw(c):
    sky(c)
    island(c, 118, 74, 76, 34, 61)
    shrine(c, 118, 72, 44, 1)
    island(c, 454, 60, 90, 42, 62, 1)
    shrine(c, 454, 58, 48, 2)
    c.tint((YY < 130) & (XX < 200), "262a52", 0.22)
    c.tint((YY < 130) & (XX > 390), "262a52", 0.22)
    cloud_sea(c)
    island(c, 36, 120, 116, 56, 63)
    shrine(c, 38, 118, 74, 2)
    island(c, 540, 128, 124, 50, 64, 1)
    shrine(c, 540, 126, 80, 2)
    c.tint(YY < FLOOR, "14142c", 0.16)
    for i in range(7):  # steps up to the gate
        c.rect(232 - i * 3, 150 + i * 4, 347 + i * 3, 153 + i * 4, blend("3a3958", "484868", i / 6))
        c.line(232 - i * 3, 150 + i * 4, 347 + i * 3, 150 + i * 4, "686890")
    gate(c)
    ground(c)
    for x in (92, 178, 398, 484):
        brazier(c, x)
        c.glow(x, FLOOR - 38, 34, "7ab8f0", 0.035, above=FLOOR)
        c.glow(x, FLOOR + 9, 58, "7ab8f0", 0.035, squash=0.2)
    c.glow(288, 226, 210, "a8b8dc", 0.025, squash=0.2)
