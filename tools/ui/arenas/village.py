"""Duskveil Village: houses on moonlit cliffs, a waterfall and bamboo."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, noise

NOTE = "Duskveil Village: cliffs, rooftops, bamboo and moonlight."
SEED, FRAMES, MS = 8, 4, 200
# Bamboo leaves, falling slowly.
DRIFT = {"count": 14, "colors": ["8fb87a", "5f9070", "c2d694"], "size": 2, "fall": 13, "side": -9, "sway": 10}

SKY = ["081420", "0a1a28", "0d2231", "112c3b", "173847", "1f4754", "2b5a62", "3a6e70"]
PAPER = ["7a4a2c", "b06a32", "dd9a48", "f2c878"]


def ridge(seed, base, tall, cell):
    """Skyline of tall rounded peaks, as one height per column."""
    a = noise(seed, cell, 900)[0]
    b = noise(seed + 1, cell / 3, 900)[0]
    return base - tall * np.clip((a - 0.28) * 1.9, 0, 1) ** 0.8 - 6 * b


def cliff(c, mask, ramp, seed, sun=1):
    """Rock in upright blocks, lit from the moon's side."""
    upright = noise(seed, 13, 60, 2)
    lit = np.roll(upright, 3 * sun, axis=1) - upright
    ledge = noise(seed + 5, 40, 9)
    c.bands(mask, 0.42 + lit * 1.7 + (ledge - 0.5) * 0.55, ramp)


