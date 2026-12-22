"""Draws the Duskveil Squad (chapter 2) over fighters we already have.

    python tools/sprites/make_duskveil.py && python tools/sprites/import_mobs.py duskveil

Every member borrows the poses of a Redwake pirate or an older character pack and
is redrawn frame by frame: new cloth, bare skin turned into wrappings, and a mask,
headband or paper face that follows the head. Writes
assets/mobs/Duskveil-Squad-Sprites/. Look at the sheet it saves next to them.
"""
import colorsys
import json
import math

from PIL import Image

from import_character import from_manifest
from resolution84 import LEGACY as ROOT
from import_mobs import convert

OUT = ROOT / "assets/mobs/Duskveil-Squad-Sprites"
PIRATES = ROOT / "assets/mobs/Redwake-Pirates-Sprites"
PACKS = ROOT / "assets/characters"
POSES = ("idle", "dash", "hurt", "airborne", "knockback", "knockdown", "ko")

# Cloth and other materials, dark to light.
RAMPS = {
    "night": ["0b0a16", "191a30", "272b49", "3a4166", "556089"],
    "slate": ["0d0f16", "20242f", "363c4b", "535b6d", "7d8699"],
    "violet": ["1c0d2e", "3d1c5e", "61308f", "8b4fc4", "bd8bef"],
    "plum": ["14091c", "2d163a", "46254f", "653a6b", "8d5b8c"],
    "paper": ["6d6472", "9d94a0", "cbc3c4", "e9e3da", "fffaf0"],
    "straw": ["3c2613", "6d4a22", "a17736", "cda558", "efd58d"],
    "ink": ["07070d", "11121b", "1c1e2b", "2d3042", "454a60"],
    "moss": ["0b160f", "1a3021", "2c4b30", "456e41", "75a05c"],
    "mint": ["1c4344", "3c7a74", "72b3a2", "aedcc8", "e4f8ec"],
    "steel": ["2d3340", "596273", "8c97a9", "c0cad6", "f3f8ff"],
    "wood": ["2a160d", "4c2b17", "7a4a28", "a6703f", "d09c62"],
    "bone": ["57483e", "8d7a68", "c0ad94", "e3d5bb", "fbf4e2"],
    "ghost": ["4b4a68", "7d7da0", "aeb0cd", "d8daee", "ffffff"],
}
RAMPS = {name: [tuple(bytes.fromhex(c)) for c in ramp] for name, ramp in RAMPS.items()}
EYES = (150, 60, 235)


def colors(text):
    return {tuple(bytes.fromhex(c)) for c in text.split()}


WHITES = colors("fdf6f3 f5eae5 eee2de dbcbc5 b9b3ad 958f90")


def shade(ramp, color, low, high):
    """The colour of `ramp` as light as `color` is between `low` and `high`."""
    at = (light(color) - low) / max(1, high - low)
    return RAMPS[ramp][min(4, max(0, int(at * 5)))]


def light(color):
    return color[0] * 0.3 + color[1] * 0.59 + color[2] * 0.11


def blob(points):
    """The biggest group of points that touch, with small gaps allowed."""
    left, best = set(points), []
    while left:
        group, todo = [], [left.pop()]
        while todo:
            x, y = todo.pop()
            group.append((x, y))
            near = {(x + i, y + j) for i in range(-2, 3) for j in range(-2, 3)} & left
            left -= near
            todo += near
        if len(group) > len(best):
            best = group
    return best


def middle(points):
    return sum(p[0] for p in points) / len(points), sum(p[1] for p in points) / len(points)


