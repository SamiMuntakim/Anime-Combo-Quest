"""The Arena: a sandy ring at sunset, full of people."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, blend, noise

NOTE = "The Arena: a colosseum at sunset with a crowd and banners."
SEED, FRAMES, MS = 13, 2, 420
# Confetti.
DRIFT = {"count": 18, "colors": ["d8a24e", "b8505a", "5f86b4", "d9cdb4"], "size": 2, "fall": 22, "side": 5, "sway": 12}

SKY = ["2b2347", "3d2b55", "57345e", "78405f", "9c5259", "bd6b52", "d58d58", "e6b06c"]
WALL = ["3a2838", "4a3340", "5a3f46", "6a4b4c", "7b5a54"]


def bowl(y, bend):
    """Height of a ring of seats: lowest in the middle, higher at the sides."""
    return y - bend * ((np.arange(W) - 288) / 288.0) ** 2


def band(c, top, low, color):
    c.fill((YY >= top[None, :]) & (YY < low[None, :]), color)


def arches(c):
    """The open gallery on top of the wall, with sky behind."""
    top, low = bowl(56, 30), bowl(92, 24)
    band(c, top, low + 14, WALL[1])
    band(c, top, low, WALL[2])
    band(c, top - 4, top, WALL[4])
    band(c, top, top + 1, WALL[1])
    band(c, low - 3, low, WALL[3])
    for x in range(-6, W, 27):
        mid = x + 9
        if not 0 <= mid < W:
            continue
        y0, y1 = top[mid] + 8, low[mid] - 4
        hole = (np.abs(XX - mid) <= 7) & (YY < y1) & (YY >= y0 + 7) | (((XX - mid) ** 2 + (YY - y0 - 7) ** 2) <= 52) & (YY <= y0 + 7)
        c.fill(hole, "2a1c30")
        light = hole & (XX > mid - 3)
        c.bands(light, (YY - y0) / (y1 - y0 + 1), ["78405f", "9c5259", "bd6b52", "d58d58"])
        c.fill(hole & (np.abs(XX - mid) == 7), WALL[1])
        c.rect(mid + 11, y0 - 2, mid + 14, y1, WALL[3])
        c.line(mid + 11, y0 - 2, mid + 11, y1, WALL[4])


def crowd(c):
    """Rows of people, dimmer towards the back. Every other one hops."""
    skins = ["a87860", "8a5e50", "6a4644", "b98a70"]
    shirts = ["6b3448", "3f4a72", "7a5a44", "4a5a58", "704a5e", "8a6a50", "523a5e", "5e6a80"]
    for row in range(6):
        y, bend = 98 + row * 9, 22 - row * 2.4
        seats = bowl(y, bend)
        band(c, seats - 1, bowl(y + 9, bend - 2.4) + 2, blend("2a1c30", "3a2738", row / 5))
        dice = Random(100 + row)
        x = dice.randrange(0, 5)
        dim = 0.5 - row * 0.05
        while x < W - 2:
            if abs(x - 288) < 26 and row > 3:
                x += 7
                continue
            base = int(seats[min(x, W - 1)]) + 1
            shirt = blend(dice.choice(shirts), "2a1c30", dim)
            skin = blend(dice.choice(skins), "2a1c30", dim)
            hair = blend(dice.choice(["2a1c24", "4a3028", "7a5a3a", "3a2a44"]), "2a1c30", dim)
            mood = dice.random()
            hop = 1 if (c.phase > 0) == (mood < 0.3) and mood < 0.6 else 0
            y0 = base - hop
            c.rect(x, y0 + 4, x + 4, y0 + 8, shirt)
            c.rect(x + 1, y0 + 1, x + 3, y0 + 3, skin)
            c.line(x + 1, y0, x + 3, y0, hair)
            if mood < 0.12:  # arms up
                c.line(x - 1, y0 + hop * -1, x - 1, y0 + 4, skin)
                c.line(x + 5, y0 + hop * -1, x + 5, y0 + 4, skin)
            elif mood > 0.965:  # a little flag
                c.line(x + 5, y0 - 5, x + 5, y0 + 4, "4a3340")
                c.rect(x + 6, y0 - 5 + hop, x + 10, y0 - 2 + hop, dice.choice(["8a3a48", "3f5a8a", "a88448"]))
            x += dice.randrange(6, 9)


def banner(c, x, y, w, long, main, trim):
    """Long cloth with a plain diamond on it."""
    s = c.wave(x / 70, 1)
    dark = blend(main, "1a1024", 0.35)
    c.line(x - w // 2 - 3, y, x + w // 2 + 3, y, "b08a52", 2)
    c.poly([(x - w // 2, y + 2), (x + w // 2, y + 2), (x + w // 2 + s, y + long - 6), (x + s, y + long + 2), (x - w // 2 + s, y + long - 6)], main)
    c.poly([(x + w // 2 - 4, y + 2), (x + w // 2, y + 2), (x + w // 2 + s, y + long - 6), (x + w // 2 - 4 + s, y + long - 4)], dark)
    c.line(x - w // 2, y + 2, x - w // 2 + s, y + long - 6, trim)
    c.line(x + w // 2, y + 2, x + w // 2 + s, y + long - 6, trim)
    my = y + long * 0.45
    c.poly([(x, my - 8), (x + 5, my), (x, my + 8), (x - 5, my)], trim)
    c.poly([(x, my - 4), (x + 2, my), (x, my + 4), (x - 2, my)], dark)


def wall(c):
    """The wall round the ring, with the fighters' gate in the middle."""
    top = bowl(150, 9)
    base = np.full(W, FLOOR)
    c.bands((YY >= top[None, :]) & (YY < FLOOR), 0.55 + (noise(3, 30, 6) - 0.5) * 0.7 - (YY - 150) / 90, WALL)
    band(c, top - 3, top, "8d6a5c")
    band(c, top, top + 1, WALL[0])
    band(c, base - 4, base, WALL[1])
    for k, y in enumerate(range(158, 176, 7)):
        c.fill((YY == (y - (7 * ((XX - 288) / 288.0) ** 2).astype(int))) & (YY < FLOOR - 4), WALL[1])
        for x in range(k % 2 * 11, W, 23):
            drop = int(7 * ((x - 288) / 288.0) ** 2)
            c.line(x, y - drop, x, min(FLOOR - 5, y + 6 - drop), WALL[1])
    c.rect(258, 126, 318, FLOOR, WALL[3])
    c.rect(258, 126, 260, FLOOR, WALL[4])
    c.rect(316, 126, 318, FLOOR, WALL[1])
    c.rect(252, 121, 324, 126, "8d6a5c")
    c.line(252, 121, 324, 121, "a98270")
    c.line(252, 126, 324, 126, WALL[0])
    hole = (np.abs(XX - 288) <= 19) & (YY >= 153) & (YY < FLOOR) | ((XX - 288) ** 2 + (YY - 153) ** 2 <= 19.5**2) & (YY <= 153)
    c.fill(hole, "1e1426")
    for x in range(272, 306, 8):
        c.fill(hole & (np.abs(XX - x) <= 0), "54404c")
        c.fill(hole & (XX == x + 1), "33242f")
    for y in (142, 152, 162, 172):
        c.fill(hole & (YY == y), "54404c")
    for x in (238, 338):  # torches by the gate
        c.rect(x - 1, 142, x + 1, 154, "2a1c30")
        c.rect(x - 4, 139, x + 4, 142, "8a6a42")
        s = c.wave(x / 100 + 0.25, 1)
        c.poly([(x - 4, 138), (x + 4, 138), (x + s, 127)], "d9702e")
        c.poly([(x - 2, 138), (x + 2, 138), (x + s, 132)], "f3c062")


