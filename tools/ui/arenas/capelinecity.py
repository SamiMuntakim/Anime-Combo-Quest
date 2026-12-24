"""Capeline City: a sunny square between flats, capes drying overhead, a hero school."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, blend, noise

NOTE = "Capeline City: a sunny square with capes on washing lines."
SEED, FRAMES, MS = 17, 4, 190
# Soap bubbles from the laundry.
DRIFT = {"count": 14, "colors": ["d8f0f4", "b4dcec", "f4d8e4"], "size": 2, "fall": -9, "side": 6, "sway": 9}

SKY = ["3f7fbd", "4989c4", "5593ca", "639ece", "73a9d2", "84b4d4", "96bed4"]
GLASS = ["4d7896", "5b88a4", "6f9bb2", "93b9c6"]


def cloud(c, x, y, size, color, shade):
    dice = Random(x * 7 + y)
    puffs = [(x + (i - 2.5) * size * 0.62, y - dice.uniform(0, 0.55) * size, size * dice.uniform(0.45, 0.72)) for i in range(6)]
    area = np.zeros((H, W), bool)
    for px, py, r in puffs:
        area |= ((XX - px) ** 2 + (YY - py) ** 2 <= r * r) & (YY <= y + size * 0.22)
    c.fill(area, shade)
    c.fill(area & np.roll(area, 3, axis=0) & np.roll(area, 4, axis=1), color)


def skyline(c, seed, base, low, high, color, lit, window):
    dice = Random(seed)
    x = -4
    while x < W:
        w, tall = dice.randrange(16, 34), dice.randrange(low, high)
        c.rect(x, base - tall, x + w, base, color)
        c.rect(x, base - tall, x + 2, base, lit)
        c.line(x, base - tall, x + w, base - tall, lit)
        kind = dice.randrange(4)
        if kind == 0:
            c.line(x + w // 2, base - tall - 12, x + w // 2, base - tall, color)
        elif kind == 1:
            c.rect(x + 5, base - tall - 6, x + w - 6, base - tall, color)
        elif kind == 2:
            c.disc(x + w // 2, base - tall, w // 3, color)
        for wy in range(base - tall + 6, base - 4, 7):
            for wx in range(x + 5, x + w - 4, 6):
                if dice.random() < 0.7:
                    c.rect(wx, wy, wx + 2, wy + 2, window)
        x += w + dice.choice((0, 0, 3, 7))


def school(c):
    """On its hill, with a dome and a flag shaped like a cape."""
    for x in range(178, 400):
        t = (x - 289) / 111
        top = 146 - int(20 * math.cos(t * math.pi / 2) ** 0.8) if abs(t) < 1 else 146
        c.line(x, top, x, FLOOR, "6b9c7c")
        c.line(x, top, x, top + 1, "8fb88a")
    for x, r in ((192, 9), (208, 11), (228, 8), (350, 9), (368, 12), (386, 9)):
        c.disc(x, 146, r, "5a8c72")
        c.disc(x - 2, 143, r - 4, "72a47e")
    wall, lit, dark = "cdc4b4", "dfd6c4", "a89f9c"
    c.rect(228, 100, 350, 132, wall)
    c.rect(228, 98, 350, 100, lit)
    c.rect(228, 131, 350, 133, dark)
    for x in range(234, 268, 9):
        c.rect(x, 106, x + 4, 113, GLASS[1])
        c.rect(x, 118, x + 4, 126, GLASS[1])
    for x in range(312, 348, 9):
        c.rect(x, 106, x + 4, 113, GLASS[1])
        c.rect(x, 118, x + 4, 126, GLASS[1])
    c.rect(270, 88, 308, 132, lit)
    c.poly([(266, 88), (289, 74), (312, 88)], "b9847c")
    c.line(266, 88, 312, 88, "8c625f")
    c.disc(289, 74, 13, "6f9bb2")
    c.disc(286, 71, 8, "8fb6c4")
    c.rect(270, 74, 308, 88, lit)
    c.poly([(266, 90), (289, 78), (312, 90)], "b9847c")
    c.line(266, 90, 312, 90, "8c625f")
    for x in range(273, 308, 8):
        c.rect(x, 94, x + 2, 126, wall)
        c.line(x + 2, 94, x + 2, 126, dark)
    c.rect(284, 112, 294, 132, "7b6470")
    c.rect(262, 132, 316, 134, "b8afa8")
    c.rect(256, 135, 322, 138, "a89f9c")
    # The road down from its door.
    c.poly([(280, 139), (298, 139), (316, FLOOR), (262, FLOOR)], "b0a89e")
    c.line(289, 40, 289, 62, "6a6474")
    wave = [c.wave(i / 9, 1.2) for i in range(4)]
    c.poly([(290, 41), (300, 42 + wave[0]), (312, 41 + wave[1]), (316, 51 + wave[2]), (302, 52 + wave[3]), (290, 49)], "c4605c")
    c.line(290, 41, 300, 42 + wave[0], "dc8274")


def flats(c, x0, x1, top, wall, lit, dark, seed, awning):
    """A block of flats with balconies, a cornice and shops below."""
    dice = Random(seed)
    c.rect(x0, top, x1, FLOOR, wall)
    c.rect(x0, top, x0 + 2, FLOOR, lit)
    c.rect(x1 - 3, top, x1, FLOOR, dark)
    c.rect(x0 - 3, top - 4, x1 + 3, top, lit)
    c.line(x0 - 3, top + 1, x1 + 3, top + 1, dark)
    for y in range(top + 9, 138, 25):
        for x in range(x0 + 9, x1 - 13, 21):
            c.rect(x - 1, y - 1, x + 11, y + 14, dark)
            c.rect(x, y, x + 10, y + 13, dice.choice(GLASS[:3]))
            c.line(x + 1, y + 6, x + 5, y + 2, GLASS[3])
            c.line(x + 5, y, x + 5, y + 13, dark)
            if dice.random() < 0.55:  # a balcony
                c.rect(x - 3, y + 12, x + 13, y + 13, lit)
                for k in range(x - 3, x + 14, 3):
                    c.line(k, y + 7, k, y + 12, "6f6878")
                c.line(x - 3, y + 7, x + 13, y + 7, "6f6878")
                if dice.random() < 0.7:
                    for k in range(3):
                        c.disc(x + k * 4, y + 9, 2, dice.choice(["5a8c72", "72a47e"]))
                        c.dot(x + k * 4, y + 7, "e0a0a0")
    # Shops.
    c.rect(x0 + 4, 150, x1 - 5, FLOOR, "5b5768")
    for x in range(x0 + 7, x1 - 18, 24):
        c.rect(x, 155, x + 19, FLOOR - 5, GLASS[1])
        c.line(x + 3, 168, x + 12, 158, GLASS[3])
    for x in range(x0 + 1, x1 - 3):
        stripe = ((x - x0) // 6) % 2 == 0
        c.line(x, 143, x, 151 + (1 if (x - x0) % 6 in (2, 3) else 0), awning if stripe else "d8cfc0")
    c.line(x0 + 1, 143, x1 - 4, 143, dark)


def digit(c, x, y, rows, color, size=1):
    for j, row in enumerate(rows):
        for i, bit in enumerate(row):
            if bit == "#":
                c.rect(x + i * size, y + j * size, x + (i + 1) * size - 1, y + (j + 1) * size - 1, color)


ONE = [".#.", "##.", ".#.", ".#.", "###"]
TWO = ["##.", "..#", ".#.", "#..", "###"]
THREE = ["##.", "..#", ".#.", "..#", "##."]


def poster(c, x, y):
    """Number One, smiling as on every wall in town."""
    c.rect(x + 8, y + 58, x + 11, y + 74, "5f5a6c")
    c.rect(x + 61, y + 58, x + 64, y + 74, "5f5a6c")
    c.rect(x - 2, y - 2, x + 74, y + 60, "57536a")
    c.rect(x, y, x + 72, y + 58, "5f9cc4")
    for k in range(-60, 80, 14):  # sun rays
        area = c.shape([(x + 27, y + 34), (x + k * 1.6, y - 1), (x + k * 1.6 + 11, y - 1)])
        c.fill(area & (XX >= x) & (XX <= x + 72) & (YY >= y) & (YY <= y + 58), "72aacb")
    for shape, color in (
        ([(x + 2, y + 58), (x + 8, y + 45), (x + 20, y + 41), (x + 36, y + 41), (x + 47, y + 45), (x + 53, y + 58)], "3d6293"),
        ([(x + 1, y + 58), (x + 7, y + 45), (x + 17, y + 41), (x + 13, y + 58)], "c4605c"),
        ([(x + 54, y + 58), (x + 48, y + 45), (x + 38, y + 41), (x + 42, y + 58)], "c4605c"),
    ):
        c.poly(shape, color)
    c.rect(x + 22, y + 36, x + 33, y + 43, "c08e74")
    c.rect(x + 17, y + 14, x + 38, y + 34, "dcab88")
    c.rect(x + 20, y + 35, x + 35, y + 38, "dcab88")
    c.rect(x + 17, y + 14, x + 19, y + 34, "c08e74")
    c.poly([(x + 14, y + 23), (x + 13, y + 11), (x + 20, y + 8), (x + 24, y + 3), (x + 30, y + 7), (x + 38, y + 4), (x + 39, y + 10), (x + 43, y + 13), (x + 41, y + 24), (x + 37, y + 15), (x + 29, y + 17), (x + 24, y + 14), (x + 18, y + 17)], "ece6da")
    c.line(x + 16, y + 20, x + 39, y + 20, "3d6293", 5)  # the mask
    for k in (23, 32):
        c.rect(x + k, y + 19, x + k + 3, y + 21, "ece6da")
    c.rect(x + 22, y + 28, x + 34, y + 31, "ece6da")  # the smile
    c.line(x + 21, y + 27, x + 35, y + 27, "8c625f")
    c.line(x + 23, y + 32, x + 33, y + 32, "8c625f")
    digit(c, x + 52, y + 13, ONE, "3d6293", 6)
    digit(c, x + 51, y + 12, ONE, "ecc868", 6)


def ranking(c, x, y):
    """The hero rankings: a face, a bar and an arrow for each."""
    c.rect(x - 2, y - 2, x + 62, y + 47, "57536a")
    c.rect(x, y, x + 60, y + 45, "44546e")
    c.rect(x, y, x + 60, y + 7, "c4605c")
    c.rect(x + 18, y + 3, x + 42, y + 4, "e8b8a4")
    for i, (glyph, color, long) in enumerate(((ONE, "ecc868", 32), (TWO, "c8ccd4", 24), (THREE, "cc9468", 19))):
        top = y + 11 + i * 12
        digit(c, x + 3, top, glyph, color, 1)
        c.rect(x + 9, top - 1, x + 16, top + 6, ("5f9cc4", "8fb88a", "b9847c")[i])
        c.rect(x + 11, top + 1, x + 14, top + 5, "dcab88")
        c.rect(x + 20, top + 1, x + 20 + long, top + 4, color)
        c.poly([(x + 55, top + 5), (x + 57, top + 1), (x + 59, top + 5)], "8fb88a")


CAPES = [("c4605c", "dc8274", "974a54"), ("e0b45c", "ecc868", "b48a4c"), ("4f7eb4", "72a0cc", "3d6293"), ("8a6aa4", "a688bc", "6a5284"), ("5f9c84", "84b89c", "4a7c70"), ("d4889c", "e4a8b4", "a86c84")]


def washing(c, x0, y0, x1, y1, sag, seed, first, last):
    """A line with capes on it, each one swinging a little later than the one before."""
    dice = Random(seed)

    def at(x):
        t = (x - x0) / (x1 - x0)
        return round(y0 + (y1 - y0) * t + sag * math.sin(math.pi * t))

    for x in range(x0, x1):
        c.dot(x, at(x), "5c6478")
    x, n = first, seed
    while x < last:
        w, tall = dice.randrange(17, 21), dice.randrange(27, 34)
        base, lit, dark = CAPES[n % len(CAPES)]
        shape = {}
        for j in range(tall):
            # Narrow at the collar, wide at the hem, and swinging most down there.
            half = w * (0.3 + 0.3 * (j / tall) ** 0.7)
            sway = 4 * (j / tall) ** 1.4 * math.sin(2 * math.pi * (c.phase + x / 130 - j / 70))
            middle = x + w / 2 + sway
            for px in range(round(middle - half), round(middle + half) + 1):
                t = (px - middle) / half
                if j > tall - 4 and abs(math.sin(t * 4.7)) > (tall - j) / 3:
                    continue  # a wavy hem
                fold = math.sin(t * 5 + 0.6 + j / 26)
                shape[px, at(x + w // 2) + 1 + j] = dark if fold < -0.62 or j < 3 else lit if fold > 0.72 else base
        for (px, py), color in shape.items():
            c.dot(px, py, color)
        for k in (-4, 4):
            px = x + w // 2 + k
            c.rect(px, at(px) - 1, px, at(px) + 2, "ece6da")
        x += w + dice.randrange(11, 19)
        n += 1


def truck(c, x):
    """The donut truck."""
    y = FLOOR + 2
    c.tint(((XX - x - 46) / 56) ** 2 + ((YY - y - 2) / 5) ** 2 < 1, "3f4358", 0.4)
    c.rect(x, y - 45, x + 68, y - 8, "d899a8")
    c.rect(x, y - 45, x + 68, y - 43, "ecbcc0")
    c.rect(x, y - 16, x + 92, y - 8, "ddd4c8")
    c.rect(x, y - 9, x + 92, y - 8, "a89f9c")
    c.poly([(x + 69, y - 38), (x + 82, y - 38), (x + 91, y - 22), (x + 92, y - 16), (x + 69, y - 16)], "d899a8")
    c.poly([(x + 73, y - 35), (x + 81, y - 35), (x + 87, y - 23), (x + 73, y - 23)], GLASS[2])
    c.line(x + 76, y - 25, x + 80, y - 34, GLASS[3])
    c.rect(x + 9, y - 34, x + 56, y - 18, "5b5768")
    for k, color in enumerate(("cc9468", "d4889c", "ece6da", "8c625f", "e0b45c")):
        c.disc(x + 15 + k * 9, y - 21, 3, color, 0.8)
        c.dot(x + 15 + k * 9, y - 21, "5b5768")
    for k in range(48):
        c.line(x + 8 + k, y - 38, x + 7 + k * 50 // 48, y - 31, "c4605c" if (k // 6) % 2 else "ece6da")
    c.rect(x + 7, y - 18, x + 58, y - 17, "ece6da")
    for wx in (x + 16, x + 76):
        c.disc(wx, y - 6, 8, "474a5e")
        c.disc(wx, y - 6, 4, "a8acb8")
    c.rect(x + 89, y - 17, x + 92, y - 13, "ecc868")
    # The sign: one enormous donut.
    c.rect(x + 32, y - 50, x + 35, y - 45, "57536a")
    ring = lambda r: (XX - x - 34) ** 2 + (YY - y + 64) ** 2 <= r * r
    c.fill(ring(16.4) & ~ring(5.2), "c08e5c")
    c.fill(ring(14.4) & ~ring(5.8), "d4889c")
    c.fill(ring(13) & ~ring(7) & (YY < y - 66) & (XX < x + 32), "e4a8b4")
    dice = Random(4)
    for k in range(22):
        a, r = dice.uniform(0, 6.28), dice.uniform(8, 13)
        px, py = x + 34 + r * math.cos(a), y - 64 + r * math.sin(a)
        c.line(px, py, px + dice.choice((0, 1)), py + 1, dice.choice(["ece6da", "ecc868", "5f9cc4", "8fb88a"]))


def kiosk(c, x):
    """A newspaper stand."""
    y = FLOOR + 2
    c.tint(((XX - x - 24) / 32) ** 2 + ((YY - y - 1) / 4) ** 2 < 1, "3f4358", 0.4)
    c.rect(x, y - 40, x + 48, y, "4f7c8c")
    c.rect(x, y - 40, x + 2, y, "72a0a8")
    c.rect(x + 5, y - 32, x + 43, y - 14, "46485e")
    for k in range(4):
        c.rect(x + 7 + k * 9, y - 30 + (k % 2), x + 13 + k * 9, y - 21 + (k % 2), "ddd4c8")
        c.line(x + 8 + k * 9, y - 28 + (k % 2), x + 12 + k * 9, y - 28 + (k % 2), "57536a")
        c.rect(x + 8 + k * 9, y - 26 + (k % 2), x + 10 + k * 9, y - 23 + (k % 2), "a89f9c")
    c.rect(x + 3, y - 14, x + 45, y - 12, "ddd4c8")
    for k in range(3):
        c.rect(x + 6 + k * 13, y - 10, x + 16 + k * 13, y - 3, "ddd4c8")
        c.line(x + 7 + k * 13, y - 8, x + 15 + k * 13, y - 8, "7b7488")
        c.line(x + 7 + k * 13, y - 6, x + 13 + k * 13, y - 6, "a89f9c")
    c.poly([(x - 5, y - 39), (x + 4, y - 50), (x + 44, y - 50), (x + 53, y - 39)], "3f6474")
    c.line(x - 5, y - 39, x + 53, y - 39, "84b0b4")
    c.rect(x + 8, y - 57, x + 40, y - 48, "ecc868")
    c.rect(x + 12, y - 54, x + 36, y - 52, "8c6c44")


def lamp(c, x):
    c.rect(x, 122, x + 2, FLOOR + 2, "56586c")
    c.line(x, 122, x, FLOOR + 2, "7c8094")
    c.rect(x - 2, FLOOR - 4, x + 4, FLOOR + 2, "56586c")
    c.rect(x - 9, 119, x + 11, 121, "56586c")
    for k in (x - 9, x + 7):
        c.disc(k + 2, 124, 3, "ece6da")


def tree(c, x):
    c.rect(x - 2, 156, x + 1, FLOOR, "7b6054")
    c.rect(x - 9, FLOOR - 5, x + 9, FLOOR + 1, "b9847c")
    for dx, dy, r, color in ((0, 145, 14, "4c7e68"), (-8, 150, 9, "4c7e68"), (9, 151, 9, "4c7e68"), (-3, 141, 10, "639470"), (-6, 137, 5, "80ac7c"), (5, 147, 5, "639470")):
        c.disc(x + dx, dy, r, color)


def ground(c):
    ramp = ["888792", "8c8b95", "85848f", "908e97", "8a8993"]
    c.slabs(ramp, "737386", "9b99a0", 31, vanish=44, across=8, first=9)
    # A crossing, worn by many boots.
    for k in range(-4, 5):
        def at(y, side):
            return 288 + (k * 46 + side) * (y - 44) / (H - 44) * 1.2
        area = c.shape([(at(214, 0), 214), (at(214, 24), 214), (at(262, 24), 262), (at(262, 0), 262)])
        c.tint(area, "b8bcc4", 0.3)
    dice = Random(9)
    for _ in range(80):
        x, y = dice.randrange(W), dice.randrange(FLOOR + 10, H)
        c.line(x, y, x + dice.randrange(2, 8), y, dice.choice(["7f7e8b", "96949c"]))
    for x, y, r in ((96, 300, 17), (474, 246, 12)):  # manhole covers
        c.disc(x, y, r, "6a7087", 0.42)
        c.disc(x, y - 1, r - 2, "777d91", 0.42)
        for k in range(-r + 6, r - 4, 5):
            c.line(x + k, y - 4, x + k, y + 2, "6a7087")
    c.rect(0, FLOOR, W, FLOOR + 3, "a6a8b0")  # the kerb
    c.line(0, FLOOR, W, FLOOR, "c0c0c2")
    c.line(0, FLOOR + 4, W, FLOOR + 4, "62687e")


def shade(c, points, amount=0.2):
    c.tint(c.shape(points) & (YY > FLOOR + 4), "4a5278", amount)


def draw(c):
    c.bands(YY < FLOOR, YY / 150, SKY)
    c.glow(330, 6, 120, "f8ecc4", 0.05, above=FLOOR)
    for x, y, size in ((206, 34, 17), (352, 22, 22), (262, 66, 11), (398, 70, 14)):
        cloud(c, x, y, size, "dce8ec", "b4d0e0")
    skyline(c, 3, 150, 30, 74, "86b0cc", "94bcd2", "7aa6c4")
    skyline(c, 8, 158, 18, 44, "749ebc", "84acc6", "6892b2")
    c.tint((YY > 112) & (YY < FLOOR), "a8c8d0", 0.16)
    school(c)

    flats(c, 112, 178, 62, "bfa89c", "d4c0b0", "9a8688", 21, "5f9c84")
    flats(c, 396, 458, 74, "a9b4b8", "c0c8c6", "88929e", 22, "e0b45c")
    flats(c, -8, 118, 22, "c8b088", "dcc8a0", "a08c78", 23, "c4605c")
    flats(c, 452, 584, 32, "b88c84", "cca498", "946c70", 24, "4f7eb4")
    ranking(c, 28, 34)
    poster(c, 482, 24)
    c.tint((YY < FLOOR) & (YY > 128), "9db4bc", 0.12)

    tree(c, 196)
    tree(c, 384)
    lamp(c, 150)
    lamp(c, 424)
    ground(c)
    kiosk(c, 84)
    truck(c, 462)
    washing(c, 118, 40, 452, 50, 22, 2, 134, 268)
    washing(c, 178, 80, 456, 66, 6, 5, 322, 430)
    shade(c, [(0, FLOOR), (128, FLOOR), (70, 214), (0, 236)])
    shade(c, [(W, FLOOR), (560, FLOOR), (500, 196), (430, 204), (W, 250)])
