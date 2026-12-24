"""Palebell Court: a white court in an evening that never ends. A bell tower on top
of long stairs, walls made of drawers, and a queue of spirits with tickets."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, noise

NOTE = "Palebell Court: the bell tower, long stairs, walls of drawers and a queue of spirits."
SEED, FRAMES, MS = 5, 4, 340
# Loose forms and tickets, sailing down.
DRIFT = {"count": 12, "colors": ["f4eee2", "dcd8e6", "f0d9c0"], "size": 2, "length": 3, "fall": 11, "side": 8, "sway": 16}

SKY = ["454c7c", "50578a", "5f6498", "7272a4", "8a81ae", "a592b5", "c0a4b8", "d6b7b8", "e6cab8"]
WALL, SHADE, DEEP = "aaa6c0", "918dae", "75729a"
LINE, INK = "5c5a82", "33345a"
TILE = ("7d83ae", "4a5080", "3b4070", "9096bc", "2a2c50")  # lit, tile, seam, ridge, under
MID = 288  # the middle of the stairs


def roof(c, x, y, w, h):
    c.roof(x, y, w, h, *TILE)


def clouds(c):
    """Long thin ones, lying in rows like files."""
    dice = Random(31)
    for y, color in ((30, "6a6c9e"), (52, "8580ac"), (74, "a894b6"), (92, "cfb2ba"), (106, "e2c4bb")):
        for _ in range(4):
            x, long = dice.randrange(-30, W), dice.randrange(50, 130)
            c.rect(x, y, x + long, y + 1, color)
            c.rect(x + 9, y - 2, x + long - 22, y - 1, color)
            c.rect(x + 20, y + 2, x + long - 8, y + 2, color)


def far_towers(c):
    """More of the same office, as far as anyone can see."""
    for x, y, w in ((22, 74, 22), (92, 56, 26), (150, 82, 20), (360, 74, 20), (448, 56, 26), (500, 80, 22), (556, 62, 24)):
        c.rect(x - w // 2, y, x + w // 2, 150, "b19fbd")
        c.rect(x + w // 2 - 4, y, x + w // 2, 150, "a294b6")
        c.rect(x - w // 4, y + 5, x + w // 4, y + 15, "d9bbbb")
        c.disc(x, y + 9, 3, "8f87b0")  # its own small bell
        c.poly([(x - w // 2 - 6, y), (x - w // 4, y - 8), (x + w // 4, y - 8), (x + w // 2 + 6, y)], "8f87b0")
        c.rect(x - 1, y - 13, x, y - 8, "8f87b0")
    c.tint((YY > 96) & (YY < FLOOR), "d6b7b8", 0.35)


def drawers(c, x0, x1, y0, y1, seed):
    """A wall of drawers. Quiet colours: the fighters stand in front of it."""
    dice = Random(seed)
    c.rect(x0, y0, x1, y1, DEEP)
    wide, tall = 15, 11
    for r, y in enumerate(range(y0 + 1, y1 - tall + 2, tall)):
        for x in range(x0 + 1, x1 - wide + 2, wide):
            tone = dice.choice(("8b87aa", "8682a6", "8f8bae", "8884a8"))
            c.rect(x, y, x + wide - 2, y + tall - 2, tone)
            c.line(x, y, x + wide - 2, y, "9d99b9")
            c.rect(x + 3, y + 3, x + wide - 6, y + 5, "a7a2bc")  # label
            c.dot(x + wide // 2 - 1, y + 7, "c0a686")
            c.dot(x + wide // 2, y + 7, "c0a686")
            if dice.random() < 0.055 and r > 0:  # left open, with a form sticking out
                c.rect(x - 1, y + 2, x + wide - 1, y + tall - 1, "a5a0be")
                c.rect(x - 1, y + tall - 1, x + wide - 1, y + tall - 1, LINE)
                c.rect(x + 3, y - 2, x + 9, y + 2, "dcd3d8")
                c.line(x + 4, y, x + 8, y, "a7a2bc")


def pillar(c, x, y0, y1, w=9):
    c.rect(x, y0, x + w, y1, WALL)
    c.rect(x, y0, x + 2, y1, "bdb8cd")
    c.rect(x + w - 2, y0, x + w, y1, SHADE)
    c.rect(x - 2, y0, x + w + 2, y0 + 3, "bdb8cd")
    c.rect(x - 2, y1 - 5, x + w + 2, y1, SHADE)


def hall(c, side):
    """An archive with two floors of drawers, open to the court."""
    def at(x):
        return x if side < 0 else W - 1 - x

    def span(a, b):
        return (min(at(a), at(b)), max(at(a), at(b)))

    a, b = span(-1, 132)  # upper floor
    drawers(c, a, b, 58, 98, 11 + side)
    c.rect(a, 95, b, 101, SHADE)
    c.line(a, 95, b, 95, "bdb8cd")
    for x in (0, 58, 120):
        x0, _ = span(x, x + 9)
        pillar(c, x0, 56, 97)
    roof(c, at(56), 38, 192, 19)
    a, b = span(-1, 176)  # ground floor
    drawers(c, a, b, 122, FLOOR, 21 + side)
    for x in (18, 88, 164):
        x0, _ = span(x, x + 9)
        pillar(c, x0, 120, FLOOR)
    roof(c, at(80), 102, 236, 19)
    # A ladder on rails, for the highest drawers.
    x0 = at(126 if side < 0 else 122)
    for k in (0, 9):
        c.line(x0 + k, 124, x0 + k, FLOOR, "b59a86")
    for y in range(128, FLOOR, 7):
        c.line(x0, y, x0 + 9, y, "b59a86")


def stairs(c):
    """Nine hundred steps, or what fits."""
    top, steps = 98, 22
    for i in range(steps):
        y0 = top + (FLOOR - top) * (i / steps) ** 1.25
        y1 = top + (FLOOR - top) * ((i + 1) / steps) ** 1.25
        half = 26 + 58 * (y1 - top) / (FLOOR - top)
        c.rect(MID - half, y0, MID + half, y1, "a09bb9")
        c.line(MID - half, y0, MID + half, y0, "b7b1c8")
        for s in (-1, 1):  # the walls beside the steps
            c.rect(min(MID + s * half, MID + s * (half + 8)), y0 - 5, max(MID + s * half, MID + s * (half + 8)), y1, WALL if s < 0 else SHADE)
            c.line(MID + s * half, y0 - 5, MID + s * (half + 8), y0 - 5, "cac4d6")
    # A long runner in court violet.
    for y in range(top, FLOOR):
        half = 6 + 11 * (y - top) / (FLOOR - top)
        for x in range(int(MID - half), int(MID + half) + 1):
            edge = abs(x - MID) > half - 1.5
            c.dot(x, y, "b59a86" if edge else "837aa6" if c.img.getpixel((x, y))[0] < 0xB0 else "9188b0")


def spirit(c, x, y, r, lift, ticket):
    """Someone in the queue. Round, pale and patient."""
    y -= lift
    c.disc(x, y - r, r, "dfe3ee")
    c.rect(x - r, y - r, x + r, y + r - 1, "dfe3ee")
    c.rect(x + r - 1, y - r, x + r, y + r - 1, "bcc0d8")
    for k in range(-r, r + 1):  # the hem
        if (k + r) % 4 < 2:
            c.dot(x + k, y + r, "bcc0d8")
    c.dot(x - max(1, r // 2), y - r, INK)
    c.dot(x + max(1, r // 2) - 1, y - r, INK)
    if ticket:
        c.rect(x - r - 3, y - 1, x - r - 1, y + 2, "e0946a")


def queue(c):
    for i, (dx, y, r) in enumerate(((-15, 103, 2), (15, 110, 3), (-20, 118, 3), (22, 128, 4), (-29, 140, 4), (32, 153, 5), (-40, 168, 6))):
        spirit(c, MID + dx, y, r, c.wave(i * 0.27) if r > 2 else 0, i % 2 == 0)


def tower(c):
    x = MID
    # The hall at the top of the stairs, with the number that is being served.
    c.rect(x - 50, 76, x + 50, 99, WALL)
    c.rect(x + 38, 76, x + 50, 99, SHADE)
    for k in (-44, 34):
        c.rect(x + k, 80, x + k + 10, 98, "8b87aa")
    c.rect(x - 13, 82, x + 13, 98, INK)
    c.rect(x - 11, 84, x + 11, 98, "f0c98c")
    c.rect(x - 6, 86, x + 6, 98, "fbe7b8")
    roof(c, x, 60, 136, 17)
    c.rect(x - 11, 66, x + 11, 76, INK)
    for k, digit in ((-6, "111101101101111"), (2, "111100111101111")):  # 06
        for n, on in enumerate(digit):
            if on == "1":
                c.dot(x + k + n % 3, 69 + n // 3, "ffb878")
    # The belfry: open on all sides, so the bell can be seen from everywhere.
    c.rect(x - 28, 18, x + 28, 60, "e9cfbc")
    for k in (-31, 24):
        c.rect(x + k, 18, x + k + 7, 60, WALL)
        c.rect(x + k, 18, x + k + 1, 60, "cac4d6")
        c.rect(x + k + 5, 18, x + k + 7, 60, SHADE)
    c.rect(x - 34, 55, x + 34, 60, WALL)
    c.line(x - 34, 55, x + 34, 55, "cac4d6")
    c.rect(x - 28, 18, x + 28, 21, LINE)
    roof(c, x, 1, 96, 17)


def bell(c, x, top, tall, lean):
    """Lean is how far its lip has swung."""
    k = tall / 28
    for i in range(tall + 1):
        t = i / tall
        # A round shoulder, a straight waist and a wide lip.
        half = k * (9 * min(1, t / 0.22) ** 0.5 + 2.5 * t + (3 if t > 0.88 else 2 * max(0, t - 0.62) / 0.26))
        mid, y = x + round(lean * t), top + i
        x0, x1 = round(mid - half), round(mid + half)
        c.rect(x0, y, x1, y, "b98f5c")
        c.rect(x0 + 2, y, x0 + 2 + round(3 * k), y, "e6c184")
        c.rect(x1 - round(4 * k), y, x1, y, "8a6650")
        if i in (tall // 3, tall * 2 // 3, tall):
            c.rect(x0, y, x1, y, "8a6650")
    c.rect(x + round(lean * 1.5) - 1, top + tall + 1, x + round(lean * 1.5) + 1, top + tall + 3, INK)


def turret(c, x):
    """The little sister of the great bell. The battle's own panels cover the big one."""
    c.rect(x - 19, 58, x + 19, FLOOR, WALL)
    c.rect(x - 19, 58, x - 18, FLOOR, "cac4d6")
    c.rect(x + 14, 58, x + 19, FLOOR, SHADE)
    c.rect(x - 13, 60, x + 13, 87, "e9cfbc")
    c.rect(x - 13, 60, x + 13, 61, LINE)
    c.rect(x - 22, 88, x + 22, 91, WALL)
    c.line(x - 22, 88, x + 22, 88, "cac4d6")
    c.line(x - 22, 92, x + 22, 92, LINE)
    roof(c, x, 44, 62, 13)


