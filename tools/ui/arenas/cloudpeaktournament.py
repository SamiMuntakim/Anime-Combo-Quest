"""Cloudpeak Tournament: a ring above the clouds, a giant gong, floating islands."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, blend, noise

NOTE = "Cloudpeak Tournament: a ring above the clouds, a giant gong and a golden sky."
SEED, FRAMES, MS = 11, 4, 260
# Confetti for every fighter, whoever wins.
DRIFT = {"count": 16, "colors": ["f6dc9a", "e08a5a", "9cc4c0"], "size": 2, "fall": 11, "side": 12, "sway": 12}

SKY = ["6a3d5c", "87485c", "a5585a", "bf6d56", "d38656", "e2a05e", "edb970", "f4cf8a"]
CLOUD = ["b9785f", "cf9268", "e0ab76", "edc48c", "f6dca8"]
ROCK = ["4a3148", "5e3f50", "765058", "8e6660", "a9806c"]
GRASS = ["5c7452", "7c9258", "a4ac62"]
WOOD = ["4a2434", "6c2f36", "8e3f3a", "b25a44"]


def sun(c, x, y):
    c.glow(x, y, 104, "ffe6a8", 0.06, above=FLOOR)
    c.disc(x, y, 31, "f8dc9c")
    c.disc(x, y, 27, "fff0c4")


def streaks(c):
    """Long thin clouds high up."""
    dice = Random(5)
    for _ in range(15):
        x, y, long = dice.randrange(-40, W), dice.randrange(14, 88), dice.randrange(40, 130)
        color = blend(SKY[min(7, y // 18 + 1)], "ffe2a4", 0.32)
        for k in range(3):
            c.line(x + k * 9 + dice.randrange(6), y + k, x + long - k * 13, y + k, color)


def puffs(c, y, size, seed, ramp, drift):
    """One bank of the cloud sea: round tops, lit from the sun's side, flat below."""
    dice = Random(seed)
    x = -20
    while x < W + 30:
        r = dice.uniform(0.6, 1.25) * size
        at = y - r * 0.25 + c.wave(dice.random(), drift)
        c.disc(x, at, r, ramp[2], 0.62)
        c.disc(x - r * 0.12, at - r * 0.12, r * 0.86, ramp[1], 0.6)
        c.disc(x - r * 0.24, at - r * 0.24, r * 0.6, ramp[0], 0.55)
        x += r * dice.uniform(0.85, 1.35)
    c.fill((YY >= y) & (YY < FLOOR), ramp[2])


