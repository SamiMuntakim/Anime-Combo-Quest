"""Draws the menu icons: currencies, navigation, small actions and grade badges.

    python tools/ui/draw_menu_icons.py [preview.png]

Writes src/client/UI/MenuIconData.luau. Same palette, size and outline as the
battle icons in draw_icons.py. Needs nothing but Python.
"""

import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CELL, COLUMNS = 16, 10
ROWS = 9  # the sheet has this many: add rows here when it is full
OUTLINE = (20, 16, 30)

COLORS = {
    "w": (255, 255, 255), "W": (205, 212, 232), "k": (52, 46, 72), "K": (112, 108, 140),
    "r": (232, 62, 62), "R": (150, 28, 48), "o": (255, 140, 40), "y": (255, 214, 64),
    "Y": (255, 246, 170), "g": (90, 220, 110), "G": (34, 140, 72), "b": (110, 190, 255),
    "B": (44, 104, 214), "p": (190, 110, 240), "P": (112, 50, 170), "s": (250, 208, 170),
    "S": (204, 140, 110), "m": (255, 130, 176), "M": (206, 62, 120), "n": (150, 98, 58),
    "a": OUTLINE,  # details inside a shape
}

# At most 14 x 14; a dark outline is added around every shape.
GLYPHS = {
    # Currencies and things you own
    "GOLD": """
....yyyyyy....
..yyYYYYyyyy..
.yyYyyyyyyooy.
.yYyyyooyyyoy.
yyYyyoYYoyyooy
yYyyyoYyoyyyoy
yYyyyoYyoyyyoy
yYyyyoYyoyyyoy
yYyyyoYyoyyyoy
yyyyyooooyyooy
.yyyyyooyyyoy.
.yoyyyyyyyooy.
..yyoooooooy..
....yyyyyy....""",
    "GEMS": """
...bbbbbbbb...
..bwwbbbbbBb..
.bwwbbbbbbBBb.
bwwbbbbbbbbBBb
bbbbbbbbbbbbbb
BbbwbbbbbbbBBB
.BbbwbbbbbBBB.
..BbbwbbbBBB..
...BbbbbbBB...
....BbbbBB....
.....BbBB.....
......BB......""",
    "PAID_GEMS": """
......yy......
.....yYYo.....
....yYwYyo....
...yYwyyyyo...
..yYwyyyyyyo..
.yYwyyyyyyyyo.
yYwyyyyooyyyyo
yyyyyyoooooyyo
.oyyyyoooooyn.
..oyyyyoooyn..
...oyyyyoyn...
....oyyyyn....
.....oyyn.....
......on......""",
    "POINTS": """
.....mmmm.....
...mmwwwwmm...
..mwwmmmmMMm..
.mwmmmwwmmmMm.
.mwmmmwwmmmMm.
mwmmmwwwwmmmMm
mwmwwwwwwwwmMm
mmmmwwwwwwmmMm
mmmmmwwwwmmmMm
.mmmwwwwwwmMm.
.mmmwwmmwwmMm.
..mmmmmmmmMm..
...MMMMMMMM...
.....MMMM.....""",
    "XP": """
......g.......
.....ggg......
.....gwg......
....ggwgg.....
gggggwwggggggG
.ggwwwwwwwwgG.
..ggwwwwwwgG..
...ggwwwwgG...
...ggwwwwgG...
..ggwwggwwgG..
..ggwggGggwG..
..gggGG.GggG..
.ggGG.....GGG.
.GG.........G.""",
    "SHARDS": """
.......p......
......ppp.....
......pwpP....
.....ppwpP....
.....pwppP..p.
..p..pwppP.ppP
.ppP.pwppP.pwP
.pwP.pwppPppwP
.pwpPpwppPpwpP
ppwpPpwppPpwpP
.ppPPpppPPppP.
.pPP.ppPP.pPP.
..P...PP...P..""",
    "ORE": """
......KKK.....
....KKWWKKK...
...KWWWKKKkK..
..KWWKKooKkkK.
..KWKKooyoKkk.
.KWKKKoyyoKkkk
.KWKKKKooKKKkk
KKooKKKKKKKkkk
KooyoKKooKKkkk
KoyyoKooyoKkk.
KKooKKoyyokkk.
.kKKKKKookkk..
..kkkkkkkkk...""",
    "TOKEN": """
....mmmmmm....
..mmMMMMMMmm..
.mMMMMyyMMMMm.
.mMMMMyyMMMMm.
mMMMMyYYyMMMMm
mMyyyYYYYyyyMm
mMMyyYYYYyyMMm
mMMMyYYYYyMMMm
mMMMyYyyYyMMMm
mMMyyyMMyyyMMm
.mMyyMMMMyyMm.
.mMMMMMMMMMMm.
..mmMMMMMMmm..
....mmmmmm....""",
    # A plain price tag: Roblox adds its own symbol to prices.
    "PRICE": """
......wwwwwwww
.....wwwwwwwwW
....wwwwwaawwW
...wwwwwaaaawW
..wwwwwwaaaawW
.wwwwwwwwaawwW
wwwwggwwwwwwwW
wwwggggwwwwwwW
WwwwggwwwwwwW.
.WwwwwwwwwwW..
..WwwwwwwwW...
...WwwwwwW....
....WwwwW.....
.....WWW......""",
    "WEAPON": """
...........www
..........wwWw
.........wwWw.
........wwWw..
.......wwWw...
......wwWw....
.....wwWw.....
.y..wwWw......
.yywwWw.......
..yyWw........
..nyyy........
.nn.yyy.......
nnn...y.......
.n............""",
    "CHARM": """
......rr......
.....r..r.....
.....r..r.....
......rr......
....gggggg....
...gwggggGg...
..gwggggggGG..
..ggggggggGG..
..gggGGGggGG..
...gGg.gGGG...
....GGGGGG....
......rr......
.....r.rr.....
.....r..r.....""",
    # Navigation
    "PLAY": """
.yyy..........
.yYyyy........
.yYYYyyy......
.yYYYYYyyy....
.yYYYYYYYyyy..
.yYYYYYYYYYyyy
.yyyyyyyyyyyyo
.yyyyyyyyyyyo.
.yyyyyyyyyoo..
.yyyyyyyoo....
.yyyyyoo......
.yyyoo........
.yoo..........""",
    "TEAM": """
.....yyyy.....
....yyyyyy....
....yssssy....
.bb..asas..rr.
bbbb.ssss.rrrr
bsss.oooo.sssr
.sssoooooosss.
.ss.oYooyo.ss.
bbbooYooyoorrr
bbbooooooooRrr
bBBoooooooo.Rr
bBBsooooooo.Rr
....oo..oo....
....nn..nn....""",
    "SUMMON": """
......mm......
.....mwwm.....
..p..mwwm..p..
.pwp.mwwm.pwp.
..p.mwwwwm.p..
.mmmwwYYwwmmm.
mwwwwYYYYwwwwm
mwwwwYYYYwwwwm
.mmmwwYYwwmmm.
..p.mwwwwm.p..
.pwp.mwwm.pwp.
..p..mwwm..p..
.....mwwm.....
......mm......""",
    "SHOP": """
..rrwwrrwwrr..
.rrrwwrrwwrrr.
rrrwwwrrwwwrrr
rrrwwwrrwwwrrr
RRRWWWRRWWWRRR
.R..W..R..W.R.
.nssssssssssn.
.nskkkksbbbsn.
.nskkkksbwbsn.
.nskkkksbbbsn.
.nskkkkssssSn.
.nskkyksSSSSn.
.nskkkksSSSSn.
.nnnnnnnnnnnn.""",
    "QUESTS": """
.sssssssssssS.
sSssssssssssSS
sSssssssssssSS
.SsrrsKKKKKs..
..srrsssssss..
..ssssssssss..
..srrsKKKKKs..
..srrsssssss..
..ssssssssss..
..srrsKKKss...
.ssrrsssssssS.
ssssssssssssSS
sSSSSSSSSSSSSS
.SSSSSSSSSSSS.""",
    "SETTINGS": """
.....WWWW.....
.WW..WWWW..WW.
.WWWWWwwWWWWW.
..WWwwwwwwWW..
..WwwwWWwwwW..
WWWwwK..KwwWWW
WwwwW....WwwwW
WwwwW....WwwwW
WWWwwK..KwwWWW
..WwwwKKwwwW..
..WWwwwwwwWW..
.WWWWWwwWWWWW.
.WW..WWWW..WW.
.....WWWW.....""",
    "CALENDAR": """
...KK....KK...
.rrKKrrrrKKrr.
rrrKKrrrrKKrrr
rrrrrrrrrrrrrr
RRRRRRRRRRRRRR
wwwwwwwwwwwwww
wKKwKKwKKwKKww
wwwwwwwwwwwwww
wKKwKKwwggwwww
wwwwwwwwgggwww
wKKwggwgggwwWw
wwwwwggggwwwWW
wwwwwwggwwwWW.
WWWWWWWWWWWW..""",
    "EVENT": """
......rr......
.....rrrr.....
....yyyyyy....
..rrrrrrrrrr..
.rrorrrrrrrRR.
.roorrYYrrrrR.
rroorYYYYrrrRR
rroorYYYYrrrRR
.roorrYYrrrrR.
.rrorrrrrrrRR.
..rrrrrrrrRR..
....yyyyyy....
......yy......
.....y.y......""",
    "SEASON": """
rr..........bb
.rr........bb.
..rrrrrbbbbb..
...yyyyyyyy...
..yYYYyyyyoo..
..yYyywwyyyo..
..yYyywwyyyo..
..yywwwwwwyo..
..yyywwwwyyo..
..yyywwwwyyo..
..yyywyywyyo..
..yyyyyyyyoo..
...ooooooo....""",
    "WAVES": """
........bbb...
......bbwwbb..
.....bwwBBwbb.
....bwBBb..wb.
...bwBBbb..b..
..bwBBBb......
..bwBBBbb.....
.bbwBBBBbb....
bbwBBBBBBbbb.b
bwwBBbbBBBBbbb
bBBBbwwbBBBBBb
BBBbwBBwbBBBBB
BBBBBBBBBBBBBB""",
    "STORY": """
.nn...........
.nnrrrrrr.....
.nnrrrrrrrrrr.
.nnrYYrrrrrrr.
.nnrYYrrrYYrR.
.nnrrrrrrYYRR.
.nnrrrrrrrrRR.
.nnRRRRRrrrRR.
.nn....RRRRR..
.nn...........
.nn...........
.nn...........
gnng..........
GggGg.........""",
    "INBOX": """
wwwwwwwwwwwwww
wWwwwwwwwwwwWw
wwWwwwwwwwwWww
wwwWwwwwwwWwww
wwwwWwwwwWwwww
wwwwwWrrWwwwww
wwwwWrrrrWwwww
wwwWwrrrrwWwww
wwWwwwrrwwwWww
wWwwwwwwwwwwWw
WWWWWWWWWWWWWW""",
    "CODES": """
yyyyyyyyyyyyyy
yYYYYYYYYYYYYy
yYkYkkYkYkkYYy
.YkYkkYkYkkYY.
.YkYkkYkYkkYY.
yYkYkkYkYkkYYy
yYkYkkYkYkkYYy
yYYYYYYYYYYYYy
oooooooooooooo""",
    "GIFT": """
..yyy....yyy..
.yy.yy..yy.yy.
.yy..yyyy..yy.
..yyyyyyyyyy..
mmmmmmyymmmmmm
mmmmmmyymmmmmm
MMMMMMooMMMMMM
.mmmmmyymmmmM.
.mmmmmyymmmmM.
.mmmmmyymmmmM.
.mmmmmyymmmmM.
.mmmmmyymmmmM.
.MMMMMooMMMMM.""",
    "CHEST": """
...nnnnnnnn...
..nssssssssn..
.nssnnnnnnssn.
nssnnnnnnnnssn
nsnnnnnnnnnnsn
yyyyyyyyyyyyyy
ooooooyyoooooo
nnnnnyYYynnnnn
nsnnnyaaynnnsn
nsnnnnyynnnnsn
nsnnnnnnnnnnsn
nnnnnnnnnnnnnn
yy..........yy""",
    # Small actions and marks
    "STAR": """
......yy......
......yy......
.....yYYy.....
.....yYYy.....
yyyyyYYYYyyyyy
.yYYYYYYYYYyo.
..yYYYYYYYyo..
...yYYYYYyo...
...yYYYYyyo...
..yYYyyyyyyo..
..yYyyooyyyo..
..yyoo..ooyo..
.yoo......ooo.""",
    "STAR_EMPTY": """
......KK......
......KK......
.....KkkK.....
.....KkkK.....
KKKKKkkkkKKKKK
.KkkkkkkkkkkK.
..KkkkkkkkkK..
...KkkkkkkK...
...KkkkkkkK...
..KkkkkkkkkK..
..KkkKKKKkkK..
..KKK....KKK..
.KK........KK.""",
    "LOCK": """
.....WWWW.....
....WWWWWW....
...WWK..WWW...
...WW....WW...
...WW....WW...
..yyyyyyyyyy..
..yYYYYYYYyo..
..yYyyaayyyo..
..yyyyaayyyo..
..yyyyyayyyo..
..yyyyyyyyyo..
..yooooooooo..""",
    "CHECK": """
...........gg.
..........gggg
.........gggGG
gg......gggGG.
ggg....gggGG..
Gggg..gggGG...
.GgggggGGG....
..GgggGGG.....
...GgGGG......
....GGG.......""",
    "CLOSE": """
rr........rr
rrr......rrr
Rrrr....rrrR
.Rrrr..rrrR.
..RrrrrrrR..
...RrrrrR...
...rrrrrr...
..rrrRRrrr..
.rrrR..Rrrr.
rrrR....Rrrr
rrR......Rrr
RR........RR""",
    "PLUS": """
....gggg....
....gggg....
....gggg....
....gggg....
gggggggggggg
gggggggggggg
gggggggggggg
GGGGggggGGGG
....gggg....
....gggg....
....gggg....
....GGGG....""",
    "MINUS": """
wwwwwwwwwwww
wwwwwwwwwwww
wwwwwwwwwwww
WWWWWWWWWWWW""",
    "CROWN": """
......yy......
......yy......
y....yYYy....y
yy...yYYy...yy
yYy.yYYYYy.yYy
yYYyYYYYYYyYYy
yYYYYYrrYYYYYy
yYYYYYrrYYYYyo
yyyyyyyyyyyyoo
.oooooooooooo.
.yybbyyyybbyy.
.oooooooooooo.""",
    "TRASH": """
.....WWWW.....
.WWWWWWWWWWWW.
.KKKKKKKKKKKK.
..............
..WWWWWWWWWW..
..WKWWKWWKWW..
..WKWWKWWKWW..
..WKWWKWWKWK..
..WKWWKWWKWK..
..WKWWKWWKWK..
..WWWWWWWWKK..
...KKKKKKKK...""",
    "HEART": """
..rrr....rrr..
.rrrrr..rrrrr.
rrwwrrrrrrrrrr
rwwrrrrrrrrrrR
rwrrrrrrrrrrrR
rrrrrrrrrrrrrR
.rrrrrrrrrrrR.
..rrrrrrrrrR..
...rrrrrrrR...
....rrrrrR....
.....rrrR.....
......rR......""",
    "ARROW_LEFT": """
.....ww...
....www...
...wwww...
..wwww....
.wwww.....
wwww......
.wwww.....
..wwww....
...wwww...
....www...
.....ww...""",
    "ARROW_RIGHT": """
...ww.....
...www....
...wwww...
....wwww..
.....wwww.
......wwww
.....wwww.
....wwww..
...wwww...
...www....
...ww.....""",
    "ARROW_UP": """
.....w.....
....www....
...wwwww...
..wwwwwww..
.wwww.wwww.
wwww...wwww
www.....www
ww.......ww""",
    "ARROW_DOWN": """
ww.......ww
www.....www
wwww...wwww
.wwww.wwww.
..wwwwwww..
...wwwww...
....www....
.....w.....""",
    "SWAP": """
.......ww...
.......www..
wwwwwwwwwww.
wwwwwwwwwwww
wwwwwwwwwww.
.......www..
...bb..ww...
..bbb.......
.bbbbbbbbbbb
bbbbbbbbbbbb
.bbbbbbbbbbb
..bbb.......
...bb.......""",
    "INFO": """
....bbbbbb....
..bbbbbbbbbb..
.bbbbbwwbbbbB.
.bbbbbwwbbbbB.
bbbbbbbbbbbbbB
bbbbbwwwbbbbbB
bbbbbbwwbbbbbB
bbbbbbwwbbbbbB
bbbbbbwwbbbbbB
.bbbbbwwbbbbB.
.bbbbwwwwbbbB.
..bbbbbbbbBB..
....BBBBBB....""",
    "CLOCK": """
....WWWWWW....
..WWwwwwwwWW..
.WwwwwkkwwwwW.
.WwwwwkkwwwwW.
WwwwwwkkwwwwwW
WwwwwwkkwwwwwW
WwwwwwkkkkwwwW
WwwwwwkkkkwwwW
WwwwwwwwwwwwwW
.WwwwwwwwwwwW.
.WwwwwwwwwwwW.
..WWwwwwwwWW..
....WWWWWW....""",
    "SOUND": """
.....ww.....b.
....www..b...b
...wwww...b..b
wwwwwww...b..b
wwWwwww.b.b..b
wwWwwww.b.b..b
wwWwwww.b.b..b
wwWwwww.b.b..b
wwwwwww...b..b
...WWWW...b..b
....WWW..b...b
.....WW.....b.""",
    "MUSIC": """
....mmmmmmmmm.
....mmmmmmmmm.
....mmMMMMMmm.
....mm.....mm.
....mm.....mm.
....mm.....mm.
....mm.....mm.
.mmmmm..mmmmm.
mmwmmm.mmwmmm.
mmmmmm.mmmmmm.
mmmmmM.mmmmmM.
.MMMM...MMMM..""",
    "FILTER": """
wwwwwwwwwwww
wWWWWWWWWWWw
.wWWWWWWWWw.
..wWWWWWWw..
...wWWWWw...
....wWWw....
....wWWw....
....wWWw....
....wWww....
....www.....
....ww......""",
    "BOLT": """
.......yyyy.
......yYYy..
.....yYYy...
....yYYy....
...yYYyyyyy.
..yYYYYYYy..
.yyyyyYYy...
....yYYy....
...yYYy.....
...yYy......
..yyy.......
..yy........""",
    # Stat grades: a different outline for each, so colour isn't needed
    "GRADE_S": """
......YY......
..Y..yyyy..Y..
..yyyyyyyyyy..
..yyaaaaaayy..
.yyaayyyyyyyy.
yyyaayyyyyyyyy
YyyyaaaaayyyyY
Yyyyyyyyaayyyo
yyyyyyyyaayyyo
.yyyyyyyaayyo.
..yaaaaaayoo..
..yyyyyyyooo..
..o..yyoo..o..
......oo......""",
    "GRADE_A": """
......rr......
.....rrrr.....
....rrrrrr....
...rrrwwrrr...
..rrrwwwwrrr..
.rrrwwrrwwrrr.
rrrrwwrrwwrrrR
rrrrwwwwwwrrRR
.rrrwwrrwwrRR.
..rrwwrrwwRR..
...rwwrrwwR...
....rrrrRR....
.....rrRR.....
......RR......""",
    "GRADE_B": """
bbbbbbbbbbbbbB
bbbbbbbbbbbbbB
bbbwwwwwbbbbBB
bbbwwbbwwbbbBB
bbbwwbbwwbbbBB
bbbwwwwwbbbbBB
bbbwwbbwwbbbBB
bbbwwbbwwbbBBB
.bbwwbbwwbbBB.
.bbwwwwwbbbBB.
..bbbbbbbbBB..
...bbbbbbBB...
....BBBBBB....""",
    "GRADE_C": """
....gggggg....
..gggggggggg..
.gggggggggggG.
.ggggaaaaggGG.
ggggaaggaagGGG
gggaaggggggGGG
gggaaggggggGGG
gggaaggggggGGG
ggggaaggaagGGG
.ggggaaaaggGG.
.gggggggggGGG.
..ggggggGGGG..
....GGGGGG....""",
    "GRADE_D": """
KKKKKKKKKKKK
KKKKKKKKKKKk
KKwwwwwKKKkk
KKwwKKwwKKkk
KKwwKKwwKKkk
KKwwKKwwKKkk
KKwwKKwwKKkk
KKwwKKwwKKkk
KKwwwwwKKKkk
KKKKKKKKKkkk
kkkkkkkkkkkk""",
    # Places on the plaza
    "ARENA": """
WW..........WW
WwW........WwW
.WwW......WwW.
..WwW....WwW..
...WwW..WwW...
....WwWWwW....
.....WwwW.....
.....WwwW.....
.y..WwWWwW..y.
.oyWwW..WwWyo.
..oyW....Wyo..
..noy....yon..
.nn.o....o.nn.
nn..........nn""",
    "PETS": """
...oo....oo...
..oyyo..oyyo..
..oyyo..oyyo..
..oyyo..oyyo..
oo.oo....oo.oo
oyo........oyo
oyyo.oooo.oyyo
.oo.oyyyyo.oo.
...oyyyyyyo...
..oyyyyyyyyo..
..oyyyyyyyyo..
..oyyyooyyyo..
...ooo..ooo...""",
    "RAID": """
R............R
rR..........Rr
rrR.RRRRRR.Rrr
.rrRrrrrrrRrr.
..RrrrrrrrrR..
..rrrrrrrrrr..
.RrywrrrrwyrR.
.RryyyrryyyrR.
.RrryrrrryrrR.
..RrrrrrrrrR..
..RrRRRRRRrR..
...RwRwwRwR...
...RrRRRRrR...
....RRRRRR....""",
    "TRIALS": """
....gggg......
....gwgg......
....gggG......
gggggggggGg...
gwwggggggGG...
gwgggggggggggg
gggggggggggwgG
gggggggggggggG
gggggggggGGGGG
ggggGGGgggG...
gggG...gggG...
gggG...gggG...
gggggggggGG...
GGGGGGGGGGG...""",
    "AUCTION": """
.....nn.......
....nssn......
...nssSSn.....
..nssSSSnn....
.yyoSSSnnn....
..yyoSnnn.....
...yyonn......
....yynss.....
.....y.nss....
........nss...
.........nss..
.kkkkkkk..nss.
kKKKKKKKk..nn.
kkkkkkkkk.....""",
    "TROPHY": """
..yyyyyyyyyy..
yyyYYyyyyyoyyy
y.yYYyyyyyo.yy
y.yYyyyyyyo..y
yyyYyyyyyyoyyy
.yyYyyyyyyoyy.
...yYyyyyo....
....yyyyo.....
.....yyo......
......yo......
......yo......
....yyyyoo....
...yYyyyyoo...
...nnnnnnnn...""",
    "SMILE": """
....yyyyyy....
..yyYYYYYyyy..
.yYYYYYYYYyyy.
.yYYYYYYYYyyy.
yYYaYYYYayyyyo
yYYaYYYYayyyyo
yYYaYYYYayyyyo
yYYYYYYYyyyyyo
yYaYYYYyyyayyo
.yyaayyyaayyo.
.yyyaaaaayyyo.
..yyyyyyyyoo..
....oooooo....""",
    "HERO_STORIES": """
......yy......
.....yYYy.....
.yyyyyYYyyyyy.
..yyYYYYYYyy..
...yyYYYYyy...
...yyyyyyyy...
...yy....yy...
.wwwwww.wwwww.
rwWWWWwWwWWWwr
rwwwwwwWwwwwwr
rwWWWWwWwWWWwr
rwwwwwwWwwwwwr
rrrrrrrRrrrrrr
.RRRRRR.RRRRR.""",
    # A signpost: every way to play
    "MODES": """
......nn......
......nn......
.yyyyyyyyyyo..
.yYYYYYYYYYyo.
.yyyyyyyyyyo..
......nn......
......nn......
..Bbbbbbbbbbb.
.BbwwwwwwwwwB.
..BBBBBBBBBBB.
......nn......
......nn......
.....nnnn.....
...GggggggG...""",
    # A hero's card
    "UNITS": """
..yyyyyyyyyy..
..yBBBBBBBBy..
..yBBnnnnBBy..
..yBnnnnnnBy..
..yBnssssnBy..
..yBsasaasBy..
..yBssssssBy..
..yBBssssBBy..
..yBrrwwrrBy..
..yrrrwwrrry..
..yyyyyyyyyy..
..yYYyYYyYYy..
..yyyyyyyyyy..
..oooooooooo..""",
    # Hard Mode: a grumpy skull on red
    "HARD": """
...rr....rr...
..rwwwwwwwwr..
.rwwwwwwwwwwr.
.rwwwwwwwwwwr.
.rwRwwwwwwRwr.
.rwRRwwwwRRwr.
.rwRrRwwRrRwr.
.rwwRRwwRRwWr.
..rwwwkkwwWr..
..rwwwwwwWWr..
...wwkwwkwW...
...wwkwwkwW...
...WWkWWkWW...
..............""",
    # The world picker: a folded map
    "MAP": """
yyy......yyy..
yYyyyyyyyYYyyy
ggyYYYyYYYYyoo
gggYYYybbYYyyo
YggYYYybbbYyyo
YYYYrYyYbbbyyo
YrYrYYyYYbbbyo
YYrYYYyYYYbbbo
YrYrYYyYgYYbbo
YYYYYYyggYYyyo
YYYYYYygggYyyo
yyyYYYyYYYYyyo
..yyyyyyyyyyyo
.........yyy..""",
    # Two rings that hold on to each other: a gear set
    "SET": """
..yyyyyy......
.yyYyyyyo.....
.yY....oo.....
yy......oo....
yy...bbbbbbb..
yy..bbwbooobb.
yo..bw..oo.bb.
yo..bb..oo..bb
.oo.bb.oo...bB
.ooobboooo..bB
...oobbo....bB
.....bbb...BB.
......bbbBBBB.
.......BBBB...""",
    # Longest first
    "SORT": """
..............
bbbbbbbbbbbbbb
bwwbbbbbbbbbbB
BBBBBBBBBBBBBB
..............
gggggggggg....
gwwggggggG....
GGGGGGGGGG....
..............
yyyyyy........
ywyyyo........
oooooo........
..............
..............""",
    # The level cap: an arrow through the ceiling
    "LEVEL_CAP": """
......yy......
.....yYYy.....
....yYYYyo....
...yYYYYyyo...
..yyyYYyyyyo..
..ooyYYyoooo..
KKK.yYYyo.KKK.
kkk.yYYyo.kkk.
....yYYyo.....
....yyyyo.....
....oooooo....
....yyyyo.....
....yYYyo.....
....ooooo.....""",
    # The Margins: a page with a red line, a star doodled beside it
    "MARGINS": """
.wwwwwwwwwwww.
wwrwwwwwwwwwww
wwrwbbbbbbbbww
wwrwwwwwwwwwww
wwrwbbbyybbbww
wwrwwwwyywwwww
wwrwyyyYYyyyww
wwrwwyYYYYywww
wwrwwwyYYywwww
wwrwwyyyyyywww
wwrwwyywwyywww
wwrwwwwwwwwwWW
wwrwbbbbwwwWKK
.wwwwwwwwwWKk.""",
    # On a map: something odd
    "MYSTERY": """
...pppppp...
..pwwwwwwp..
.pwwwppwwwp.
.pwwp..pwwp.
.pppp..pwwp.
......pwwwp.
.....pwwwp..
....pwwwp...
....pwwp....
....pppp....
............
....pppp....
....pwwp....
....pppp....""",
    # On a map: a mug of cocoa
    "REST": """
...w...w......
....w...w.....
...w...w......
..............
rrrrrrrrrr....
rnnnnnnnnrrrr.
rrrrrrrrrr..rr
rwwrrrrrRr...r
rwrrrrrrRr...r
rrrrrrrrRr..rr
rrrrrrrrRrrrr.
rrrrrrrRRr....
.rrrrRRRr.....
..RRRRRR......""",
    # The Codex: a thick closed book with somebody on the cover
    "CODEX": """
.gggggggggggg.
gGGGGGGGGGGGGg
gGgggggggggggG
gGggyyyyyyyggG
gGgyyYYYYYyygG
gGgyYYYYYYYygG
gGgyYaYYYaYygG
gGgyYYYYYYYygG
gGgyYaYYYaYygG
gGgyyYaaaYyygG
gGggyyyyyyyggG
gGgggggggggggG
gwWwwwwwwwwwwG
.GGGGGGGGGGGG.""",
    # The unique items (Data/Gear), each named like its id
    "LIFE_RING": """
....rrwwrr....
..rrrrwwrrrr..
.rrrrrwwrrrrR.
.rrrrRRRRrrrR.
rrrrR....RrrrR
rrrR......RrrR
wwwW......wwwW
wwwW......wwwW
rrrr......rrrR
rrrrr....rrrrR
.rrrrrwwrrrrR.
.rrrrrwwrrrRR.
..RRrrwwrrRR..
....RRWWRR....""",
    "RUSTY_HOOK": """
.....KWWK.....
....KW..WK....
....WK..KW....
.....WWWW.....
......oo......
......on......
......on......
......on....o.
.o....on...oo.
.oo...on....on
.on...on...oon
.oon..on..oon.
..ooooonooon..
....nnnnnn....""",
    "SMOKE_PELLET": """
......y.......
.....yo....WW.
......n...WwwW
......n...WwwW
....KKKK...WW.
...KpppkK.....
..KpwppPkK.WW.
.KpwpppPPkWwwW
.KppppppPkWwwW
.KpppppPPk.WW.
.KPpppPPPk....
..kPPPPPk.....
...kkkkk......
..............""",
    "SHADOW_KUNAI": """
............p.
...........ppP
.........kpPP.
........kKkP..
.......kWKk...
......kWwKk...
.g...kWwWKk...
ggG.kWwWKk....
.GkkWwWKk.....
..kKWWKk......
..nkKKk.......
.KKnkk........
K..K..........
KKKK..........""",
    "LAST_BELL": """
......bb......
.....b..b.....
......bb......
.....yyyy.....
....yYyyyo....
...yYyyyyyo...
...yYyyyyyo...
...yYyyayyo...
..yYyyyayyyo..
..yYyyayyyyo..
.yYyyyyayyyyo.
.ooooooooooooo
......nn......
......nn......""",
    "BELL_BLADE": """
...........www
..........wwWw
.........wwWw.
........wwWw..
.......wwWw...
......wwWw....
.....wwWw.....
.p..wwWw......
.ppwwWw.......
..ppWw........
..nppp........
.nn.pp..yy....
nn.....yYyo...
n.....oooooo..""",
    "SNAIL_SHELL": """
....oooooo....
..ooyyyyyooo..
.ooyyyyyyyyon.
.oyynnnnnyyyon
ooyn.....nyyon
oyyn.nnn.nyyon
oyyn.nyn.nyyon
oyyn.nyynnyyon
ooyyn.nnnyyyon
.oyyynnyyyyon.
.ooyyyyyyyoon.
..oooyyyooon..
...nnooonnn...
.....nnnn.....""",
    "TEA_CUP": """
....w...w.....
...w...w......
....w...w.....
..............
.WWWWWWWWWW...
WgGGGGGGGGWW..
WWWWWWWWWWWWW.
bwbbbbbbbbB..W
bwbbwwbbbbB..W
bwbbbbbbbbB.WW
.bwbbbbbbBBWW.
..bbbbbbBB....
.KKKKKKKKKK...
...kkkkkk.....""",
    "EARLY_BEAK": """
..............
..rrr.........
.rrrrrr.......
rrwarrrryy....
rrwwrrryyyyo..
rrrrrryyyyyyo.
.rrrryyyyyyyyo
.RRrooooooooon
..RRRyyyyyoo..
...RRRooooo...
....RRR.......
..............
..............
..............""",
    # The hub's Bag: a full backpack
    "BAG": """
.....WWWW.....
....WW..WW....
...rrrrrrrr...
..rmmrrrrrrR..
..rmrrrrrrrR..
..rrrrrrrrrR..
..RRRRyyRRRR..
.nrrrryyrrrRn.
nnrrrraarrrRnn
nnrooooooooRnn
nnroYooooooRnn
nnrooooooooRnn
.nrooooooooRn.
..RRRRRRRRRR..""",
    "GUILD": """
nnnnnnnnnnnnnn
.brrrrrrrrrrb.
.BrrrryyrrrRB.
..rrrryyrrrR..
..rryyyyyyrR..
..rrryyyyrrR..
..rrryyyyrrR..
..rryyrryyrR..
..rrrrrrrrrR..
..rrrrrrrrrR..
..rrrRrrRrrR..
..rrR.rR.rRR..
..rR..RR..RR..
..R........R..""",
}


