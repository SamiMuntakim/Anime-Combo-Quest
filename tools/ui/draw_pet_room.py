"""Draws where the pets live: their cozy room, a nest and an egg.

    python tools/ui/draw_pet_room.py [preview.png]

Writes src/client/UI/PetRoomData.luau. Needs Pillow. Everything is placed by
hand in whole pixels with a small shared palette, softer than the pets' own so
they stand out in front of it.
"""

import math
import sys
from itertools import groupby
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
KEYS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXY"  # Z is transparent

INK = (34, 22, 48)
WALL, WALL_2, WALL_LOW = (92, 60, 112), (99, 66, 120), (74, 48, 94)
WOOD = ((236, 178, 116), (196, 130, 82), (152, 92, 64), (108, 62, 52))
FLOOR = ((168, 106, 80), (155, 96, 74), (122, 72, 62))
SKY = ((32, 34, 88), (52, 52, 124), (84, 72, 158), (140, 98, 176))
MOON, GLOW = (255, 240, 180), (255, 214, 120)
ROSE = ((255, 176, 188), (232, 116, 146), (176, 72, 116))
TEAL = ((150, 226, 206), (84, 178, 168), (48, 122, 128))
LEAF = ((150, 214, 106), (78, 158, 88), (44, 104, 76))
CREAM = ((255, 246, 222), (238, 212, 176), (204, 164, 134))


