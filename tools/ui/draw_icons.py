"""Draws the battle HUD's pixel icons and works out crops for move icons.

    python tools/ui/draw_icons.py [preview.png]

Writes src/client/Battle/IconData.luau. Status, combo-state and element glyphs
are drawn below; move icons and portraits come from each unit's own sprite
sheets, so they always match the animations. Move icons are shrunk here to the
size they are shown at, because shrinking pixel art in the game garbles it.
"""

from itertools import groupby
from pathlib import Path
import re
from string import ascii_letters
import sys

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SPRITES = ROOT / "src/client/Battle/SpriteData"
CELL, COLUMNS = 16, 8
OUTLINE = (12, 10, 34)

COLORS = {
    "t": (73, 255, 220), "T": (9, 167, 176), "l": (227, 255, 125), "v": (128, 78, 255),
    "w": (255, 255, 255), "W": (205, 212, 232), "k": (52, 46, 72), "K": (112, 108, 140),
    "r": (232, 62, 62), "R": (150, 28, 48), "o": (255, 140, 40), "y": (255, 214, 64),
    "Y": (255, 246, 170), "g": (90, 220, 110), "G": (34, 140, 72), "b": (110, 190, 255),
    "B": (44, 104, 214), "p": (190, 110, 240), "P": (112, 50, 170), "s": (250, 208, 170),
    "S": (204, 140, 110), "m": (255, 130, 176), "M": (206, 62, 120), "n": (150, 98, 58),
}

