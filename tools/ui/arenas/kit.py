"""What every battle backdrop is drawn with: a canvas, brushes and the file format.

A scene is a function that draws one frame on a Canvas. It runs once per frame;
whatever differs from the first frame becomes the moving layer (`strip`), so the
still picture is always complete by itself. Things that move read `c.phase` or
`c.wave()`; everything else must come out the same each time.
"""
from itertools import groupby
import math
from pathlib import Path
from random import Random
from string import ascii_letters

import numpy as np
from PIL import Image, ImageDraw

W, H = 576, 340
FLOOR = 178  # where the ground begins, the same as in draw_arena.py
FOLDER = Path(__file__).resolve().parents[3] / "src/client/Battle/Arenas"
LETTERS = ascii_letters.replace("Z", "")  # Z means transparent
LIMIT = 190_000  # Studio scripts hold 200,000 characters

YY, XX = np.mgrid[0:H, 0:W]


def rgb(color):
    return tuple(int(color[i : i + 2], 16) for i in (0, 2, 4))


def blend(a, b, t):
    return "%02x%02x%02x" % tuple(round(p + (q - p) * t) for p, q in zip(rgb(a), rgb(b)))


def noise(seed, cell_x, cell_y, octaves=1):
    """Smooth 0..1 noise over the whole canvas."""
    out, total = np.zeros((H, W)), 0
    for o in range(octaves):
        cx, cy = max(1, cell_x / 2**o), max(1, cell_y / 2**o)
        dice = np.random.default_rng(seed * 31 + o)
        grid = dice.random((int(H / cy) + 3, int(W / cx) + 3))
        gx, gy = XX / cx, YY / cy
        ix, iy = gx.astype(int), gy.astype(int)
        fx, fy = gx - ix, gy - iy
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        top = grid[iy, ix] * (1 - fx) + grid[iy, ix + 1] * fx
        low = grid[iy + 1, ix] * (1 - fx) + grid[iy + 1, ix + 1] * fx
        out += (top * (1 - fy) + low * fy) / 2**o
        total += 1 / 2**o
    return out / total


