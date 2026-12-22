"""Draws Crimson Crow's ult effect: shadow tendrils that coil around the target.

    python tools/sprites/draw_nightmare.py

Writes Effects/grasp_back and Effects/grasp_front (14 frames each). The game
draws one behind the target and one in front, so the tendrils wrap the body.
The target's feet are at (64, 90) in the cell; the hit lands on frame 6.
Crows and the burst come from the pack's own `flock` and `blackout` art.
"""
import math
from resolution84 import LEGACY

from PIL import Image, ImageDraw, ImageFilter

EFFECTS = LEGACY / "assets/characters/crimson_crow/Effects"
CELL, FEET, CHEST, FRAMES, HIT = 128, 90, 62, 14, 5
BLACK, SHADE, RIM, GLOW = (9, 8, 17), (46, 38, 56), (151, 19, 45), (234, 37, 69)
TENDRILS = 5


def between(a, b, t):
    return a + (b - a) * max(0, min(1, t))


def crows():
    """Cuts the single birds out of the flock frames (dark pixels only)."""
    found = []
    for path in sorted((EFFECTS / "flock").glob("*.png")):
        image = Image.open(path).convert("RGBA")
        dark = {(x, y) for x in range(CELL) for y in range(CELL)
                if (p := image.getpixel((x, y)))[3] and p[0] < p[2] + 25}
        birds = []
        while dark:
            stack, part = [dark.pop()], []
            while stack:
                x, y = stack.pop()
                part.append((x, y))
                for near in ((x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                    if near in dark:
                        dark.remove(near)
                        stack.append(near)
            if len(part) > 60:
                left, top = min(x for x, _ in part), min(y for _, y in part)
                bird = Image.new("RGBA", (max(x for x, _ in part) - left + 1, max(y for _, y in part) - top + 1))
                for x, y in part:
                    bird.putpixel((x - left, y - top), image.getpixel((x, y)))
                birds.append(bird)
        found.append(birds)
    return found


def outlined(mask, core):
    """Black shape with a red rim and a faint inner highlight."""
    layer = Image.new("RGBA", (CELL, CELL))
    layer.paste(RIM + (255,), mask=mask.filter(ImageFilter.MaxFilter(3)))
    layer.paste(BLACK + (255,), mask=mask)
    layer.paste(SHADE + (255,), mask=core)
    return layer


def frame(i, birds):
    masks = {side: (Image.new("L", (CELL, CELL)), Image.new("L", (CELL, CELL))) for side in ("back", "front")}
    pens = {side: tuple(map(ImageDraw.Draw, pair)) for side, pair in masks.items()}
    grow = between(0.12, 1, i / HIT) if i <= HIT + 2 else between(1, 0, (i - HIT - 2) / 6)
    pool = between(10, 34, i / 3) if i <= HIT + 3 else between(34, 0, (i - HIT - 3) / 6)

    # Pool of shadow under the feet: far half behind the body, near half in front.
    for side, near in (("back", False), ("front", True)):
        fill, core = pens[side]
        for x in range(int(-pool), int(pool) + 1):
            edge = 6 * math.sqrt(max(0, 1 - (x / max(pool, 1)) ** 2)) + (x * 7 + i * 5) % 3
            top, bottom = (FEET, FEET + edge * 0.8) if near else (FEET - edge, FEET)
            fill.line((64 + x, top, 64 + x, bottom), fill=255)

    # Tendrils: helixes around the body that tighten until the hit.
    radius = between(31, 17, (i / HIT) ** 2) if i <= HIT + 2 else between(17, 30, (i - HIT - 2) / 5)
    glints = []
    for n in range(TENDRILS if grow > 0.1 else 0):
        reach = 74 * grow * (0.75 + 0.25 * ((n * 3) % TENDRILS) / TENDRILS)
        for step in range(141):
            u = step / 140
            angle = n / TENDRILS * math.tau + u * 3.4 + i * 0.42
            x = 64 + math.sin(angle) * between(radius + 9, radius * 0.75, u * 1.3)
            y = FEET + 2 - reach * u
            size = between(4.2, 0.6, u) * between(0.5, 1, grow)
            fill, core = pens["front" if math.cos(angle) > 0 else "back"]
            fill.ellipse((x - size, y - size, x + size, y + size), fill=255)
            if size > 2.2:
                core.point((x - 1, y), fill=255)
        glints.append((round(x), round(y), math.cos(angle) > 0))

    result = {side: outlined(*pair) for side, pair in masks.items()}
    if grow > 0.2:
        for x, y, near in glints:  # glowing tips
            ImageDraw.Draw(result["front" if near else "back"]).rectangle((x, y, x + 1, y + 1), fill=GLOW + (255,))

    # Crows spiral in until the hit.
    if i <= HIT:
        for n in range(6):
            angle = n / 6 * math.tau + i * 0.55
            distance = between(56, 16, i / HIT)
            flock = birds[(i + n) % len(birds)]
            bird = flock[n % len(flock)]
            x, y = 64 + math.cos(angle) * distance, CHEST - 4 + math.sin(angle) * distance * 0.75
            if math.cos(angle) > 0:  # fly towards the target
                bird = bird.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            result["front" if n % 2 else "back"].alpha_composite(
                bird, (max(0, min(CELL - bird.width, round(x - bird.width / 2))),
                       max(0, min(CELL - bird.height, round(y - bird.height / 2)))))
    burst = {HIT: 1, HIT + 1: 2, HIT + 2: 2, HIT + 3: 3, HIT + 4: 3, HIT + 5: 4, HIT + 6: 4}.get(i)
    if burst:
        art = Image.open(EFFECTS / f"blackout/0{burst}.png").convert("RGBA")
        scale = {HIT + 4: 1.25, HIT + 5: 1.4, HIT + 6: 1.7}.get(i, 1)  # feathers fly outwards
        art = art.resize((round(CELL * scale),) * 2, Image.Resampling.NEAREST)
        shift = art.width // 2 - 64
        art = art.crop((shift, shift + 64 - CHEST, shift + CELL, shift + 64 - CHEST + CELL))
        result["front"].alpha_composite(art)
    return result


def main():
    if not EFFECTS.is_dir():
        from import_character import main as rebuild
        rebuild("crimson_crow")
        return
    birds = crows()
    assert all(birds), "no crows found in flock"
    for i in range(FRAMES):
        for side, image in frame(i, birds).items():
            folder = EFFECTS / f"grasp_{side}"
            folder.mkdir(exist_ok=True)
            if not image.getbbox():
                image.putpixel((64, FEET), BLACK + (255,))
            image.save(folder / f"{i + 1:02}.png")


if __name__ == "__main__":
    main()
