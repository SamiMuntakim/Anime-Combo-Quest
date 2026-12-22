"""Draws the battle backdrop: a lantern-lit pagoda quarter at night.

    python tools/ui/draw_arena.py [preview.png]

Writes src/client/Battle/ArenaData.luau. One art pixel is two canvas pixels, the
same as the fighters. The picture is larger than the 428 x 240 view, so wide and
tall screens see more of the scene instead of stretched pixels.
"""
from itertools import groupby
import math
from pathlib import Path
from random import Random
from string import ascii_letters
import sys

import numpy as np
from PIL import Image, ImageDraw

W, H = 576, 340
FLOOR = 178  # where the deck meets the buildings
UP = FLOOR - 152  # the scene below is drawn with the floor at 152

rng = Random(11)
img = Image.new("RGB", (W, H))
d = ImageDraw.Draw(img)


def hx(s):
    return tuple(int(s[i : i + 2], 16) for i in (0, 2, 4))


def rect(x0, y0, x1, y1, c):
    d.rectangle((x0, y0 + UP, x1, y1 + UP), fill=hx(c))


def line(x0, y0, x1, y1, c, width=1):
    d.line((x0, y0 + UP, x1, y1 + UP), fill=hx(c), width=width)


def dot(x, y, c):
    if 0 <= x < W and 0 <= y + UP < H:
        img.putpixel((int(x), int(y + UP)), hx(c))


LIT = ["b8431f", "e06d26", "f5982f", "ffc452", "ffe08a"]
DIM = ["5c1720", "822024", "a83026", "cc4a2a", "e87434"]


