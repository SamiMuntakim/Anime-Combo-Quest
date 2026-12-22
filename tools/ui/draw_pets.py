"""Draws the pets: ten little creatures, eight 32x32 frames each.

    python tools/ui/draw_pets.py [preview.png]

Writes src/client/UI/PetData.luau. Needs Pillow and numpy. Same rules as the
units' art: flat colours with a step of light and one of shadow, areas edged in
a darker shade of their own colour, one dark outline around the whole shape.
Everything faces right and stands on row FEET.

Each pet is a function that paints one frame from a Pose, so the frames always
match. Eyes are placed by hand, because at this size they are the character.
"""

import math
import sys
from dataclasses import dataclass
from itertools import groupby
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
CELL, SS = 32, 8
FEET = 30  # the first row below the feet
OUTLINE = (20, 16, 30)
KEYS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXY"  # Z is transparent

# Light to dark. Few ramps, shared by all pets, so they look like one family.
WHITE = ((255, 255, 255), (232, 236, 250), (184, 192, 226), (128, 134, 184))
CREAM = ((255, 250, 222), (250, 226, 178), (222, 178, 128), (164, 114, 86))
WATER = ((196, 246, 255), (104, 206, 250), (52, 142, 226), (32, 84, 168))
LEAF = ((198, 244, 120), (104, 204, 92), (46, 148, 88), (24, 92, 74))
FIRE = ((255, 244, 150), (255, 204, 62), (255, 142, 36), (222, 74, 36))
STONE = ((214, 210, 222), (164, 160, 184), (114, 110, 142), (74, 70, 102))
PLUM = ((236, 150, 246), (182, 92, 220), (124, 54, 172), (78, 34, 118))
NIGHT = ((126, 132, 255), (78, 80, 214), (46, 46, 150), (28, 26, 96))
ROSE = (255, 142, 164)
RED = (222, 52, 70)
RED_DEEP = (148, 26, 58)
GOLD = (255, 216, 84)
GLOW = (255, 250, 206)


@dataclass
class Pose:
    squash: float = 0  # + is flat and wide, - is tall and thin
    swing: float = 0  # -1..1, for ears, wings, tails and flames
    eyes: str = "open"  # open, shut, happy


POSES = [
    Pose(),
    Pose(squash=1, swing=0.6),
    Pose(swing=0),
    Pose(squash=-0.8, swing=-0.6),
    Pose(eyes="shut"),
    Pose(squash=2.2, swing=0.8, eyes="shut"),
    Pose(squash=-1.6, swing=-1),
    Pose(squash=-0.8, swing=-0.6, eyes="happy"),
]
FRAMES = {"idle": 0, "blink": 4, "crouch": 5, "air": 6, "happy": 7}


