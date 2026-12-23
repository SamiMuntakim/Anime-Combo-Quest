"""The Blank Page: a manga page that fills with colour from the player's side."""
import math
from random import Random

import numpy as np

from .kit import FLOOR, H, W, XX, YY, noise

NOTE = "The Blank Page: panels coloured in on the left, still pencil on the right, over a sea of ink."
SEED, FRAMES, MS = 21, 3, 260
# Flecks of paint, floating up.
DRIFT = {"count": 16, "colors": ["d9774f", "5b93b8", "e0b453", "7fa56a"], "size": 2, "fall": -9, "side": 7, "sway": 12}

PAPER, SHADE, LINE, PENCIL, FAINT = "d3cabb", "c5bbab", "38344a", "8d8790", "b0a8a4"
INK = ["2f3350", "3c4262", "4d5575", "66708d"]

# The panels: outline, clockwise from the top left.
HARBOR = [(8, 10), (166, 10), (146, 150), (8, 150)]
VILLAGE = [(174, 10), (322, 10), (315, 74), (164, 74)]
TRAIN = [(162, 82), (314, 82), (306, 150), (152, 150)]
CASTLE = [(330, 10), (446, 10), (462, 150), (314, 150)]
EMPTY = [(454, 10), (568, 10), (568, 150), (470, 150)]


def panel(c, points, base):
    """Fills it and returns its mask; `border` is drawn after what is in it."""
    mask = c.shape(points)
    c.fill(mask, base)
    return mask


def border(c, points, color=LINE, wide=2):
    for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]):
        for k in range(wide):
            c.line(x0 + k, y0, x1 + k, y1, color)
            c.line(x0, y0 + k, x1, y1 + k, color)


def inside(c, mask, draw):
    """Runs `draw`, keeping only what lands on the mask."""
    before = np.array(c.img)
    draw()
    after = np.array(c.img)
    after[~mask] = before[~mask]
    c._put(after)


def dots(c, mask, strength, color, cell=5):
    """Screen tone: dots that grow with `strength` (0..1, may be an array)."""
    row = YY // cell
    dx = (XX + (row % 2) * cell / 2) % cell - cell / 2 + 0.5
    dy = YY % cell - cell / 2 + 0.5
    c.fill(mask & (dx * dx + dy * dy < (strength * cell * 0.66) ** 2), color)


def sketchy(c, x0, y0, x1, y1, color=PENCIL, over=4):
    """A pencil line that starts too early and ends too late."""
    long = math.hypot(x1 - x0, y1 - y0) or 1
    ux, uy = (x1 - x0) / long, (y1 - y0) / long
    c.line(x0 - ux * over, y0 - uy * over, x1 + ux * over, y1 + uy * over, color)


