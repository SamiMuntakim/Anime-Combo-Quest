"""Cursebound Academy: a school yard on a wooded hill, high above a big city at dusk."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, noise

NOTE = "Cursebound Academy: a school on a hill, a plain wooden gate and the city at dusk."
SEED, FRAMES, MS = 15, 4, 260
# Specks of ink, going up instead of down.
DRIFT = {"count": 16, "colors": ["2a1a44", "5b3f86", "7fc4bd"], "size": 2, "fall": -11, "side": 5, "sway": 9}

SKY = ["17133a", "1f1a49", "2b2259", "3a2c69", "4d3776", "654580", "805687", "9a6b8d"]
WARM = ["6d4a3c", "a86f45", "dba25a", "f3d38c"]
COOL = ["274a5e", "3a7480", "62a9a2", "a6dccb"]


def city(c):
    """Three rows of towers, the nearest darkest, with small lit windows."""
    for seed, base, tall, wide, color, lit in (
        (3, FLOOR, 44, 15, "6b4b80", ["8a6592"]),
        (4, FLOOR, 33, 19, "4a3a70", ["9d7a86", "6f8f9c"]),
        (5, FLOOR, 21, 24, "30295a", ["d3a26c", "7fb7ae", "a5795f"]),
    ):
        dice = Random(seed)
        x = 170
        while x < 450:
            w = dice.randrange(wide // 2, wide)
            middle = 1 - abs(x - 312) / 190
            h = int(tall * (0.45 + 0.75 * middle * dice.random() + 0.2 * dice.random()))
            c.rect(x, base - h, x + w - 2, FLOOR, color)
            if dice.random() < 0.3:
                c.line(x + w // 2, base - h - 6, x + w // 2, base - h, color)
            for wy in range(base - h + 3, FLOOR - 2, 4):
                for wx in range(x + 2, x + w - 3, 3):
                    if dice.random() < 0.34:
                        # A few go out and on again.
                        on = dice.random() > 0.05 or int(c.phase * 4) % 2 == 0
                        c.dot(wx, wy, dice.choice(lit) if on else color)
            x += w


def cedar(c, x, foot, tall, ramp):
    """A tall tree in tiers, lit from the city side."""
    c.rect(x - 1, foot - 8, x + 1, foot, ramp[0])
    tiers = max(4, tall // 11)
    for k in range(tiers):
        t = k / tiers
        y = foot - 6 - (tall - 6) * t
        half = (1 - t) * tall * 0.2 + 3
        high = tall / tiers + 5
        c.poly([(x - half, y), (x + half, y), (x + 1, y - high), (x - 1, y - high)], ramp[1])
        c.poly([(x - half, y), (x - half * 0.2, y - 1), (x - 1, y - high)], ramp[0])
        c.line(x + half * 0.25, y - 2, x + half, y, ramp[2])
        c.dot(x + half * 0.5, y - high * 0.45, ramp[2])


def hill(c, points, color, edge):
    xs = [p[0] for p in points]
    ys = [p[1] for p in points]
    top = np.interp(np.arange(W), xs, ys)[None, :] + noise(91, 7, 900)[0] * 4
    c.fill((YY >= top) & (YY < FLOOR), color)
    c.fill((YY >= top) & (YY < top + 1.5), edge)


def windows(c, x, y, cols, rows, dx, dy, ramp, dark, dice, late=0.6):
    """School windows with a cross in them; a few classes are still going."""
    for j in range(rows):
        for i in range(cols):
            a, b = x + i * dx, y + j * dy
            on = dice.random() < late
            color = dice.choice(ramp[1:]) if on else dark
            c.rect(a - 1, b - 1, a + dx - 5, b + dy - 8, "1b1738")
            c.rect(a, b, a + dx - 6, b + dy - 9, color)
            c.line(a + (dx - 6) // 2, b, a + (dx - 6) // 2, b + dy - 9, "2c2450")
            c.line(a, b + 3, a + dx - 6, b + 3, "2c2450" if not on else ramp[0])
            c.line(a - 1, b + dy - 7, a + dx - 5, b + dy - 7, "6d5c8c")


def school(c):
    """The main building with its clock tower, on the left."""
    dice = Random(31)
    wall, lit, dark = "443a66", "5a4d7c", "332b54"
    c.rect(0, 66, 172, FLOOR, wall)
    c.rect(168, 66, 172, FLOOR, lit)
    for y in (100, 134):
        c.rect(0, y, 172, y + 2, dark)
        c.line(0, y - 1, 172, y - 1, "6d5c8c")
    windows(c, 5, 74, 5, 1, 17, 33, WARM, "2f3458", dice)
    windows(c, 5, 108, 5, 1, 17, 33, WARM, "2f3458", dice, 0.8)
    windows(c, 5, 142, 5, 1, 17, 33, WARM, "2f3458", dice, 0.4)
    windows(c, 134, 74, 2, 3, 17, 34, WARM, "2f3458", dice, 0.5)
    c.roof(86, 50, 206, 17, "7f9fa0", "2c4a5c", "20364a", top="4c7680", under="1b1738", ridge=0.9)
    # The tower stands in front, a little too tall.
    c.rect(92, 26, 130, FLOOR, "4c4170")
    c.rect(92, 26, 94, FLOOR, dark)
    c.rect(126, 26, 130, FLOOR, "665889")
    for y in (64, 100, 134):
        c.rect(92, y, 130, y + 1, "6d5c8c")
    c.roof(111, 6, 62, 20, "8fb3ae", "2c4a5c", "20364a", top="5d8a90", under="1b1738", ridge=0.3)
    c.rect(110, 0, 112, 8, "20364a")
    c.disc(111, 46, 13, "241d45")
    c.disc(111, 46, 11, "f0dca6")
    c.disc(111, 46, 9, "f7ecc8")
    for k in range(12):
        a = math.tau * k / 12
        c.dot(111 + 9 * math.cos(a), 46 + 9 * math.sin(a), "7a5a4a")
    c.line(111, 46, 111, 39, "3a2c50")
    c.line(111, 46, 116, 49, "3a2c50")
    c.rect(103, 74, 119, 92, "1b1738")
    c.rect(104, 75, 118, 92, WARM[2])
    c.line(111, 75, 111, 92, WARM[0])
    c.line(104, 83, 118, 83, WARM[0])
    # The doors, with a light above them.
    c.rect(98, 142, 124, FLOOR, "1b1738")
    c.rect(100, 145, 110, FLOOR, "6a4a52")
    c.rect(112, 145, 122, FLOOR, "5b3f4c")
    c.rect(102, 148, 108, 158, WARM[1])
    c.rect(114, 148, 120, 158, WARM[1])
    c.rect(94, 138, 128, 141, "2c4a5c")
    c.line(94, 138, 128, 138, "7f9fa0")


def gym(c):
    """The gym on the right: a round roof and one row of high windows."""
    c.fill((((XX - 520) / 100) ** 2 + ((YY - 112) / 40) ** 2 < 1) & (YY < 114), "2c4a5c")
    for k in range(-90, 100, 18):
        c.fill((((XX - 520) / (abs(k) + 0.5)) ** 2 + ((YY - 112) / 40) ** 2 < 1) & (((XX - 520) / (abs(k) + 0.5)) ** 2 + ((YY - 112) / 40) ** 2 > 0.965) & (np.sign(XX - 520) == np.sign(k)) & (YY < 112), "3c6472")
    ring = ((XX - 520) / 100) ** 2 + ((YY - 112) / 40) ** 2
    c.fill((ring < 1) & (ring > 0.95) & (YY < 112), "7f9fa0")
    c.rect(424, 112, W, FLOOR, "403663")
    c.rect(424, 112, 427, FLOOR, "5a4d7c")
    c.rect(416, 111, W, 114, "4c7680")
    c.line(416, 115, W, 115, "1b1738")
    windows(c, 494, 122, 5, 1, 18, 21, COOL, "2f3458", Random(8), 0.9)
    c.rect(424, 144, W, 145, "332b54")
    # Bricks, only hinted at.
    dice = Random(77)
    for _ in range(70):
        x, y = dice.randrange(430, W), dice.randrange(148, FLOOR - 2)
        c.line(x, y, x + dice.randrange(3, 7), y, dice.choice(["4a3f6e", "372e59"]))


def machine(c, x):
    """The vending machine nobody dares use. Its light has a mind of its own."""
    on = (1.0, 0.75, 1.0, 0.4)[int(c.phase * 4) % 4]
    face = {1.0: "a6dccb", 0.75: "7fc4bd", 0.4: "3a7480"}[on]
    top, foot = FLOOR - 47, FLOOR + 2
    c.rect(x - 15, top, x + 15, foot, "1b1738")
    c.rect(x - 14, top + 1, x + 14, foot - 1, "8c3a5c")
    c.rect(x - 14, top + 1, x - 12, foot - 1, "b85a72")
    c.rect(x + 11, top + 1, x + 14, foot - 1, "682a4c")
    c.rect(x - 11, top + 4, x + 10, top + 27, face)
    for j in range(3):
        for i in range(5):
            if (i, j) == (4, 1):
                continue  # E4
            c.rect(x - 10 + i * 4, top + 6 + j * 7, x - 8 + i * 4, top + 10 + j * 7, ["b85a72", "dba25a", "5b3f86", "3a7480"][(i * 2 + j) % 4])
        c.line(x - 11, top + 11 + j * 7, x + 10, top + 11 + j * 7, "274a5e")
    c.rect(x - 9, top + 33, x + 5, top + 40, "1b1738")
    c.rect(x + 7, top + 30, x + 9, top + 35, "f3d38c")
    # Tape across it, and a notice.
    c.line(x - 14, top + 30, x + 14, top + 21, "f3d38c", 2)
    c.rect(x - 3, top + 21, x + 4, top + 28, "f7ecc8")
    c.line(x - 1, top + 23, x + 2, top + 23, "7a5a4a")
    c.line(x - 1, top + 25, x + 2, top + 25, "7a5a4a")
    c.glow(x, top + 18, 46, "7fc4bd", 0.05 * on, above=FLOOR)
    c.glow(x, FLOOR + 9, 62, "7fc4bd", 0.05 * on, squash=0.2)


def gate(c, left, right, top, thick, ramp, foot=FLOOR + 2):
    """Two posts and two beams of plain wood. Nothing hangs on it."""
    for x in (left, right):
        c.rect(x, top + 8, x + thick, foot, ramp[1])
        c.rect(x, top + 8, x + 1, foot, ramp[0])
        c.rect(x + thick - 1, top + 8, x + thick, foot, ramp[2])
        c.rect(x - 2, foot - 7, x + thick + 2, foot, "4a4066")
        c.line(x - 2, foot - 7, x + thick + 2, foot - 7, "7d6d96")
    over = thick * 2 + 5
    c.rect(left - over // 2, top + 22, right + thick + over // 2, top + 22 + thick - 2, ramp[1])
    c.line(left - over // 2, top + 22, right + thick + over // 2, top + 22, ramp[2])
    c.poly([(left - over, top - 1), (right + thick + over, top - 1), (right + thick + over - 4, top + thick + 1), (left - over + 4, top + thick + 1)], ramp[1])
    c.line(left - over, top - 1, right + thick + over, top - 1, ramp[2], 2)
    c.line(left - over + 4, top + thick + 1, right + thick + over - 4, top + thick + 1, ramp[0])


def lamp(c, x):
    c.rect(x - 1, FLOOR - 46, x + 1, FLOOR + 1, "2a2348")
    c.rect(x - 3, FLOOR - 2, x + 3, FLOOR + 2, "3d3462")
    c.rect(x - 4, FLOOR - 56, x + 4, FLOOR - 46, "2a2348")
    c.rect(x - 3, FLOOR - 55, x + 3, FLOOR - 47, "f3d38c")
    c.rect(x - 1, FLOOR - 54, x + 1, FLOOR - 48, "f7ecc8")
    c.poly([(x - 6, FLOOR - 56), (x + 6, FLOOR - 56), (x + 2, FLOOR - 60), (x - 2, FLOOR - 60)], "3d3462")
    c.glow(x, FLOOR - 51, 34, "e9b878", 0.035, above=FLOOR)
    c.glow(x, FLOOR + 9, 58, "e9b878", 0.03, squash=0.2)


def curse(c, x, y, r, offset):
    """A grumpy blob of ink, looking over the wall."""
    y += c.wave(offset, 1.4)
    c.disc(x, y, r, "1d1436")
    c.rect(x - r, y, x + r, y + r, "1d1436")
    c.disc(x - r * 0.35, y - r * 0.4, max(1, r * 0.3), "3b2a62")
    for side in (-1, 1):
        c.rect(x + side * r * 0.42 - 1, y - 2, x + side * r * 0.42 + 1, y + 1, "a6dccb")
        c.line(x + side * r * 0.85, y - 3, x + side * r * 0.1, y, "1d1436", 2)


def wall(c):
    """A low wall at the edge of the yard."""
    c.rect(172, FLOOR - 15, 424, FLOOR - 1, "3f3561")
    dice = Random(6)
    for row, y in enumerate((FLOOR - 11, FLOOR - 6)):
        c.line(172, y, 424, y, "332b54")
        for x in range(172 + row * 7, 424, 15):
            c.line(x, y, x, y + 4, "332b54")
            if dice.random() < 0.4:
                c.rect(x + 2, y + 1, x + 12, y + 3, "493e6d")
    c.rect(170, FLOOR - 18, 426, FLOOR - 15, "5a4d7c")
    c.line(170, FLOOR - 18, 426, FLOOR - 18, "8a78a4")


def yard(c):
    ramp = ["4a4465", "4e4869", "47435f", "524c6d", "4b4a68"]
    c.slabs(ramp, "383253", "645d80", 23, vanish=46, across=10, first=8, grow=1.34)
    c.rect(0, FLOOR, W, FLOOR + 2, "6d6488")
    c.line(0, FLOOR, W, FLOOR, "8f84a6")
    c.line(0, FLOOR + 3, W, FLOOR + 3, "302a4a")
    dice = Random(5)
    for _ in range(80):  # wear, and leaves nobody had time to sweep
        x, y = dice.randrange(W), dice.randrange(FLOOR + 8, H)
        c.line(x, y, x + dice.randrange(2, 8), y, dice.choice(["423c5c", "57527a"]))
    for _ in range(26):
        x, y = dice.randrange(W), dice.randrange(FLOOR + 6, H)
        c.rect(x, y, x + 2, y, dice.choice(["4f7d7c", "3f6670"]))
    # Old white lines of a ball court, almost worn off.
    for a, b in (((60, H), (190, FLOOR + 6)), ((516, H), (386, FLOOR + 6))):
        for k in range(180):
            t = k / 180
            if dice.random() < 0.7:
                c.dot(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, "6f6989")
    ring = ((XX - 288) / 112) ** 2 + ((YY - 262) / 34) ** 2
    c.fill((ring < 1) & (ring > 0.972) & (noise(12, 9, 5) > 0.35), "6a6485")


def draw(c):
    c.bands(YY < FLOOR, np.clip(YY / 158, 0, 1), SKY)
    for _ in range(80):
        c.dot(c.rng.randrange(W), int(84 * c.rng.random() ** 1.4), c.rng.choice(["4d3f7c", "7d6da6", "b9a9cf"]))
    # The last sun, low over the city, and long thin clouds.
    c.glow(306, 126, 120, "d98f8c", 0.045, above=FLOOR)
    c.disc(306, 126, 33, "e0a88c")
    c.disc(306, 126, 31, "f2cda0")
    c.fill((np.hypot(XX - 306, YY - 126) < 31) & (((YY - 128) % 9 < 2) & (YY > 128)), "c08a8c")
    for y, x0, x1, color in ((62, 196, 300, "5b4580"), (70, 352, 470, "654d86"), (88, 210, 262, "86608c"), (94, 372, 430, "8f688f"), (108, 236, 292, "a87892")):
        c.poly([(x0, y), (x0 + 14, y - 2), (x1 - 20, y - 2), (x1, y), (x1 - 12, y + 2), (x0 + 8, y + 2)], color)
    city(c)
    c.tint((YY > 158) & (YY < FLOOR), "805687", 0.18)

    # The wooded hill, coming down on both sides.
    far = ["1f2f50", "284463", "3c6472"]
    near = ["161c3c", "1e3350", "33606a"]
    hill(c, [(0, 60), (120, 84), (200, 132), (250, 168), (290, 178), (W, 178)], "223455", "35566a")
    hill(c, [(0, 178), (356, 178), (392, 160), (440, 120), (510, 86), (W, 70)], "223455", "35566a")
    for x, foot, tall in ((186, 150, 62), (208, 160, 50), (230, 170, 40), (384, 172, 42), (404, 162, 54), (426, 146, 66), (452, 126, 60), (478, 112, 62), (508, 100, 66), (540, 96, 74), (566, 90, 70)):
        cedar(c, x, foot, tall, far)
    # A second, smaller gate further down the path to the city.
    gate(c, 292, 322, 118, 3, ("4a2c44", "6e4350", "8f5f60"), foot=FLOOR - 16)
    for x, foot, tall in ((198, 176, 58), (222, 178, 42), (398, 178, 46), (418, 176, 64)):
        cedar(c, x, foot, tall, near)

    gym(c)
    school(c)
    c.tint((YY < FLOOR) & ((XX < 172) | (XX > 424)), "2b2259", 0.1)
    curse(c, 250, FLOOR - 22, 10, 0.0)
    curse(c, 271, FLOOR - 20, 6, 0.3)
    curse(c, 366, FLOOR - 21, 9, 0.6)
    wall(c)
    yard(c)
    gate(c, 184, 392, 58, 8, ("5b3346", "85505a", "b27a6c"))
    lamp(c, 150)
    lamp(c, 432)
    machine(c, 462)