class Canvas:
    def __init__(self):
        self.rgb = np.zeros((CELL, CELL, 3), np.uint8)
        self.on = np.zeros((CELL, CELL), bool)
        self.glow = []  # pixels that get no outline: sparks, spores, light

    def mask(self, draw):
        image = Image.new("L", (CELL * SS, CELL * SS), 0)
        draw(ImageDraw.Draw(image))
        cover = np.asarray(image, np.float32).reshape(CELL, SS, CELL, SS).mean((1, 3)) / 255
        return cover >= 0.5

    def paint(self, mask, colors, edge=None):
        """`colors` is one colour or a map of them. `edge` rims what overlaps older parts."""
        if edge is not None:
            grown = np.zeros_like(mask)
            grown[1:] |= mask[:-1]
            grown[:-1] |= mask[1:]
            grown[:, 1:] |= mask[:, :-1]
            grown[:, :-1] |= mask[:, 1:]
            self.rgb[grown & ~mask & self.on] = edge
        self.rgb[mask] = colors[mask] if isinstance(colors, np.ndarray) else colors
        self.on |= mask

    def ball(self, cx, cy, rx, ry, ramp, edge=True, light=0.0, turn=0):
        """A lit ellipse: highlight up left, shadow down right."""
        ys, xs = np.mgrid[0:CELL, 0:CELL] + 0.5
        a = math.radians(turn)
        dx, dy = xs - cx, ys - cy
        nx = (dx * math.cos(a) + dy * math.sin(a)) / rx
        ny = (-dx * math.sin(a) + dy * math.cos(a)) / ry
        mask = nx * nx + ny * ny <= 1.0
        lit = -(dx / max(rx, ry)) * 0.45 - (dy / max(rx, ry)) * 0.9 + light
        colors = np.zeros((CELL, CELL, 3), np.uint8)
        colors[:] = ramp[1]
        colors[lit > 0.62] = ramp[0]
        colors[lit < -0.42] = ramp[2]
        self.paint(mask, colors, ramp[3] if edge else None)
        return mask

    def poly(self, points, color, edge=None):
        mask = self.mask(lambda d: d.polygon([(x * SS, y * SS) for x, y in points], fill=255))
        self.paint(mask, color, edge)
        return mask

    def line(self, points, width, color, edge=None):
        """A bendy stroke with round ends."""

        def draw(d):
            r = width * SS / 2
            for (ax, ay), (bx, by) in zip(points, points[1:]):
                steps = max(1, int(math.hypot(bx - ax, by - ay) * SS))
                for i in range(steps + 1):
                    x, y = (ax + (bx - ax) * i / steps) * SS, (ay + (by - ay) * i / steps) * SS
                    d.ellipse((x - r, y - r, x + r, y + r), fill=255)

        mask = self.mask(draw)
        self.paint(mask, color, edge)
        return mask

    def px(self, color, *spots):
        for x, y in spots:
            x, y = round(x), round(y)
            if 0 <= x < CELL and 0 <= y < CELL:
                self.rgb[y, x] = color
                self.on[y, x] = True

    def art(self, x, y, rows, colors):
        """Hand-placed pixels; '.' is left alone."""
        for dy, row in enumerate(rows):
            for dx, key in enumerate(row):
                if key != ".":
                    self.px(colors[key], (x + dx, y + dy))

    def spark(self, color, *spots):
        self.glow += [(round(x), round(y), color) for x, y in spots]

    def image(self):
        out = np.zeros((CELL, CELL, 4), np.uint8)
        out[self.on, :3] = self.rgb[self.on]
        out[self.on, 3] = 255
        edge = np.zeros_like(self.on)
        edge[1:] |= self.on[:-1]
        edge[:-1] |= self.on[1:]
        edge[:, 1:] |= self.on[:, :-1]
        edge[:, :-1] |= self.on[:, 1:]
        out[edge & ~self.on] = (*OUTLINE, 255)
        for x, y, color in self.glow:
            if 0 <= x < CELL and 0 <= y < CELL and not self.on[y, x] and out[y, x, 3] == 0:
                out[y, x] = (*color, 255)
        return Image.fromarray(out)


INK_EYE = (34, 24, 54)


def eyes(c, pose, left, right, y, shine=(255, 255, 255), color=INK_EYE, tall=3):
    """Two big eyes, 2 wide. Closed they are a line, happy they are arches."""
    y = round(y)
    for x in (round(left), round(right)):
        if pose.eyes == "open":
            for row in range(tall):
                c.px(color, (x, y + row), (x + 1, y + row))
            c.px(shine, (x, y))
        elif pose.eyes == "shut":
            c.px(color, (x, y + tall - 1), (x + 1, y + tall - 1))
        else:
            c.px(color, (x - 1, y + 2), (x, y + 1), (x + 1, y + 1), (x + 2, y + 2))


def dewdrop(c, p):
    s = p.squash
    rx, ry = 9.6 + s * 0.6, 8.2 - s * 0.7
    cy = FEET - ry
    tip = cy - ry - 5 + s * 0.8
    sway = p.swing * 1.2
    # A stalk with two leaves instead of a hat.
    c.line([(16, tip + 4), (16 + sway, tip)], 1.6, LEAF[2])
    c.ball(12.2 + sway, tip - 0.6 - p.swing, 3.9, 2.1, LEAF, turn=18)
    c.ball(19.6 + sway, tip - 1.2 + p.swing, 3.6, 2.0, LEAF, turn=-24)
    c.poly([(9.5, cy - ry * 0.55), (16 + sway * 0.4, tip + 2), (22.5, cy - ry * 0.55)], WATER[1])
    c.ball(16, cy, rx, ry, WATER, light=-0.05)
    c.poly([(11.5, cy - ry * 0.55), (15.8 + sway * 0.4, tip + 2.8), (20, cy - ry * 0.55)], WATER[1])
    # Light falling through: a bright rim low on the right, a window high on the left.
    top = round(cy - ry * 0.5)
    c.art(9, top, [".ww", "ww.", "w.."], {"w": WHITE[0]})
    low = round(cy + ry * 0.62)
    c.px(WATER[0], (20, low), (21, low), (22, low - 1), (23, low - 2))
    face = cy - 0.6
    eyes(c, p, 14, 20, face - 1)
    c.px(ROSE, (12, face + 2.5), (13, face + 2.5), (23, face + 2.5))
    c.px(WATER[3], (17, face + 2.4), (18, face + 2.4))