def head_of(pixels, look, spot):
    """(hair, face, direction from hair to chin, middle of the face)"""
    if spot:
        face = [p for p in pixels if math.dist(p, spot[:2]) < 8 and pixels[p] in look["skin"]]
        return set(), face, (math.cos(spot[2]), math.sin(spot[2])), spot[:2]
    hair = blob([p for p, c in pixels.items() if c in look["hair"]])
    hx, hy = middle(hair)
    face = [p for p, c in pixels.items() if c in look["skin"] and min(math.dist(p, h) for h in hair) < 6
            and math.dist(p, (hx, hy)) < look.get("reach", 13)]
    face = blob(face) if face else []
    if not face:
        return set(hair), [], (0, 1), (hx, hy)
    fx, fy = middle(face)
    far = math.dist((fx, fy), (hx, hy)) or 1
    return set(hair), face, ((fx - hx) / far, (fy - hy) / far), (fx, fy)


def redraw(image, look, spot=None):
    width, height = image.size
    source = image.load()
    pixels = {(x, y): source[x, y][:3] for x in range(width) for y in range(height) if source[x, y][3]}
    hair, face, (dx, dy), (cx, cy) = head_of(pixels, look, spot)
    face = set(face)
    out = {}
    for point, color in pixels.items():
        for ramp, names in look["cloth"].items():
            if color in names:
                lows = [light(c) for c in names]
                out[point] = shade(ramp, color, min(lows), max(lows))
                break
        else:
            if color in look["skin"]:
                lows = [light(c) for c in look["skin"]]
                out[point] = shade(look["wrap"], color, min(lows), max(lows) + 1)
            else:
                out[point] = color
    # Parts of the head that share their colours with the clothes.
    for names, ramp, reach, top, bottom in look.get("near", []):
        lows = [light(c) for c in names]
        for point, color in pixels.items():
            at = (point[0] - cx) * dx + (point[1] - cy) * dy
            if color in names and top <= at < bottom and math.dist(point, (cx, cy)) < reach:
                out[point] = shade(ramp, color, min(lows), max(lows))

    if face:
        if look.get("blank"):  # the whole face, eyes too
            rows, columns = {}, {}
            for x, y in face:
                rows.setdefault(y, []).append(x)
                columns.setdefault(x, []).append(y)
            face |= {(x, y) for x, y in pixels if x in columns and y in rows
                     and min(rows[y]) <= x <= max(rows[y]) and min(columns[x]) <= y <= max(columns[x])}
        # How far down the face a pixel is, from the forehead to the chin.
        down = {p: (p[0] - cx) * dx + (p[1] - cy) * dy for p in face}
        ordered = sorted(down.values())
        lows = [light(c) for c in look["skin"]]
        for part, top, bottom in look["face"]:
            low, high = (ordered[min(len(ordered) - 1, int(len(ordered) * share))] for share in (top, bottom))
            for point in face:
                if low <= down[point] < high or bottom == 1 and down[point] == high:
                    if part == "skin":
                        out[point] = pixels[point]
                    elif look.get("blank"):
                        out[point] = RAMPS[part][3 if down[point] < high - 2 else 2]
                    else:
                        out[point] = shade(part, pixels[point], min(lows), max(lows) + 1)
        if look.get("plate"):  # a blank steel plate where the band meets the forehead
            edge = ordered[int(len(ordered) * look["plate"])]
            for point in pixels:
                at = (point[0] - cx) * dx + (point[1] - cy) * dy
                side = (point[0] - cx) * dy - (point[1] - cy) * dx
                if edge - 3.5 <= at < edge and -1 < side < 5 and point in out and light(pixels[point]) > 25:
                    out[point] = RAMPS["steel"][4 if at < edge - 1.6 else 2]
        if look.get("extra"):
            look["extra"](out, face, down, (cx, cy), (dx, dy))

    result = Image.new("RGBA", image.size)
    result.putdata([(*out[x, y], 255) if (x, y) in out else (0, 0, 0, 0) for y in range(height) for x in range(width)])
    return result


def ink_line(out, face, down, center, way):
    """One brush stroke down a paper face."""
    for point in face:
        side = -(point[0] - center[0]) * way[1] + (point[1] - center[1]) * way[0]
        if -1 <= side < 1:
            out[point] = RAMPS["ink"][1]