def house(c, x, y, w, tall, tiers=1):
    """Standing on y. Each floor is a little smaller than the one below."""
    for i in range(tiers):
        a, b = x - w // 2 + i * 5, x + w // 2 - i * 5
        c.rect(a, y - tall, b, y, "2a2f3c")
        c.rect(a, y - tall, a + 1, y, "3f4757")
        c.rect(b - 1, y - tall, b, y, "1b1f2b")
        n = max(2, (b - a) // 11)
        c.windows(a + 5, y - tall + 6, b - a - 9, tall - 10, n, 2, PAPER, "171b26")
        c.roof(x, y - tall - 9, b - a + 20, 10, "5f8a86", "20424c", "16303a", "4b7478", "0b141d")
        y -= tall + 8


def bamboo(c, x, lean, thick, seed, ramp):
    dice = Random(seed)
    y, top = FLOOR + 4, dice.randrange(-20, 8)
    while y > top:
        long = dice.randrange(17, 25)
        def at(yy):
            t = (FLOOR - yy) / FLOOR
            return x + lean * t * t
        a, b = at(y), at(y - long)
        for k in range(thick):
            c.line(a + k, y, b + k, y - long, ramp[2] if k == 0 else ramp[1] if k < thick - 1 else ramp[0])
        c.line(b - 1, y - long, b + thick, y - long, ramp[3])
        c.line(b, y - long + 1, b + thick - 1, y - long + 1, ramp[0])
        if y < 140:
            for _ in range(3):
                side = dice.choice((-1, 1))
                sx, sy = b + thick / 2, y - long
                for n in range(dice.randrange(2, 5)):
                    lx, ly = sx + side * (4 + n * 5), sy - 4 + n * 3
                    c.poly([(lx, ly), (lx + side * 5, ly + 1), (lx + side * 11, ly + 6), (lx + side * 4, ly + 4)], dice.choice(ramp[1:]))
        y -= long


def waterfall(c, x0, x1, y0, y1):
    dice = Random(12)
    for x in range(x0, x1 + 1):
        edge = min(x - x0, x1 - x) / ((x1 - x0) / 2)
        long, start = dice.randrange(9, 20), dice.random()
        base = "2f6370" if edge < 0.3 else "437f8a"
        c.line(x, y0 + (dice.randrange(3) if edge < 0.3 else 0), x, y1, base)
        for k in range(-1, (y1 - y0) // long + 2):
            y = y0 + (k + start + c.phase) * long  # each streak drops one place, then repeats
            a, b = max(y0, int(y)), min(y1, int(y + long * 0.45))
            if a <= b:
                c.line(x, a, x, b, "8fc6c4" if (x * 7) % 5 < 2 and edge > 0.25 else "659fa5")


def spray(c, x, y):
    """Foam that boils where the water lands."""
    dice = Random(6)
    for i in range(34):
        off = dice.uniform(-1, 1)
        r = dice.uniform(2, 6) * (1.2 - abs(off))
        c.disc(x + off * 34, y - r * 0.6 + c.wave(dice.random(), 1.6), max(1, r), "437f8a" if i < 12 else "659fa5" if i < 26 else "8fc6c4", 0.7)


def mist(c, y, tall, seed, color):
    m = noise(seed, 90, 10, 2)
    c.fill((np.abs(YY - y) < tall * (m * 1.7 - 0.35)), color)


def ground(c):
    ramp = ["3d5558", "415a5c", "3a5155", "46605f", "3f5759"]
    edges = c.slabs(ramp, "24383f", "557370", 21, vanish=50, across=9, first=8)
    dice = Random(4)
    for y in edges[1:-1]:  # moss between the stones
        for _ in range(9):
            x = dice.randrange(W)
            long = dice.randrange(5, 26)
            c.line(x, y, x + long, y, "4f7a55")
            c.line(x + 2, y - 1, x + long - 3, y - 1, "3f6a4e")
            if dice.random() < 0.5:
                c.line(x + long // 2, y - 3, x + long // 2, y, "6b9560")
    for _ in range(90):  # chips and wear
        x, y = dice.randrange(W), dice.randrange(FLOOR + 8, H)
        c.line(x, y, x + dice.randrange(2, 9), y, dice.choice(["34494f", "4d6a69"]))
    # The edge of the terrace, with a low rail of rope and stakes.
    c.rect(0, FLOOR, W, FLOOR + 2, "5f807a")
    c.line(0, FLOOR, W, FLOOR, "87a896")
    c.line(0, FLOOR + 3, W, FLOOR + 3, "1d2f37")


def rail(c):
    for x in range(58, W - 50, 46):
        c.rect(x, 162, x + 3, FLOOR, "3b3f3c")
        c.line(x, 162, x, FLOOR, "66706a")
        c.line(x, 161, x + 3, 161, "87a896")
        for k in range(47):
            y = 166 + round(4 * math.sin(math.pi * k / 46))
            c.dot(x + 2 + k, y, "8a8a6c" if k % 4 < 2 else "555a4e")


def stone_lantern(c, x):
    c.rect(x - 8, FLOOR - 4, x + 8, FLOOR + 3, "4a6260")
    c.rect(x - 3, FLOOR - 20, x + 3, FLOOR - 4, "3f5557")
    c.rect(x - 7, FLOOR - 32, x + 7, FLOOR - 20, "4a6260")
    c.rect(x - 4, FLOOR - 30, x + 4, FLOOR - 22, "e8ad58")
    c.rect(x - 1, FLOOR - 30, x + 1, FLOOR - 22, "f8dc9a")
    c.poly([(x - 12, FLOOR - 32), (x - 5, FLOOR - 40), (x + 5, FLOOR - 40), (x + 12, FLOOR - 32)], "36494d")
    c.line(x - 12, FLOOR - 32, x + 12, FLOOR - 32, "7f9f92")
    c.rect(x - 2, FLOOR - 44, x + 2, FLOOR - 40, "4a6260")


def draw(c):
    c.bands(YY < FLOOR, YY / 165, SKY)
    for _ in range(90):
        c.dot(c.rng.randrange(W), int(100 * c.rng.random() ** 1.3), c.rng.choice(["2d5560", "5b8a8c", "a0c4b8"]))
    c.glow(188, 64, 92, "a8d8c0", 0.03, above=FLOOR)
    c.disc(188, 64, 34, "c4d8b0")
    c.disc(187, 63, 32, "e4eecb")
    for x, y, r in ((176, 52, 7), (199, 70, 9), (182, 80, 4), (202, 48, 3), (170, 70, 3)):
        c.disc(x, y, r, "d6e2be")

    # Peaks, each row nearer and darker, with mist in between.
    for seed, base, tall, cell, color, rim in (
        (41, 150, 96, 70, "28545e", "346671"),
        (52, 160, 84, 88, "1d434e", "28545f"),
    ):
        sky = ridge(seed, base, tall, cell)[None, :]
        c.fill((YY >= sky) & (YY < FLOOR), color)
        c.fill((YY >= sky) & (YY < sky + 2), rim)
    mist(c, 128, 13, 61, "35646b")
    c.tint((YY > 134) & (YY < FLOOR), "3a6e70", 0.25)

    # The town in the valley.
    for x, y, w, tiers in ((224, 150, 34, 2), (262, 156, 30, 1), (318, 152, 40, 3), (292, 160, 36, 1), (236, 164, 40, 1), (200, 160, 32, 1)):
        house(c, x, y, w, 15, tiers)
    c.tint((XX > 160) & (XX < 372) & (YY < FLOOR) & (YY > 60), "1f4754", 0.3)
    mist(c, 172, 12, 71, "2b5a62")

    # Cliffs left and right, and the waterfall between two rock faces.
    ramp = ["132a33", "1a3640", "21434c", "2a525a", "386669"]
    jag = noise(81, 9, 900)[0] * 9
    left = 164 - np.abs(noise(82, 400, 16)[:, :1] * 26) - np.clip((90 - YY[:, :1]) * 0.35, 0, 40)
    cliff(c, (XX < left) & (YY > 26 + jag), ramp, 83, 1)
    right = 372 + noise(84, 400, 14)[:, :1] * 24 + np.clip((60 - YY[:, :1]) * 0.6, 0, 60)
    cliff(c, (XX > right) & (YY > 16 + jag), ramp, 87, -1)
    c.fill((XX >= 408) & (XX <= 438) & (YY > 30) & (YY < FLOOR), "132a33")
    waterfall(c, 412, 434, 34, FLOOR)
    for x, y, r in ((406, 34, 7), (441, 32, 8), (412, 29, 4), (434, 28, 4)):
        c.disc(x, y, r, "21434c", 0.7)
        c.disc(x - 1, y - 2, r - 2, "386669", 0.6)
    spray(c, 423, 176)
    c.tint((np.abs(XX - 423) < 40) & (YY > 30) & (YY < FLOOR), "132a33", 0.22)

    # Houses on ledges, with stairs and a rope bridge.
    for x, y, w, tiers in ((112, 88, 50, 1), (44, 74, 62, 2), (128, 138, 48, 1), (62, 146, 74, 1), (484, 78, 60, 2), (548, 104, 56, 1), (478, 144, 58, 1), (546, 160, 50, 1)):
        c.rect(x - w // 2 - 8, y, x + w // 2 + 8, y + 3, "3a5a5c")
        c.line(x - w // 2 - 8, y, x + w // 2 + 8, y, "6f9488")
        for k in range(x - w // 2 - 4, x + w // 2 + 8, 14):
            c.line(k, y + 4, k + 4, y + 12, "122630")
        house(c, x, y, w, 20, tiers)
    for x0, x1, y0, y1 in ((144, 404, 92, 96),):
        for x in range(x0, x1):
            t = (x - x0) / (x1 - x0)
            y = y0 + (y1 - y0) * t + 22 * math.sin(math.pi * t)
            c.dot(x, y, "6b7a68")
            c.dot(x, y + 1, "3b4a45")
            c.dot(x, y - 9, "4b5c55")
            if x % 7 == 0:
                c.line(x, y - 9, x, y, "4b5c55")
        for k in range(1, 7):
            t = k / 7
            c.lantern(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + 22 * math.sin(math.pi * t) + 3, ramp=("b4522e", "e08a3e", "f6cc78", "9a4026"), dark="101c24")
    c.tint(YY < FLOOR, "0d2231", 0.12)

    ground(c)
    rail(c)
    dark, mid = ["142a24", "21443a", "2f5c49", "4b7f5e"], ["1a3a30", "2b5a45", "3f7a58", "6aa274"]
    for i, (x, lean, thick) in enumerate(((66, 22, 3), (40, 30, 4), (508, -20, 3), (538, -30, 4))):
        bamboo(c, x, lean, thick, 200 + i, dark)
    for i, (x, lean, thick) in enumerate(((8, 26, 6), (24, 10, 5), (52, 14, 5), (522, -12, 5), (556, -18, 6), (568, -30, 5))):
        bamboo(c, x, lean, thick, 300 + i, mid)
    for x in (100, 476):
        stone_lantern(c, x)
        c.glow(x, FLOOR - 26, 40, "f0b060", 0.035, above=FLOOR)
        c.glow(x, FLOOR + 9, 70, "f0b060", 0.035, squash=0.2)
    c.glow(230, 250, 230, "a8d8c0", 0.018, squash=0.26)