def ember_chick(c, p):
    s = p.squash
    rx, ry = 8.8 + s * 0.6, 8.0 - s * 0.7
    base = FEET - 2
    cy = base - ry
    top = cy - ry
    flick = p.swing
    # A flame for a crest: one fat teardrop with a small one on each side.
    for dx, wide, high in ((-4, 2.6, 3.4 + flick), (4, 2.4, 3.8 - flick), (0, 4.2, 8)):
        x, tip = 15 + dx, top - high
        lean = flick * 1.4 + dx * 0.35
        c.poly([(x - wide, top + 2.6), (x - wide * 0.9, top - high * 0.3), (x + lean, tip), (x + wide * 0.9, top - high * 0.3), (x + wide, top + 2.6)], FIRE[3])
    c.poly([(12, top + 2.6), (12.4, top - 1.6), (15 + flick, top - 5.4), (17.6, top - 1.6), (18, top + 2.6)], FIRE[2])
    c.poly([(13.4, top + 2.6), (13.4, top - 0.4), (15 + flick * 0.5, top - 3), (16.6, top - 0.4), (16.6, top + 2.6)], FIRE[0])
    # Tail feathers, feet, body, belly, wing.
    c.poly([(9.5, cy + 1), (4.6, cy - 2.6 + flick), (6, cy + 1), (4.2, cy + 2.4 + flick), (9.5, cy + 5)], FIRE[2], FIRE[3])
    for x in (12, 18):
        c.px(FIRE[3], (x, base), (x, base + 1), (x + 1, base + 1), (x - 1, base + 1))
    c.ball(15.6, cy, rx, ry, FIRE, light=0.2)
    c.ball(17.6, cy + ry * 0.5, rx * 0.58, ry * 0.42, CREAM, edge=False, light=0.2)
    c.ball(10.4, cy + 2.4 - flick * 0.8, 3.4, 2.7, (FIRE[1], FIRE[2], FIRE[3], FIRE[3]), turn=20 + flick * 14)
    face = cy - 2.2
    eyes(c, p, 14, 21, face - 1)
    c.art(17, round(face + 1.2), ["oooo", ".oo."], {"o": FIRE[3]})
    c.px(ROSE, (12, face + 2), (13, face + 2), (22, face + 2), (23, face + 2))
    c.spark(FIRE[1], (8 + flick * 2, top - 3), (22 - flick * 2, top - 5))


def pebble_turtle(c, p):
    s = p.squash
    base = FEET
    dome = base - 3.4 + max(0, s) * 0.5
    top = dome - 11 + s * 0.6
    # Tail, far feet, head, near feet, then the stone it calls home.
    c.poly([(5, dome - 2), (1.6, dome + 0.6 + p.swing), (6, dome + 1)], LEAF[2])
    head = dome - 4.4 + s * 0.5 - p.swing * 0.5
    c.line([(19, dome - 1.6), (23, head + 2)], 4, LEAF[1], LEAF[3])
    c.ball(23.6, head, 5.6, 5.4, LEAF, light=0.3)
    for x in (7.6, 17.6):
        c.ball(x, base - 2, 2.8, 2.2, LEAF, light=0.2)
    shell = c.ball(12.4, dome, 9.8 + s * 0.3, dome - top, STONE, light=-0.12)
    below = np.zeros_like(shell)
    below[round(dome) + 1 :] = True
    c.on[shell & below] = False
    for x in (7.6, 17.6):
        c.ball(x, base - 1.8, 2.8, 2.0, LEAF, light=0.2)
    y = round(dome)
    c.px(STONE[0], *[(x, y - 1) for x in range(3, 22)])
    c.px(STONE[2], *[(x, y) for x in range(3, 22)])
    c.px(STONE[3], (6, y - 4), (7, y - 3), (8, y - 3), (15, y - 5), (16, y - 4), (17, y - 4), (16, y - 3))
    # Moss runs down from the top, and a flower grows out of it.
    c.ball(12.2, top + 2, 7, 2.6, LEAF, light=0.1)
    c.px(LEAF[1], (6, top + 4), (7, top + 4), (11, top + 4), (12, top + 4), (12, top + 5), (17, top + 4))
    c.px(LEAF[2], (6, top + 5), (7, top + 5), (12, top + 6), (17, top + 5))
    sway = p.swing
    c.line([(11.6, top + 1), (11.6 + sway, top - 3)], 1.2, LEAF[2])
    fx, fy = round(10 + sway), round(top - 6)
    c.art(fx, fy, [".pp.", "pyyp", "pyyp", ".pp."], {"p": ROSE, "y": GOLD})
    eyes(c, p, 22, 26, head - 1.6)
    c.px(ROSE, (20, head + 2), (27, head + 2), (28, head + 2))
    c.px(LEAF[3], (24, head + 2), (25, head + 2))