def glowing_eyes(out, face, down, center, way):
    """Two slits in a blank mask."""
    for point in face:
        side = -(point[0] - center[0]) * way[1] + (point[1] - center[1]) * way[0]
        if -1.6 <= down[point] < 0.2 and (-3 <= side < -1 or 1 <= side < 3):
            out[point] = EYES


# "skin" becomes `wrap`, except on the face, which is split from the forehead down
# into `face` bands. The head is found by its `hair`, or by hand: `spots` has the
# eyes and the way to the chin for every frame.
LOOKS = {
    "trainee": {
        "from": PIRATES / "deckhand",
        "skin": colors("f2b578 e9a660 f3c99e c59862 b98146"),
        "hair": colors("b72f2b 891e1c"),
        "cloth": {
            "violet": colors("b72f2b 891e1c 4e1b16"),
            "night": colors("623429 643a28 492c22 3d1f17 513729 301f17 2d1a13 28130e 180f0c 1a1618 a16b38 7d5e3f 6e412a"),
        },
        "wrap": "slate", "face": [("skin", 0, 0.5), ("night", 0.5, 1)], "plate": 0.12,
    },
    "smoke": {
        "from": PIRATES / "viper",
        "skin": colors("e5bf9d 957561 664740"),
        "hair": colors("36253d 4a2848 2f1626"),
        "cloth": {
            "slate": colors("36253d 4a2848 2f1626 251929 1b0f1a 0f090f 4c3a3a"),
            "paper": colors("10412e 0e161d 182231"),
            "ink": colors("2a2651 422446 28233a 1c192e 12111c 100d17 05050a 260f19"),
            "violet": colors("4b1523"),
            "steel": colors("88a285 466652"),
        },
        "wrap": "slate", "face": [("slate", 0, 0.45), ("skin", 0.45, 1)],
    },
    "twin": {
        "from": PACKS / "orange_fox_ninja",
        "skin": colors("ffb770 ffda9b df7740 983e28"),
        "hair": colors("f9b51b c47a11 ffe164 fff4a2 8b440d"),
        "cloth": {
            "paper": colors("f9b51b c47a11 ffe164 fff4a2 8b440d f0710d d14217 ff9923"),
            "violet": colors("600f26 9f1429 11244a 235293 a1aec3 686572 e5efff 499be2"),
            "ghost": colors("29273a 41404d"),
            "ink": colors("17141f"),
        },
        "wrap": "paper", "face": [("paper", 0, 1)], "blank": True, "extra": ink_line, "reach": 15,
    },
    "sealer": {
        "from": PIRATES / "tempest",
        "skin": colors("fbd3af e5b680 c19a68"),
        "hair": set(),
        "cloth": {
            "plum": colors("265359 233751 1c2b4b 0e2434 0e1928 1c262f"),
            "ink": colors("a1e4bb 85b998 5a8472 4f483a"),
            "violet": colors("9b2131 58171e 321415"),
            "bone": colors("a98258 896241 6c563f"),
        },
        "wrap": "night", "face": [("skin", 0, 0.6), ("night", 0.6, 1)],
        "near": [(colors("265359 233751 1c2b4b 0e2434 0e1928 1c262f"), "straw", 27, -30, -2.5)],
        "spots": {
            ("idle", 1): (67, 71, 1.2), ("idle", 2): (74, 79, 1.2), ("dash", 1): (83, 86, 1.2), ("dash", 2): (89, 72, 1.2),
            ("attack", 1): (66, 70, 1.2), ("attack", 2): (68, 71, 1.2), ("attack", 3): (67, 71, 1.2), ("hurt", 1): (57, 72, 0.77),
            ("airborne", 1): (58, 87, 0.57), ("knockback", 1): (60, 87, 1.2), ("knockdown", 1): (49, 103, 0.05),
            ("ko", 1): (81, 112, 1.65),
        },
    },
    "medic": {
        "from": PIRATES / "surgeon",
        "skin": colors("f4c396 bc9479"),
        "hair": set(),
        "cloth": {
            "mint": colors("fdf6f3 f5eae5 eee2de dbcbc5 b9b3ad 958f90 65655b"),
            "violet": colors("9f2632 841724 571319"),
            "night": colors("303452 363436 222a34 1e1e27"),
            "wood": colors("543224 341c1b 50483d 9b5c40 987b69"),
        },
        "wrap": "slate", "face": [("skin", 0, 1)],
        "near": [
            (WHITES, "plum", 17, -20, 2),
            (WHITES, "mint", 8, 2, 9),
        ],
        "spots": {
            ("idle", 1): (67, 69, 1.4), ("idle", 2): (74, 78, 1.4), ("dash", 1): (61, 82, 1.3), ("dash", 2): (88, 71, 1.4),
            ("attack", 1): (68, 69, 1.4), ("attack", 2): (64, 67, 1.3), ("attack", 3): (67, 69, 1.4), ("hurt", 1): (58, 68, 0.9),
            ("airborne", 1): (54, 77, 1.1), ("knockback", 1): (58, 80, 1.3), ("knockdown", 1): (46, 100, 0.2),
            ("ko", 1): (83, 110, 2.4),
        },
    },
    "thorn": {
        "from": PIRATES / "corsair",
        "skin": colors("9d6733 764927 603f1b b28833 84602c"),
        "hair": colors("d0c8b9 b5a686 88847b"),
        "cloth": {
            "moss": colors("1b4a4d 1f3635 0d2426 11191a"),
            "violet": colors("891e2b 4d1c17"),
            "night": colors("262728 222222 1f1813 101312"),
            "steel": colors("d0c8b9 b5a686 88847b 565e4d"),
        },
        "wrap": "slate", "face": [("skin", 0, 0.45), ("ink", 0.45, 1)],
        "near": [(colors("d0c8b9 b5a686 88847b 565e4d"), "plum", 20, -30, 1)], "plate": 0.05,
    },
    "boulder": {
        "from": PIRATES / "brute",
        "skin": colors("e59858 e7a061 e9ab6e c48141 c19061 b16f3a 94502b 754a20"),
        "hair": set(),
        "cloth": {
            "violet": colors("942029 64181c 371c1a"),
            "night": colors("2d2d44 303045 27283a 1b1b29 161621"),
            "steel": colors("81766d 3c3b47 544642 80634a"),
        },
        "wrap": "slate", "face": [("violet", 0, 0.4), ("skin", 0.4, 0.65), ("night", 0.65, 1)], "plate": 0.42,
        "spots": {
            ("idle", 1): (67, 59, 1.4), ("idle", 2): (71, 66, 1.4), ("dash", 1): (84, 73, 1.4), ("dash", 2): (92, 60, 1.4),
            ("attack", 1): (68, 63, 1.4), ("attack", 2): (69, 64, 1.4), ("attack", 3): (69, 62, 1.4), ("hurt", 1): (46, 62, 0.9),
            ("airborne", 1): (43, 79, 0.8), ("knockback", 1): (51, 77, 1.4), ("knockdown", 1): (35, 104, 0),
            ("ko", 1): (84, 102, 2),
        },
    },
    "cleaver": {
        "from": PIRATES / "headsman",
        "skin": colors("e9b088 d0946a ebcab5 9e6747 753b2e"),
        "hair": colors("d96d20 ac3620"),
        "cloth": {
            "ghost": colors("d96d20 ac3620"),
            "violet": colors("7e2323 581c1d 3b1313 251616"),
        },
        "wrap": "bone", "face": [("bone", 0, 1)],
        "moves": {"ATTACK": "attack", "SKILL": "skill", "CHASE": "attack"},
    },
    "umbra": {
        "from": PACKS / "lightning_avenger",
        "skin": colors("df9886 b36b64 ffc6ab"),
        "hair": colors("1c345c 2b4d85 101d39"),
        "cloth": {
            "ghost": colors("1c345c 2b4d85 101d39"),
            "plum": colors("858298 68667d 8d9db9 525263"),
            "violet": colors("79404a 563267 794e91 352040 505b82"),
            "ink": colors("1c1c32 343442 2b2e49 3c4260 111024"),
        },
        "wrap": "ink", "face": [("paper", 0, 1)], "blank": True, "extra": glowing_eyes, "tint": 0.13,
        "moves": {"ATTACK": "attack", "SKILL": "skill", "CHASE": "chase"},
    },
}

