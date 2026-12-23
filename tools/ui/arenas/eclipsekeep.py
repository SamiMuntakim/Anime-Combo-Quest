"""Eclipse Keep: a ruined black castle under a black sun, seen from its drawbridge."""
import math
from random import Random

import numpy as np
from PIL import Image

from .kit import FLOOR, H, W, XX, YY, noise

NOTE = "Eclipse Keep: black towers under a black sun, tattered banners and candles."
SEED, FRAMES, MS = 9, 3, 240
# Ash and a few sparks from the ring.
DRIFT = {"count": 16, "colors": ["7a6272", "a07a72", "e0a060"], "size": 2, "fall": 9, "side": -7, "sway": 12}

SKY = ["150d1d", "1d1226", "281830", "36203a", "472a42", "5b3546", "704348", "85524a"]
# On the screen the turn order hides the top of the middle, so the sun is off to the
# right, over the enemies, where the sky is free.
SUN = (426, 90, 26)
STONE = ["1b1524", "241c2e", "2e2438", "3a2e44", "4a3b51"]
CANDLE = ["c9713a", "f0a04a", "fde3a0"]
WAX = ["927c74", "cdbba0", "eee0c0"]
settled = {}  # the colours of everything dim, chosen on the first frame


def settle(c, colors=35):
    """The kit picks 48 colours by how much there is of each, and would drop the few
    bright ones. So the dim part gets its share first; what glows is painted after."""
    if "palette" not in settled:
        settled["palette"] = c.img.quantize(colors, kmeans=2, dither=Image.Dither.NONE)
    c._put(np.array(c.img.quantize(palette=settled["palette"], dither=Image.Dither.NONE).convert("RGB")))


def halo(c):
    x, y, _ = SUN
    for reach, amount in ((104, 0.05), (78, 0.07), (58, 0.1), (45, 0.16)):
        c.tint((XX - x) ** 2 + (YY - y) ** 2 < reach**2, "d8683c", amount)


def sun(c):
    """A black disc with a thin ring of fire that breathes a little."""
    x, y, r = SUN
    away = np.sqrt((XX - x) ** 2 + (YY - y) ** 2)
    turn = np.arctan2(YY - y, XX - x)
    # Wisps of fire around it: long where the noise is high, and never quite still.
    reach = 2.5 + 7 * np.clip(np.sin(turn * 5 + 1) * 0.5 + np.sin(turn * 11 + 2) * 0.35 + np.sin(turn * 3) * 0.4, 0, 1)
    reach = reach + 0.9 * np.sin(turn * 7 + 2 * math.pi * c.phase)
    c.fill(away < r + 3 + reach, "7c3438")
    c.fill(away < r + 2.5 + reach * 0.45, "a8442f")
    c.disc(x, y, r + 3, "b4482f")
    c.disc(x, y, r + 2, "f0a04a")
    c.fill((away < r + 1.6) & (turn > -2.9) & (turn < -0.9), "fde3a0")  # brightest at the upper edge
    c.disc(x, y, r, "0d0814")


def clouds(c):
    veil = noise(23, 150, 9, 2) - np.abs(YY - 96) / 230
    c.fill((veil > 0.52) & (YY < 150), "3c2540")
    c.fill((veil > 0.58) & (YY < 150), "2c1b34")


def far_hills(c):
    for seed, base, tall, cell, color, rim in (
        (64, 146, 40, 74, "4a2d40", "66404a"),
        (72, 166, 38, 84, "35213a", "4a2f44"),
    ):
        a = noise(seed, cell, 900)[0]
        b = noise(seed + 1, cell / 5, 900)[0]
        top = (base - tall * np.clip((a - 0.25) * 1.7, 0, 1) - 8 * b)[None, :]
        c.fill((YY >= top) & (YY < FLOOR), color)
        c.fill((YY >= top) & (YY < top + 1), rim)


