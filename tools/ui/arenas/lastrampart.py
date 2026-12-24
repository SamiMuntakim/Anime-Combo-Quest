"""The Last Rampart: red roofs in front of an enormous wall, and two giants who peep over it."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, blend, noise

NOTE = "The Last Rampart: red roofs, a very big wall and giants who peep over it."
SEED, FRAMES, MS = 17, 4, 420
# Scraps of white paper. Nobody in town knows where they come from.
DRIFT = {"count": 12, "colors": ["f0e8d8", "d8d2cc", "c2c4cc"], "size": 2, "fall": 11, "side": 8, "sway": 14}

SKY = ["34527a", "42648a", "557898", "6d8ca2", "8a9fa6", "a8aea4", "c0b8a0", "cfbf9e"]
STONE = ["5c5662", "67606a", "726a70", "7d7474", "8a807a"]
TOP = 74  # of the wall
GATE = 288


def clouds(c):
    """Long flat clouds, lit from below."""
    dice = Random(3)
    for x, y, w in ((60, 22, 120), (330, 14, 150), (250, 44, 90), (520, 36, 110), (440, 56, 60), (10, 50, 70)):
        for k in range(7):
            a = x + dice.randrange(-10, 10) + abs(k - 3) * w // 14 - w // 2
            b = a + w - abs(k - 3) * w // 7 - dice.randrange(14)
            c.line(a, y + k - 3, b, y + k - 3, "c9b9a6" if k > 4 else "9fb0b6" if k > 2 else "8ba3b0")


def giant(c, x, big, skin, hair, blink, look):
    """A head from the nose up and eight fingers, holding on to the edge of the wall."""
    lit, mid, dark = skin
    r = 34 if big else 25
    y = TOP - (r // 2) + 2
    c.disc(x, y, r, dark, 0.92)
    c.disc(x - 2, y + 1, r - 2, mid, 0.92)
    c.disc(x - r // 4, y - r // 8, r // 2, lit, 0.7)
    if big:  # a thatch of hair with a bird's nest in it
        for k in range(-r, r + 1, 3):
            up = int(math.sqrt(max(0, r * r - k * k)) * 0.92)
            long = 8 + (k * 7) % 6
            c.line(x + k, y - up - 3, x + k + 2, y - up + long, hair[0] if k % 2 else hair[1], 3)
        c.rect(x + 6, y - r - 4, x + 19, y - r, "6b5238")
        c.line(x + 5, y - r - 5, x + 20, y - r - 5, "8f7048")
        c.disc(x + 11, y - r - 7, 2, "d8c9a8")
        c.dot(x + 14, y - r - 7, "b8863c")
    else:  # two bunches
        for side in (-1, 1):
            c.disc(x + side * (r + 3), y - 6, 8, hair[1])
            c.disc(x + side * (r + 2), y - 8, 5, hair[0])
            c.rect(x + side * (r - 3) - 1, y - 10, x + side * (r - 3) + 1, y - 5, "a8503c")
        for k in range(-r + 2, r - 1, 2):
            up = int(math.sqrt(max(0, r * r - k * k)) * 0.92)
            c.line(x + k, y - up - 1, x + k, y - up + 7 + (k * k) % 4, hair[0] if k % 4 else hair[1], 2)
    # Eyes: wide, a bit worried, looking down at the square.
    e = r // 3 + 1
    for side in (-1, 1):
        ex, ey = x + side * e, y + 3
        if blink:
            c.line(ex - 5, ey + 1, ex + 5, ey + 1, dark, 2)
        else:
            c.disc(ex, ey, r // 6 + 1, "e6dfcc", 1.1)
            c.disc(ex + look, ey + 2, 2, "3c3440")
        c.line(ex - 4, ey - 9 - side * 2, ex + 4, ey - 9 + side * 2, hair[1], 2)
    c.disc(x, y + r // 2, 5 if big else 4, dark, 0.8)
    c.disc(x - 1, y + r // 2 - 1, 4 if big else 3, lit, 0.8)
    return y


def fingers(c, x, big, skin):
    lit, mid, dark = skin
    w = 8 if big else 6
    for side in (-1, 1):
        for k in range(4):
            fx = x + side * ((45 if big else 34) + k * (w + 1))
            low = TOP + (6, 9, 8, 4)[k] - (0 if big else 2)
            c.rect(fx - w // 2 - 1, TOP - 5, fx + w // 2 + 1, low - 2, dark)
            c.disc(fx, TOP - 5, w // 2 + 1, dark)
            c.disc(fx, low - 3, w // 2 + 1, dark)
            c.rect(fx - w // 2, TOP - 5, fx + w // 2 - 1, low - 3, mid)
            c.disc(fx, TOP - 5, w // 2 - 1, lit)
            c.disc(fx, low - 3, w // 2 - 1, mid)
            c.rect(fx - w // 2 + 1, TOP - 4, fx - 1, low - 5, lit)
            c.rect(fx - 1, low - 4, fx + 1, low - 2, "dcb79c")


def wall(c):
    """Rows of great blocks, darker near the ground, with battlements on top."""
    body = (YY >= TOP) & (YY < FLOOR)
    shade = 0.72 - (YY - TOP) / 190 + (noise(31, 70, 24, 2) - 0.5) * 0.5
    c.bands(body, shade, STONE)
    dice = Random(9)
    row = 0
    for y in range(TOP + 8, FLOOR, 13):
        c.line(0, y, W, y, "564f5c")
        c.line(0, y + 1, W, y + 1, "7b7276")
        x = -20 + (row % 2) * 17
        while x < W:
            c.line(x, y, x, y + 12, "564f5c")
            if dice.random() < 0.12:
                c.rect(x + 3, y + 3, x + 14, y + 9, dice.choice(["7f7676", "655e6a"]))
            x += dice.randrange(28, 40)
        row += 1
    c.rect(0, TOP, W, TOP + 6, "8f857e")
    c.line(0, TOP, W, TOP, "b5a894")
    c.line(0, TOP + 7, W, TOP + 7, "4e4856")
    for x, long in ((36, 40), (222, 30), (398, 34), (540, 46)):  # ivy
        leaves = Random(x)
        for k in range(long * 2):
            t = k / (long * 2)
            r = 1 + round((1 - t) * 2)
            c.disc(x + leaves.uniform(-1, 1) * (11 - 8 * t), TOP + 8 + t * long, r, "4f6a50" if k % 3 else "64805a", 0.8)


def battlements(c):
    for x in range(-6, W, 24):
        if any(abs(x + 7 - g) < s for g, s in ((168, 74), (430, 54))):
            continue  # pushed over by somebody's fingers, by accident
        c.rect(x, TOP - 11, x + 13, TOP, "7d7474")
        c.line(x, TOP - 11, x + 13, TOP - 11, "b5a894")
        c.line(x + 13, TOP - 10, x + 13, TOP - 1, "5c5662")


def cannon(c, x, y, side):
    """Short and fat, on a small cart."""
    c.poly([(x - side * 8, y - 9), (x + side * 13, y - 15), (x + side * 15, y - 9), (x - side * 6, y - 2)], "3f3c48")
    c.line(x - side * 7, y - 9, x + side * 13, y - 15, "7a7682", 1)
    c.line(x + side * 13, y - 16, x + side * 15, y - 8, "5a5763", 2)
    c.disc(x, y - 3, 4, "5a4334")
    c.disc(x, y - 3, 2, "8a6a4a")


def tower(c, x):
    c.bands((XX >= x - 22) & (XX < x + 22) & (YY > 38) & (YY < FLOOR), 0.85 - (XX - x + 22) / 60 + (noise(44, 20, 10) - 0.5) * 0.3, STONE)
    for y in range(48, FLOOR, 12):
        c.line(x - 22, y, x + 21, y, "564f5c")
        for k in range(3):
            c.line(x - 14 + k * 13 + (y // 12 % 2) * 6, y, x - 14 + k * 13 + (y // 12 % 2) * 6, y + 11, "564f5c")
    c.rect(x - 27, 34, x + 26, 44, "7d7474")
    c.line(x - 27, 34, x + 26, 34, "b5a894")
    c.line(x - 27, 45, x + 26, 45, "4e4856")
    for k in range(-27, 24, 13):
        c.rect(x + k, 26, x + k + 7, 34, "7d7474")
        c.line(x + k, 26, x + k + 7, 26, "b5a894")
    for y in (62, 96):
        c.rect(x - 4, y, x + 3, y + 13, "3c3644")
        c.rect(x - 2, y + 3, x + 1, y + 12, "d8a45c")
    c.rect(x - 1, 2, x + 1, 26, "5a4334")
    w = c.wave(x / 90, 2)
    c.poly([(x + 2, 3), (x + 26, 6 + w), (x + 22, 10 + w), (x + 26, 15 + w), (x + 2, 14)], "a04a3e")
    c.line(x + 2, 3, x + 24, 6 + w, "c4684e")


def guards(c):
    """How big the wall is: this big."""
    for x, coat in ((300, "55704f"), (326, "a04a3e"), (40, "55704f")):
        c.rect(x - 1, TOP - 7, x + 1, TOP - 1, coat)
        c.rect(x - 1, TOP - 10, x + 1, TOP - 8, "caa08c")
        c.line(x - 1, TOP - 11, x + 1, TOP - 11, "5a4334")


def gate(c):
    """Shut, chained and barred from the inside."""
    x = GATE
    c.rect(x - 42, 92, x + 42, FLOOR, "7d7474")
    c.disc(x, 104, 42, "7d7474", 0.55)
    c.rect(x - 34, 100, x + 34, FLOOR, "3c3644")
    c.disc(x, 104, 34, "3c3644", 0.55)
    c.rect(x - 31, 101, x + 31, FLOOR, "6a4c3c")
    c.disc(x, 104, 31, "6a4c3c", 0.5)
    for k in range(-24, 30, 8):
        c.line(x + k, 92, x + k, FLOOR, "553c34")
    c.line(x, 88, x, FLOOR, "3c3644", 2)
    for y in (108, 140):
        c.rect(x - 34, y, x + 34, y + 8, "5a5763")
        c.line(x - 34, y, x + 34, y, "8d8892")
        for k in range(-28, 30, 14):
            c.dot(x + k, y + 4, "b5a894")
    # A plank over plank over plank: he really means it.
    for x0, y0, x1, y1 in ((-36, 122, 36, 130), (-36, 134, 34, 124), (-34, 158, 36, 152)):
        c.line(x + x0, y0, x + x1, y1, "553c34", 6)
        c.line(x + x0, y0 - 2, x + x1, y1 - 2, "94704e", 2)
    c.disc(x, 129, 7, "8a6a3c")
    c.disc(x, 128, 5, "b8914e")
    c.rect(x - 1, 127, x + 1, 131, "3c3644")


def pulley(c):
    """A beam on the wall with a lift on ropes; the lift goes up and down a little."""
    x = 348
    c.line(x, TOP, x + 18, TOP - 16, "5a4334", 3)
    c.line(x - 6, TOP - 14, x + 26, TOP - 18, "5a4334", 3)
    c.line(x - 6, TOP - 15, x + 26, TOP - 19, "8a6a4a", 1)
    y = 112 + c.wave(0, 3)
    for rope in (x + 10, x + 30):
        c.line(x + 20, TOP - 10, rope, y, "a08a64")
    c.disc(x + 20, TOP - 13, 4, "4a4652")
    c.disc(x + 20, TOP - 13, 2, "9a8a6a")
    c.rect(x + 6, y, x + 34, y + 3, "8a6a4a")
    c.line(x + 6, y, x + 34, y, "b8966a")
    c.rect(x + 9, y - 9, x + 18, y - 1, "94704e")
    c.line(x + 9, y - 9, x + 18, y - 9, "c0a070")
    c.rect(x + 22, y - 6, x + 30, y - 1, "7a5a40")


def house(c, x, w, tall, ramp, seed):
    """Half-timbered, with a steep red roof. Stands on the edge of the square."""
    dice = Random(seed)
    lit, tile, dark = ramp
    y = FLOOR - tall
    c.rect(x, y, x + w, FLOOR, "b09c80")
    c.rect(x + w - w // 5, y, x + w, FLOOR, "96846f")
    for k in (0, w // 2, w):
        c.line(x + k, y, x + k, FLOOR, "5e4438", 2)
    c.line(x, y + tall // 2, x + w, y + tall // 2, "5e4438", 2)
    c.line(x, y + tall // 2, x + w // 2, y, "5e4438")
    for k in range(2):
        a = x + w // 4 + k * w // 2 - 4
        c.rect(a - 1, y + tall // 2 + 5, a + 8, y + tall // 2 + 15, "5e4438")
        c.rect(a, y + tall // 2 + 6, a + 7, y + tall // 2 + 14, "d8a45c" if dice.random() < 0.7 else "6f7f8c")
        c.line(a + 3, y + tall // 2 + 6, a + 3, y + tall // 2 + 14, "5e4438")
        c.rect(a - 1, y + tall // 2 + 16, a + 8, y + tall // 2 + 17, "6d8758")
    high = w * 5 // 8
    for k in range(high + 1):
        inset = (w // 2 + 5) * k // high
        a, b, yy = x - 5 + inset, x + w + 5 - inset, y - k
        c.line(a, yy, b, yy, dark if k % 4 == 0 else tile)
        c.line(a, yy, a + 2, yy, lit)
        for q in range(a + 3 + (k // 4 % 2) * 3, b, 6):
            c.dot(q, yy, dark)
    c.line(x - 5, y + 1, x + w + 5, y + 1, "4a3038")


def smoke(c, x, y, seed):
    """A chimney with round puffs that rise one place each turn."""
    c.rect(x - 4, y, x + 4, y + 16, "74584e")
    c.line(x - 5, y, x + 5, y, "9a7a68", 2)
    for k in range(4):
        t = (k + c.phase) / 4
        c.disc(x + 3 + t * 14 + math.sin(t * 7 + seed) * 3, y - 5 - t * 34, 3 + t * 5 - max(0, t - 0.75) * 22, blend("c8c4bc", "97a3a4", t), 0.8)


def ground(c):
    """Cobbles, and one very large footprint."""
    ramp = ["6b6268", "726970", "665e66", "786e70", "6f666c"]
    edges = c.slabs(ramp, "544c58", "827878", 33, vanish=40, across=17, first=7, grow=1.24)
    c.tint(YY >= FLOOR, "8a7468", 0.22)
    dice = Random(12)
    for _ in range(80):
        x, y = dice.randrange(W), dice.randrange(FLOOR + 8, H)
        c.line(x, y, x + dice.randrange(2, 8), y, dice.choice(["5f5660", "857a78"]))
    # The footprint: a sole and five toes, pressed into the stones, with cracks round it.
    parts = [(322, 262, 40, 0.34), (366, 257, 31, 0.42), (412, 243, 10, 0.6), (420, 251, 7, 0.6), (423, 259, 6, 0.6), (421, 266, 6, 0.6), (414, 272, 5, 0.6)]
    def pressed(grow, down):
        out = np.zeros((H, W), bool)
        for x, y, r, q in parts:
            out |= ((XX - x) ** 2 + ((YY - y - down) / q) ** 2) <= (r + grow) ** 2
        return out
    c.tint(pressed(1, 2), "b5a48c", 0.4)
    c.tint(pressed(0, 0), "4a4252", 0.42)
    c.tint(pressed(0, 0) & ~pressed(-2, 2), "3c3644", 0.4)
    for x0, y0, x1, y1 in ((281, 262, 256, 268), (296, 250, 282, 241), (346, 277, 354, 290), (430, 252, 450, 247), (256, 268, 246, 265)):
        c.line(x0, y0, x1, y1, "544c58")
    c.rect(0, FLOOR, W, FLOOR + 2, "94867a")
    c.line(0, FLOOR, W, FLOOR, "b5a48c")
    c.line(0, FLOOR + 3, W, FLOOR + 3, "4e4654")
    return edges


def draw(c):
    c.bands(YY < FLOOR, YY / 100, SKY)
    c.glow(300, 86, 230, "f0d8a0", 0.025, squash=0.5, above=FLOOR)
    clouds(c)

    blink = c.phase == 0.75
    olive, rose = ("c0a488", "a88c78", "7c665f"), ("caa08c", "b0867a", "805f60")
    y = giant(c, 168, True, olive, ("7a6248", "5f4c40"), blink, 1)
    y = giant(c, 430, False, rose, ("a86c4c", "844f42"), False, -1)
    wall(c)
    battlements(c)
    guards(c)
    fingers(c, 168, True, olive)
    fingers(c, 430, False, rose)
    for x, side in ((262, -1), (24, -1), (560, 1)):
        cannon(c, x, TOP - 1, side)
    for x in (72, 516):
        tower(c, x)
    gate(c)
    pulley(c)

    red, rust, wine = ("c4684e", "a04a3e", "7c3838"), ("c87c54", "a65c42", "80443a"), ("b45848", "8f4240", "6c323a")
    smoke(c, 123, 120, 1)
    smoke(c, 480, 122, 4)
    for x, w, tall, ramp, seed in ((92, 40, 34, wine, 1), (150, 36, 28, rust, 2), (398, 38, 28, red, 3), (446, 42, 32, wine, 4)):
        house(c, x, w, tall, ramp, seed)
    c.tint((YY > TOP) & (YY < FLOOR) & (np.abs(XX - GATE) > 48), "8a8890", 0.16)
    for x, w, tall, ramp, seed in ((-22, 54, 48, rust, 5), (38, 48, 38, red, 6), (494, 46, 38, rust, 7), (544, 56, 50, red, 8)):
        house(c, x, w, tall, ramp, seed)
    # Little flags across the square.
    for x0, x1, y0, y1, sag in ((86, 246, 122, 104, 14), (330, 494, 104, 124, 14)):
        for k in range(x1 - x0):
            t = k / (x1 - x0)
            yy = y0 + (y1 - y0) * t + sag * math.sin(math.pi * t)
            c.dot(x0 + k, yy, "5e4e50")
            if k % 14 < 7:
                drop = 7 - 2 * abs(k % 14 - 3)
                c.line(x0 + k, yy + 1, x0 + k, yy + max(1, drop), ("a04a3e", "c0a070", "6d8758")[k // 14 % 3])

    ground(c)
    # Barrels and a coil of rope at the edges, out of everybody's way.
    for x in (112, 124, 462):
        c.rect(x - 5, FLOOR - 11, x + 5, FLOOR + 3, "7a5a40")
        c.line(x - 5, FLOOR - 11, x + 5, FLOOR - 11, "b8966a")
        c.line(x - 5, FLOOR - 7, x + 5, FLOOR - 7, "4a4652")
        c.line(x - 5, FLOOR, x + 5, FLOOR, "4a4652")
    c.disc(448, FLOOR, 7, "8f7a58", 0.5)
    c.disc(448, FLOOR - 2, 5, "b09a70", 0.5)
    c.disc(448, FLOOR - 2, 2, "5e4438", 0.5)
    c.glow(300, 250, 260, "f0d0a0", 0.014, squash=0.3)
