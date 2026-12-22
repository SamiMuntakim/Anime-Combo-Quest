"""Draws the battle HUD's pixel icons and works out crops for move icons.

    python tools/ui/draw_icons.py [preview.png]

Writes src/client/Battle/IconData.luau. Status, combo-state and element glyphs
are drawn below; move icons and portraits are crops of each unit's own sprite
sheets, so they always match the animations.
"""

import re
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SPRITES = ROOT / "src/client/Battle/SpriteData"
CELL, COLUMNS = 16, 8
OUTLINE = (20, 16, 30)

COLORS = {
    "w": (255, 255, 255), "W": (205, 212, 232), "k": (52, 46, 72), "K": (112, 108, 140),
    "r": (232, 62, 62), "R": (150, 28, 48), "o": (255, 140, 40), "y": (255, 214, 64),
    "Y": (255, 246, 170), "g": (90, 220, 110), "G": (34, 140, 72), "b": (110, 190, 255),
    "B": (44, 104, 214), "p": (190, 110, 240), "P": (112, 50, 170), "s": (250, 208, 170),
    "S": (204, 140, 110), "m": (255, 130, 176), "M": (206, 62, 120), "n": (150, 98, 58),
}

# At most 14 x 14; a dark outline is added around every shape.
GLYPHS = {
    "BURN": """
......r.....
.....rr.....
.....rrr..r.
..r.rror.rr.
..rrroorrrr.
.rrroooorrr.
.rroooyoorr.
rrrooyyoorrr
rroooyyyoorr
rrooyYYyyorr
.rroyYYyorr.
..rrrooorr..""",
    "POISON": """
.....pp.....
.....pp.....
....pppp....
....pppp....
...pppppp...
..pwpppppp..
..pwppppppP.
.ppwpkppkpP.
.pppppppppP.
.pppkpkpkPP.
..pppkpkPP..
....PPPP....""",
    "STUN": """
.....yy.....
.....yy.....
....yyyy....
yyyyyYYyyyyy
.yyyYwwYyyy.
..yyYwwYyy..
...yyYYyy...
..yyyyyyyy..
..yyyooyyy..
.yyyo..oyyy.
.yyo....oyy.
.yo......oy.""",
    "SILENCE": """
.wwwwwwwwrr.
wwwwwwwwrrrw
wwwwwwwrrrww
wwkwwkrrrkww
wwwwwrrrwwww
wwwwrrrwwwww
wwwrrrwwwwww
.wrrrwwwwww.
.rrrww......
rrrww.......
.r.w........""",
    "ATTACK_UP": """
........www.
.......wwWw.
......wwWw..
.g...wwWw...
ggg.wwWw....
ggggwWw.....
.g.nyw......
.g.nny......
.gnn.nn.....
.nn.........
.n..........""",
    "ATTACK_DOWN": """
.www........
.wWww.......
..wWww......
...wWww...r.
....wWww..r.
.....wWwy.r.
......wynrrr
......ynnrrr
.....nn.nnr.
.........nn.
..........n.""",
    "DEFENSE_UP": """
WWWWWWWW....
WBBBBBBW..g.
WBbbBBBW.ggg
WBbBBBBWgggg
WBbBBBBW.ggg
WBBBBBBW.g..
WBBBBBBW.g..
.WBBBBW..g..
..WBBW......
...WW.......""",
    "DEFENSE_DOWN": """
WWWW.WWW....
WKKK.KKW....
WKK.KKKW..r.
WKKK.KKW..r.
WKKK.KKW..r.
WKK.KKKWrrrr
WKK.KKKW.rrr
.WKK.KW...r.
..WK.W......
...W........""",
    "SHIELD": """
.wwwwwwwwww.
.wbbbbBBBBw.
.wbYbbBBBBw.
.wbYbbBBBBw.
.wbYbbBBBBw.
.wbbbbBBBBw.
.wbbbbBBBBw.
..wbbbBBBw..
..wbbbBBBw..
...wbbBBw...
....wbBw....
.....ww.....""",
    "REGEN": """
............
..mm....mm..
.mmmm..mmmm.
mmwmmmmmmmmm
mwmmmwwmmmmm
mmmmmwwmmmmM
mmmwwwwwwmmM
.mmwwwwwwmM.
..mmmwwmmM..
...mmwwmM...
....mmmM....
.....mM.....""",
    "COUNTERATTACK": """
....oooo....
..oooooooo..
.ooo....ooo.
.oo......oo.
oo.......ooo
oo......oooo
.........ooo
..........o.
.oo.....oo..
.ooo...ooo..
..oooooooo..
....oooo....""",
    "TAUNT": """
....rrrr....
...rrrrrr...
...rrwrrr...
...rrwrrr...
...rrrrrr...
....rrrr....
....rrrr....
....rrrr....
.....rr.....
............
....rrrr....
....rrrr....""",
    "GUARD": """
.yy......yy.
yyyy....yyyy
.WWWWWWWWWW.
.WyyyyyyyyW.
.WyYYyyYYyW.
.WyYYyyYYyW.
.WyyyyyyyyW.
..WyyYYyyW..
..WyyyyyyW..
...WyyyyW...
....WyyW....
.....WW.....""",
    "DODGE": """
......bbb...
.....bbbbb..
.....bbbbb..
......bbb...
bbbb.bbbbb..
....bbbbbbb.
.bbbbbbbb.b.
.....bbbb...
bbbbbbbbbb..
....bb..bb..
...bb....bb.
..bb......bb""",
    # Combo states
    "HIGH_FLOAT": """
.....bb.....
....bbbb....
...bbbbbb...
..bbb..bbb..
.bbb....bbb.
.....bb.....
....bbbb....
...bbbbbb...
..bbb..bbb..
.bbb....bbb.""",
    "LOW_FLOAT": """
.....bb.....
....bbbb....
...bbbbbb...
..bbbbbbbb..
.bbbbbbbbbb.
....bbbb....
....bbbb....
............
.KKKKKKKKKK.""",
    "KNOCKDOWN": """
....oooo....
....oooo....
....oooo....
.oooooooooo.
..oooooooo..
...oooooo...
....oooo....
.....oo.....
............
.KKKKKKKKKK.""",
    "KNOCKBACK": """
......y.....
......yy....
......yyy...
yy.yyyyyyy..
yy.yyyyyyyy.
yy.yyyyyyyy.
yy.yyyyyyy..
......yyy...
......yy....
......y.....""",
    "THEN": """
..w....
..ww...
..www..
..wwww.
..www..
..ww...
..w....""",
    # Elements
    "FIRE": """
....r....
...rr....
..rrrr.r.
.rrorrrr.
.rrooorr.
rrooyoorr
rroyyyorr
.rryYyrr.
..rrrrr..""",
    "WIND": """
....ggg...
...g...g..
.......g..
ggggggg...
..........
gggggggg..
........g.
.ggggg..g.
......gg..""",
    "WATER": """
....b....
....b....
...bbb...
...bbb...
..bbbbb..
.bwbbbbB.
.bwbbbbB.
.bbwbbBB.
..bbBBB..""",
    "LIGHT": """
....y....
.y..y..y.
..yyyyy..
..yYYYy..
yyyYYYyyy
..yYYYy..
..yyyyy..
.y..y..y.
....y....""",
    "DARK": """
...ppp...
.pppp....
.ppp.....
pppp.....
pppp.....
pppp....p
.pppp.ppp
.pppppppP
...pppP..""",
    # Move icons for units without their own art
    "FIST": """
.sss.ss.ss..
sssssssssss.
sSssSssSsss.
sSssSssSsssS
sSssSssSsssS
ssssssssssSS
sssssssssSS.
.ssSSSSSSS..
..SSSSSSS...
..mmmmmmm...
..mMMMMMm...
..mmmmmmm...""",
    "PALM": """
..g......g..
.ggg....ggg.
..g..gg..g..
....gggg....
...ggggggg..
...gwwggwg..
...ggwwwgg..
..ss.ggg.ss.
.sss..g..sss
.ssss...ssss
..ssssssssS.
...sssssSS..""",
    "QUAKE": """
......m.....
..m..mMm..m.
.mMm..m..mMm
..m......m..
.....yy.....
nnnnnyynnnnn
nnn.nyynn.nn
nnnn.yyn.nnn
SnnnnyynnnnS
SSn.nnyynnSS
.SSSnnyySSS.
..SSSSyySS..""",
    "UPPERCUT": """
.....mm.....
....mmmm....
...mmmmmm...
..mm.mm.mm..
....ssss....
...ssssss...
...sSsSss...
...ssssss...
...ssssss...
....ssss....
....MMMM....
....MMMM....""",
    "BLOOM": """
....mmm.....
...mmmmm....
.mmmmmmmmm..
mmmmmMmmmmm.
mmmmyyymmmm.
.mmMyYyMmm..
.mmmyyymmm..
mmmmmMmmmmm.
mmmmm.mmmmm.
.mmm...mmm..
.....G......
....GG......""",
    "SWORD": """
.........www
........wwWw
.......wwWw.
......wwWw..
.....wwWw...
....wwWw....
.y.wwWw.....
.yywWw......
..yyw.......
.nnyyy......
nnn..yy.....
nn..........""",
    "BURST": """
.....yy.....
.y...yy...y.
..yy.oo.yy..
..yooooooy..
...oYYYYo...
yyooYwwYooyy
yyooYwwYooyy
...oYYYYo...
..yooooooy..
..yy.oo.yy..
.y...yy...y.
.....yy.....""",
    "LINK": """
...WWWW.....
..WWWWWW....
.WWW..WWW...
.WW....WW...
.WWW..KKKK..
..WWWKKWWKK.
...WKKWW.KK.
....KK....KK
....KKK..KKK
.....KKKKKK.
......KKKK..""",
    "GEM": """
...YYYYYY...
..yYYYYYYy..
.yyyYYYYyyy.
yyyyyYYyyyyy
.yyyyyyyyyo.
..yyyyyyyo..
...yyyyyo...
....yyyo....
.....yo.....""",
}