def timeline_of(folder):
    if (folder / "Timeline.json").exists():
        return json.loads((folder / "Timeline.json").read_text(encoding="utf-8")), folder / "Body", folder / "Effects"
    manifest = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    if folder.parent == PIRATES:
        return convert(manifest), folder / "body", PIRATES / "fx"
    return from_manifest(manifest, {}), folder / "Body", folder / "Effects"


def trimmed(timeline, clips):
    """Only these clips, the effects they use, and clones that are among them."""
    old, body, cells = timeline["body"], {}, {}
    for name in clips:
        for i in range(len(old[name]["frames"])):
            cells[old[name]["start"] + i] = len(cells)
        body[name] = old[name] | {"start": cells[old[name]["start"]]}
        clones = [c for c in old[name].get("clones") or []]
        body[name]["clones"] = clones
    for clip in body.values():
        clip["clones"] = [c | {"cell": cells[c["cell"]]} for c in clip["clones"] if c["cell"] in cells]
    effects, start = {}, 0
    for name, effect in timeline["effects"].items():
        if any(e["effect"] == name for clip in body.values() for e in clip.get("events", [])):
            effects[name] = effect | {"start": start}
            start += effect["count"]
    return timeline | {"body": body, "effects": effects}


def tinted(image, turn):
    """The same picture with every colour moved round the wheel, blues to violets."""
    def move(px):
        h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in px[:3]))
        rgb = colorsys.hsv_to_rgb((h + turn) % 1, s, v) if 0.45 < h < 0.75 else [c / 255 for c in px[:3]]
        return (*(round(c * 255) for c in rgb), px[3])
    result = image.copy()
    result.putdata([move(px) for px in image.getdata()])
    return result