def button_mouse(c, p):
    s = p.squash
    base = FEET - 1
    curl = p.swing * 1.4
    c.line([(10, base - 2), (6, base - 1.6), (3, base - 5 + curl), (4.6, base - 8.6 + curl), (7, base - 7.4 + curl)], 1.3, ROSE)
    low = base - 4.8
    head = base - 13 + s * 0.9
    for x, side in ((8.6, -1), (23.4, 1)):
        x += p.swing * 0.5 * side
        c.ball(x, head - 4, 5.6, 5.6, STONE, light=0.1)
        c.ball(x + 0.2, head - 3.6, 3.4, 3.4, ((255, 196, 206), ROSE, ROSE, RED_DEEP), edge=False)
    for x in (11, 18):
        c.px(ROSE, (x, base), (x + 1, base), (x + 2, base))
    c.ball(16, low, 6.4 + s * 0.4, 5, STONE)
    c.ball(16, head, 7.8 + s * 0.4, 6.4 - s * 0.4, STONE, light=0.1)
    c.ball(16.8, head + 3.6, 5, 2.8, WHITE, edge=False, light=0.3)
    eyes(c, p, 13, 20, head - 1)
    c.px(ROSE, (17, head + 2), (18, head + 2), (11, head + 2), (12, head + 2), (22, head + 2))
    c.px(STONE[3], (17, head + 4), (18, head + 4))
    # Its best button, hugged tight.
    by = round(low + 0.6)
    c.ball(16.5, by + 0.5, 4, 3.8, ((255, 128, 120), RED, RED, RED_DEEP))
    c.px(RED_DEEP, (15, by - 1), (17, by - 1), (15, by + 1), (17, by + 1))
    c.px(STONE[0], (11, by), (12, by), (12, by + 1), (20, by), (21, by), (20, by + 1))


def lantern_moth(c, p):
    lift = 5 + p.swing
    cy = FEET - 12 - lift * 0.4 + p.squash * 0.3
    flap = p.swing * 2.6
    wing = (FIRE[1], FIRE[2], FIRE[3], RED_DEEP)
    # Wings: a big pair above, a small pair below, each big one with a moon on it.
    for side in (-1, 1):
        x = 16 + side * 7.8
        c.ball(16 + side * 5.6, cy + 4.4 + flap * 0.4, 4.6, 3.8, wing, turn=side * 30)
        c.ball(x + side * 0.6, cy - 3.6 - flap, 6.4, 5.6, wing, turn=side * -28)
        c.ball(x + side * 1.6, cy - 4.4 - flap, 2.6, 2.5, (GLOW, GOLD, GOLD, FIRE[3]))
    for side in (-1, 1):
        tip = 16 + side * 5 + p.swing * 0.6
        c.line([(16 + side * 2, cy - 6), (tip, cy - 11.4)], 1.1, CREAM[3])
        c.px(CREAM[1], (tip - 0.5, cy - 12), (tip + 0.5, cy - 12.6))
    c.ball(16, cy + 3.2, 4.4, 5.2, CREAM)
    c.ball(16, cy - 2.8, 6, 5.4, CREAM, light=0.12)
    # A collar of fluff.
    y = round(cy + 2)
    c.px(WHITE[0], *[(x, y) for x in range(11, 22)])
    c.px(WHITE[1], (12, y + 1), (14, y + 1), (15, y + 1), (17, y + 1), (18, y + 1), (20, y + 1))
    eyes(c, p, 12, 18, cy - 4)
    c.px(ROSE, (11, cy - 0.6), (12, cy - 0.6), (20, cy - 0.6), (21, cy - 0.6))
    # The lantern it carries.
    ly = round(cy + 8.6)
    swing = round(p.swing * 0.8)
    c.art(14 + swing, ly - 1, [".rr.", "rrrr", "yggy", "yggy", "rrrr"], {"r": RED, "y": GOLD, "g": GLOW})
    c.spark(GOLD, (11 + swing, ly + 1), (20 + swing, ly + 1), (12 + swing, ly + 4), (19 + swing, ly + 4))