def tower(c, x, w, top, foot, ramp, seed, lit=1, broken=False, roof=0):
    """Round, so it is lit along one side. Broken ones end in a jagged bite."""
    dice = Random(seed)
    jag = [dice.randrange(0, 13) if broken else 0 for _ in range(w // 4 + 2)]
    for i in range(w):
        t = i / (w - 1)
        t = t if lit > 0 else 1 - t
        tone = ramp[0 if t < 0.3 else 1 if t < 0.68 else 2 if t < 0.93 else 3]
        c.line(x + i, top + jag[i // 4], x + i, foot, tone)
    for y in range(top + 12, foot, 9):  # courses, a few stones picked out
        for _ in range(max(1, w // 13)):
            a = x + dice.randrange(2, max(3, w - 9))
            c.line(a, y, a + dice.randrange(4, 8), y, ramp[0])
    if roof:
        c.poly([(x - 4, top), (x + w // 2, top - roof), (x + w + 3, top)], ramp[0])
        edge = x + w + 3 if lit > 0 else x - 4
        c.line(x + w // 2, top - roof, edge, top, ramp[3])
        c.line(x - 4, top, x + w + 3, top, ramp[2])
    elif not broken:
        for k in range(x - 3, x + w + 2, 7):
            c.rect(k, top - 5, k + 3, top, ramp[1])
            c.line(k, top - 5, k + 3, top - 5, ramp[3])
        c.rect(x - 3, top, x + w + 2, top + 3, ramp[1])
        c.line(x - 3, top, x + w + 2, top, ramp[3])


WINDOWS = ((274, 92), (274, 112), (306, 72), (316, 92), (369, 112), (316, 42))


def slit(c, x, y):
    """A narrow window with a round top, still dark."""
    c.rect(x - 1, y - 1, x + 4, y + 9, "130d1a")


def lights(c):
    for x, y in WINDOWS:
        c.rect(x, y + 1, x + 3, y + 8, CANDLE[0])
        c.rect(x + 1, y, x + 2, y + 7, CANDLE[1])
    c.disc(318, 157, 9, "a8442f")
    c.rect(309, 157, 327, FLOOR - 1, "a8442f")
    c.rect(313, 155, 323, FLOOR - 1, CANDLE[0])
    c.rect(316, 158, 320, FLOOR - 1, CANDLE[1])
    for x in (314, 318, 322):
        c.line(x, 148, x, FLOOR - 1, "0d0814")
    c.line(309, 164, 327, 164, "0d0814")


def castle(c):
    """Across the moat, left of the sun, which lights its edges."""
    ramp = ["1d1427", "271a30", "33223a", "5a3a45"]
    tower(c, 266, 20, 78, FLOOR, ramp, 3, lit=1, roof=30)
    tower(c, 360, 28, 88, FLOOR, ramp, 5, lit=1, broken=True)
    tower(c, 298, 40, 54, FLOOR, ramp, 4, lit=1)
    tower(c, 311, 14, 34, 54, ramp, 9, lit=1, roof=24)
    # The wall between them, with a gap where it fell down.
    for x in range(244, 406):
        top = 132 + (0 if x % 12 < 7 else 5) + (18 if 280 < x < 298 else 0) + (max(0, x - 384) * 2 if x > 384 else 0)
        c.line(x, top, x, FLOOR, ramp[1])
        c.dot(x, top, ramp[3])
    for x, y in (*WINDOWS, (326, 72)):
        slit(c, x, y)
    # The gate at the other end of the bridge.
    c.disc(318, 156, 13, "130d1a")
    c.rect(305, 156, 331, FLOOR, "130d1a")
    # Old scaffolding on the broken tower. Somebody meant to mend it.
    for x in (354, 392):
        c.line(x, 98, x, FLOOR, "130d1a")
    for y in (104, 124, 144):
        c.line(352, y, 394, y, "130d1a")


def ruin(c):
    """What is left of the outer wall, on the left: two arches and the sky in them."""
    ramp = ["1d1427", "271a30", "33223a", "5a3a45"]
    wall = c.shape([(100, FLOOR), (100, 84), (122, 78), (140, 90), (158, 88), (172, 104), (196, 108), (206, 126), (226, 134), (238, 158), (252, FLOOR)])
    for x, y in ((138, 142), (190, 150)):
        wall &= ~(((XX - x) ** 2 + (YY - y) ** 2 < 17**2) | ((np.abs(XX - x) < 17) & (YY >= y)))
    c.bands(wall, 0.4 + (noise(31, 14, 7) - 0.5) * 0.9, ramp[:3])
    up = np.roll(wall, 1, axis=0)
    c.fill(wall & ~up & (YY > 40), ramp[3])


def mist(c, y, tall, seed, color, amount):
    m = noise(seed, 110, 9, 2)
    c.tint(np.abs(YY - y) < tall * (m * 1.7 - 0.3), color, amount)


def crow(c, x, y, flap, size=1):
    """Two wings; `flap` -1 is down, 1 is up."""
    for side in (-1, 1):
        for k in range(1, 5 * size + 1):
            bend = -flap * k * 0.8 if k < 3 * size else -flap * (6 * size - k) * 0.8
            c.dot(x + side * k, y + round(bend), "0d0814")
            c.dot(x + side * k, y + round(bend) + 1, "0d0814")
    c.rect(x - 1, y, x + 1, y + size, "0d0814")


def crows(c):
    for i, (x, y, size) in enumerate(((236, 104, 1), (250, 116, 1), (222, 120, 1), (470, 66, 1), (482, 88, 1), (392, 118, 1), (120, 60, 1), (136, 52, 1))):
        crow(c, x + c.wave(i * 0.21, 2), y + c.wave(i * 0.3 + 0.25, 1), (-1, 1, 0.5)[(round(c.phase * FRAMES) + i) % 3], size)


def pillar(c, x, w, top, lit, seed):
    """Close by, at the edge of the picture."""
    stone = (XX >= x) & (XX < x + w) & (YY >= top) & (YY < FLOOR + 4)
    side = (XX - x) / w if lit > 0 else 1 - (XX - x) / w
    c.bands(stone, 0.05 + side * 0.72 + (noise(seed, 16, 9) - 0.5) * 0.5, STONE)
    dice = Random(seed)
    for row, y in enumerate(range(top + 14, FLOOR, 17)):
        c.line(x, y, x + w - 1, y, "150f1d")
        c.line(x, y + 1, x + w - 1, y + 1, STONE[3])
        for k in range(x + (row % 2) * 12 + 6, x + w, 25):
            c.line(k, y, k, min(y + 17, FLOOR), "150f1d")
        if dice.random() < 0.5:
            k = x + dice.randrange(3, w - 10)
            c.line(k, y + 7, k + 5, y + 10, "150f1d")
    c.rect(x - 4, FLOOR - 10, x + w + 3, FLOOR + 4, STONE[2])
    c.line(x - 4, FLOOR - 10, x + w + 3, FLOOR - 10, "6b5468")


def banner(c, x, y, w, long, seed):
    """Hanging and torn, with a pale ring for a sign. The hem sways."""
    dice = Random(seed)
    rags = [dice.randrange(0, 22) for _ in range(w // 4 + 2)]
    c.rect(x - 3, y - 3, x + w + 2, y - 1, "6b4a3a")
    c.line(x - 3, y - 3, x + w + 2, y - 3, "a07848")
    for i in range(w):
        end = long - rags[i // 4]
        for k in range(end):
            sway = round(c.wave(k / 90, 2.2) * (k / long) ** 1.5)
            fold = (i + sway + k // 14) % 11
            tone = "5e1f30" if fold < 3 else "74283a" if fold < 9 else "8c3644"
            if i in (1, w - 2):
                tone = "a07848"
            away = math.hypot(i - w / 2 + 0.5, k - long * 0.36)
            if 6.4 < away < 8.8:
                tone = "d89a5c"
            elif away <= 6.4:
                tone = "1b1220"
            c.dot(x + i + sway, y + k, tone)


def chain(c, x0, y0, x1, y1):
    """One of the two the bridge hangs from."""
    steps = int(math.hypot(x1 - x0, y1 - y0) / 6)
    for i in range(steps + 1):
        t = i / steps
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + 9 * math.sin(math.pi * t)
        if i % 2:
            c.rect(x - 1, y - 2, x + 1, y + 2, "3b3142")
            c.dot(x - 1, y - 2, "7a6a78")
        else:
            c.rect(x - 3, y - 2, x + 3, y + 2, "55485a")
            c.rect(x - 1, y - 1, x + 1, y + 1, "1b1524")
            c.line(x - 2, y - 2, x + 2, y - 2, "8a7886")


def candle(c, x, y, tall, seed):
    c.rect(x - 3, y - tall, x + 3, y, WAX[1])
    c.rect(x - 3, y - tall, x - 2, y, WAX[2])
    c.rect(x + 3, y - tall + 1, x + 3, y, WAX[0])
    c.rect(x - 4, y - 1, x + 4, y, WAX[1])  # wax that ran down
    c.rect(x + 1, y - tall + 1, x + 1, y - tall + 5, WAX[0])
    lean = c.wave(seed * 0.37, 1)
    high = 6 + c.wave(seed * 0.37 + 0.25, 1)
    c.rect(x - 1, y - tall - 5, x + 1, y - tall - 1, CANDLE[0])
    c.line(x, y - tall - 2, x + lean, y - tall - high - 1, CANDLE[1])
    c.line(x, y - tall - 3, x, y - tall - 1, CANDLE[2])


def bridge(c):
    """Planks laid across, wider towards us, with two iron bands running along."""
    dice = Random(17)
    ramp = ["392c37", "3e303a", "43343d", "3b2e39", "463740"]
    y, step = FLOOR + 5, 6.5
    c.rect(0, FLOOR, W, H, "241a26")
    while y < H:
        low = min(H, y + int(step))
        x = -dice.randrange(10, 160)
        while x < W:
            long = dice.randrange(150, 290)
            c.rect(x, y, x + long, low - 1, dice.choice(ramp))
            c.line(x, y, x + long, y, "54434c")
            c.line(x + long, y, x + long, low, "241a26")
            for k in (5, long - 6):
                c.dot(x + k, (y + low) // 2, "20171f")
                c.dot(x + k, (y + low) // 2 - 1, "6b5860")
            x += long + 1
        c.line(0, low - 1, W, low - 1, "241a26")
        for _ in range(16):  # grain
            a = dice.randrange(W)
            b = dice.randrange(y + 1, max(y + 2, low - 1))
            c.line(a, b, a + dice.randrange(8, 40), b, dice.choice(["352933", "4a3b44"]))
        y, step = low, step * 1.21
    for far, near in ((214, 96), (362, 480)):
        half = 2.5
        for yy in range(FLOOR + 5, H):
            t = (yy - FLOOR) / (H - FLOOR)
            x = far + (near - far) * t
            half = 2 + 5 * t
            c.line(x - half, yy, x + half, yy, "332a38")
            c.dot(round(x - half), yy, "5e5162")
            c.dot(round(x + half), yy, "1d1622")
        for k in range(9):
            t = 0.06 + 0.94 * (k / 9) ** 1.5
            c.disc(far + (near - far) * t, FLOOR + (H - FLOOR) * t, 1 + 1.6 * t, "6b5c6c", 0.7)
    # The far edge of the bridge: an iron lip.
    c.rect(0, FLOOR, W, FLOOR + 4, "3b3142")
    c.line(0, FLOOR, W, FLOOR, "857082")
    c.line(0, FLOOR + 4, W, FLOOR + 4, "1b1420")
    for x in range(12, W, 24):
        c.rect(x, FLOOR + 1, x + 1, FLOOR + 2, "857082")


def draw(c):
    c.bands(YY < FLOOR, YY / 172 + (noise(3, 200, 30) - 0.5) * 0.12, SKY)
    for _ in range(46):
        c.dot(c.rng.randrange(W), int(90 * c.rng.random() ** 1.5), c.rng.choice(["4b3350", "6b4c62", "a88a90"]))
    clouds(c)
    halo(c)
    far_hills(c)
    mist(c, 156, 16, 41, "9a5e54", 0.35)
    ruin(c)
    castle(c)
    mist(c, 172, 13, 43, "6e4450", 0.45)
    c.tint(YY < FLOOR, "1d1226", 0.12)

    bridge(c)
    pillar(c, 0, 84, -2, 1, 51)
    pillar(c, 498, 78, -2, -1, 52)
    chain(c, 84, 40, 168, FLOOR)
    chain(c, 497, 40, 420, FLOOR)
    banner(c, 14, 28, 28, 112, 6)
    banner(c, 52, 50, 26, 88, 8)
    banner(c, 506, 84, 26, 74, 11)
    banner(c, 540, 28, 28, 108, 14)
    for x in (104, 478):  # their light, in the air and on the wood
        c.glow(x, FLOOR - 14, 46, "f0a04c", 0.045, above=FLOOR)
        c.glow(x, FLOOR + 12, 96, "f0a04c", 0.045, squash=0.24)
    c.glow(340, 250, 240, "d8784c", 0.02, squash=0.26)  # and the ring's

    settle(c)
    sun(c)
    lights(c)
    crows(c)
    for i, (x, y, tall) in enumerate(((91, 180, 14), (101, 183, 9), (111, 180, 19), (121, 184, 7), (462, 184, 8), (472, 180, 18), (482, 183, 11), (492, 181, 6))):
        candle(c, x, y, tall, i)