def harbor(c):
    c.bands(YY < 104, (YY - 8) / 96, ["8e5f94", "b06f8f", "cf8478", "dfa172", "e6bd80"])
    c.disc(104, 84, 17, "efd79b")
    for y, x0, x1 in ((34, 26, 74), (38, 40, 92), (56, 112, 150), (60, 96, 138)):
        c.rect(x0, y, x1, y + 2, "e2a98a")
    c.bands(YY >= 104, (YY - 104) / 46, ["6f7fa6", "5a7ba6", "4a6f9c", "446795"])
    dice = Random(3)
    for _ in range(46):
        x, y = dice.randrange(6, 160), dice.randrange(106, 150)
        c.line(x, y, x + dice.randrange(4, 14), y, "86a5bd" if dice.random() < 0.7 else "e6bd80")
    # The flagship, sails up.
    c.poly([(26, 104), (84, 104), (76, 118), (34, 118)], "6b4048")
    c.line(27, 106, 82, 106, "cf9a62")
    for x, tall, wide in ((42, 42, 20), (60, 52, 24), (75, 34, 14)):
        c.line(x, 104 - tall, x, 104, "4d3240")
        c.poly([(x - wide // 2, 108 - tall), (x + wide // 2, 108 - tall), (x + wide // 2 + 3, 96), (x - wide // 2 + 2, 96)], "b9525a")
        c.line(x - wide // 2 + 1, 102 - tall // 2, x + wide // 2 + 1, 102 - tall // 2, "9a4152")
    c.poly([(60, 50), (72, 54), (60, 58)], "b9525a")


def village(c):
    c.bands(YY < 80, (YY - 10) / 66, ["4a5a80", "5a6c90", "7583a2", "919ab0"])
    c.disc(286, 30, 13, "d8d8c0")
    dots(c, YY < 40, 0.32, "6f7da0", 6)
    ridge = 50 - 14 * noise(4, 40, 900)[0]
    c.fill(YY > ridge[None, :], "5f7391")
    for x, y, w, tiers in ((192, 74, 30, 1), (226, 72, 34, 2), (262, 74, 28, 1), (298, 74, 34, 1)):
        for i in range(tiers):
            half = w // 2 - i * 4
            c.rect(x - half + 3, y - 12, x + half - 3, y, "75606a")
            for k in range(x - half + 6, x + half - 6, 7):
                c.rect(k, y - 9, k + 3, y - 4, "e3b877")
            c.roof(x, y - 20, half * 2 + 10, 8, "8fa9ae", "4c6d80", "3f5b70", "7593a0", "3a4560")
            y -= 18


def train(c):
    """Only two colours yet: ink wash, and the lamp light."""
    c.bands(YY > 0, (YY - 82) / 68, ["9d9aa8", "a9a5ae", "b7b1b3"])
    hill = 116 - 12 * noise(9, 50, 900)[0]
    c.fill(YY > hill[None, :], "8b8898")
    for k in range(5):
        c.disc(250 - k * 17, 102 - k * 3, 6 + k, "c4bdbb", 0.8)
    c.rect(160, 137, 310, 139, "5a566a")
    for x in range(160, 312, 12):
        c.rect(x, 140, x + 4, 150, "716d80")
    for x in (166, 200, 234):
        c.rect(x, 118, x + 31, 134, "5f5b70")
        c.rect(x, 116, x + 31, 118, "7b7789")
        for k in range(4):
            c.rect(x + 3 + k * 7, 122, x + 7 + k * 7, 127, "e3bd76")
        for k in (5, 24):
            c.disc(x + k, 135, 2, "474359")
    c.rect(268, 112, 280, 134, "5f5b70")
    c.rect(280, 119, 298, 134, "534f65")
    c.rect(291, 109, 295, 119, "474359")
    c.disc(298, 126, 2, "f0d795")
    for k in (4, 14, 25):
        c.disc(270 + k, 135, 3, "474359")
    dots(c, YY > 0, np.clip((XX - 200) / 260, 0, 0.45), "bcb5b4", 5)


def castle(c):
    """Pencil, with the first grey tone in one corner."""
    dots(c, YY > 96, np.clip((YY - 96) / 90, 0, 1) * np.clip((420 - XX) / 100, 0, 1), FAINT, 6)
    for x, w, top in ((346, 26, 78), (378, 40, 48), (424, 24, 88)):
        sketchy(c, x, top, x, 150)
        sketchy(c, x + w, top, x + w, 150)
        sketchy(c, x, top, x + w, top)
        sketchy(c, x - 3, top, x + w / 2, top - 26)
        sketchy(c, x + w + 3, top, x + w / 2, top - 26)
        c.line(x + 1, top + 2, x + 1, 148, FAINT)
    for x, y in ((392, 66), (404, 66), (356, 94), (433, 102)):
        c.rect(x, y, x + 5, y + 9, PENCIL)
        c.rect(x + 1, y + 1, x + 4, y + 8, PAPER)
    sketchy(c, 372, 112, 424, 112)
    c.d.arc((388, 122, 410, 164), 180, 360, fill=(141, 135, 144))
    # Construction lines nobody rubbed out.
    for x0, y0, x1, y1 in ((334, 126, 452, 60), (338, 44, 456, 134), (398, 14, 398, 60)):
        c.line(x0, y0, x1, y1, "c3bab0")
    c.d.ellipse((408, 20, 432, 44), outline=(176, 168, 164))


def bubble(c, x, y, w, h, tail, edge=LINE):
    for grow, color in ((2, edge), (0, "e0d8ca")):
        c.fill((((XX - x) / (w + grow)) ** 2 + ((YY - y) / (h + grow)) ** 2) <= 1, color)
        c.poly([(x + tail - 5 - grow, y + h - 3), (x + tail + 5 + grow, y + h - 3), (x + tail * 1.7, y + h + 9 + grow)], color)


def pencil(c, tip_x, tip_y):
    """As tall as a tower, busy with the last panel."""
    dx, dy = 0.5, -0.866
    nx, ny = -dy, dx

    def at(along, across):
        return tip_x + dx * along + nx * across, tip_y + dy * along + ny * across

    c.poly([at(0, 0), at(16, -7), at(16, 7)], "d8b48c")
    c.poly([at(0, 0), at(6, -2.6), at(6, 2.6)], LINE)
    for a, b, color in ((-7, -2.4, "c99a45"), (-2.4, 2.4, "ddb25a"), (2.4, 7, "b8873c")):
        c.poly([at(16, a), at(16, b), at(84, b), at(84, a)], color)
    c.poly([at(84, -7), at(84, 7), at(92, 7), at(92, -7)], "a9a6ae")
    c.poly([at(92, -7), at(92, 7), at(102, 6), at(102, -6)], "cf8a90")


def sea(c):
    """Ink from one side of the page to the other, with the panels standing in it."""
    top = np.array([155 + c.wave(x / 72, 1.6) + (1 if (x // 6) % 5 == 0 else 0) for x in range(W)])[None, :]
    area = (YY >= top) & (YY < FLOOR)
    c.bands(area, (YY - 153) / 27, INK[::-1])
    c.fill((YY >= top) & (YY < top + 1), "8d95a8")
    dice = Random(5)
    for i in range(54):
        x, y = dice.randrange(W), dice.randrange(160, FLOOR - 2)
        shift = c.wave(dice.random(), 3)
        c.line(x + shift, y, x + shift + dice.randrange(6, 20), y, INK[3] if y < 168 else INK[2])


def ground(c):
    """A sheet of paper lying down: painted boards on the left, an empty grid on the right."""
    low = YY >= FLOOR
    c.bands(low, (YY - FLOOR) / (H - FLOOR), ["b4aa9e", "aca297", "a59b91", "9e948b"])
    for x in range(-14, 15):  # the pale lines of drawing paper, in perspective
        c.line(288 + x * 34, FLOOR, 288 + x * 92, H, "9a9599")
    y, step = FLOOR + 8, 9
    while y < H:
        c.line(0, y, W, y, "9a9599")
        y += step
        step *= 1.32
    # Colour washes in from the left and ends in screen tone.
    edge = 236 + 26 * noise(31, 60, 26, 2)
    near = (edge - XX) / 90
    wash = ["7f9a76", "8aa47c", "97ad83"]
    c.bands(low & (near > 1), (YY - FLOOR) / (H - FLOOR), wash[::-1])
    dots(c, low & (near > 0) & (near <= 1), 0.25 + 0.95 * near, wash[1], 8)
    for x in range(-14, 1):
        c.fill(low & (near > 0.9) & (np.abs(XX - (288 + x * (34 + 58 * (YY - FLOOR) / (H - FLOOR)))) < 0.8), "738c6c")
    dice = Random(14)
    for _ in range(34):
        x, y = dice.randrange(0, 190), dice.randrange(FLOOR + 8, H - 4)
        c.line(x, y, x + dice.randrange(4, 13), y, dice.choice(["728b6b", "a9bb92"]))
    for x, y, r in ((420, 214, 9), (437, 221, 4), (498, 300, 12), (520, 292, 5), (350, 318, 6)):  # drops of ink
        c.disc(x, y, r, "7d7a88", 0.36)
        c.disc(x - r * 0.3, y - 1, r * 0.4, "918e98", 0.3)
    # The edge of the sheet is a panel border: this is what everyone stands on.
    c.rect(0, FLOOR, W, FLOOR + 3, LINE)
    c.line(0, FLOOR + 4, W, FLOOR + 4, "8b8389")


def draw(c):
    c.fill(YY < FLOOR, PAPER)
    c.fill((YY < FLOOR) & ((XX + YY) % 23 == 0) & (XX > 320), "cdc4b5")
    for points, base, paint in (
        (HARBOR, "cf8478", harbor),
        (VILLAGE, "5a6c90", village),
        (TRAIN, "b7b1b3", train),
        (CASTLE, "d8cfc1", castle),
        (EMPTY, "d8cfc1", None),
    ):
        mask = panel(c, points, base)
        if paint:
            inside(c, mask, lambda: paint(c))
        border(c, points, LINE if points not in (CASTLE, EMPTY) else "5b566a", 2 if points is not EMPTY else 1)
    # Nobody has said anything yet.
    bubble(c, 150, 40, 27, 15, -8)
    bubble(c, 330, 104, 21, 12, -7, "5b566a")
    bubble(c, 520, 44, 29, 17, 9, "5b566a")
    # The pencil goes to and fro over the line it is drawing.
    c.line(486, 128, 528 + c.wave(0, 4), 128, PENCIL)
    c.line(486, 129, 520 + c.wave(0, 4), 129, FAINT)
    pencil(c, 530 + c.wave(0, 4), 128 + c.wave(0.25, 1))
    sea(c)
    ground(c)
