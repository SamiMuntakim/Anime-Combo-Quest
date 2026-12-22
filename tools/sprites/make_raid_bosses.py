"""Draws the raid bosses (Data/Raids.luau) over fighters we already have.

    python tools/sprites/make_raid_bosses.py [preview.png]

Each one borrows the poses of a Redwake pirate, gets its own colours, is made
twice as big with smoothed steps, and then gets what makes it a boss at full
detail: horns, antlers, glowing eyes. Everything follows the head from frame to
frame. Writes SpriteData/raid_<boss>/ and the sheets to look at.
"""
import json
import math
import sys
import tempfile
from pathlib import Path

from PIL import Image

import import_character
from make_duskveil import LOOKS, PIRATES, POSES, timeline_of, trimmed

INK = (10, 6, 16)
BIG = 256  # cell; the borrowed art has 128


def ramp(*text):
    return [tuple(bytes.fromhex(c)) for c in " ".join(text).split()]


def recolor(names, new):
    """Old colours, dark to light, to new ones."""
    return dict(zip(ramp(names), ramp(new), strict=True))


def doubled(image):
    """Scale2x: twice as big, with the corners of slanted edges filled in."""
    width, height = image.size
    source, out = image.load(), Image.new("RGBA", (width * 2, height * 2))
    target = out.load()

    def at(x, y):
        return source[min(max(x, 0), width - 1), min(max(y, 0), height - 1)]

    for y in range(height):
        for x in range(width):
            here, up, down, left, right = at(x, y), at(x, y - 1), at(x, y + 1), at(x - 1, y), at(x + 1, y)
            corners = [here] * 4
            if up != down and left != right:
                corners = [left if left == up else here, right if up == right else here,
                           left if left == down else here, right if down == right else here]
            for i, color in enumerate(corners):
                target[x * 2 + i % 2, y * 2 + i // 2] = color
    return out


class Head:
    """Where the head is on the big picture. `up` and `front` are directions."""

    def __init__(self, x, y, angle):
        self.x, self.y = x * 2 + 1, y * 2 + 1
        self.up = (-math.cos(angle), -math.sin(angle))
        self.front = (math.sin(angle), -math.cos(angle))

    def at(self, front, up):
        return (self.x + self.front[0] * front + self.up[0] * up, self.y + self.front[1] * front + self.up[1] * up)


def curve(points, steps=60):
    """A smooth line through three points (quadratic, middle one is the pull)."""
    (ax, ay), (bx, by), (cx, cy) = points
    for i in range(steps + 1):
        t = i / steps
        yield t, (1 - t) ** 2 * ax + 2 * t * (1 - t) * bx + t * t * cx, (1 - t) ** 2 * ay + 2 * t * (1 - t) * by + t * t * cy


def horn(points, radius, tones, rings=0):
    """A tapering horn as {pixel: colour}, lit from above."""
    dark, middle, light = tones
    out = {}
    for t, x, y in curve(points):
        r = radius * (1 - t) + 0.6
        for j in range(math.floor(y - r), math.ceil(y + r) + 1):
            for i in range(math.floor(x - r), math.ceil(x + r) + 1):
                if math.dist((i, j), (x, y)) <= r:
                    side = (j - y) / r - (i - x) / r * 0.4
                    color = light if side < -0.35 else dark if side > 0.45 else middle
                    if rings and int(t * rings) % 2 and color != light:
                        color = dark
                    out[i, j] = color
    return out


def blob(x, y, r, color):
    return {(i, j): color for i in range(int(x - r), int(x + r) + 2) for j in range(int(y - r), int(y + r) + 2)
            if math.dist((i, j), (x, y)) <= r}


def outlined(shape):
    edge = {}
    for x, y in shape:
        for near in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if near not in shape:
                edge[near] = INK
    return edge | shape


def stamp(image, shape, behind=False):
    pixels = image.load()
    for (x, y), color in shape.items():
        if 0 <= x < image.width and 0 <= y < image.height and not (behind and pixels[x, y][3]):
            pixels[x, y] = (*color, 255)


def glow_eyes(image, head, spots, color, core):
    for front, up in spots:
        x, y = head.at(front, up)
        stamp(image, blob(x, y, 1.6, color))
        stamp(image, blob(x, y, 0.6, core))


# ------------------------------------------------------------------- the bosses

def basalt(image, head):
    """Curled ram horns of glowing rock, and rock growing out of the shoulders."""
    tones = ramp("6e2413 d2591c ffc24a")
    stamp(image, outlined(horn([head.at(-4, 12), head.at(-24, 26), head.at(-20, 44)], 5, tones, 9)), behind=True)
    stamp(image, outlined(horn([head.at(2, 13), head.at(20, 26), head.at(17, 46)], 5, tones, 9)))
    for front, up, size in ((-22, -8, 26), (-34, -16, 22), (-42, -28, 15)):
        points = [head.at(front, up), head.at(front - size * 0.5, up + size * 0.5), head.at(front - size * 0.6, up + size)]
        stamp(image, outlined(horn(points, 6, ramp("2a232d 514856 857a88"))), behind=True)
    glow_eyes(image, head, ((3, 1), (9, 1)), (255, 170, 40), (255, 250, 200))


def wildroot(image, head):
    """Antlers of living wood with blossoms on every tip."""
    wood = ramp("3a2417 74492a b98450")
    for back in (True, False):
        side = -1 if back else 1
        root = head.at(-8 + side * 3, 20)
        bend, tip = head.at(-10 + side * 22, 30), head.at(-8 + side * 24, 56)
        parts = horn([root, bend, tip], 3, wood)
        for share, reach in ((0.45, (14, 12)), (0.72, (12, 10))):
            _, x, y = list(curve([root, bend, tip]))[int(share * 60)]
            end = (x + side * reach[0] * head.front[0] + head.up[0] * reach[1],
                   y + side * reach[0] * head.front[1] + head.up[1] * reach[1])
            parts |= horn([(x, y), ((x + end[0]) / 2 + side * 3, (y + end[1]) / 2 + 2), end], 2, wood)
            parts |= flower(*end, 3)
        parts |= flower(*tip, 4)
        stamp(image, outlined(parts), behind=back)
    glow_eyes(image, head, ((2, 0),), (200, 255, 120), (255, 255, 230))


def flower(x, y, r):
    out = {}
    for i in range(5):
        turn = i * math.tau / 5 - math.pi / 2
        out |= blob(x + math.cos(turn) * r * 0.8, y + math.sin(turn) * r * 0.8, r * 0.6,
                    (255, 214, 232) if i in (0, 4) else (240, 130, 176))
    return out | blob(x, y, r * 0.35, (255, 226, 110))


def redmoon(image, head):
    """Two long horns and a pair of burning eyes in the mask."""
    tones = ramp("4a0e1a a3202c ff7a58")
    stamp(image, outlined(horn([head.at(-6, 14), head.at(-26, 34), head.at(-14, 56)], 4, tones, 7)), behind=True)
    stamp(image, outlined(horn([head.at(4, 14), head.at(28, 28), head.at(22, 56)], 4.5, tones, 7)))
    glow_eyes(image, head, ((-3, 0), (3, 0)), (255, 60, 50), (255, 226, 190))


BOSSES = {
    "basalt": {
        "from": "brute", "spots": LOOKS["boulder"]["spots"], "draw": basalt,
        "colors": {
            # The dark lines between his muscles are where the lava shows.
            **recolor("754a20 94502b b16f3a c48141 e59858 e7a061 e9ab6e c19061 80634a",
                      "ffb03c d2521a 3a313d 4b414f 615665 6d6170 82768a 564b5a c2461a"),
            **recolor("371c1a 64181c 942029", "1b1220 2f2036 4a3052"),
            **recolor("161621 1b1b29 27283a 2d2d44 303045", "150f18 1d1621 2a212e 352b39 3e3343"),
            **recolor("3c3b47 544642 81766d", "7c2412 c94a17 ff9c30"),
        },
    },
    "wildroot": {
        "from": "tempest", "spots": LOOKS["sealer"]["spots"], "draw": wildroot,
        "colors": {
            **recolor("c19a68 e5b680 fbd3af", "7fa35c b4d483 e2f3b4"),
            **recolor("5a8472 85b998 a1e4bb", "b0451f ea7f2c ffc45a"),
            **recolor("0e1928 1c262f 0e2434 1c2b4b 233751 265359", "0f2014 1a301c 1d3a20 28512a 3a6c33 518a3f"),
            **recolor("321415 58171e 9b2131", "35173f 662a72 a349a8"),
            **recolor("4f483a 6c563f 896241 a98258", "4d3a1c 7b5a26 b1893a dcb858"),
        },
        # The hat is a rose, the coat below it is leaves.
        "hat": (recolor("0e1928 1c262f 0e2434 1c2b4b 233751 265359", "4a0f33 64153f 7d1c4c a82a62 d44480 f27aa8"),
                27, -30, -2.5),
    },
    "redmoon": {
        "from": "headsman", "draw": redmoon,
        "spots": {
            ("idle", 1): (67, 64, 1.4), ("idle", 2): (76, 75, 1.4), ("dash", 1): (86, 78, 1.4), ("dash", 2): (96, 67, 1.4),
            ("attack", 1): (64, 68, 1.4), ("attack", 2): (67, 79, 1.6), ("attack", 3): (76, 72, 1.4), ("hurt", 1): (49, 66, 0.6),
            ("airborne", 1): (52, 73, 0.7), ("knockback", 1): (56, 82, 1.2), ("knockdown", 1): (42, 98, 0),
            ("ko", 1): (87, 109, 2.6),
        },
        "colors": {
            **recolor("9e6747 d0946a e9b088 ebcab5", "4e4570 7a70a4 a59ccb ff6b52"),
            **recolor("ac3620 d96d20", "a9a6cf f4f2ff"),
            **recolor("251616 3b1313 581c1d 7e2323 753b2e", "2a0812 4a0d1c 7d1526 b9202f c98a3c"),
            **recolor("2b2427 382e30 42393c 52484c 6a5d5c", "221c33 2d2543 3a3056 4c4070 6d5f98"),
        },
    },
}


def draw(image, boss, spot):
    out = image.copy()
    pixels = out.load()
    head = Head(*spot)
    way = (math.cos(spot[2]), math.sin(spot[2]))
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = pixels[x, y]
            if not a:
                continue
            color = boss["colors"].get((r, g, b), (r, g, b))
            if "hat" in boss:
                hat, reach, top, bottom = boss["hat"]
                down = (x - spot[0]) * way[0] + (y - spot[1]) * way[1]
                if (r, g, b) in hat and top <= down < bottom and math.dist((x, y), spot[:2]) < reach:
                    color = hat[r, g, b]
            pixels[x, y] = (*color, 255)
    out = doubled(out)
    boss["draw"](out, head)
    return out


def enlarge(timeline):
    """The timeline for the big cell: every point on it moves twice as far out."""
    def point(p):
        return [p[0] * 2, p[1] * 2]
    for clip in timeline["body"].values():
        for frame in clip["frames"]:
            for key in import_character.PINS:
                if key in frame:
                    frame[key] = point(frame[key])
        for event in clip.get("events", []):
            if not isinstance(event["pin"], str):
                event["pin"] = point(event["pin"])
            for step in event.get("track", []):
                step["x"], step["y"] = step["x"] * 2, step["y"] * 2
    return timeline | {"cell": BIG, "feet": point(timeline["feet"])}


def main():
    if not PIRATES.is_dir():
        catalog = import_character.roster()
        for unit in catalog:
            if unit.startswith("raid_"):
                import_character.main(unit, catalog)
        if len(sys.argv) > 1:
            rows = []
            for unit in catalog:
                if unit.startswith("raid_"):
                    with Image.open(catalog[unit]["folder"] / "body.png") as sheet:
                        rows.append(sheet.convert("RGBA"))
            preview = Image.new("RGBA", (max(row.width for row in rows), sum(row.height for row in rows)))
            y = 0
            for row in rows:
                preview.paste(row, (0, y))
                y += row.height
            preview.save(sys.argv[1])
        return
    import_character.SCALE = 1.5  # at 2 the horns would be behind the battle's buttons
    rows = []
    for name, boss in BOSSES.items():
        timeline, body_art, effect_art = timeline_of(PIRATES / boss["from"])
        timeline = trimmed(timeline, (*POSES, "attack"))
        row = []
        with tempfile.TemporaryDirectory() as folder:
            out = Path(folder)
            for clip in timeline["body"]:
                (out / "body" / clip).mkdir(parents=True)
                for path in sorted((body_art / clip).glob("*.png")):
                    image = Image.open(path).convert("RGBA")
                    image = draw(image, boss, boss["spots"][clip, int(path.stem)])
                    image.save(out / "body" / clip / path.name)
                    row.append(image)
            for effect in timeline["effects"]:
                (out / "fx" / effect).mkdir(parents=True)
                for path in sorted((effect_art / effect).glob("*.png")):
                    doubled(Image.open(path).convert("RGBA")).save(out / "fx" / effect / path.name)
            # One swing does for all their moves; what lands on the team differs.
            import_character.build(f"raid_{name}", enlarge(timeline), out / "body", out / "fx",
                                   dict.fromkeys(("ATTACK", "SKILL", "ULT"), "attack"))
        rows.append(row)
    if len(sys.argv) > 1:
        sheet = Image.new("RGBA", (max(map(len, rows)) * BIG, len(rows) * BIG), (84, 60, 72, 255))
        for y, row in enumerate(rows):
            for x, image in enumerate(row):
                sheet.alpha_composite(image, (x * BIG, y * BIG))
        sheet.save(sys.argv[1])


if __name__ == "__main__":
    main()