def island(c, x, y, w, deep, seed):
    """Rock hanging in the air: grass on top, a ragged point below."""
    rag = noise(seed, 8, 900, 2)[0]
    away = np.abs(np.arange(W) - x) / (w / 2)
    low = y + deep * np.clip(1 - away**1.3, 0, 1) * (0.6 + 0.7 * rag)
    body = (away[None, :] < 1) & (YY >= y) & (YY < low[None, :])
    grain = noise(seed + 1, 7, 24, 2)
    side = np.roll(grain, 2, axis=1) - grain
    c.bands(body, 0.62 + side * 1.6 - (YY - y) / deep * 0.35 - (XX - x) / w * 0.5, ROCK)
    c.rect(x - w // 2, y - 3, x + w // 2, y + 1, GRASS[1])
    c.line(x - w // 2 + 1, y - 4, x + w // 2 - 1, y - 4, GRASS[2])
    dice = Random(seed)
    for _ in range(w // 5):
        gx = dice.randrange(x - w // 2, x + w // 2)
        c.line(gx, y + 1, gx, y + dice.randrange(2, 7), GRASS[dice.randrange(2)])


def hazed(c, color, amount, paint):
    """Tints what `paint` draws, and nothing around it, so it sinks into the sky."""
    before = np.array(c.img)
    paint()
    c.tint(np.any(np.array(c.img) != before, axis=2), color, amount)


def fans(c, x0, x1):
    """Everybody's friends, at the edge of the ring."""
    dice = Random(x0)
    x = x0
    while x < x1 - 4:
        hop = 1 if c.wave(dice.random(), 1) > 0 else 0
        y = FLOOR - 12 - dice.randrange(4) - hop
        shirt = dice.choice(["8e4a4c", "4f7476", "b07848", "6e4c68"])
        c.rect(x, y - 1, x + 5, y + 3, "4a2c38")
        c.rect(x, y + 4, x + 5, FLOOR, shirt)
        c.rect(x + 1, y, x + 4, y + 3, dice.choice(["b8755a", "a0604c", "7e4a40"]))
        c.line(x + 1, y - 1, x + 4, y - 1, dice.choice(["4a2c38", "7a4a3c", "c89a5c"]))
        if dice.random() < 0.3:
            c.line(x - 1, y - 2, x - 1, y + 5, shirt)
            c.line(x + 6, y - 2, x + 6, y + 5, shirt)
        x += dice.randrange(7, 10)


def pine(c, x, y, tall):
    c.line(x, y, x, y - tall, ROCK[0])
    for k in range(4):
        w = tall * (0.42 - k * 0.08)
        top = y - tall * (0.22 + k * 0.24)
        c.poly([(x - w, top), (x, top - tall * 0.3), (x + w, top)], GRASS[0])
        c.line(x - w + 1, top - 1, x - 1, top - tall * 0.26, GRASS[1])


def pavilion(c, x, y, w, tiers):
    for i in range(tiers):
        a, b = x - w // 2 + i * 5, x + w // 2 - i * 5
        c.rect(a, y - 13, b, y, "6e4048")
        c.windows(a + 4, y - 10, b - a - 7, 8, max(2, (b - a) // 9), 1, ["d98e4e", "f0bb66", "ffe09a"], WOOD[0])
        for k in (a, b - 1):
            c.rect(k, y - 13, k + 1, y, WOOD[2])
        c.roof(x, y - 22, b - a + 18, 10, "7fa79a", "3f6a6c", "2f5058", "a4c4a8", "3a2436")
        y -= 22
    c.line(x, y - 6, x, y, "f0c878")


def fall(c, x, y, long):
    """Water that runs off an island and turns to mist."""
    for k in range(4):
        for yy in range(int(y), int(y + long)):
            fade = (yy - y) / long
            if (yy * 7 + k * 5) % 11 > fade * 11:
                c.dot(x + k, yy, "f6e6c4" if (yy + k * 3 + int(c.phase * 8)) % 8 < 3 else "b9c4b4")


def gong(c, x, y, r):
    """Bigger than any house here, in a red frame."""
    for side in (-1, 1):
        px = x + side * (r + 16)
        c.poly([(px - 5, y - r - 14), (px + 5, y - r - 14), (px + 7, FLOOR), (px - 7, FLOOR)], WOOD[2])
        c.line(px - 5, y - r - 14, px - 7, FLOOR, WOOD[3], 2)
        c.line(px + 5, y - r - 14, px + 7, FLOOR, WOOD[0], 2)
        c.rect(px - 12, FLOOR - 9, px + 12, FLOOR, ROCK[2])
        c.line(px - 12, FLOOR - 9, px + 12, FLOOR - 9, ROCK[4])
        for yy in (y - r + 2, y + r - 8):
            c.rect(px - 6, yy, px + 6, yy + 2, "e0a850")
    c.rect(x - r - 26, y - r - 14, x + r + 26, y - r - 9, WOOD[2])
    c.line(x - r - 26, y - r - 9, x + r + 26, y - r - 9, WOOD[0])
    c.roof(x, y - r - 31, r * 2 + 84, 15, "e0a850", "7c3440", "5a2638", "c47a4c", "3a1c30")
    for side in (-1, 1):  # ropes
        c.line(x + side * 22, y - r - 9, x + side * 19, y - r + 6, "f0d8a0", 2)
    c.disc(x + 2, y + 3, r + 1, "4a2a3a")
    for size, color in ((r, "8a5632"), (r - 2, "c08a42"), (r - 5, "a87038"), (r - 8, "cc9848"), (r - 18, "b88240"), (r - 20, "d8a854"), (r - 31, "a87038"), (r - 33, "e8c070")):
        c.disc(x, y, size, color)
    away = np.sqrt((XX - x) ** 2 + (YY - y) ** 2)
    turn = np.arctan2(YY - y, XX - x)
    # The light walks round the metal, a little with every frame.
    gleam = np.abs(np.angle(np.exp(1j * (turn + 2.3 + 0.1 * c.wave(0))))) < 0.24
    c.tint(gleam & (away < r - 2) & (away > r - 31), "fff0c0", 0.42)
    c.tint((np.abs(np.angle(np.exp(1j * (turn - 0.85)))) < 0.7) & (away < r - 2), "6a3438", 0.22)
    for k in range(16):  # studs
        a = k * math.pi / 8
        c.rect(x + (r - 13) * math.cos(a) - 1, y + (r - 13) * math.sin(a) - 1, x + (r - 13) * math.cos(a), y + (r - 13) * math.sin(a), "f4d890")


def stall(c, x, w, main, goods):
    """A food stall with a striped roof, warm inside, and steam."""
    y = FLOOR
    a, b = x - w // 2, x + w // 2
    c.rect(a + 2, y - 42, b - 2, y, "6a3a3c")
    c.rect(a + 5, y - 38, b - 5, y - 17, "e2a45c")
    c.rect(a + 9, y - 34, b - 9, y - 17, "f2c67c")
    for k in range(a + 10, b - 8, 11):  # jars and pots
        c.rect(k, y - 24, k + 6, y - 17, goods)
        c.line(k, y - 24, k + 6, y - 24, "fbe4b0")
    c.rect(a, y - 17, b, y, WOOD[2])
    c.line(a, y - 17, b, y - 17, "e0a868")
    for k in range(a + 6, b, 9):
        c.line(k, y - 15, k, y, WOOD[1])
    cols = 7
    for k in range(cols):
        l, m = a - 6 + k * (w + 12) / cols, a - 6 + (k + 1) * (w + 12) / cols
        t0, t1 = a + 3 + k * (w - 6) / cols, a + 3 + (k + 1) * (w - 6) / cols
        color = main if k % 2 == 0 else "f0d8ae"
        c.poly([(t0, y - 56), (t1, y - 56), (m, y - 41), (l, y - 41)], color)
        c.disc((l + m) / 2, y - 41, (m - l) / 2 - 0.5, blend(color, "5a2a3a", 0.18), 0.7)
    c.line(a + 3, y - 57, b - 3, y - 57, "f6e2b8")
    for k in range(5):  # steam
        rise = (k / 5 + c.phase / 5) % 1
        c.disc(x + 5 * math.sin(rise * 7 + x), y - 60 - rise * 22, 4 * (1 - rise * 0.7), blend("f6e0b4", "c98a62", rise), 0.8)


def booth(c, x):
    """The commentator's high desk, with a very large horn."""
    y = FLOOR
    for k in (-15, 15):
        c.line(x + k, y - 34, x + k * 1.35, y, WOOD[1], 3)
    c.line(x - 18, y - 6, x + 17, y - 26, WOOD[1], 2)
    c.rect(x - 21, y - 50, x + 21, y - 33, "3f6a6c")
    c.rect(x - 21, y - 50, x + 21, y - 48, "a4c4a8")
    for k in range(-14, 18, 14):
        c.poly([(x + k, y - 45), (x + k + 4, y - 41), (x + k, y - 37), (x + k - 4, y - 41)], "f0c878")
    c.line(x - 4, y - 57, x + 4, y - 50, WOOD[0], 3)
    c.poly([(x + 10, y - 61), (x + 10, y - 54), (x - 12, y - 51), (x - 24, y - 43), (x - 24, y - 74), (x - 12, y - 65)], WOOD[0])
    c.poly([(x + 8, y - 60), (x + 8, y - 55), (x - 12, y - 53), (x - 22, y - 47), (x - 22, y - 70), (x - 12, y - 63)], "c4574a")
    c.poly([(x + 8, y - 60), (x - 12, y - 63), (x - 22, y - 70), (x - 22, y - 65), (x - 12, y - 60)], "e08a6a")
    c.rect(x - 25, y - 74, x - 22, y - 43, "f0c878")


def bunting(c, x0, y0, x1, y1, sag):
    colors = ["c4574a", "e6b45c", "4f8488"]
    for x in range(x0, x1):
        t = (x - x0) / (x1 - x0)
        y = y0 + (y1 - y0) * t + sag * math.sin(math.pi * t)
        c.dot(x, y, "6a3a44")
        if (x - x0) % 13 == 6:
            s = c.wave(x / 60, 1)
            c.poly([(x - 4, y + 1), (x + 4, y + 1), (x + s, y + 9)], colors[(x - x0) // 13 % 3])


def ground(c):
    ramp = ["a67c62", "ab8166", "a2785f", "b0866a", "a87f65"]
    c.slabs(ramp, "8a6153", "bd9676", 17, vanish=50, across=9, first=8)
    dice = Random(9)
    for _ in range(110):
        x, y = dice.randrange(W), dice.randrange(FLOOR + 8, H)
        c.line(x, y, x + dice.randrange(2, 10), y, dice.choice(["986e5a", "b88e70"]))
    # The ring: step out of it and you are out.
    away = np.sqrt((XX - 288) ** 2 + ((YY - 262) / 0.275) ** 2)
    worn = noise(45, 15, 4) > 0.24
    c.fill((np.abs(away - 262) < 6) & (YY > FLOOR + 4), "8a5a50")
    c.fill((np.abs(away - 262) < 4) & worn & (YY > FLOOR + 4), "d8b88c")
    c.fill((np.abs(away - 74) < 2.4) & worn, "c4a07c")
    # The edge of the mountain.
    c.rect(0, FLOOR, W, FLOOR + 3, "c49c78")
    c.line(0, FLOOR, W, FLOOR, "e2c094")
    c.line(0, FLOOR + 4, W, FLOOR + 4, "7a5450")


def draw(c):
    c.bands(YY < FLOOR, YY / 158 + (noise(3, 260, 14) - 0.5) * 0.06, SKY)
    streaks(c)
    sun(c, 183, 100)

    def far():
        for x, y, w, deep, seed in ((372, 64, 44, 36, 23), (404, 118, 26, 20, 25)):
            island(c, x, y, w, deep, seed)
        pavilion(c, 374, 60, 20, 1)
        pine(c, 404, 114, 10)

    hazed(c, "dc9c68", 0.42, far)
    puffs(c, 146, 17, 31, [CLOUD[3], CLOUD[2], blend(CLOUD[2], CLOUD[1], 0.5)], 1)

    def near():
        island(c, 74, 74, 112, 62, 41)
        pavilion(c, 60, 70, 40, 2)
        pine(c, 102, 70, 26)
        pine(c, 115, 70, 18)
        fall(c, 121, 74, 64)
        island(c, 498, 62, 120, 66, 43)
        pavilion(c, 512, 58, 46, 2)
        pine(c, 464, 58, 24)
        pine(c, 452, 58, 16)
        fall(c, 446, 62, 74)

    hazed(c, "d8925c", 0.16, near)
    puffs(c, 160, 15, 37, [CLOUD[4], CLOUD[3], CLOUD[2]], 2)
    puffs(c, 176, 10, 39, [CLOUD[3], CLOUD[2], CLOUD[1]], 1)
    for x0, x1 in ((238, 340), (182, 216), (364, 416)):
        fans(c, x0, x1)

    ground(c)
    gong(c, 288, 104, 50)
    bunting(c, 0, 118, 220, 88, 16)
    bunting(c, 356, 88, W, 118, 16)
    stall(c, 58, 74, "b8493f", "a8543c")
    stall(c, 140, 56, "47787c", "7c5a4c")
    stall(c, 524, 74, "b8493f", "7c5a4c")
    booth(c, 436)
    c.glow(288, 250, 250, "ffe0a0", 0.02, squash=0.26)
