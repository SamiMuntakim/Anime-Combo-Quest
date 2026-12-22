"""The training yard: a quiet morning behind the dojo."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, blend, noise

NOTE = "The training yard: a quiet morning behind the dojo."
SEED, FRAMES, MS = 4, 1, 0
# Blossom on the wind.
DRIFT = {"count": 16, "colors": ["d99aa4", "c47c8e", "e8bcb8"], "size": 2, "fall": 16, "side": -14, "sway": 10}

SKY = ["4f7f92", "5c8d9c", "6b9ba5", "7ca9ad", "8fb6b3", "a3c2b7"]
WOOD = ["3e2a2a", "523630", "684538", "7e5642"]


def tree(c, x, y, size, seed, ramp):
    """Round heaps of leaves on a bent trunk."""
    c.poly([(x - 5, y), (x - 2, y - 40), (x + 8, y - 70), (x + 13, y - 68), (x + 5, y - 38), (x + 6, y)], "4a3230")
    c.line(x - 5, y, x - 2, y - 40, "6d4a40")
    c.line(x + 2, y - 44, x - 20, y - 66, "4a3230", 3)
    dice = Random(seed)
    heaps = [
        (x + size * dice.uniform(-1.05, 1.05), y - 88 + size * dice.uniform(-0.55, 0.3), size * dice.uniform(0.28, 0.48))
        for _ in range(22)
    ]
    heaps.sort(key=lambda h: -h[1])
    rag = (noise(seed, 6, 5) - 0.5) * 7
    for shade, dy, shrink in ((0, 4, 0), (1, 0, 1), (2, -3, 4), (3, -5, 8)):
        mask = np.zeros((H, W), bool)
        for hx, hy, r in heaps:
            mask |= np.sqrt((XX - hx + shade) ** 2 + ((YY - hy - dy) * 1.25) ** 2) + rag < r - shrink
        c.fill(mask & (YY < FLOOR), ramp[shade])


def dojo(c):
    c.rect(348, 78, W, FLOOR, "a39b86")
    c.bands((XX >= 348) & (YY >= 78) & (YY < 150), noise(6, 60, 12), ["9a927f", "a39b86", "aba38c"])
    for x, y, w, h, n in ((362, 98, 44, 44, 3), (416, 98, 60, 60, 4), (486, 98, 60, 60, 4)):
        c.rect(x - 2, y - 2, x + w, y + h, WOOD[0])
        for k in range(n):
            a = x + k * w // n
            c.rect(a, y, a + w // n - 2, y + h - 1, "c2b691" if (k + x) % 3 else "b3a684")
        for yy in range(y + 10, y + h, 11):
            c.line(x, yy, x + w - 1, yy, "8a7a62")
    c.rect(416, 98, 444, 158, "3a2c30")  # one door stands open
    c.rect(420, 104, 440, 158, "4d3b38")
    for x in (346, 410, 480, 550):
        c.rect(x, 76, x + 4, FLOOR, WOOD[1])
        c.line(x, 76, x, FLOOR, WOOD[3])
    c.rect(340, 158, W, 164, WOOD[2])
    c.line(340, 158, W, 158, "9a6e52")
    c.rect(340, 165, W, FLOOR, WOOD[0])
    for x in range(346, W, 30):
        c.rect(x, 165, x + 3, FLOOR, WOOD[1])
    c.roof(470, 52, 300, 28, "c08a5c", "4b5a64", "3a4852", "6d7f86", "2a2628", ridge=0.7)
    c.rect(408, 44, 548, 54, "7d7867")
    for x in range(408, 549, 20):
        c.rect(x, 44, x + 2, 54, WOOD[1])
    c.roof(478, 26, 170, 20, "c08a5c", "4b5a64", "3a4852", "6d7f86", "2a2628")


def wall(c):
    """A white garden wall with a tiled top."""
    c.bands((XX < 346) & (YY >= 134) & (YY < FLOOR), 0.6 - (YY - 134) / 80 + (noise(9, 34, 8) - 0.5) * 0.5, ["85806f", "938c78", "a09883"])
    c.rect(0, 166, 346, FLOOR, "6f6a60")
    for x in range(0, 346, 17):
        c.line(x, 166, x, FLOOR, "5b5750")
    c.line(0, 166, 346, 166, "8d8876")
    c.rect(0, 126, 346, 133, "4b5a64")
    c.line(0, 125, 346, 125, "6d7f86")
    c.line(0, 134, 346, 134, "2f3238")
    for x in range(0, 346, 6):
        c.line(x, 126, x, 133, "3a4852")


def dummy(c, x, y):
    """Straw on a post, tied with rope, much hit."""
    c.rect(x - 2, y - 58, x + 2, y, WOOD[1])
    c.rect(x - 19, y - 42, x + 19, y - 38, WOOD[2])
    c.line(x - 19, y - 42, x + 19, y - 42, WOOD[3])
    c.bands((np.abs(XX - x) <= 9 - (np.abs(YY - (y - 32)) > 12)) & (np.abs(YY - (y - 32)) <= 14), noise(x, 3, 20), ["8a6c3f", "a3834c", "b7975c"])
    c.bands((XX - x) ** 2 + (YY - y + 53) ** 2 <= 40, noise(x + 1, 3, 9), ["8a6c3f", "a3834c", "b7975c"])
    c.rect(x - 6, y - 56, x + 6, y - 54, "7e3a3c")
    for yy in (y - 42, y - 32, y - 22):
        c.rect(x - 9, yy, x + 9, yy + 1, "6b4034")
    c.disc(x, y - 32, 4, "7e3a3c")
    c.disc(x, y - 32, 2, "a3834c")


def rack(c, x, y):
    c.rect(x, y - 34, x + 2, y, WOOD[1])
    c.rect(x + 48, y - 34, x + 50, y, WOOD[1])
    for yy in (y - 30, y - 12):
        c.rect(x - 2, yy, x + 52, yy + 2, WOOD[2])
        c.line(x - 2, yy, x + 52, yy, WOOD[3])
    for k, long in enumerate((52, 46, 56, 44, 50)):
        a = x + 7 + k * 9
        c.line(a, y - 2, a + 2, y - long, "9a7a56" if k % 2 else "7a5a44", 2)
        if k % 2 == 0:
            c.poly([(a, y - long), (a + 2, y - long - 9), (a + 5, y - long)], "aab4b0")
        else:
            c.rect(a, y - 24, a + 3, y - 18, "7e3a3c")


def ground(c):
    floor = YY >= FLOOR
    depth = (YY - FLOOR) / (H - FLOOR)
    c.bands(floor, 0.25 + depth * 0.5 + (noise(44, 110, 8, 2) - 0.5) * 0.7, ["857660", "8e7e66", "97866c", "a08e72"])
    dice = Random(3)
    for k in range(9):  # raked lines
        base = FLOOR + 14 + int(148 * (k / 9) ** 1.5)
        for x in range(0, W):
            y = base + round(2.4 * math.sin(x / 38 + k * 0.7))
            c.dot(x, y, "79694f" if (x // 9 + k) % 5 else "857660")
            c.dot(x, y + 1, "ad9b7e")
    for _ in range(110):
        x, y = dice.randrange(W), dice.randrange(FLOOR + 8, H)
        c.line(x, y, x + dice.randrange(2, 12), y, dice.choice(["7d6d57", "aa987a"]))
    for _ in range(46):  # fallen petals
        x, y = dice.randrange(0, 330), dice.randrange(FLOOR + 6, H)
        c.rect(x, y, x + 1, y, dice.choice(["c98d94", "b57c86"]))
    for _ in range(70):  # grass along the wall
        x = dice.randrange(W)
        c.line(x, FLOOR + 2, x + dice.randrange(-2, 3), FLOOR - dice.randrange(1, 6), dice.choice(["5d7a4c", "4a6644", "78925a"]))
    c.rect(0, FLOOR + 1, W, FLOOR + 2, "5d7a4c")
    c.line(0, FLOOR + 3, W, FLOOR + 3, "6a5c4a")


def draw(c):
    c.bands(YY < 140, YY / 128, SKY)
    cloud = noise(15, 90, 14, 3)
    c.fill((cloud > 0.57) & (YY < 110), "a3c2b7")
    c.fill((cloud > 0.62) & (YY < 110), "bccfbf")
    for seed, base, tall, color, rim in ((71, 128, 62, "7097a0", "82a8ac"), (75, 136, 44, "567f86", "668f90")):
        sky = base - tall * noise(seed, 88, 900, 3)[0]
        c.fill((YY >= sky[None, :]) & (YY < 140), color)
        c.fill((YY >= sky[None, :]) & (YY < sky[None, :] + 2), rim)
    tree(c, 226, 140, 34, 90, ["39583f", "4a6c48", "5d8052", "76955e"])
    tree(c, 310, 140, 30, 91, ["39583f", "4a6c48", "5d8052", "76955e"])
    wall(c)
    dojo(c)
    tree(c, 60, FLOOR + 2, 56, 92, ["7e4a5c", "a0607a", "bf7f90", "d8a3a8"])
    c.tint(YY < FLOOR, "2f3a48", 0.3)
    ground(c)
    rack(c, 126, FLOOR + 5)
    dummy(c, 236, FLOOR + 6)
    dummy(c, 300, FLOOR + 6)
    c.tint(YY >= FLOOR, "4a4450", 0.18)
    c.tint(((XX - 60) / 100) ** 2 + ((YY - 196) / 14) ** 2 + (noise(5, 10, 6) - 0.5) < 1, "4a4450", 0.3)