# unit -> slot -> (effect, stage from 1, crop or None for the whole shape)
# A crop is (x, y, size) inside the 128 x 128 cell.
MOVES = {
    "yellow_flash": {
        "ATTACK": ("kunai", 1, None), "SKILL": ("slash", 3, None), "ULT": ("blast", 1, None),
        "CHASE": ("orb", 1, None), "PASSIVE": ("blink", 1, None),
    },
    "lightning_avenger": {
        "ATTACK": ("slash", 1, None), "SKILL": ("discharge", 1, None), "ULT": ("inferno", 2, None),
        "CHASE": ("blast", 1, None), "PASSIVE": ("eye", 4, (53, 48, 32)),
    },
    "orange_fox_ninja": {
        "ATTACK": ("sweep", 3, None), "SKILL": ("smoke", 1, None), "ULT": ("orb", 1, None),
        "CHASE": ("launch", 1, None), "PASSIVE": ("crash", 1, None),
    },
    "crimson_crow": {
        "ATTACK": ("needle", 1, None), "SKILL": ("flock", 2, None), "ULT": ("iris", 1, (48, 34, 42)),
        "CHASE": ("fault", 2, None), "PASSIVE": ("blackout", 2, None),
    },
    "limitless_frost": {
        "ATTACK": ("fracture", 2, None), "SKILL": ("well", 1, None), "ULT": ("eclipse", 1, None),
        "CHASE": ("repulse", 2, None), "PASSIVE": ("infinity", 3, (36, 38, 52)),
    },
}
PORTRAIT = 30  # sprite pixels


