"""The raid lair: the inside of a volcano, wide open in the middle for the boss."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, noise

NOTE = "The raid lair: inside a volcano, open in the middle for the boss."
SEED, FRAMES, MS = 2, 4, 280
# Embers going up.
DRIFT = {"count": 26, "colors": ["ff9a3c", "e8602a", "ffcc70"], "size": 2, "fall": -30, "side": 6, "sway": 9}

ROCK = ["170d18", "20121f", "2b1827", "38202e", "482a36"]
LAVA = ["7a1f1a", "a8321a", "d2521c", "ee7f2a", "ffb84e"]


def rock(c, mask, seed, sun, ramp=ROCK, base=0.4):
    grain = noise(seed, 14, 44, 2)
    side = np.roll(grain, 3 * sun, axis=1) - grain
    c.bands(mask, base + side * 1.9 + (noise(seed + 3, 50, 12) - 0.5) * 0.5, ramp)


def cavern(c):
    """Red haze seen through the mouth of the cave, brightest over the lava."""
    away = np.sqrt(((XX - 288) / 1.5) ** 2 + ((YY - 158) * 1.0) ** 2)
    smoke = noise(7, 70, 24, 3)
    c.bands(YY < FLOOR, 1.02 - away / 190 + (smoke - 0.5) * 0.55, ["1c0e1a", "2a121e", "3c1722", "521c24", "6a2424", "842f25"])
    # The far wall of the crater, and a hole far above.
    far = 118 - 34 * noise(9, 46, 900)[0] - 12 * np.abs(np.arange(W) - 288) / 288
    c.fill((YY > far[None, :]) & (YY < 146), "471a24")
    c.fill((YY > far[None, :]) & (YY < far[None, :] + 2), "7a2f28")
    for x, w, top in ((206, 5, 98), (372, 7, 90), (330, 3, 108), (246, 3, 110)):
        fall(c, x, w, top, 146, dim=True)


def fall(c, x, w, y0, y1, dim=False):
    """Lava pouring down."""
    dice = Random(x)
    for k in range(-w - 3, w + 4):
        edge = abs(k) / w
        if edge > 1:
            c.line(x + k, y1 - dice.randrange(4, 12), x + k, y1, LAVA[1])
            continue
        base = LAVA[1] if edge > 0.6 else LAVA[2]
        c.line(x + k, y0 + int(edge * 4), x + k, y1, LAVA[0] if dim and edge > 0.6 else base if not dim else LAVA[1])
        long, start = dice.randrange(12, 24), dice.random()
        for n in range(-1, (y1 - y0) // long + 2):
            y = y0 + (n + start + c.phase) * long
            a, b = max(y0 + 2, int(y)), min(y1, int(y + long * 0.5))
            if a <= b and edge < 0.8:
                c.line(x + k, a, x + k, b, LAVA[2] if dim else LAVA[3] if (k + n) % 4 else LAVA[4])
    # It comes out from under a lip of rock.
    for dx, dy, r in ((-w * 0.7, 1, w * 0.7), (w * 0.6, 0, w * 0.8), (0, -2, w * 0.8)):
        c.disc(x + dx, y0 + dy, r + 1, "2b1827" if not dim else "3c1722", 0.6)
        c.disc(x + dx - 1, y0 + dy - 2, max(1, r - 1), "482a36" if not dim else "521c24", 0.45)


def lake(c):
    c.bands((YY >= 144) & (YY < FLOOR), (YY - 144) / 44 + (noise(12, 40, 4) - 0.5) * 0.4, ["8a2a1c", "a8321a", "be421b", "d2521c"])
    dice = Random(31)
    for _ in range(300):
        t = dice.random()
        y = 145 + int(32 * t)
        x = dice.randrange(-10, W) + c.wave(dice.random(), 1.5 + 2 * t)
        long = 3 + int(t * dice.uniform(4, 20))
        c.line(x, y, x + long, y, dice.choice(["7a1f1a", "ee7f2a", "ee7f2a", "5a1a1c", "ffb84e"]))
    for _ in range(26):  # crusts of cold rock
        t = dice.random()
        y, w = 148 + int(28 * t), 8 + int(t * dice.uniform(8, 34))
        x = dice.randrange(0, W) + c.wave(dice.random(), 1)
        c.poly([(x - w // 2, y), (x - w // 3, y - 2), (x + w // 3, y - 2), (x + w // 2, y), (x + w // 4, y + 2), (x - w // 4, y + 2)], "2b1827")
        c.line(x - w // 3, y - 2, x + w // 3, y - 2, "482a36")


def walls(c):
    """Dark rock closing in from both sides and above."""
    side = noise(21, 400, 26, 2)[:, :1]
    lean = np.clip((110 - YY[:, :1]) / 110.0, 0, 1.6)
    left = 74 + side * 46 + lean * 44
    right = W - 70 - noise(22, 400, 26, 2)[:, :1] * 46 - lean * 44
    rock(c, (XX < left) & (YY < FLOOR), 23, 1)
    rock(c, (XX > right) & (YY < FLOOR), 27, -1)
    c.fill((XX < left) & (XX >= left - 2) & (YY < FLOOR) & (YY > 20), "7a3230")
    c.fill((XX > right) & (XX <= right + 2) & (YY < FLOOR) & (YY > 20), "7a3230")
    # Teeth of rock hanging from the roof.
    teeth = np.full(W, -20.0)
    dice = Random(40)
    for _ in range(46):
        x, w = dice.randrange(W), dice.randrange(7, 22)
        away = abs(x - 288) / 288
        deep = dice.uniform(16, 36) + 44 * away
        teeth = np.maximum(teeth, deep * (1 - (np.abs(np.arange(W) - x) / w) ** 0.8))
    teeth += 12 + 10 * noise(41, 30, 900)[0]
    rock(c, YY < teeth[None, :], 43, 1, base=0.32)
    open_air = (XX > left) & (XX < right)
    c.fill((YY < teeth[None, :]) & (YY >= teeth[None, :] - 1) & open_air, "5a2830")


def chain(c, x0, y0, x1, y1, sag):
    """Great links, broken long ago or still holding."""
    n = int(math.hypot(x1 - x0, y1 - y0) / 7)
    for k in range(n + 1):
        t = k / n
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + sag * math.sin(math.pi * t)
        if k % 2:
            c.rect(x - 1, y - 3, x + 1, y + 3, "120a14")
            c.line(x - 1, y - 3, x - 1, y + 3, "5a3a42")
        else:
            c.rect(x - 3, y - 3, x + 3, y + 3, "120a14")
            c.rect(x - 1, y - 1, x + 1, y + 1, "4a2028")
            c.line(x - 3, y - 3, x + 3, y - 3, "6d464a")


def pillar(c, x, w, top):
    """Carved stone, cracked, with a ring for the chains."""
    c.bands((np.abs(XX - x) <= w) & (YY >= top) & (YY < FLOOR + 5), 0.5 - (XX - x) / w * 0.4 + (noise(x, 9, 12) - 0.5) * 0.4, ROCK)
    for y in (top, top + 14, FLOOR - 8):
        c.rect(x - w - 4, y, x + w + 4, y + 6, "38202e")
        c.line(x - w - 4, y, x + w + 4, y, "7a4a48")
        c.line(x - w - 4, y + 6, x + w + 4, y + 6, "170d18")
    for k in range(3):  # carved marks that glow
        y = top + 34 + k * 24
        c.poly([(x, y - 7), (x + 5, y), (x, y + 7), (x - 5, y)], "a8321a")
        c.poly([(x, y - 4), (x + 3, y), (x, y + 4), (x - 3, y)], "ee7f2a" if c.wave(k / 3) >= 0 else "d2521c")


def ground(c):
    """Black basalt in big plates, with fire in a few of the cracks."""
    dice = np.random.default_rng(5)
    count = 130
    px = dice.uniform(-60, W + 60, count)
    depth = dice.uniform(0, 1, count) ** 1.5
    py = FLOOR + depth * (H - FLOOR + 40)
    floor = YY >= FLOOR
    scale = 0.35 + (YY - FLOOR) / (H - FLOOR) * 0.9  # plates look smaller far away
    first = np.full((H, W), 1e9)
    second = np.full((H, W), 1e9)
    owner = np.zeros((H, W), int)
    warp = (noise(51, 22, 12) - 0.5) * 10
    for i in range(count):
        far = np.sqrt((XX + warp - px[i]) ** 2 + ((YY - py[i]) * 2.7) ** 2) / scale
        closer = far < first
        second = np.where(closer, first, np.minimum(second, far))
        owner = np.where(closer, i, owner)
        first = np.where(closer, far, first)
    tone = dice.random(count)[owner]
    c.bands(floor, 0.2 + tone * 0.6 + (noise(52, 40, 8, 2) - 0.5) * 0.35, ["453339", "4c383e", "543e43", "5c4549"])
    crack = floor & (second - first < 3.4)
    lip = np.roll(crack, 1, axis=0) & ~crack & floor
    c.fill(lip, "6f5254")
    c.fill(crack, "251722")
    hot = noise(53, 60, 26) + np.clip((210 - YY) / 160.0, 0, 0.3)
    c.fill(crack & (hot > 0.64), "7a2a20")
    c.fill(crack & (hot > 0.72) & (second - first < 1.7), "c4481e")
    c.fill(floor & (YY < FLOOR + 3), "6f4a48")
    c.line(0, FLOOR, W, FLOOR, "b0602e")
    c.line(0, FLOOR + 3, W, FLOOR + 3, "251722")


def draw(c):
    cavern(c)
    lake(c)
    c.tint((YY >= 144) & (YY < FLOOR), "2a121e", 0.2)
    walls(c)
    fall(c, 58, 9, 40, FLOOR)
    fall(c, 530, 7, 60, FLOOR)
    c.tint(YY < FLOOR, "180c18", 0.12)
    chain(c, 122, 86, 214, -10, 16)
    chain(c, 454, 86, 362, -10, 16)
    chain(c, 122, 92, 20, 60, 20)
    chain(c, 454, 92, 566, 50, 20)
    pillar(c, 122, 13, 74)
    pillar(c, 454, 13, 74)
    ground(c)
    c.glow(288, 176, 200, "ff7a30", 0.022, above=FLOOR, squash=0.4)
    c.glow(288, 184, 330, "ff7a30", 0.03, squash=0.16)