class Canvas:
    def __init__(self, frame, frames, seed):
        self.img = Image.new("RGB", (W, H))
        self.d = ImageDraw.Draw(self.img)
        self.phase = frame / frames  # 0..1, and 1 is 0 again
        self.rng = Random(seed)

    def wave(self, offset=0.0, size=1.0):
        """-size..size, back where it was after the last frame."""
        return round(size * math.sin(2 * math.pi * (self.phase + offset)))

    def rect(self, x0, y0, x1, y1, color):
        if x1 >= x0 and y1 >= y0:
            self.d.rectangle((x0, y0, x1, y1), fill=rgb(color))

    def line(self, x0, y0, x1, y1, color, width=1):
        self.d.line((x0, y0, x1, y1), fill=rgb(color), width=width)

    def dot(self, x, y, color):
        if 0 <= x < W and 0 <= y < H:
            self.img.putpixel((int(x), int(y)), rgb(color))

    def poly(self, points, color):
        self.d.polygon(points, fill=rgb(color))

    def disc(self, x, y, r, color, squash=1.0):
        self.fill(((XX - x) ** 2 + ((YY - y) / squash) ** 2) <= (r + 0.3) ** 2, color)

    # Brushes that work on a mask (an H x W array of booleans).

    def _put(self, array):
        self.img = Image.fromarray(array)
        self.d = ImageDraw.Draw(self.img)

    def fill(self, mask, color):
        array = np.array(self.img)
        array[mask] = rgb(color)
        self._put(array)

    def bands(self, mask, value, ramp):
        """Flat steps of colour: value 0 gives the first of `ramp`, 1 the last."""
        steps = np.array([rgb(c) for c in ramp], dtype=np.uint8)
        array = np.array(self.img)
        index = np.clip((value * len(ramp)).astype(int), 0, len(ramp) - 1)
        array[mask] = steps[index][mask]
        self._put(array)

    def tint(self, mask, color, amount):
        array = np.array(self.img).astype(float)
        array[mask] = array[mask] * (1 - amount) + np.array(rgb(color)) * amount
        self._put(array.clip(0, 255).astype(np.uint8))

    def glow(self, x, y, r, color, amount=0.05, squash=1.0, above=None):
        """Light in flat rings. `above` keeps it off the ground."""
        away = np.sqrt((XX - x) ** 2 + ((YY - y) / squash) ** 2) / r
        for limit in (1, 0.78, 0.58, 0.4, 0.24):
            near = away < limit
            self.tint(near & (YY < above) if above else near, color, amount)

    def shape(self, points):
        """The mask of a polygon."""
        area = Image.new("1", (W, H))
        ImageDraw.Draw(area).polygon(points, fill=1)
        return np.array(area)

    # Things several places have.

    def lantern(self, x, y, big=False, string=0, ramp=("d9352c", "ff7a35", "ffc95a", "c02c2a"), dark="1c0c18"):
        w, h = (5, 13) if big else (3, 8)
        if string:
            self.line(x, y - string, x, y, dark)
        self.rect(x - w + 1, y, x + w - 1, y, dark)
        self.rect(x - w, y + 1, x + w, y + h - 1, ramp[0])
        self.rect(x - w + 1, y + 2, x + w - 1, y + h - 2, ramp[1])
        self.rect(x - w + 2, y + 3, x + w - 2, y + h - 3, ramp[2])
        for k in range(3, h - 1, 3):
            self.line(x - w, y + k, x + w, y + k, ramp[3])
        self.rect(x - w + 1, y + h, x + w - 1, y + h, dark)

    def roof(self, cx, y, w, h, lit, tile, dark, top="7c2831", under="0c0814", ridge=0.62):
        """Curved, upturned eaves with tile ridges and a lit underside."""
        flat = w * ridge
        for x in range(int(cx - w / 2), int(cx + w / 2) + 1):
            away = abs(x - cx)
            lift = int(48 * max(0, away / (w / 2) - 0.6) ** 1.5 * min(1, w / 90))
            low = y + h - lift
            high = y if away < flat / 2 else y + int((away - flat / 2) / (w / 2 - flat / 2) * (h - 4)) - lift // 2
            high = min(high, low - 3)
            for yy in range(high, low):
                seam = (x - int(cx)) % 5 == 0 or (yy - high) % 5 == 4
                self.dot(x, yy, top if yy == high else dark if seam else tile)
            self.dot(x, low, lit)
            self.dot(x, low + 1, under)

    def windows(self, x, y, w, h, cols, rows, ramp, frame):
        """Glowing paper windows, brightest in the middle."""
        self.rect(x - 1, y - 1, x + w, y + h, frame)
        for i in range(cols):
            for j in range(rows):
                a, b = x + i * w // cols, x + (i + 1) * w // cols - 2
                e, f = y + j * h // rows, y + (j + 1) * h // rows - 2
                away = abs((i + 0.5) / cols - 0.5) + abs((j + 0.5) / rows - 0.6) * 0.8
                k = min(len(ramp) - 1, max(0, round((1 - away) * (len(ramp) - 1) + self.rng.uniform(-0.6, 0.6))))
                self.rect(a, e, b, f, ramp[k])

    def slabs(self, ramp, seam, light, seed, vanish=60, across=13, first=9.0, grow=1.3, line_x=288):
        """Paving in perspective. Returns the row edges."""
        dice = Random(seed)
        edges, y, step = [FLOOR + 3], FLOOR + 3, first
        while y < H:
            y += int(step)
            step *= grow
            edges.append(min(y, H))
        for r, (y0, y1) in enumerate(zip(edges, edges[1:])):
            shift = 0.5 * (r % 2)
            for i in range(-across, across + 1):
                def at(yy, k):
                    return line_x + (k + shift) * W / across * (yy - vanish) / (H - vanish) * 1.25
                a0, b0, a1, b1 = at(y0, i), at(y0, i + 1), at(y1, i), at(y1, i + 1)
                if max(b0, b1) < 0 or min(a0, a1) > W:
                    continue
                self.poly([(a0, y0), (b0, y0), (b1, y1), (a1, y1)], ramp[dice.randrange(len(ramp))])
                self.line(a0, y0, a1, y1, seam)
                self.line(a0 + 1, y0 + 1, b0 - 1, y0 + 1, light)
            self.line(0, y0, W, y0, seam)
        return edges