def read_sheet(path):
    text = path.read_text(encoding="utf-8")
    width = int(re.search(r"width = (\d+)", text)[1])
    height = int(re.search(r"height = (\d+)", text)[1])
    palette = {
        k: (int(r), int(g), int(b), 255)
        for k, r, g, b in re.findall(r"(\w) = \{ (\d+), (\d+), (\d+) \}", text)
    }
    pixels = []
    for run, key in re.findall(r"(\d+)([A-Za-z])", re.search(r'pixels = "([^"]*)"', text)[1]):
        pixels += [palette.get(key, (0, 0, 0, 0))] * int(run)
    image = Image.new("RGBA", (width, height))
    image.putdata(pixels)
    return image


def cell_of(sheet, index):
    columns = sheet.width // 128
    x, y = index % columns * 128, index // columns * 128
    return sheet.crop((x, y, x + 128, y + 128))


def draw_glyph(name, art):
    rows = art.strip("\n").split("\n")
    height, width = len(rows), max(map(len, rows))
    assert width <= 14 and height <= 14, name
    icon = Image.new("RGBA", (CELL, CELL))
    left, top = (CELL - width) // 2, (CELL - height) // 2
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key != ".":
                icon.putpixel((left + x, top + y), COLORS[key] + (255,))
    solid = icon.copy()
    for y in range(CELL):
        for x in range(CELL):
            near = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
            if solid.getpixel((x, y))[3] == 0 and any(
                0 <= a < CELL and 0 <= b < CELL and solid.getpixel((a, b))[3] for a, b in near
            ):
                icon.putpixel((x, y), OUTLINE + (255,))
    return icon