def shoji(x, y, w, h, cols, rows, ramp=LIT):
    """Glowing paper windows, brightest in the middle."""
    rect(x - 2, y - 2, x + w + 1, y + h + 1, "2a0a18")
    for c in range(cols):
        for r in range(rows):
            a, b = x + c * w // cols, x + (c + 1) * w // cols - 2
            e, f = y + r * h // rows, y + (r + 1) * h // rows - 2
            away = abs((c + 0.5) / cols - 0.5) + abs((r + 0.5) / rows - 0.6) * 0.8
            i = max(1, min(4, round(4.3 - away * 4.2 + rng.uniform(-0.6, 0.6))))
            rect(a, e, b, f, ramp[i])
            line(a, e, b, e, ramp[i - 1])
            if b - a > 6:
                line(a + 1, f - 1, a + (b - a) // 2, f - 1, ramp[min(4, i + 1)])


def roof(cx, y, w, h, lit="e0632c", tile="5a1a28", dark="35101f"):
    """Curved, upturned eaves with tile ridges and a lit underside."""
    top = w * 0.62
    for x in range(int(cx - w / 2), int(cx + w / 2) + 1):
        away = abs(x - cx)
        lift = int(48 * max(0, away / (w / 2) - 0.6) ** 1.5)
        low = y + h - lift
        high = y if away < top / 2 else y + int((away - top / 2) / (w / 2 - top / 2) * (h - 4)) - lift // 2
        high = min(high, low - 3)
        for yy in range(high, low):
            c = dark if (x - int(cx)) % 5 == 0 or (yy - high) % 5 == 4 else tile
            dot(x, yy, {high: "a8393a", high + 1: "7c2831"}.get(yy, c))
        for k, c in enumerate((lit, "8c2a28", "1c0814")):
            dot(x, low + k, c)


def rail(x0, x1, y, step=9, h=9):
    rect(x0, y, x1, y + 1, "a5262f")
    line(x0, y, x1, y, "d84436")
    line(x0, y + h // 2, x1, y + h // 2, "a5262f")
    rect(x0, y + h, x1, y + h + 1, "5c1424")
    for x in range(x0, x1 + 1, step):
        rect(x, y - 2, x + 1, y + h, "a5262f")
        line(x, y - 2, x, y + h, "d84436")


def post(x, y0, y1, w=5):
    rect(x, y0, x + w, y1, "8c1f2b")
    line(x, y0, x, y1, "d84436")
    line(x + w, y0, x + w, y1, "4a1222")


def lantern(x, y, big=False, string=0):
    w, h = (5, 13) if big else (3, 8)
    if string:
        line(x, y - string, x, y, "2a0a18")
    rect(x - w + 1, y, x + w - 1, y, "2a0a18")
    rect(x - w, y + 1, x + w, y + h - 1, "d9352c")
    rect(x - w + 1, y + 2, x + w - 1, y + h - 2, "ff7a35")
    rect(x - w + 2, y + 3, x + w - 2, y + h - 3, "ffc95a")
    for k in range(3, h - 1, 3):
        line(x - w, y + k, x + w, y + k, "c02c2a")
    rect(x - w + 1, y + h, x + w - 1, y + h, "2a0a18")
    line(x, y + h + 1, x, y + h + 3, "e0a03c")


def tower(cx, y, tiers, w):
    line(cx, y - 12, cx, y, "7c2628")
    for i in range(tiers):
        wide, tall = w + i * 9, 15 + i * 2
        rect(cx - wide // 2 + 4, y + 8, cx + wide // 2 - 4, y + 8 + tall, "4a1222")
        shoji(cx - wide // 2 + 7, y + 11, wide - 14, tall - 6, max(3, (wide - 14) // 8), 2, DIM)
        roof(cx, y, wide + 14, 9, "a83a2c", "42121f", "280a18")
        y += tall + 7


# Night sky with a low moon, for screens tall enough to see it.
for y in range(-UP, 152):
    rect(0, y, W, y, ["1c0a1c", "220c1e", "2a0e20", "331122"][min(3, max(0, y) * 4 // 152)])
d.ellipse((372, UP - 24, 396, UP), fill=hx("e8a05c"))
d.ellipse((374, UP - 23, 394, UP - 3), fill=hx("ffc98a"))
for _ in range(40):
    dot(rng.randint(0, W - 1), rng.randint(-UP, 20), rng.choice(["7c3a4a", "a8566a"]))

# Far away: towers and a street of small roofs.
for x, y, tiers, w in ((150, 10, 5, 26), (330, 6, 5, 28), (428, 30, 4, 24), (205, 46, 3, 22)):
    tower(x, y, tiers, w)
for x in range(110, 470, 17):
    y = 122 + rng.randint(-4, 4)
    roof(x, y, 24, 7, "7c2628", "34101c", "220814")
    for k in range(3):
        rect(x - 6 + k * 5, y + 12, x - 5 + k * 5, y + 15, rng.choice(["e87434", "a83026", "ffc452"]))
rect(100, 140, 480, 152, "2a0c1c")

# The gatehouse in the middle.
rect(238, 92, 338, 152, "571524")
shoji(246, 100, 84, 28, 8, 2)
roof(288, 76, 128, 16)
rect(262, 58, 314, 78, "571524")
shoji(268, 64, 40, 12, 5, 1)
roof(288, 44, 76, 13)
for x in (238, 264, 310, 335):
    post(x, 92, 152, 4)
rect(269, 130, 309, 152, "2a0a18")
shoji(272, 132, 34, 20, 4, 2)

# Stairs up to a balcony.
for i in range(20):
    x, y = 344 + i * 4, 146 - i * 4
    rect(x, y, x + 13, y + 3, "b0502a")
    line(x, y, x + 13, y, "f08a3c")
    rect(x, y + 4, x + 13, y + 6, "4a1420")
line(340, 136, 420, 56, "a5262f", 2)
line(340, 135, 420, 55, "e04a38")
for i in range(8):
    line(344 + i * 11, 133 - i * 11, 344 + i * 11, 147 - i * 11, "a5262f")
rect(420, 64, 480, 68, "7a1d29")
line(420, 64, 480, 64, "e04a38")
rail(420, 480, 54)

# The big house on the left...
rect(0, 34, 132, 152, "5f1626")
shoji(6, 78, 116, 56, 9, 4)
rect(0, 134, 132, 152, "4a1222")
line(0, 134, 132, 134, "cf3d33")
rect(0, 20, 104, 62, "571524")
shoji(4, 34, 92, 20, 8, 2)
roof(50, 14, 136, 14)
roof(58, 58, 184, 16)
for x in (2, 62, 124):
    post(x, 76, 152)
# ...and a taller one on the right.
rect(470, -4, W, 152, "5f1626")
shoji(482, 88, 90, 48, 7, 3)
shoji(488, 40, 84, 20, 7, 2)
shoji(494, 2, 78, 14, 6, 1)
roof(536, -16, 134, 13)
roof(530, 20, 150, 14)
roof(526, 64, 172, 17)
for x in (470, 520, 568):
    post(x, 82, 152)
rect(470, 136, W, 152, "4a1222")
line(470, 136, W, 136, "cf3d33")

for x0, y0, x1, y1, n in ((128, 72, 226, 86, 5), (350, 88, 458, 74, 5)):
    def sag(t):
        return int(x0 + (x1 - x0) * t), int(y0 + (y1 - y0) * t + 14 * math.sin(math.pi * t))
    for i in range(x1 - x0):
        dot(*sag(i / (x1 - x0)), "3a0e1c")
    for i in range(n):
        lantern(*sag((i + 0.5) / n))
for x, y in ((14, 78), (118, 78), (476, 84), (562, 84)):
    lantern(x, y, True, 4)
rail(0, W, 139, step=14, h=11)

# Wooden deck: planks get wider towards the viewer.
WOOD = ["7e2c1e", "963822", "ab4526", "bd532a", "d0662f"]
END = H - UP
for y in range(152, END):
    rect(0, y, W, y, WOOD[1 + min(2, (y - 152) * 34 // 880)])
line(0, 152, W, 152, "3a0f1c")
line(0, 153, W, 153, "5a1a20")
edges, y, step = [], 156, 5.0
while y < END:
    edges.append(y)
    y += int(step)
    step *= 1.28
for y0, y1 in zip(edges, edges[1:] + [END]):
    line(0, y0, W, y0, "6a2219")
    line(0, y0 + 1, W, y0 + 1, WOOD[4] if y0 > 175 else WOOD[3])
    x = rng.randint(0, 60)
    while x < W:
        line(x, y0, x, y1, "6a2219")
        x += rng.randint(60, 130)
    for _ in range(min(150, (y1 - y0) * 5)):
        a, b = rng.randint(0, W), rng.randint(y0 + 1, max(y0 + 1, y1 - 1))
        line(a, b, a + rng.randint(8, 34), b, rng.choice(WOOD[1:]))
# Window light on the deck.
for cx, w in ((64, 58), (288, 44), (526, 50)):
    for y in range(155, 176, 2):
        k = (y - 152) / 24
        half = int(w * (1 - k * 0.35))
        for _ in range(int(7 * (1 - k)) + 1):
            q = rng.randint(cx - half, cx + half)
            line(q, y, q + rng.randint(6, 20), y, "e07a34" if k > 0.4 else "f09a48")

# Lantern glow in flat bands, then hold the buildings back so fighters read first.
a = np.array(img).astype(float)
yy, xx = np.mgrid[0:H, 0:W]
for cx, cy, r in ((64, 106, 90), (530, 110, 80), (288, 114, 64)):
    away = np.sqrt((xx - cx) ** 2 + ((yy - cy - UP) * 1.2) ** 2) / r
    for limit in (1, 0.7, 0.4):
        near = away < limit
        a[near] = a[near] * 0.95 + np.array([255, 150, 60]) * 0.05
a[:FLOOR] *= 0.84
img = Image.fromarray(a.clip(0, 255).astype("uint8"))

img = img.quantize(48, dither=Image.Dither.NONE).convert("RGB")
pixels = [tuple(p) for p in np.array(img).reshape(-1, 3).tolist()]
colors = sorted(set(pixels))
letters = ascii_letters.replace("Z", "")  # Z means transparent
assert len(colors) <= len(letters)
keys = dict(zip(colors, letters))
runs = "".join(f"{len(list(group))}{keys[c]}" for c, group in groupby(pixels))
assert len(runs) < 190_000, "Studio scripts hold 200,000 characters"
out = [
    "--!strict",
    "-- Generated by tools/ui/draw_arena.py. Do not edit by hand.",
    "",
    "return {",
    f"\twidth = {W},",
    f"\theight = {H},",
    f"\tfloor = {FLOOR}, -- where the ground begins",
    "\tpalette = {",
]
out += [f"\t\t{key} = {{ {r}, {g}, {b} }}," for (r, g, b), key in keys.items()]
out += ["\t},", f'\tpixels = "{runs}",', "}", ""]
path = Path(__file__).resolve().parents[2] / "src/client/Battle/ArenaData.luau"
path.write_text("\n".join(out), encoding="utf8", newline="\n")
print(f"arena: {len(runs)} characters")
if len(sys.argv) > 1:
    img.resize((W * 2, H * 2), 0).save(sys.argv[1])