def _runs(array, keys, clear=None):
    flat = array.reshape(-1, 3)
    hidden = clear.reshape(-1) if clear is not None else np.zeros(len(flat), bool)
    names = ["Z" if gone else keys[tuple(p)] for p, gone in zip(flat.tolist(), hidden.tolist())]
    return "".join(f"{len(list(group))}{key}" for key, group in groupby(names))


def render(scene, frames, seed):
    """Every frame as one H x W x 3 array each, in at most 48 colours together."""
    drawn = []
    for i in range(frames):
        canvas = Canvas(i, frames, seed)
        scene(canvas)
        drawn.append(np.array(canvas.img))
    stack = Image.fromarray(np.concatenate(drawn))
    flat = np.array(stack.quantize(48, kmeans=2, dither=Image.Dither.NONE).convert("RGB"))
    return [flat[i * H : (i + 1) * H] for i in range(frames)]


def save(name, note, pictures, ms, drift=None):
    colors = sorted({tuple(p) for picture in pictures for p in np.unique(picture.reshape(-1, 3), axis=0).tolist()})
    assert len(colors) <= len(LETTERS)
    keys = dict(zip(colors, LETTERS))
    still = pictures[0]
    out = [
        "--!strict",
        f"-- {note} Generated by tools/ui/draw_arenas.py. Do not edit by hand.",
        "",
        "return {",
        f"\twidth = {W},",
        f"\theight = {H},",
        f"\tfloor = {FLOOR}, -- where the ground begins",
        "\tpalette = {",
    ]
    out += [f"\t\t{key} = {{ {r}, {g}, {b} }}," for (r, g, b), key in keys.items()]
    out += ["\t},", f'\tpixels = "{_runs(still, keys)}",']
    memory = W * H * 4
    if len(pictures) > 1:
        moves = np.any([np.any(p != still, axis=2) for p in pictures[1:]], axis=0)
        rows, cols = np.where(moves.any(axis=1))[0], np.where(moves.any(axis=0))[0]
        y0, y1, x0, x1 = rows[0], rows[-1] + 1, cols[0], cols[-1] + 1
        box = (slice(y0, y1), slice(x0, x1))
        rest = np.concatenate([p[box] for p in pictures[1:]])
        same = np.concatenate([~np.any(p[box] != still[box], axis=2) for p in pictures[1:]])
        assert rest.shape[0] <= 1024, "an image holds 1024 pixels each way"
        memory += rest.shape[0] * rest.shape[1] * 4
        out += [
            "\t-- What moves: the frames after the first, one below the other.",
            "\tstrip = {",
            f"\t\tx = {x0},",
            f"\t\ty = {y0},",
            f"\t\twidth = {x1 - x0},",
            f"\t\theight = {rest.shape[0]},",
            f"\t\tframes = {len(pictures) - 1},",
            f"\t\tms = {ms},",
            f'\t\tpixels = "{_runs(rest, keys, same)}",',
            "\t},",
        ]
    if drift:
        out.append("\tdrift = {")
        for key, value in drift.items():
            if isinstance(value, str):
                value = "{ %d, %d, %d }" % rgb(value)
            elif isinstance(value, (tuple, list)):
                value = "{ %s }" % ", ".join("{ %d, %d, %d }" % rgb(v) if isinstance(v, str) else str(v) for v in value)
            out.append(f"\t\t{key} = {value},")
        out.append("\t},")
    out += ["}", ""]
    text = "\n".join(out)
    assert len(text) < LIMIT, f"{name}: {len(text)} characters is too much for one script"
    FOLDER.mkdir(parents=True, exist_ok=True)
    (FOLDER / f"{name}.luau").write_text(text, encoding="utf8", newline="\n")
    print(f"{name}: {len(text)} characters, {len(colors)} colours, {memory // 1024} KB of image memory")