def paper_crane(c, p):
    base = FEET
    s = p.squash
    y = base - 5 + s * 0.4
    flap = p.swing * 2.4
    # Far wing, tail, neck, body, near wing: flat folds, no curves.
    c.poly([(13, y), (17.4, y - 17 - flap), (20.6, y - 1)], WHITE[2])
    c.poly([(11, y + 2.6), (0.8, y - 9 + p.swing * 0.6), (15, y - 1)], WHITE[0], WHITE[3])
    c.poly([(11, y + 2.6), (0.8, y - 9 + p.swing * 0.6), (12, y + 0.4)], WHITE[2])
    head = y - 13 + s * 0.7
    c.poly([(17, y + 3), (23.4, head + 1), (26, head + 1.6), (23, y + 1)], WHITE[0], WHITE[3])
    c.poly([(21, y - 1), (24.4, head + 1.4), (26, head + 1.6), (23, y + 1)], WHITE[2])
    c.poly([(22.4, head - 1.8), (26, head - 2.4), (31.4, head + 3), (25.4, head + 3), (22.2, head + 1.6)], WHITE[0], WHITE[3])
    c.poly([(27, head + 1.4), (31.4, head + 3), (26.4, head + 3)], RED)
    c.poly([(7, y - 0.4), (23, y - 0.4), (18.6, base), (11.4, base)], WHITE[1], WHITE[3])
    c.poly([(15, y + 3.4), (23, y - 0.4), (18.6, base)], WHITE[2])
    c.poly([(7.4, y + 1.6), (18.6, y + 1.6), (8.4, y - 15.4 - flap)], WHITE[0], WHITE[3])
    c.poly([(13.6, y + 1.6), (18.6, y + 1.6), (8.4, y - 15.4 - flap)], WHITE[2])
    # Bits of the letter it was.
    c.px(NIGHT[0], (9, y - 1), (10, y - 1), (11, y - 1), (9, y - 3), (10, y - 3), (9, y - 5), (10, y - 5), (9, y - 7), (4, y - 5), (6, y - 3), (7, y - 3))
    hx, hy = 25, round(head)
    if p.eyes == "open":
        c.px(INK_EYE, (hx, hy), (hx + 1, hy), (hx, hy + 1), (hx + 1, hy + 1))
    elif p.eyes == "shut":
        c.px(INK_EYE, (hx - 1, hy + 1), (hx, hy + 1))
    else:
        c.px(INK_EYE, (hx - 1, hy + 1), (hx, hy), (hx + 1, hy + 1))
    c.px(ROSE, (24, hy + 2), (23, hy + 2))