def draw(name, art):
    rows = art.strip("\n").split("\n")
    height, width = len(rows), max(map(len, rows))
    assert width <= 14 and height <= 14, f"{name} is {width} x {height}"
    grid = [["Z"] * CELL for _ in range(CELL)]
    left, top = (CELL - width) // 2, (CELL - height) // 2
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key != ".":
                assert key in COLORS, f"{name}: unknown colour {key}"
                grid[top + y][left + x] = key
    solid = [row[:] for row in grid]
    for y in range(CELL):
        for x in range(CELL):
            near = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
            if solid[y][x] == "Z" and any(
                0 <= a < CELL and 0 <= b < CELL and solid[b][a] != "Z" for a, b in near
            ):
                grid[y][x] = "a"
    return grid


def write_png(path, width, height, pixels):
    raw = b"".join(b"\0" + bytes(sum(pixels[y * width : (y + 1) * width], ())) for y in range(height))
    chunks = [(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)), (b"IDAT", zlib.compress(raw)), (b"IEND", b"")]
    data = b"\x89PNG\r\n\x1a\n"
    for kind, body in chunks:
        data += struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    Path(path).write_bytes(data)


def main():
    names = list(GLYPHS)
    assert len(names) <= COLUMNS * ROWS, f"{len(names)} icons, room for {COLUMNS * ROWS}: raise ROWS"
    width, height = CELL * COLUMNS, CELL * ROWS
    sheet = [["Z"] * width for _ in range(height)]
    for i, name in enumerate(names):
        for y, row in enumerate(draw(name, GLYPHS[name])):
            left = i % COLUMNS * CELL
            sheet[i // COLUMNS * CELL + y][left : left + CELL] = row

    runs, last, count = [], None, 0
    for key in [key for row in sheet for key in row] + [None]:
        if key != last and last:
            runs.append(f"{count}{last}")
            count = 0
        last, count = key, count + 1

    out = ["--!strict", "-- Generated by tools/ui/draw_menu_icons.py. Do not edit by hand.", "", "return {"]
    out += [f"\tcell = {CELL},", f"\twidth = {width},", f"\theight = {height},", "\tpalette = {"]
    out += [f"\t\t{key} = {{ {r}, {g}, {b} }}," for key, (r, g, b) in sorted(COLORS.items())]
    out += ["\t},", f'\tpixels = "{"".join(runs)}",', "\t-- Cell of each icon, from 0.", "\tglyphs = {"]
    out += [f"\t\t{name} = {i}," for i, name in enumerate(names)]
    out += ["\t},", "}", ""]
    (ROOT / "src/client/UI/MenuIconData.luau").write_text("\n".join(out), encoding="utf-8", newline="\n")

    if len(sys.argv) > 1:
        zoom = 6
        pixels = [
            COLORS.get(sheet[y // zoom][x // zoom], (70, 62, 104) if (x // zoom // 16 + y // zoom // 16) % 2 else (50, 44, 76))
            for y in range(height * zoom)
            for x in range(width * zoom)
        ]
        write_png(sys.argv[1], width * zoom, height * zoom, pixels)


if __name__ == "__main__":
    main()