def room():
    w, h, base = 240, 96, 62
    image = Image.new("RGB", (w, h), WALL)
    d = ImageDraw.Draw(image)

    def rect(x, y, wide, high, color):
        d.rectangle((x, y, x + wide - 1, y + high - 1), fill=color)

    for x in range(0, w, 16):
        rect(x, 0, 8, base, WALL_2)
    rect(0, base - 12, w, 1, WALL_LOW)
    rect(0, base - 11, w, 11, WALL_LOW)
    for x in range(4, w, 16):
        rect(x, base - 8, 8, 5, WALL)
    rect(0, base - 2, w, 1, WOOD[1])
    rect(0, base - 1, w, 3, WOOD[2])

    # Floor boards: longer towards the front.
    y, row = base + 2, 0
    for high in (6, 7, 9, 10):
        rect(0, y, w, high, FLOOR[row % 2])
        rect(0, y, w, 1, FLOOR[2])
        for x in range((row * 37) % 58, w, 58 + row * 6):
            rect(x, y, 1, high, FLOOR[2])
        y, row = y + high, row + 1

    # The window: moon, stars and two hills.
    x0, y0 = 20, 9
    view = Image.new("RGB", (50, 36))
    v = ImageDraw.Draw(view)
    for i, color in enumerate(SKY):
        v.rectangle((0, i * 9, 50, i * 9 + 8), fill=color)
    v.ellipse((31, 4, 41, 14), fill=MOON)
    v.ellipse((28, 2, 37, 11), fill=SKY[0])
    for spot in ((13, 4), (20, 8), (15, 13), (28, 14), (9, 20), (21, 21), (38, 20)):
        v.point(spot, fill=MOON)
    v.ellipse((-14, 25, 30, 60), fill=(60, 48, 112))
    v.ellipse((18, 28, 74, 64), fill=(46, 38, 92))
    rect(x0 - 3, y0 - 3, 56, 44, INK)
    rect(x0 - 2, y0 - 2, 54, 40, WOOD[1])
    image.paste(view, (x0, y0))
    rect(x0 + 24, y0, 2, 36, WOOD[1])
    rect(x0, y0 + 17, 50, 2, WOOD[1])
    rect(x0 - 5, y0 + 38, 60, 3, WOOD[0])
    rect(x0 - 5, y0 + 41, 60, 1, INK)
    # Curtains.
    for side, x in ((0, x0 - 7), (1, x0 + 45)):
        for i in range(12):
            color = ROSE[(0, 1, 1, 2)[(i if side == 0 else 11 - i) % 4]]
            drop = 34 - (i if side == 0 else 11 - i) // 2
            rect(x + i, y0 - 5, 1, drop, color)
        rect(x, y0 + 14, 12, 2, GLOW)
    rect(x0 - 10, y0 - 7, 70, 2, WOOD[2])

    # A shelf with a plant, books and a jar of stars.
    rect(158, 31, 58, 3, WOOD[0])
    rect(158, 34, 58, 1, WOOD[3])
    rect(163, 35, 3, 4, WOOD[2])
    rect(208, 35, 3, 4, WOOD[2])
    rect(163, 23, 10, 8, WOOD[1])
    rect(163, 23, 10, 2, WOOD[0])
    for x, y, color in ((158, 16, 2), (172, 16, 2), (160, 11, 1), (170, 11, 1), (165, 8, 0)):
        d.ellipse((x, y, x + 6, y + 9), fill=LEAF[color])
    rect(166, 17, 4, 6, LEAF[1])
    for x, high, color in ((178, 13, TEAL[1]), (182, 15, ROSE[1]), (187, 12, CREAM[1]), (191, 14, SKY[2])):
        rect(x, 31 - high, 4, high, color)
        rect(x, 33 - high, 4, 1, CREAM[0])
    rect(201, 20, 11, 11, (120, 140, 190))
    rect(202, 21, 2, 8, (190, 210, 236))
    rect(202, 17, 9, 3, WOOD[1])
    for x, y in ((205, 24), (208, 27), (205, 28), (209, 23)):
        rect(x, y, 1, 1, MOON)

    # A picture of a paw.
    rect(104, 12, 32, 26, INK)
    rect(105, 13, 30, 24, WOOD[1])
    rect(105, 13, 30, 1, WOOD[0])
    rect(108, 16, 24, 18, CREAM[0])
    d.ellipse((115, 24, 124, 31), fill=ROSE[1])
    for x, y in ((112, 21), (116, 18), (121, 18), (125, 21)):
        rect(x, y, 3, 4, ROSE[1])

    # Fairy lights hang across the wall.
    for x in range(0, w):
        sag = round(5 * math.sin((x % 60) / 60 * math.pi))
        rect(x, 1 + sag, 1, 1, INK)
        if x % 15 == 7:
            color = (MOON, ROSE[0], TEAL[0], GLOW)[x // 15 % 4]
            rect(x - 1, 2 + sag, 3, 3, color)
            rect(x, 2 + sag, 1, 1, CREAM[0])

    # A round rug in the middle, where the pet stands.
    for grow, color in ((0, ROSE[2]), (3, ROSE[1]), (9, CREAM[1]), (13, ROSE[1]), (30, ROSE[0])):
        d.ellipse((62 + grow, 71 + grow // 4, 178 - grow, 94 - grow // 4), fill=color)

    # A basket of yarn on the left and a full bowl on the right.
    d.ellipse((15, 60, 29, 74), fill=TEAL[1])
    d.arc((17, 62, 27, 72), 200, 330, fill=TEAL[0])
    d.ellipse((26, 58, 42, 74), fill=ROSE[1])
    d.arc((28, 60, 40, 72), 190, 320, fill=ROSE[0])
    d.arc((30, 63, 42, 76), 190, 300, fill=ROSE[2])
    rect(12, 68, 34, 13, WOOD[1])
    for y in range(68, 81, 3):
        for x in range(12 + (y // 3 % 2) * 3, 46, 6):
            rect(x, y, 3, 3, WOOD[0])
    rect(11, 67, 36, 2, WOOD[2])
    rect(13, 81, 32, 1, INK)
    d.ellipse((196, 70, 222, 78), fill=CREAM[2])
    for x in range(199, 220, 4):
        d.ellipse((x, 69 + x % 3, x + 4, 73 + x % 3), fill=WOOD[1])
        rect(x + 1, 70 + x % 3, 1, 1, WOOD[0])
    rect(196, 75, 27, 6, TEAL[1])
    rect(198, 81, 23, 1, TEAL[2])
    rect(196, 75, 27, 1, TEAL[0])
    rect(206, 77, 7, 3, CREAM[0])

    return image


def nest():
    """The front of a nest; a pet stands in it."""
    w, h = 72, 26
    image = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(image)
    d.ellipse((2, 3, 69, 25), fill=INK)
    d.ellipse((3, 4, 68, 24), fill=WOOD[2])
    d.ellipse((8, 4, 63, 15), fill=WOOD[3])
    d.ellipse((13, 5, 58, 13), fill=CREAM[2])
    d.ellipse((17, 6, 54, 12), fill=CREAM[1])
    front = Image.new("L", (w, h))
    f = ImageDraw.Draw(front)
    f.ellipse((4, 5, 67, 23), fill=255)
    f.ellipse((8, 4, 63, 15), fill=0)
    straw = Image.new("RGBA", (w, h))
    s = ImageDraw.Draw(straw)
    for i in range(70):  # the same every time
        x, y = i * 37 % 70 - 2, 9 + i * 11 % 15
        s.line((x, y, x + 7, y + (2 if i % 2 else -2)), fill=WOOD[(0, 1, 1, 3)[i % 4]])
    straw.putalpha(Image.composite(straw.getchannel("A"), Image.new("L", (w, h)), front))
    image.alpha_composite(straw)
    for x, y, dx, dy in ((3, 10, -3, -3), (8, 6, -2, -4), (68, 10, 3, -3), (62, 6, 3, -3), (67, 18, 4, 1), (4, 18, -4, 1)):
        d.line((x, y, x + dx, y + dy), fill=WOOD[1])
    return image


def egg(frame):
    """0 still, 1 and 2 leaning, 3 cracked."""
    size, big = 32, 8
    mask = Image.new("L", (size * big, size * big), 0)
    d = ImageDraw.Draw(mask)
    shape = []
    for i in range(80):
        a = i / 80 * math.tau
        wide = 9.2 * (1 + 0.16 * math.sin(a))  # wider at the bottom
        shape.append(((16 + wide * math.cos(a)) * big, (19 + 11 * math.sin(a)) * big))
    d.polygon(shape, fill=255)
    mask = mask.rotate({1: 11, 2: -11}.get(frame, 0), center=(16 * big, 30 * big))
    mask = mask.resize((size, size), Image.BOX).point(lambda v: 255 if v > 127 else 0)
    image = Image.new("RGBA", (size, size))
    px, on = image.load(), mask.load()
    lean = {1: -3, 2: 3}.get(frame, 0)
    spots = ((11, 14, 2.6), (20, 18, 3.2), (13, 24, 2.8), (21, 26, 2), (17, 10, 1.8))
    for y in range(size):
        for x in range(size):
            if on[x, y]:
                shade = CREAM[0]
                if (x - 16 - lean) * 0.5 + (y - 19) * 0.8 > 5:
                    shade = CREAM[1]
                if (x - 16 - lean) * 0.5 + (y - 19) * 0.8 > 8.6:
                    shade = CREAM[2]
                for sx, sy, r in spots:
                    if math.hypot(x - sx - lean * (30 - sy) / 14, y - sy) < r:
                        shade = TEAL[1] if shade != CREAM[2] else TEAL[2]
                px[x, y] = (*shade, 255)
    if frame == 3:
        for x, y in ((7, 18), (8, 17), (9, 18), (10, 19), (11, 18), (12, 17), (13, 18), (14, 19), (15, 20), (16, 19), (17, 18), (18, 17), (19, 18), (20, 19), (21, 18), (22, 17), (23, 18), (24, 19), (15, 21), (16, 22), (11, 20), (20, 20), (21, 21)):
            if on[x, y]:
                px[x, y] = (*INK, 255)
    for y in range(size):
        for x in range(size):
            near = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
            if not on[x, y] and any(0 <= a < size and 0 <= b < size and on[a, b] for a, b in near):
                px[x, y] = (*INK, 255)
    return image


def lua(name, image, key):
    cells = [key[p[:3]] if len(p) == 3 or p[3] else "Z" for p in image.get_flattened_data()]
    runs = "".join(f"{len(list(group))}{k}" for k, group in groupby(cells))
    fields = (f"width = {image.width}", f"height = {image.height}", "palette = palette", f'pixels = "{runs}"')
    return f"\t{name} = {{\n" + "".join(f"\t\t{field},\n" for field in fields) + "\t},"


def main():
    eggs = Image.new("RGBA", (32 * 4, 32))
    for i in range(4):
        eggs.paste(egg(i), (32 * i, 0))
    pictures = {"room": room(), "nest": nest(), "egg": eggs}
    colors = sorted({p[:3] for image in pictures.values() for p in image.get_flattened_data() if len(p) == 3 or p[3]})
    assert len(colors) <= len(KEYS), f"{len(colors)} colours"
    key = {color: KEYS[i] for i, color in enumerate(colors)}
    out = ["--!strict", "-- Generated by tools/ui/draw_pet_room.py. Do not edit by hand.", ""]
    out += ["local palette = {"] + [f"\t{key[c]} = {{ {c[0]}, {c[1]}, {c[2]} }}," for c in colors] + ["}", ""]
    out += ["-- `egg` has four cells: still, leaning left and right, cracked.", "return {"]
    out += [lua(name, image, key) for name, image in pictures.items()] + ["}", ""]
    text = "\n".join(out)
    (ROOT / "src/client/UI/PetRoomData.luau").write_text(text, encoding="utf-8", newline="\n")
    print(f"{len(colors)} colours, {len(text) // 1024} KB")
    if len(sys.argv) > 1:
        whole = Image.new("RGBA", (244, 160), (60, 50, 90, 255))
        whole.paste(pictures["room"], (2, 2))
        whole.alpha_composite(pictures["nest"], (4, 120))
        whole.alpha_composite(eggs, (90, 110))
        whole.resize((whole.width * 4, whole.height * 4), Image.NEAREST).save(sys.argv[1])


if __name__ == "__main__":
    main()