def square(box):
    x0, y0, x1, y1 = box
    size = min(max(x1 - x0, y1 - y0) + 2, 128)
    x = min(max((x0 + x1 - size) // 2, 0), 128 - size)
    y = min(max((y0 + y1 - size) // 2, 0), 128 - size)
    return x, y, size


def main():
    names = list(GLYPHS)
    sheet = Image.new("RGBA", (CELL * COLUMNS, CELL * -(-len(names) // COLUMNS)))
    for i, name in enumerate(names):
        sheet.paste(draw_glyph(name, GLYPHS[name]), (i % COLUMNS * CELL, i // COLUMNS * CELL))

    keys = {rgb: k for k, rgb in COLORS.items()} | {OUTLINE: "a"}
    runs, last, count = [], None, 0
    for r, g, b, a in list(sheet.getdata()) + [(-1, 0, 0, 1)]:
        key = None if r < 0 else keys[(r, g, b)] if a else "Z"
        if key == last:
            count += 1
        else:
            if last:
                runs.append(f"{count}{last}")
            last, count = key, 1

    out = ["--!strict", "-- Generated by tools/ui/draw_icons.py. Do not edit by hand.", "", "return {"]
    out += [f"\tcell = {CELL},", f"\twidth = {sheet.width},", f"\theight = {sheet.height},", "\tpalette = {"]
    for rgb, key in sorted(keys.items(), key=lambda item: item[1]):
        out.append(f"\t\t{key} = {{ {rgb[0]}, {rgb[1]}, {rgb[2]} }},")
    out += ["\t},", f'\tpixels = "{"".join(runs)}",', "\t-- Cell of each glyph, from 0.", "\tglyphs = {"]
    out += [f"\t\t{name} = {i}," for i, name in enumerate(names)]
    out += ["\t},", "\t-- Crops of each unit's Effects sheet, in sheet pixels.", "\tmoves = {"]
    shots = []
    for unit, slots in MOVES.items():
        effects = read_sheet(SPRITES / unit / "Effects.luau")
        info = (SPRITES / unit / "init.luau").read_text(encoding="utf-8")
        info = info[info.rindex("\teffects = {"):]
        out.append(f"\t\t{unit} = {{")
        for slot, (effect, stage, crop) in slots.items():
            index = int(re.search(rf"\b{effect} = \{{ start = (\d+)", info)[1]) + stage - 1
            x, y, size = crop or square(cell_of(effects, index).getbbox())
            columns = effects.width // 128
            x, y = x + index % columns * 128, y + index // columns * 128
            out.append(f"\t\t\t{slot} = {{ x = {x}, y = {y}, size = {size} }},")
            shots.append(effects.crop((x, y, x + size, y + size)))
        out.append("\t\t},")
    out += ["\t},", "\t-- Head crops of each unit's Body sheet (first idle frame).", "\tportraits = {"]
    for unit in MOVES:
        body = cell_of(read_sheet(SPRITES / unit / "Body.luau"), 0)
        top = body.getbbox()[1]
        x0, _, x1, _ = body.crop((0, top, 128, top + 16)).getbbox()
        x, y = (x0 + x1 - PORTRAIT) // 2, top - 2
        out.append(f"\t\t{unit} = {{ x = {x}, y = {y}, size = {PORTRAIT} }},")
        shots.append(body.crop((x, y, x + PORTRAIT, y + PORTRAIT)))
    out += ["\t},", "}", ""]
    (ROOT / "src/client/Battle/IconData.luau").write_text("\n".join(out), encoding="utf-8", newline="\n")

    if len(sys.argv) > 1:
        view = Image.new("RGBA", (1024, 1000), (60, 56, 84, 255))
        big = sheet.resize((sheet.width * 6, sheet.height * 6), 0)
        view.paste(big, (0, 0), big)
        for i, shot in enumerate(shots):
            shot = shot.resize((90, 90), 0)
            view.paste(shot, (i % 10 * 100, big.height + 10 + i // 10 * 100), shot)
        view.save(sys.argv[1])


main()