# At most 14 x 14; a dark outline is added around every shape.
GLYPHS = {
    "BURN": """
......r
.....ro
.....ror...r
..r.rroo..ro
..roroyorroo
.rooooyyooyor
.royoyYyoyyor
royyyYwyYYyor
royYyYwwYyorR
royYwwwYyyoR
.royYwYyyoR
..RrooyorR
....RRRR""",
    "POISON": """
...pppppp
..pmwwmmpp
.pmwwmppppP
pmwmmpppppvP
pmmpppppppvP
ppkkkppkkkvP
pvkkkvvkkkvP
.PvppkkppvP
...vppppvP
...pvpvpv
.p.P.P.P.P.p
pp........pp
.P........P""",
    "STUN": """
......y.....t
......Y....twT
..t..yYy....T
.....YwY
yyYYYwwwYYYyy
.oyYwwwwwYyo
..oyYwwwYyo
...yYwwwYy
...YYyYyYy
..yYyo.oyYy
..yo.....oy
.T....t
twT
.T""",
    "SILENCE": """
..wwwwwwww
.wwWWWWWWWw..r
wwWWWWWWWWRrrr
wWWkkkkkkRrrWw
wWWWWWWWRrrWWw
wWkkkkkRrrkkWw
wWWWWWRrrWWWWw
wWkkkRrrkkkWWw
.WWWrrrWWWWW
..WrrrWWWWK
..rrrW
...WW""",
    "SHIELD": """
......ww
....wwttww
..wwttwwttww
wwttbbwwbbttww
wtbBbbwwbbbBtw
wtbBbwwwwbbBtw
wbBBbwwwwbbBbw
WbBBbbwwbbbBbW
.WbBBbwwbbBbW
.WbBBbwwbbBbW
..WbBBwwBBbW
...WbbwwbbW
.....WbbW
......WW""",
    "REGEN": """
.......w
......twt
.......t
..ggg...ggg
.glwllglwwlg
glwlllllwwwlg
glglllwwlllgg
gggllwwwwwlgg
.Gggllwwllgg
..Ggglwwlgg
...Gggllgg
....Ggggg
.....GGG""",
    "COUNTERATTACK": """
...o
..oy...yyyyy
.oyYyyyYYYYyy
oyYwwwwwYyyooy
.oyYyooo...roy
..oy........ro
...o....w...ro
.......ww...ro
......wW....o
..y..wW.....r
...ywW.....r
...oyy
..o..y
.r""",
    "TAUNT": """
....r.....r
...ro.....or
r.rooy...yoor
rrrooyyyyyyorr
rooyYYYYYYYoor
rYYooYYYooYYor
rrowwooowworor
.RryyyryyyrR
.RroorrroorR
..RorwwwroR
...RrrrrrR
....RoooR
.....RRR""",
    "GUARD": """
.......yy
.....yyYYyy
...yyYYwwYYyy
..yYyooyyooyYy
..yYooyyyyooyY
.yYooyYwwYyooy
yYyyYYyooYyyYy
oyowwyy..yywwo
.oowwy....yww
..oyyy....yyy
...royyyyyyo
....rooooo
.....RrrR""",
    "CHARM": """
..y...y...y
..yy.yYy.yy
..yyyyYyyyy
..oyyyyyyyo
.mmmm...mmmm
mmwwmm.mmmmmM
mwwmmmmmmmmmM
mwmmmmmmmmmmM
mmmmmmmmmmmmM
.mmmmmmmmmmM
..mmmmmmmMM
...mmmmmMM
.....mMM""",
    "PROVOKE": """
....rrrr
..rrrrrrrr
.rrooooorrr
.rooooooorr
rkkoooookkrR
rokkoookkorR
roowkokwoorR
roowkokwoorR
rooooooooorR
.rookkkoorR
.rokoookorR
..rrooorrR
....RRRR""",
    "DODGE": """
.........tttt
.......ttwwwt
..t...twwwttT
....ttwwttTT
..ttwwttT..T
ttwwwtT...t
..ttT....tw
.......ttwt
..TT.ttwwtT
....twwtT
..ttwtT
.ttT""",
    "HIGH_FLOAT": """
......Y
.....YwY
....YwwwY
...YwwwwwY
..YwwYYYwwY
.YwYY...YYwY
......y
.....yYy
....yYwYy
...yYwwwYy
..yYYywyYYy
.oyy.ywy.yyo
.....oyo
......o""",
    "LOW_FLOAT": """
......t
.....twt
....twwwt
...twwwwwt
..twwwwwWwt
.twwttwttwwt
twt.TtwT.Ttwt
T...TtwT....T
....TttT
....TttT
.....TT""",
    "KNOCKDOWN": """
.....rr
....roor
....roor
.r..roor..r
.or.ryyr.ro
.oyyyyyyyyo
..oyyYYyyo
...oyYYyo
....oyyo
r....oo....r
.o........o
oooyyyyyyooo""",
    "KNOCKBACK": """
....o...y
....yo..Yy
.....Yy.YYy
......Yy.YYy
..ooooyYy.yYy
yyYYYYYwYy.yYy
..ooooyYy.yYy
......Yy.YYy
.....Yy.YYy
....yo..Yy
....o...y""",
    "THEN": """
....W
....ww
....www
wwwwwwww
WWWWwwww
....www
....ww
....W""",
    "FIRE": """
.......y
......yo
.....yyo
....yYyo..o
...yYYyor.oo
..yYYyor.roo
.yYYyoorroyo
oyYYyoooyYyo
oyYyoooyYyor
royyooyYyoor
.roooooyoor
..rrrooorR
....RRRR""",
    "WIND": """
........tttt
.......twtttT
..t.....T..wt
....ttttttwwT
tttwwwwwwttT
.TTTTTTT...t
......ttttwwT
..tttwwwttTT
twwwttT
TttT..tttt
......Tttwt
......t..wt
.......ttT""",
    "WATER": """
......b
.....btb
.....btb
....btwtb
...btwwwtb
..btwwtttb
.btwwttttbb
.btwtttbtbB
btwtttbbbbbB
bttttbbbBtBB
.bbbbBBbtBB
..BBBBBBBv
...vvvvv""",
    "LIGHT": """
......Y
..y...Y...y
...Y.ywY.Y
....YwwwY
...YwwwwwY
..YwwwYwwwY
YYwwwYYYwwwYY
..YwwwYwwwY
...YwwwwwY
....YwwwY
...Y.ywY.Y
..y...Y...y
......Y""",
    "DARK": """
.....pppp
...pmmwp
..pmwwp
.pmwwp.....m
.pwwp.....mwm
pmmp.......m
pppv
pppv......p
.pppv....pwp
.vpppvvvppp
..vppppppv
...vvvvvv""",
    "SOUND": """
.....w
...www...w
..wwww.w..w
wwwwww..w..w
wwwwww..w..w
wwwwww..w..w
..wwww.w..w
...www...w
.....w""",
    "AUTO": """
....ttttt
..ttttttttt.t
.tt.......ttt
tt.......tttt
tt...w
.....www
.....wwww
......ww...tt
tttt..w....tt
ttt.......tt
t.ttttttttt
...tttttt""",
    "SKIP": """
ww...ww....ww
www..www...ww
wwww.wwww..ww
wwwwwwwwww.ww
wwww.wwww..ww
www..www...ww
ww...ww....ww""",
    "SPEED": """
......yyyy
.....yYYy
....yYYy
...yYYy
..yYYYYyyy
.yyyyyyYy
.....yYy
....yYy
...yYy
..yy
.y""",
    "REPLAY": """
....wwwww
.w.wwwwwww
.www.....ww
.wwww.....ww
.wwwww....ww
..........ww
..........ww
.ww......ww
..ww....ww
...wwwwww
....wwww""",
    "PAUSE": """
wwww...wwww
wwww...wwww
wwww...wwww
wwww...wwww
wwww...wwww
wwww...wwww
wwww...wwww
wwww...wwww
wwWW...wwWW
WWWW...WWWW""",
    "ATTACK_UP": """
.........www
........wwbW
.......wwbW
......wwbW
.....wwbW
....wwbW
...wwbW
.ywwbW....g
..yyW....glg
..oyy...glwlg
.o..y..glwwwlg
y........glg
.........glg
.........ggg""",
    "ATTACK_DOWN": """
.........www
........wwbW
.......wwbW
......wwbW
.....wwbW
....wwbW
...wwbW
.ywwbW...rrr
..yyW....ryr
..oyy....ryr
.o..y..rrYYYrr
y.......roYor
.........ror
..........r""",
    "DEFENSE_UP": """
....wwww
..wwttttww
wwtttwwtttww
wtbbbwwbbbtw
wtbBbwwbBbtw
wbBBBwwBBBbw
.wbBBwwBBbw
.WbbBw....g
..Wbbw...glg
...Wbb..glwlg
.....W.glwwwlg
.........glg
.........glg
.........ggg""",
    "DEFENSE_DOWN": """
....wwww
..wwttttww
wwtttwwtttww
wtbbbwwbbbtw
wtbBbwwbBbtw
wbBBBwwBBBbw
.wbBBwwBBbw
.WbbBw...rrr
..Wbbw...ryr
...Wbb...ryr
.....W.rrYYYrr
........roYor
.........ror
..........r""",
    "SWORD": """
.........www
........wwbW
.......wwbW
......wwbW
.....wwbW
....wwbW
...wwbW
.ywwbW
..yyW
..oyy
.o..y
y""",
    "TURN": """
......yy
.....yYYy
....yYwwYy
...yYwwwwYy
..yYwwwwwwYy
.yYwwYYYYwwYy
yYYyyooooyyYYy
yyo..oyyo..oyy
.....oyyo
.....oyyo
.....oooo""",
    "FIST": """
.....ss.ss
...ssYYsYYss
.ssYYssSssYYs
sYYssSsSssSsS
sssSsSsSssSsS
ssSSSSSSSSSSS
.SsssssssssS
.sYYsssssssS
..ssssSSSSS
...SSSSSSS
...mwwmmmp
...mmmmMMP
...MMMMMPP""",    "PALM": """
......t....l
.....twt..lwl
..l...t....l
.lwl..g..
..l..gwg...s
....gwwwg.ssS
.....gwg.sssS
sss...g.sssS
sYYsssssYsS
.SsssssssS
..SSSSSSS
...mmwwmM
...MMMMMP""",    "QUAKE": """
.....m..m
...p.mwwm.p
.m.MmwwwwmM.m
.wm.MmwwmM.mw
.mwmmMmmMmmwm
..MmwwmmwwmM
n..PMmwwmMP..n
nn..PMmmMP..nn
SSnn..MM..nnSS
nSsnSS..SSnsSn
.nnSnS..SnSnn
...nn....nn""",    "UPPERCUT": """
......w
.....wmw
....wmwmw
...wmwwwmw
..wmwmwmwmw
.mmmMwmwMmmm
....MmmM
.ss.ss.ss.
sYYsYYsYYss
sssSssSssSs
SsssssSSSSS
.SsssssssS
..SSSSSSS
...mwmmM""",    "BLOOM": """
.....m.m
....mwwwm
.mm.mwwwm.mm
mwwm.mwm.mwwm
mwwwmmmmmwwwm
.mmmmYYYmmmm
..MmyYwYymM
.mwmmyyymmwm
mwwwmmmmmwwwm
.mm.mwwwm.mm
....mwwwm
...g.mmm.g
..ggg.M.ggg
....gGGGg""",    "BURST": """
......Y..o
.o....w.y
.yo..YwYy..Y
..yoYwwwY.y
..oYwwwwwYo
.yYwwYYYwwYy
YYwwYYwYYwwYY
.yYwwYYYwwYy
..oYwwwwwYo
..y.YwwwYoy
.Y..yYwY..oy
....y.w....o
...o..Y""",    "LINK": """
...tttt
..twwwwt
.twT..Twt
twT...Twt
twT..Twt
twt.Twt.pppp
.twtwt.pwwwpp
..TTT.pwp..wp
.....pwp..pwp
....pwp..pwp
....pwwppwp
.....ppppp""",    "GEM": """
...ttttttt
..twttwttwt
.twwtwwwtwwt
twwtwwwwwtwwt
bbbtttttttbbb
.BbbtwwwtbbB
..BbbtwtbbB
...BbtwtbB
....BbtbB
.....BbB
......B""",
}

