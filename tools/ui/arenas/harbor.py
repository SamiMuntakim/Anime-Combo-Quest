"""Redwake Harbor: a pier at night between a red-sailed ship and the warehouses."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, blend, noise

NOTE = "Redwake Harbor: a night pier with ships and lanterns."
SEED, FRAMES, MS = 5, 4, 260
DRIFT = None

SKY = ["070c1e", "0a1128", "0e1833", "13213f", "1a2d4d", "24405d", "33566c"]
SEA = ["0c1a30", "10233b", "152e47", "1c3b54"]
HORIZON = 128


def sail(c, x0, x1, y0, y1, belly=6):
    """A square sail full of wind, darker towards one side."""
    for y in range(y0, y1 + 1):
        t = (y - y0) / (y1 - y0)
        push = int(belly * math.sin(math.pi * (0.15 + 0.75 * t)))
        a, b = x0 - push // 3, x1 + push
        c.line(a, y, b, y, "571a2c")
        c.line(a, y, a + (b - a) // 5, y, "3f1326")
        c.line(b - (b - a) // 4, y, b, y, "6d2232")
        if t > 0.86:
            c.line(a, y, b, y, "3f1326")
    for k in range(1, 4):
        x = x0 + (x1 - x0) * k // 4
        c.line(x, y0 + 1, x + belly // 2, y1 - 3, "4a1628")
    c.line(x0 - 3, y0 - 1, x1 + 3, y0 - 1, "2a1824", 2)


def big_ship(c):
    hull = [(-4, 96), (24, 98), (30, 116), (150, 120), (196, 108), (206, 110), (190, 150), (176, 176), (-4, 176)]
    # Masts first, then the sails on them, then the hull.
    for x, top in ((26, 26), (84, 2), (146, 18)):
        c.rect(x, top, x + 3, 120, "2a1a26")
        c.line(x, top, x, 120, "4a2c34")
    for x, top, rows in ((84, 2, ((62, 108, 24, 54), (54, 116, 60, 100))), (146, 18, ((130, 164, 34, 60), (124, 172, 66, 100)))):
        for x0, x1, y0, y1 in rows:
            sail(c, x0, x1, y0, y1)
    c.poly([(28, 40), (28, 88), (4, 92)], "571a2c")
    c.poly([(28, 40), (28, 60), (18, 66)], "3f1326")
    for a, b in (((84, 4), (26, 96)), ((86, 4), (146, 60)), ((148, 20), (204, 108)), ((146, 20), (100, 118)), ((26, 28), (-4, 70))):
        c.line(*a, *b, "1b1420")
    # Rope ladders.
    for x in (92, 154):
        for k in range(9):
            c.line(x + k, 84 + k * 4, x + 14, 84 + k * 4, "1b1420")
        c.line(x, 82, x + 9, 119, "1b1420")
        c.line(x + 14, 82, x + 14, 119, "1b1420")
    # Pennants without any mark on them.
    for x, y in ((86, 2), (148, 18), (28, 26)):
        w = c.wave(x / 50, 1.4)
        c.poly([(x, y), (x + 20, y + 3 + w), (x, y + 7)], "8c2434")
        c.line(x, y, x + 14, y + 2 + w, "b03a40")

    side = c.shape(hull)
    c.bands(side, (YY - 96) / 84 + noise(3, 50, 3) * 0.25 - 0.1, ["4a2a30", "3f232c", "341d28", "291824", "1f1420"])
    for y in range(124, 176, 6):
        array = side & (YY == y)
        c.fill(array, "241622")
    # Two trims of worn gold, and the gun deck.
    for (x0, y0), (x1, y1) in (((-4, 118), (148, 122)), ((148, 122), (200, 111))):
        c.line(x0, y0, x1, y1, "8a5a34", 2)
        c.line(x0, y0 + 14, x1 - (4 if x1 > 180 else 0), y1 + 14, "5e3a30")
    for x in range(44, 176, 22):
        y = 138 - (max(0, x - 150) // 5)
        c.rect(x - 1, y - 1, x + 8, y + 8, "1a1018")
        c.rect(x, y, x + 7, y + 7, "6e2a22")
        c.rect(x + 2, y + 2, x + 6, y + 6, "c4602c")
        c.rect(x, y - 5, x + 7, y - 3, "5a2a2c")
    # The stern castle, with the captain's windows.
    c.rect(-4, 74, 28, 100, "341d28")
    c.windows(0, 80, 24, 14, 4, 2, ["9c4a26", "cf7230", "eba048", "f6c877"], "1a1018")
    c.rect(-4, 70, 32, 74, "5e3a30")
    c.line(-4, 70, 32, 70, "a06a3c")
    for x in range(-2, 32, 6):
        c.rect(x, 64, x + 1, 70, "4a2c34")
    c.line(-4, 63, 32, 63, "8a5a34")
    for x in range(36, 196, 7):
        y = 114 - (max(0, x - 150) // 5)
        c.rect(x, y, x + 1, y + 6, "4a2c34")
    c.line(32, 113, 150, 115, "8a5a34")
    c.line(150, 115, 198, 104, "8a5a34")
    c.line(196, 108, 236, 88, "2a1a26", 3)  # bowsprit
    c.line(196, 107, 236, 87, "5e3a30")
    c.line(236, 87, 150, 60, "1b1420")


def junk(c):
    """A smaller ribbed-sail boat behind, near the moon."""
    c.poly([(382, 128), (462, 126), (472, 118), (462, 146), (394, 146)], "1f1a2c")
    c.line(382, 128, 462, 126, "5e3a30")
    for x, top, w in ((408, 58, 30), (440, 74, 24)):
        c.line(x, top - 6, x, 128, "1b1420", 2)
        for k in range(6):
            y0 = top + k * 9
            lean = 16 - k * 2
            points = [(x - w // 3 - k, y0), (x + w - lean + k, y0 - 6 + k), (x + w - lean + 2 + k, y0 + 2 + k), (x - w // 3 - k - 1, y0 + 8)]
            c.poly(points, "47192e" if k % 2 else "521d32")
            c.line(*points[0], *points[1], "2b1226")
    c.lantern(468, 108)


def quay(c):
    """Warehouses on the right."""
    c.rect(470, 88, W, 178, "2a2032")
    c.bands((XX >= 484) & (YY >= 96) & (YY < 172), noise(8, 26, 4), ["2c2133", "332638", "3a2b3d"])
    for x in range(484, W, 9):
        c.line(x, 96, x, 171, "221a2b")
    for y, w in ((36, 96), (84, 150)):
        c.roof(546, y, w + 30, 16, "a0583a", "283046", "1c2338", "46506a")
    c.rect(504, 56, W, 84, "2f2436")
    c.windows(512, 60, 64, 16, 7, 2, ["8a3f28", "c0642e", "e39243", "f3c173"], "1a1220")
    c.windows(498, 114, 34, 28, 4, 3, ["8a3f28", "c0642e", "e39243", "f3c173"], "1a1220")
    # The big door, half open.
    c.rect(544, 112, W, 176, "1a1220")
    c.rect(548, 116, W, 176, "6b3226")
    c.rect(556, 122, W, 176, "a5522c")
    c.rect(564, 128, W, 176, "cf7c38")
    c.rect(544, 112, 554, 176, "3e2c3a")
    c.line(544, 144, 554, 116, "2a1d2b")
    for x in (484, 538):
        c.rect(x, 100, x + 4, 176, "4a3441")
        c.line(x, 100, x, 176, "6d4a4c")
    # A cargo crane reaching over the water.
    c.line(480, 100, 480, 40, "352838", 4)
    c.line(479, 100, 479, 40, "57404c")
    c.line(480, 44, 432, 30, "352838", 3)
    c.line(480, 43, 432, 29, "57404c")
    c.line(480, 66, 452, 36, "352838", 2)
    c.line(434, 31, 434, 62, "1b1420")
    c.rect(428, 62, 441, 73, "4a3034")
    c.line(428, 62, 441, 62, "7a4c3c")
    c.line(428, 67, 441, 67, "33222b")


def sea(c):
    c.bands(YY >= HORIZON, (YY - HORIZON) / 52 * 0.7 + 0.1 + (noise(21, 60, 3) - 0.5) * 0.5, SEA)
    dice = Random(77)
    lights = [  # x, width, colours: what shines on the water
        (372, 15, ["e8d9a8", "b8b796", "7d9290", "4a6e80"], 170),
        (14, 14, ["d98a42", "a05f3a", "5b4348"], 40),
        (96, 60, ["8a4a34", "5b3c44"], 60),
        (262, 4, ["f0b860", "a8764a"], 16),
        (468, 7, ["ffa04a", "a8603a", "5b4348"], 34),
        (536, 40, ["d98a42", "a05f3a", "5b4348"], 60),
    ]
    for _ in range(330):  # quiet ripples
        y = HORIZON + 1 + int(47 * dice.random() ** 0.8)
        near = (y - HORIZON) / 48
        x, long, phase = dice.randrange(-10, W), 3 + int(near * dice.uniform(4, 16)), dice.random()
        x += c.wave(phase, 1 + near * 2.2)
        c.line(x, y, x + long, y, dice.choice(["1f4058", "264b62", "0b1729"]))
    for cx, wide, ramp, count in lights:
        for _ in range(count):
            t = dice.random()
            y = HORIZON + 1 + int(47 * t)
            spread = wide * (0.5 + 0.9 * t)
            off = dice.uniform(-1, 1)
            x = cx + off * spread + c.wave(dice.random(), 1 + t * 2)
            long = 2 + int(dice.random() * (3 + 7 * t))
            shade = min(len(ramp) - 1, int((abs(off) * 0.8 + dice.random() * 0.5) * len(ramp)))
            c.line(x - long // 2, y, x + long // 2, y, ramp[shade])


def pier(c):
    """Planks running to a vanishing point, wet with lantern light."""
    vanish, count = 92, 15
    ramp = ["3c3345", "43394b", "4a3f50", "413647", "4d4152"]
    dice = Random(9)
    tones = [dice.choice(ramp) for _ in range(90)]
    for y in range(FLOOR, H):
        scale = (y - vanish) / (H - vanish)
        step = W / count * scale * 1.18
        first = int(-288 / step) - 1
        for k in range(first, -first + 1):
            a, b = 288 + k * step, 288 + (k + 1) * step
            if b < 0 or a > W:
                continue
            tone = tones[(k * 7) % 90]
            c.line(a, y, b, y, tone)
            c.dot(round(a), y, "251d30")
            if step > 24:
                c.dot(round(a) + 1, y, blend(tone, "8a7f90", 0.22))
    # Plank ends and nails, at a different depth on each plank.
    for k in range(-28, 29):
        depth = dice.uniform(0.05, 0.5)
        while depth < 1.02:
            y = int(FLOOR + (H - FLOOR) * depth)
            step = W / count * (y - vanish) / (H - vanish) * 1.18
            a = 288 + k * step
            if -step < a < W:
                c.line(a, y, a + step, y, "251d30")
                c.line(a + 1, y + 1, a + step - 1, y + 1, "5d5060")
                for dx in (0.22, 0.78):
                    c.dot(a + step * dx, y + 3, "2b2236")
                    c.dot(a + step * dx, y - 3, "2b2236")
            depth *= dice.uniform(1.7, 2.4)
    for _ in range(170):  # grain, along the planks
        y = dice.randrange(FLOOR + 6, H)
        x = dice.randrange(0, W)
        lean = (x - 288) / (y - vanish)
        long = 4 + (y - FLOOR) // 9
        c.line(x, y, x + lean * long, y + long, dice.choice(["392f41", "524657"]))
    c.rect(0, FLOOR, W, FLOOR + 1, "625060")
    c.line(0, FLOOR, W, FLOOR, "8a6a62")
    c.rect(0, FLOOR + 2, W, FLOOR + 3, "2b2236")


def fence(c):
    """Mooring posts with a rope between them; a lantern on every other one."""
    posts = list(range(24, W, 88))
    for x0, x1 in zip([-64] + posts, posts + [W + 24]):
        for x in range(x0, x1 + 1):
            t = (x - x0) / (x1 - x0)
            y = 160 + round(9 * math.sin(math.pi * t))
            c.dot(x, y, "a08466" if x % 4 < 2 else "6e5850")
            c.dot(x, y + 1, "3a2c34")
    for i, x in enumerate(posts):
        c.rect(x - 4, 154, x + 4, FLOOR + 1, "3a2b36")
        c.rect(x - 4, 154, x - 3, FLOOR + 1, "6b4e4c")
        c.rect(x + 3, 154, x + 4, FLOOR + 1, "261c2a")
        c.rect(x - 5, 151, x + 5, 154, "55404a")
        c.line(x - 5, 151, x + 5, 151, "8a6a62")
        for y in (159, 161, 163):
            c.line(x - 5, y, x + 5, y, "8a7058")
        if i % 2 == 0:
            c.rect(x - 1, 108, x + 1, 152, "2c202c")
            c.line(x - 1, 108, x - 1, 152, "57404c")
            c.line(x, 109, x + 12, 109, "2c202c", 2)
            c.lantern(x + 12, 113, True, 3)


def cargo(c):
    for x, y, s in ((0, 156, 24), (18, 162, 20), (4, 138, 18), (540, 160, 22), (558, 152, 28)):
        c.rect(x, y, x + s, y + s, "5a3c38")
        c.rect(x, y, x + s, y + 1, "8f6048")
        c.rect(x + s - 1, y, x + s, y + s, "3a2830")
        c.line(x + 2, y + s - 2, x + s - 3, y + 3, "432d32", 2)
        for k in (0.33, 0.66):
            c.line(x, y + int(s * k), x + s, y + int(s * k), "432d32")
    for x, y in ((512, 162), (526, 164)):
        c.poly([(x - 1, y), (x + 13, y), (x + 15, y + 10), (x + 13, y + 20), (x - 1, y + 20), (x - 3, y + 10)], "5a3a34")
        c.line(x + 1, y, x, y + 20, "8a5a42")
        for k in (4, 15):
            c.line(x - 2, y + k, x + 14, y + k, "2c2430")
        c.line(x - 1, y, x + 13, y, "9a6a4c")


def draw(c):
    c.bands(YY < HORIZON, YY / HORIZON, SKY)
    for _ in range(80):
        x, y = c.rng.randrange(W), int(110 * c.rng.random() ** 1.4)
        c.dot(x, y, c.rng.choice(["3a5275", "5b7897", "98b0c0"]))
    # A big low moon, with thin clouds in front.
    c.glow(372, 88, 62, "9ab8c8", 0.035, above=HORIZON)
    c.disc(372, 88, 21, "cdbf94")
    c.disc(371, 87, 19, "ecdcae")
    for x, y, r in ((364, 80, 4), (378, 92, 5), (367, 96, 2), (380, 78, 2)):
        c.disc(x, y, r, "d8c89c")
    cloud = noise(14, 130, 7, 2) - np.abs(YY - 84) / 260
    c.fill((cloud > 0.57) & (YY < 124), "20385a")
    c.fill((cloud > 0.62) & (YY < 124), "2a4767")

    # The far shore: hills, a town, and a lighthouse.
    hills = 116 - 9 * noise(31, 70, 400)[0] - 7 * noise(32, 24, 400)[0]
    c.fill((YY >= hills[None, :] + 4) & (YY < HORIZON), "1c3450")
    near = 124 - 14 * noise(33, 90, 400)[0]
    c.fill((YY >= near[None, :]) & (YY < HORIZON + 1), "142740")
    for _ in range(70):
        x = c.rng.randrange(200, 480)
        c.dot(x, HORIZON - c.rng.randrange(1, 6), c.rng.choice(["c9853e", "8a5c40", "f0b860"]))
    c.poly([(250, 128), (256, 118), (270, 118), (276, 128)], "101f35")
    c.poly([(259, 118), (261, 88), (266, 88), (268, 118)], "4a5a70")
    c.poly([(264, 118), (264, 88), (266, 88), (268, 118)], "33445c")
    c.rect(260, 100, 267, 104, "6b3442")
    c.rect(259, 86, 268, 88, "1a2a40")
    c.rect(261, 80, 266, 85, "f6cf80")
    c.rect(260, 77, 267, 79, "1a2a40")
    c.glow(263, 83, 26, "f0b860", 0.05)

    sea(c)
    junk(c)
    quay(c)
    big_ship(c)
    pier(c)
    c.tint(YY < FLOOR, "0a1024", 0.1)
    fence(c)
    cargo(c)
    for x in range(24, W, 176):  # lantern light, in the air and on the planks
        c.glow(x + 12, 119, 44, "ff9a40", 0.035, above=FLOOR)
        c.glow(x + 12, 190, 92, "ff9a50", 0.04, squash=0.22)
    c.glow(560, 182, 80, "ff9a50", 0.04, squash=0.25)