def spore_cap(c, p):
    s = p.squash
    base = FEET - 1
    stem = 6.2 - s * 0.5
    cap = base - stem * 2 + 3.4
    tilt = p.swing * 0.8
    c.ball(16, base - stem, 6.8 + s * 0.3, stem + 0.4, CREAM, light=-0.12)
    for side in (-1, 1):
        c.ball(16 + side * 7, base - 4.4 + p.swing * side * 0.8, 1.7, 1.9, CREAM)
    for x in (12, 18):
        c.px(CREAM[3], (x, base), (x + 1, base), (x + 2, base))
    # The cap is the top half of a wide dome, dark along its brim.
    rx, ry = 13 + s * 0.6, 12.4 - s * 0.7
    old = c.on.copy(), c.rgb.copy()
    dome = c.ball(15.6 + tilt, cap, rx, ry, PLUM, light=-0.12)
    low = round(cap)
    c.on[low:], c.rgb[low:] = old[0][low:], old[1][low:]
    for x in range(CELL):
        if dome[low - 1, x]:
            c.px(PLUM[2], (x, low - 1))
            c.px(PLUM[3], (x, low))
    top = cap - ry
    c.ball(12 + tilt, top + 4.6, 3, 2.4, WHITE, edge=False, light=0.2)
    c.ball(21 + tilt, top + 5.6, 2.3, 2, WHITE, edge=False, light=0.2)
    c.ball(6.6 + tilt, top + 8.6, 1.7, 1.6, WHITE, edge=False)
    c.ball(25.6 + tilt, top + 9, 1.3, 1.3, WHITE, edge=False)
    c.px(WHITE[1], (16 + tilt, top + 8), (17 + tilt, top + 8), (16 + tilt, top + 9), (17 + tilt, top + 9), (17 + tilt, top + 2))
    face = low + 2
    eyes(c, p, 13, 18, face)
    c.px(ROSE, (11, face + 3), (12, face + 3), (20, face + 3), (21, face + 3))
    c.px(CREAM[3], (15, face + 3), (16, face + 3), (17, face + 3))
    c.spark(PLUM[0], (3 - p.swing, 21 - p.swing * 3), (29 + p.swing, 21 + p.swing * 2), (27, 25 + p.swing))


def moon_rabbit(c, p):
    s = p.squash
    rx, ry = 7.6 + s * 0.5, 6.8 - s * 0.6
    base = FEET - 1
    cy = base - ry
    # A crescent hangs behind it, wherever it goes.
    for y in range(CELL):
        for x in range(CELL):
            dx, dy = x + 0.5 - 13, y + 0.5 - 15
            if dx * dx + dy * dy <= 11.6**2 and (dx - 4.6) ** 2 + (dy + 1.6) ** 2 > 10.6**2:
                c.px(GOLD if dx + dy * 0.4 < -7 else FIRE[1], (x, y))
    head = cy - 5.2 + s * 0.3
    tilt = p.swing * 1.4
    c.line([(14, head - 3), (12.6 - tilt * 0.4, head - 11.4)], 4.4, WHITE[1], WHITE[3])
    c.line([(14, head - 4), (12.8 - tilt * 0.4, head - 10.6)], 1.6, ROSE)
    # The other ear flops over.
    c.line([(19.4, head - 3), (21.6 + tilt * 0.4, head - 8), (26, head - 6.6 + tilt)], 4.2, WHITE[1], WHITE[3])
    c.line([(20, head - 4.4), (21.8 + tilt * 0.4, head - 7.6), (24.6, head - 6.8 + tilt)], 1.4, ROSE)
    c.ball(8.2, base - 3.4, 2.6, 2.5, WHITE)
    for x in (12, 19):
        c.ball(x + 0.6, base - 0.4, 2.8, 1.8, WHITE)
    c.ball(15.8, cy, rx, ry, WHITE)
    c.ball(17, head, 7.4, 6.2, WHITE, light=0.12)
    # A midnight scarf.
    y = round(head + 5.4)
    c.px(NIGHT[1], *[(x, y) for x in range(12, 23)])
    c.px(NIGHT[2], *[(x, y + 1) for x in range(12, 22)])
    c.px(NIGHT[1], (11, y + 1), (10, y + 2 + p.swing), (9, y + 3 + p.swing), (10, y + 3 + p.swing), (9, y + 4 + p.swing))
    eyes(c, p, 14, 21, head - 1.4)
    c.px(ROSE, (12, head + 2), (13, head + 2), (23, head + 2), (17, head + 1.4), (18, head + 1.4))
    # The rice cake it was going to give you.
    ry = round(cy + 1.6)
    c.art(15, ry, ["..mm..", ".mmmm.", "mmllmm", "MMllMM"], {"m": CREAM[0], "M": CREAM[1], "l": LEAF[2]})
    c.px(CREAM[3], (15, ry + 1), (16, ry), (19, ry), (20, ry + 1))
    c.px(WHITE[2], (14, ry + 2), (21, ry + 2))