def main():
    if not PIRATES.is_dir():
        from import_mobs import main as rebuild
        rebuild("duskveil")
        return
    enemies, rows = [], []
    for name, look in LOOKS.items():
        moves = look.get("moves", {"ATTACK": "attack"})
        timeline, body_art, effect_art = timeline_of(look["from"])
        timeline = trimmed(timeline, (*POSES, *dict.fromkeys(moves.values())))
        row = []
        for clip in timeline["body"]:
            (OUT / name / "body" / clip).mkdir(parents=True, exist_ok=True)
            for path in sorted((body_art / clip).glob("*.png")):
                spot = look.get("spots", {}).get((clip, int(path.stem)))
                image = redraw(Image.open(path).convert("RGBA"), look, spot)
                image.save(OUT / name / "body" / clip / path.name)
                row.append(image)
        for effect in timeline["effects"]:
            (OUT / name / "fx" / effect).mkdir(parents=True, exist_ok=True)
            for path in sorted((effect_art / effect).glob("*.png")):
                image = Image.open(path).convert("RGBA")
                (tinted(image, look["tint"]) if "tint" in look else image).save(OUT / name / "fx" / effect / path.name)
        (OUT / name / "Timeline.json").write_text(json.dumps(timeline, indent=1), encoding="utf-8", newline="\n")
        enemies.append({"id": name, "timeline": f"{name}/Timeline.json", "moves": moves})
        rows.append(row)
    (OUT / "roster.json").write_text(
        json.dumps({"faction": "Duskveil Squad", "enemies": enemies}, indent=2) + "\n", encoding="utf-8", newline="\n")
    cell = 128
    sheet = Image.new("RGBA", (max(map(len, rows)) * cell, len(rows) * cell), (104, 128, 120, 255))
    for y, row in enumerate(rows):
        for x, image in enumerate(row):
            sheet.alpha_composite(image, (x * cell, y * cell))
    sheet.save(OUT / "sheet.png")


if __name__ == "__main__":
    main()