# Small versions (at most 9 x 9, outline not added) for status rows and move cards.
MINI = 9
MINIS = {
    "BURN": "....r....|...rr....|...ror...|..rroor..|.rrooorr.|.rooyoor.|.royyyor.|.rroyyrr.|..rrrrr..",
    "POISON": "..ppppp..|.ppppppp.|pmppppppp|pkkppkkpp|pkkppkkpp|ppppppppp|.ppkkppp.|..ppppp..|..p.p.p..",
    "STUN": "....y....|....y....|...yyy...|yyyyYyyyy|.yyYYYyy.|..yyYyy..|..yyyyy..|.yyy.yyy.|.y.....y.",
    "SILENCE": ".wwwwwww.|wwwwwwwww|wrwwwwwrw|wwrwwwrww|wwwrrrwww|wwwwwwwww|.wwwwwww.|..ww.....|..w......",
    "SHIELD": "bbbbbbbbb|bwwbbbbBb|bwbbbbbBb|bbbbbbbBb|bbbbbbbBb|.bbbbbBb.|.bbbbbBb.|..bbbBb..|....b....",
    "REGEN": "...ggg...|...gwg...|...gwg...|ggggwgggg|gwwwwwwwg|ggggwgggg|...gwg...|...gwg...|...ggg...",
    "COUNTERATTACK": "..o......|.oo......|ooooooo..|.oo....o.|..o....oo|.......oo|......oo.|.ooooo...|.........",
    "TAUNT": "...rrr...|..rrrrr..|..rrrrr..|..rrrrr..|...rrr...|...rrr...|.........|...rrr...|...rrr...",
    "GUARD": "yyy.y.yyy|yyyyyyyyy|yyyoooyyy|yyoyyyoyy|yyoyyyoyy|.yyoooyy.|.yyyyyyy.|..yyyyy..|....y....",
    "CHARM": "..y.y.y..|..yyyyy..|.........|.mm...mm.|mwwm.mmmm|mwmmmmmmm|.mmmmmmm.|...mmm...|....m....",
    "PROVOKE": ".rr...rr.|rr.....rr|r..rrr..r|...rrr...|...rrr...|...rrr...|r..rrr..r|rr.....rr|.rr...rr.",
    "DODGE": "b...b....|.b...b...|..b...b..|...b...b.|....b...b|...b...b.|..b...b..|.b...b...|b...b....",
    "ATTACK_UP": "....g....|...ggg...|..ggggg..|.ggggggg.|ggggggggg|...ggg...|...ggg...|...ggg...|...ggg...",
    "ATTACK_DOWN": "...rrr...|...rrr...|...rrr...|...rrr...|rrrrrrrrr|.rrrrrrr.|..rrrrr..|...rrr...|....r....",
    "DEFENSE_UP": "ggggggggg|gggg.gggg|ggg...ggg|gg.....gg|gggg.gggg|.ggg.ggg.|.ggggggg.|..ggggg..|....g....",
    "DEFENSE_DOWN": "rrrrrrrrr|rrrr.rrrr|rrrr.rrrr|rr.....rr|rrr...rrr|.rrr.rrr.|.rrrrrrr.|..rrrrr..|....r....",
    "HIGH_FLOAT": "....t....|...ttt...|..tt.tt..|.tt.t.tt.|...ttt...|..tt.tt..|.tt...tt.|.........|ttttttttt",
    "LOW_FLOAT": ".........|....t....|...ttt...|..ttttt..|.ttttttt.|...ttt...|...ttt...|.........|ttttttttt",
    "KNOCKDOWN": "...ooo...|...ooo...|...ooo...|.ooooooo.|..ooooo..|...ooo...|....o....|.........|ooooooooo",
    "KNOCKBACK": "y...y....|yy..yy...|.yy..yy..|..yy..yy.|...yy..yy|..yy..yy.|.yy..yy..|yy..yy...|y...y....",
    "THEN": ".........|....w....|....ww...|wwwwwww..|wwwwwwww.|wwwwwww..|....ww...|....w....|.........",
}
SMALL = 16  # move icons on the cards