def ink_octopus(c, p):
    s = p.squash
    base = FEET - 1
    wave = p.swing * 1.2
    # Arms that end in curls, the outer ones up.
    for x, reach, up in ((-1, 11.4, 4.6), (1, 11.4, 4.6), (-0.55, 8, 0), (0.55, 8, 0), (0, 0, 0)):
        side = 1 if x > 0 else -1
        end = 15.6 + x * reach + (side * 1.4 if reach else 0)
        c.line(
            [
                (15.6 + x * 5, base - 7),
                (15.6 + x * reach * 0.8, base - 1.4),
                (end, base - 1 - up * 0.6 + wave * side * 0.5),
                (end + (0.4 * side if up else 0), base - 0.8 - up + wave * side),
            ],
            3.2,
            PLUM[1],
            PLUM[3],
        )
    for x in (7, 12, 16, 20, 25):
        c.px(PLUM[0], (x, base - 1.4))
    ry = 9 - s * 0.6
    cy = base - 4.8 - ry
    c.ball(15.6, cy, 9.4 + s * 0.5, ry, PLUM, light=0.22)
    # Beret, a little to one side.
    top = cy - ry
    cap = p.swing * 0.4
    c.ball(12.4, top + 1.6 + cap, 7.8, 3.2, (RED, RED, RED_DEEP, RED_DEEP), turn=-14, light=0.3)
    c.px(RED, (11, top - 2 + cap), (12, top - 2 + cap))
    c.px((255, 128, 120), (8, top + 1 + cap), (9, top + cap), (10, top + cap))
    face = cy + 1.6
    eyes(c, p, 12, 20, face - 1.6, tall=4)
    c.px(ROSE, (10, face + 3), (11, face + 3), (22, face + 3), (23, face + 3))
    c.px(PLUM[3], (15, face + 2), (16, face + 3), (17, face + 3), (18, face + 2))
    # A quill in the raised arm, and what it just wrote.
    qx, qy = 27, round(base - 8 + wave)
    c.line([(qx - 1, qy + 4), (qx + 0.4, qy)], 1.1, GOLD)
    c.poly([(qx, qy + 1.4), (qx - 2, qy - 3), (qx - 0.4, qy - 8), (qx + 3.6, qy - 11), (qx + 3.8, qy - 5), (qx + 2, qy)], WHITE[0], WHITE[3])
    c.px(WHITE[2], (qx, qy), (qx + 1, qy - 2), (qx + 1, qy - 4), (qx + 2, qy - 6), (qx + 2, qy - 8), (qx - 1, qy - 3))


def star_whale(c, p):
    float_ = p.swing * 1.0
    cy = 19 + float_
    s = p.squash
    # Tail up behind, flukes spread.
    c.line([(8, cy + 1), (4.6, cy - 4), (4.4, cy - 7)], 4.6, NIGHT[1], NIGHT[3])
    tip = cy - 8.6 - p.swing * 0.8
    c.poly([(4.4, tip + 3), (0.8, tip - 3.4), (4.4, tip - 1), (9, tip - 3.6), (7, tip + 1.6)], NIGHT[0], NIGHT[3])
    body = c.ball(16.6, cy, 12.6 + s * 0.4, 8.8 - s * 0.5, NIGHT, light=-0.05)
    # A pale, grooved belly and a wide smile.
    low = c.mask(lambda d: d.ellipse((7 * SS, (cy + 1.6) * SS, 31 * SS, (cy + 14) * SS), fill=255)) & body
    colors = np.zeros((CELL, CELL, 3), np.uint8)
    colors[:] = WHITE[1]
    ys = np.mgrid[0:CELL, 0:CELL][0]
    colors[ys > cy + 5] = WHITE[2]
    c.paint(low, colors, NIGHT[3])
    for x in (13, 17, 21):
        for y in range(round(cy + 5), CELL):
            if low[y, x]:
                c.px(WHITE[3], (x, y))
    # The night sky on its back.
    c.px(GOLD, (12, cy - 5), (11, cy - 4), (13, cy - 4), (12, cy - 4), (12, cy - 3))
    c.px(GLOW, (12, cy - 4))
    c.px(WHITE[0], (17, cy - 7), (8, cy - 1), (21, cy - 6), (15, cy - 2), (9, cy - 5))
    c.px(WATER[0], (18, cy - 4), (6, cy - 2), (14, cy - 6))
    # Fin.
    c.ball(14, cy + 4.6 - p.swing * 1.2, 4, 2.2, (NIGHT[0], NIGHT[0], NIGHT[1], NIGHT[3]), turn=32 + p.swing * 16)
    face = round(cy - 2.6)
    # A lighter face, or the eyes would drown in the dark of its back.
    cheek = c.mask(lambda d: d.ellipse((17.4 * SS, (cy - 4.6) * SS, 31 * SS, (cy + 4) * SS), fill=255)) & body & ~low
    c.paint(cheek, NIGHT[0])
    eyes(c, p, 21, 26, face)
    c.px(ROSE, (19, cy + 1.6), (20, cy + 1.6), (28, cy + 1.6))
    c.px(NIGHT[3], (23, cy + 1.6), (24, cy + 2.6), (25, cy + 2.6), (26, cy + 1.6))
    # It breathes out stars.
    sx, sy = 19, round(cy - 14.4 - p.swing)
    c.art(sx - 2, sy, ["..y..", ".yYy.", "yYYYy", ".yYy.", ".y.y."], {"y": GOLD, "Y": GLOW})
    c.spark(WATER[0], (15, sy + 3), (24, sy + 4), (16, sy + 5))
    c.spark(GOLD, (12, sy + 1 + p.swing), (27, sy + 1 - p.swing), (30, cy - 9 + p.swing), (1, cy + 4 - p.swing))