def lantern_strings(c):
    for x1, y1, hung in ((210, 43, 3), (426, 46, 5)):  # to the turret, and to the other archive
        x0, y0 = (MID - 48, 20) if x1 < MID else (MID + 48, 20)
        sag = 14 if x1 < MID else 20

        def at(t):
            return x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + sag * math.sin(math.pi * t)

        for k in range(91):
            c.dot(*at(k / 90), LINE)
        for n in range(1, hung):
            x, y = at(n / hung)
            c.lantern(round(x), round(y) + 2, ramp=("e8c9a0", "f7e2b4", "fff6d8", "d0a888"), dark=INK)


def ground(c):
    ramp = ["77749a", "7a779d", "747197", "7d7aa0", "787599"]
    c.slabs(ramp, "68658c", "85829f", 17, vanish=60, across=10, first=8)
    # The seal of the court: a bell in a ring, worn flat by the queue.
    ring = np.sqrt((XX - MID) ** 2 + ((YY - 258) / 0.34) ** 2)
    c.tint((np.abs(ring - 150) < 5) & (YY > FLOOR), "a29dba", 0.4)
    c.tint((np.abs(ring - 136) < 1.6) & (YY > FLOOR), "a29dba", 0.4)
    c.tint(c.shape([(MID - 30, 274), (MID - 20, 266), (MID - 16, 248), (MID, 241), (MID + 16, 248), (MID + 20, 266), (MID + 30, 274)]), "a29dba", 0.3)
    c.tint(c.shape([(MID - 7, 277), (MID + 7, 277), (MID, 282)]), "a29dba", 0.3)
    dice = Random(8)
    for _ in range(70):
        x, y = dice.randrange(W), dice.randrange(FLOOR + 10, H)
        c.line(x, y, x + dice.randrange(3, 10), y, dice.choice(["6f6c93", "817ea2"]))
    for x, y in ((66, 214), (204, 318), (470, 226), (532, 300), (24, 296), (396, 326)):  # forms nobody picked up
        c.poly([(x, y), (x + 13, y), (x + 17, y + 6), (x + 4, y + 6)], "aca7be")
        for k in (2, 4):
            c.line(x + 3 + k // 2, y + k, x + 11 + k // 2, y + k, "918dae")
    c.rect(0, FLOOR, W, FLOOR + 2, "a09bb9")
    c.line(0, FLOOR, W, FLOOR, "bdb8cd")
    c.line(0, FLOOR + 3, W, FLOOR + 3, "5c5a82")


def rope(c):
    """Posts and rope, so that nobody cuts in line."""
    for s in (-1, 1):
        for n in range(3):
            x = MID + s * (100 + n * 34)
            c.rect(x - 1, 160, x + 1, FLOOR, "b98f5c")
            c.rect(x - 2, 158, x + 2, 160, "e6c184")
            c.rect(x - 4, FLOOR - 1, x + 4, FLOOR + 1, "8a6650")
            if n < 2:
                for k in range(35):
                    y = 163 + round(6 * math.sin(math.pi * k / 34))
                    c.rect(x + s * k, y, x + s * k, y + 1, "8a5f7c")


def tall_lantern(c, x):
    c.rect(x - 1, 112, x + 1, FLOOR + 2, INK)
    c.rect(x - 7, FLOOR, x + 7, FLOOR + 3, LINE)
    c.rect(x - 9, 108, x + 9, 111, INK)
    c.rect(x - 8, 111, x + 8, 138, "e8c9a0")
    c.rect(x - 6, 113, x + 6, 136, "f7e2b4")
    c.rect(x - 3, 115, x + 3, 134, "fff6d8")
    for y in (117, 124, 131):
        c.line(x - 8, y, x + 8, y, "d0a888")
    c.rect(x - 9, 138, x + 9, 140, INK)


def draw(c):
    c.bands(YY < FLOOR, YY / 112, SKY)
    for _ in range(46):
        c.dot(c.rng.randrange(W), int(44 * c.rng.random() ** 1.4), c.rng.choice(["8a88b8", "c9c4de"]))
    clouds(c)
    c.glow(402, 58, 88, "fbe7cc", 0.05, above=FLOOR)
    c.disc(402, 58, 27, "f3dfca")
    c.disc(401, 57, 25, "fdf3e0")
    for x, y, r in ((392, 50, 5), (409, 62, 6), (398, 67, 3)):
        c.disc(x, y, r, "f6e6d2")
    far_towers(c)
    turret(c, 178)
    bell(c, 178, 63, 19, c.wave(0.3, 2))
    for side in (-1, 1):
        hall(c, side)
    stairs(c)
    tower(c)
    bell(c, MID, 22, 28, c.wave(0, 3))
    lantern_strings(c)
    c.glow(MID, 90, 46, "fbe0b0", 0.05, above=FLOOR)
    queue(c)
    ground(c)
    rope(c)
    for x in (54, W - 55):
        tall_lantern(c, x)
        c.glow(x, 124, 44, "fbe0b0", 0.05, above=FLOOR)
        c.glow(x, FLOOR + 9, 72, "fbe0b0", 0.04, squash=0.2)