# unit -> slot -> (effect, stage from 1, crop or None for the whole shape)
# A crop is (x, y, size) inside the 128 x 128 cell.
MOVES = {
    "yellow_flash": {
        "ATTACK": ("kunai", 1, None), "SKILL": ("slash", 3, None), "ULT": ("blast", 1, None),
        "CHASE": ("orb", 1, None), "PASSIVE": ("blink", 1, None),
    },
    "lightning_avenger": {
        "ATTACK": ("arc", 1, None), "SKILL": ("current", 3, None), "ULT": ("pyre", 2, None),
        "CHASE": ("ignition", 2, None), "PASSIVE": ("iris", 1, (47, 45, 46)),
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
    "shrine_tyrant": {
        "ATTACK": ("rend", 1, None), "SKILL": ("arrow", 4, None), "ULT": ("altar", 3, None),
        "CHASE": ("cut", 1, None), "PASSIVE": ("altar", 1, (36, 52, 56)),
    },
    "tidebreaker": {
        "ATTACK": ("jet", 1, None), "SKILL": ("flurry", 3, None), "ULT": ("fist", 2, None),
        "CHASE": ("launch", 1, None), "PASSIVE": ("wake", 3, None),
    },
    "jade_empress": {
        "ATTACK": ("heart", 3, None), "SKILL": ("camellia", 4, None), "ULT": ("aegis", 2, None),
        "CHASE": ("silk", 2, None), "PASSIVE": ("charm", 3, None),
    },
}
PORTRAIT = 26  # sprite pixels
# Top left of each face, 12 pixels square, for the turn order.
FACES = {
    "yellow_flash": (56, 62), "lightning_avenger": (58, 62), "orange_fox_ninja": (58, 63), "crimson_crow": (58, 60),
    "limitless_frost": (58, 61), "shrine_tyrant": (57, 57), "tidebreaker": (57, 61),
    "jade_empress": (57, 58), "redwake_deckhand": (61, 63), "redwake_corsair": (59, 59), "redwake_viper": (61, 64),
    "redwake_marksman": (60, 63), "redwake_tempest": (61, 63), "redwake_surgeon": (60, 61), "redwake_brute": (61, 54),
    "redwake_guard": (62, 63), "redwake_headsman": (61, 57), "redwake_captain": (59, 59),
    "duskveil_trainee": (61, 63), "duskveil_smoke": (61, 64), "duskveil_twin": (58, 63), "duskveil_sealer": (61, 63),
    "duskveil_medic": (60, 61), "duskveil_thorn": (59, 59), "duskveil_boulder": (61, 54), "duskveil_cleaver": (61, 57),
    "duskveil_umbra": (61, 60),
}
# Raid bosses are drawn twice as big: x, y and size of the head with its horns,
# then x, y and size of the face.
BOSSES = {
    "raid_basalt": (96, 68, 66, 122, 106, 26),
    "raid_wildroot": (92, 84, 68, 120, 124, 26),
    "raid_redmoon": (96, 68, 68, 120, 112, 26),
}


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


def draw_mini(name, art):
    rows = art.split("|")
    assert len(rows) == MINI and all(len(row) == MINI for row in rows), name
    icon = Image.new("RGBA", (MINI, MINI))
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key != ".":
                icon.putpixel((x, y), COLORS[key] + (255,))
    return icon


def shrink(art):
    """Averages the art down to an icon, ignoring the empty pixels, with hard edges."""
    a = np.array(art).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    a = np.array(Image.fromarray(a.astype("uint8")).resize((SMALL, SMALL), Image.BOX)).astype(float)
    solid = a[..., 3] > 90
    a[solid, :3] = (a[solid, :3] * 255 / a[solid, 3:]).clip(0, 255)
    a[..., 3] = solid * 255
    a[~solid] = 0
    return Image.fromarray(a.astype("uint8"))


def encode(image, keys=None):
    """Run-length pixels plus the palette, in the format Sprites.image reads."""
    letters = iter(c for c in ascii_letters if c != "Z")
    keys = dict(keys or {})
    pixels = [tuple(p) for p in np.array(image).reshape(-1, 4).tolist()]
    names = []
    for r, g, b, a in pixels:
        if a and (r, g, b) not in keys:
            keys[(r, g, b)] = next(letters)
        names.append(keys[(r, g, b)] if a else "Z")
    return "".join(f"{len(list(run))}{key}" for key, run in groupby(names)), keys


def sheet_lines(name, image, cell):
    pixels, keys = encode(image)
    out = [f"\t{name} = {{", f"\t\tcell = {cell},", f"\t\twidth = {image.width},", f"\t\theight = {image.height},"]
    out.append("\t\tpalette = {")
    out += [f"\t\t\t{key} = {{ {r}, {g}, {b} }}," for (r, g, b), key in keys.items()]
    return out + ["\t\t},", f'\t\tpixels = "{pixels}",']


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
    out.append("\t},")

    out.append("\t-- Small status, combo-state and arrow icons.")
    minis = Image.new("RGBA", (MINI * COLUMNS, MINI * -(-len(MINIS) // COLUMNS)))
    for i, (name, art) in enumerate(MINIS.items()):
        minis.paste(draw_mini(name, art), (i % COLUMNS * MINI, i // COLUMNS * MINI))
    out += sheet_lines("minis", minis, MINI) + ["\t\tcells = {"]
    out += [f"\t\t\t{name} = {i}," for i, name in enumerate(MINIS)] + ["\t\t},", "\t},"]

    out.append("\t-- Move icons: one row per unit, cut from its Effects sheet.")
    slots = list(next(iter(MOVES.values())))
    small = Image.new("RGBA", (SMALL * len(slots), SMALL * len(MOVES)))
    shots = []
    for row, (unit, art) in enumerate(MOVES.items()):
        effects = read_sheet(SPRITES / unit / "Effects.luau")
        info = (SPRITES / unit / "init.luau").read_text(encoding="utf-8")
        info = info[info.rindex("\teffects = {"):]
        for column, slot in enumerate(slots):
            effect, stage, crop = art[slot]
            index = int(re.search(rf"\b{effect} = \{{ start = (\d+)", info)[1]) + stage - 1
            cell = cell_of(effects, index)
            x, y, size = crop or square(cell.getbbox())
            icon = shrink(cell.crop((x, y, x + size, y + size)))
            small.paste(icon, (column * SMALL, row * SMALL))
            shots.append(icon)
    solid = small.getchannel("A")
    small = small.convert("RGB").quantize(48, dither=Image.Dither.NONE).convert("RGBA")
    small.putalpha(solid)
    out += sheet_lines("moves", small, SMALL)
    out += ["\t\trows = {"] + [f"\t\t\t{unit} = {i}," for i, unit in enumerate(MOVES)] + ["\t\t},"]
    out += ["\t\tcolumns = {"] + [f"\t\t\t{slot} = {i}," for i, slot in enumerate(slots)] + ["\t\t},"]
    out += ["\t},", "\t-- Head of each unit in its Body sheet (first idle frame): shoulders up, and the face alone.", "\tportraits = {"]
    for unit in FACES:
        body = cell_of(read_sheet(SPRITES / unit / "Body.luau"), 0)
        top = body.getbbox()[1]
        x0, _, x1, _ = body.crop((0, top, 128, top + 16)).getbbox()
        x, y = (x0 + x1 - PORTRAIT) // 2, top - 2
        face_x, face_y = FACES[unit]
        out.append(f"\t\t{unit} = {{ x = {x}, y = {y}, size = {PORTRAIT}, faceX = {face_x}, faceY = {face_y} }},")
        shots.append(body.crop((x, y, x + PORTRAIT, y + PORTRAIT)))
    for unit, (x, y, size, face_x, face_y, face) in BOSSES.items():
        out.append(
            f"\t\t{unit} = {{ x = {x}, y = {y}, size = {size}, faceX = {face_x}, faceY = {face_y}, faceSize = {face} }},"
        )
    out += ["\t},", "}", ""]
    (ROOT / "src/client/Battle/IconData.luau").write_text("\n".join(out), encoding="utf-8", newline="\n")

    if len(sys.argv) > 1:
        view = Image.new("RGBA", (800, 800), (60, 56, 84, 255))
        big = sheet.resize((sheet.width * 5, sheet.height * 5), 0)
        view.paste(big, (0, 0), big)
        for i, shot in enumerate(shots):
            shot = shot.resize((90, 90), 0)
            view.paste(shot, (i % 8 * 100, big.height + 10 + i // 8 * 100), shot)
        view.save(sys.argv[1])


main()