# With the corner of the 16x16 square that shows its face, for small icons.
PETS = [
    (dewdrop, (9, 14)),
    (ember_chick, (10, 11)),
    (pebble_turtle, (15, 13)),
    (button_mouse, (8, 6)),
    (lantern_moth, (8, 6)),
    (paper_crane, (15, 9)),
    (spore_cap, (8, 14)),
    (moon_rabbit, (10, 6)),
    (ink_octopus, (8, 6)),
    (star_whale, (15, 9)),
]


def write(sheet, colors):
    key = {color: KEYS[i] for i, color in enumerate(colors)}
    key[None] = "Z"
    cells = [px[:3] if px[3] else None for px in sheet.get_flattened_data()]
    runs = "".join(f"{len(list(group))}{k}" for k, group in groupby(key[cell] for cell in cells))
    out = ["--!strict", "-- Generated by tools/ui/draw_pets.py. Do not edit by hand.", "", "return {"]
    out += [f"\tcell = {CELL},", f"\twidth = {sheet.width},", f"\theight = {sheet.height},"]
    out += [f"\tfeetY = {FEET},", "\t-- Cells of a pet's row, from 0. `idle` is the first of four."]
    out += ["\tframes = { " + ", ".join(f"{name} = {i}" for name, i in FRAMES.items()) + " },"]
    out += ["\t-- Each pet's row, and the 16x16 square around its face.", "\tpets = {"]
    for row, (draw, (x, y)) in enumerate(PETS):
        out += [f"\t\t{draw.__name__} = {{ row = {row}, faceX = {x}, faceY = {y} }},"]
    out += ["\t},", "\tpalette = {"]
    out += [f"\t\t{key[c]} = {{ {c[0]}, {c[1]}, {c[2]} }}," for c in colors]
    out += ["\t},", f'\tpixels = "{runs}",', "}", ""]
    (ROOT / "src/client/UI/PetData.luau").write_text("\n".join(out), encoding="utf-8", newline="\n")
    print(f"{len(PETS)} pets, {len(colors)} colours, {len(runs) // 1024} KB")


def preview(sheet, path):
    """Every frame large, and the faces as icons on the right."""
    zoom = 4
    icons = Image.new("RGBA", (16, sheet.height))
    for row, (_, (x, y)) in enumerate(PETS):
        icons.paste(sheet.crop((x, row * CELL + y, x + 16, row * CELL + y + 16)), (0, row * CELL + 8))
    whole = Image.new("RGBA", (sheet.width + 20, sheet.height), (120, 104, 150, 255))
    whole.alpha_composite(sheet)
    whole.alpha_composite(icons, (sheet.width + 2, 0))
    whole.resize((whole.width * zoom, whole.height * zoom), Image.NEAREST).save(path)


def main():
    sheet = Image.new("RGBA", (len(POSES) * CELL, len(PETS) * CELL))
    for row, (draw, _) in enumerate(PETS):
        for column, pose in enumerate(POSES):
            canvas = Canvas()
            draw(canvas, pose)
            sheet.paste(canvas.image(), (column * CELL, row * CELL))
    colors = sorted({px[:3] for px in sheet.get_flattened_data() if px[3]})
    assert len(colors) <= len(KEYS), f"{len(colors)} colours"
    write(sheet, colors)
    if len(sys.argv) > 1:
        preview(sheet, sys.argv[1])


if __name__ == "__main__":
    main()
