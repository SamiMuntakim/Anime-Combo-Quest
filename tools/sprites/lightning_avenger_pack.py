"""Packs the Shadow Ninja (Sasuke) art-pack files into Lightning Avenger's sheet.

Reads the raw art pack copied to assets/sprites/lightning_avenger/:
  - 8 attack frames (72x72, 8 fps) -> ATTACK / CHASE poses
  - frame 1 -> IDLE / WINDUP / CAST / KNOCKBACK (and source for the lying pose)
  - frame 2 -> DASH
  - frame 5 -> HURT
  - frame 1 rotated 90 degrees -> AIR / KNOCKDOWN / KO

Writes:
  - src/client/Battle/SpriteData/lightning_avenger.luau (RLE sheet the game reads)
  - assets/sprites/lightning_avenger.png (the same sheet as a PNG)

    python tools/sprites/lightning_avenger_pack.py
"""
from itertools import groupby
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PACK = ROOT / "assets/sprites/lightning_avenger/animations/frames"
CELL, COLUMNS, DISPLAY = 72, 6, 144  # 1 sprite pixel = 2 canvas pixels, matching the other sheets
FRAME_COUNT = 8
KEYS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXY"  # Z = transparent

POSES = {
    "IDLE": (0, 1, 1, True),
    "DASH": (1, 1, 1, True),
    "WINDUP": (0, 1, 1, True),
    "ATTACK": (1, 7, 8, False),
    "CHASE": (1, 7, 8, False),
    "CAST": (0, 1, 1, True),
    "HURT": (4, 1, 1, False),
    "AIR": (8, 1, 1, True),
    "KNOCKDOWN": (8, 1, 1, False),
    "KNOCKBACK": (0, 1, 1, False),
    "KO": (8, 1, 1, False),
}


def load_frames():
    paths = sorted(PACK.glob("01_shadow_ninja_attack_*.png"))
    assert len(paths) == FRAME_COUNT, f"expected {FRAME_COUNT} frames, found {len(paths)}"
    frames = []
    for path in paths:
        image = Image.open(path).convert("RGBA")
        assert image.size == (CELL, CELL), f"{path.name} is {image.size}, expected {(CELL, CELL)}"
        frames.append(image)
    return frames


def lying_frame(standing):
    """Frame 1 turned on its side, body resting on the feet line."""
    rotated = standing.rotate(90, expand=True)
    box = rotated.getbbox()
    cell = Image.new("RGBA", (CELL, CELL))
    cell.paste(rotated, ((CELL - (box[2] - box[0])) // 2 - box[0], CELL - box[3]))
    return cell


def main():
    frames = load_frames()
    cells = frames + [lying_frame(frames[0])]
    rows = -(-len(cells) // COLUMNS)
    sheet = Image.new("RGBA", (COLUMNS * CELL, rows * CELL))
    for i, image in enumerate(cells):
        sheet.paste(image, (i % COLUMNS * CELL, i // COLUMNS * CELL))

    pixels = [px[:3] if px[3] else None for px in sheet.getdata()]
    colors = sorted({c for c in pixels if c})
    assert len(colors) <= len(KEYS), f"{len(colors)} colours"
    key = {c: KEYS[i] for i, c in enumerate(colors)}
    key[None] = "Z"
    runs = "".join(f"{len(list(g))}{k}" for k, g in groupby(key[c] for c in pixels))

    lines = [
        "--!strict",
        "-- Generated from assets/sprites/lightning_avenger/ by tools/sprites/lightning_avenger_pack.py.",
        "-- Do not edit by hand.",
        "",
        "return {",
        f"\twidth = {sheet.width},",
        f"\theight = {sheet.height},",
        f"\tcell = {CELL},",
        "\tfeetY = 72,",
        f"\tdisplaySize = {DISPLAY},",
        "\tposes = {",
    ]
    lines += [
        f"\t\t{pose} = {{ start = {start}, count = {count}, fps = {fps}, loop = {str(loop).lower()} }},"
        for pose, (start, count, fps, loop) in POSES.items()
    ]
    lines += ["\t},", "\tpalette = {"]
    lines += [f"\t\t{key[c]} = {{ {c[0]}, {c[1]}, {c[2]} }}," for c in colors]
    lines += ["\t},", f'\tpixels = "{runs}",', "}", ""]

    data = ROOT / "src/client/Battle/SpriteData/lightning_avenger.luau"
    data.write_text("\n".join(lines), encoding="utf-8", newline="\n")
    art = ROOT / "assets/sprites/lightning_avenger.png"
    sheet.save(art)
    print(f"lightning_avenger: {len(cells)} cells, {len(colors)} colours, {len(runs) // 1024} KB")


if __name__ == "__main__":
    main()