def sand(c):
    ramp = ["7d5c4a", "87644e", "916c53", "9a7459"]
    floor = YY >= FLOOR
    depth = (YY - FLOOR) / (H - FLOOR)
    c.bands(floor, 0.3 + depth * 0.45 + (noise(44, 120, 9, 2) - 0.5) * 0.8, ramp)
    dice = Random(12)
    for _ in range(420):  # ripples and footmarks
        y = FLOOR + 6 + int((H - FLOOR - 6) * dice.random() ** 0.9)
        x = dice.randrange(-10, W)
        long = 3 + int((y - FLOOR) / 160 * dice.uniform(6, 34))
        c.line(x, y, x + long, y, dice.choice(["6f5043", "755546", "a88263", "a07a5e"]))
    # A worn chalk ring.
    away = np.sqrt((XX - 288) ** 2 + ((YY - 250) / 0.27) ** 2)
    worn = noise(45, 16, 5) > 0.36
    c.fill((np.abs(away - 224) < 3.2) & worn & (YY > FLOOR + 4), "b89c80")
    c.fill((np.abs(XX - 288) < 2) & worn & (YY > 200) & (YY < 300), "b89c80")
    c.bands(floor & (YY < FLOOR + 14), (YY - FLOOR) / 14, ["573f40", "674a44", "725347"])
    c.line(0, FLOOR, W, FLOOR, "3a2838")


def draw(c):
    c.bands(YY < 130, YY / 104, SKY)
    cloud = noise(17, 120, 8, 2)
    c.fill((cloud > 0.6) & (YY < 80), "9c5259")
    c.fill((cloud > 0.67) & (YY < 80), "d58d58")
    arches(c)
    for x in range(20, W, 67):  # flags on the rim
        y = int(bowl(56, 30)[x]) - 4
        s = c.wave(x / 80, 2)
        c.line(x, y - 22, x, y, WALL[1])
        color = "8a3a48" if x < 288 else "3f5a8a"
        c.poly([(x + 1, y - 22), (x + 17, y - 18 + s), (x + 1, y - 13)], color)
    crowd(c)
    wall(c)
    c.tint(YY < FLOOR, "2a1c30", 0.14)
    for x, long in ((60, 58), (150, 50), (426, 50), (516, 58)):
        y = int(bowl(94, 22)[x])
        red = x < 288
        banner(c, x, y, 24, long, "7e3040" if red else "34507e", "c79a58")
    sand(c)
    for x in (238, 338):
        c.glow(x, 136, 40, "ff9a40", 0.03, above=FLOOR)
    c.glow(288, 262, 260, "f0b880", 0.02, squash=0.27)
