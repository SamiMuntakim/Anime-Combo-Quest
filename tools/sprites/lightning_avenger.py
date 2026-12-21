"""Lightning Avenger in a bright 16-bit style: 60px figure, about 4 heads tall.

Style rules: saturated flat colours, one shadow tone, NO black lines inside the
figure (neighbouring areas are separated by a darker shade of the same colour),
and a single dark outline around the whole silhouette.

1 unit = 1 pixel. The head is hand-placed pixels; the body is posed by the rig.
Original drawing and outfit; no crests or franchise marks.
"""
from rig import *

LINE = (14, 14, 26)
SKIN = [(255, 224, 196), (236, 160, 128), (180, 84, 66)]
COAT = [(255, 255, 255), (190, 200, 226), (126, 138, 178)]
CLOTH = [(88, 114, 204), (60, 80, 158), (38, 50, 106)]
SASH = [(250, 206, 96), (214, 142, 56), (56, 62, 122)]
PANT = [(104, 104, 122), (70, 70, 88), (42, 42, 58)]
WRAP = [(74, 78, 104), (50, 52, 74), (34, 34, 52)]
STEEL = [(244, 250, 255), (164, 184, 218), (96, 112, 150)]
SCAB = [(92, 96, 122), (54, 56, 76), (34, 34, 50)]

INK = {
    'l': (92, 142, 184), 'B': (54, 96, 140), 'b': (38, 68, 108), 'd': (22, 38, 70),
    'S': SKIN[0], 's': SKIN[1], 'r': SKIN[2], 'W': (255, 255, 255), 'K': (16, 14, 26), 'm': (126, 40, 48),
}
TOP = [
    "........l........",
    "....l..lB..l.....",
    ".l..bBlBBlBb.....",
    "..bbBBlBBBBBb....",
    "...bBBBBBBBBBb...",
    "bBBBBBBBBBBBBBb..",
    "..bBBBBBbBBBBBb..",
    "bBBBBBbBbSbBBBb..",
    "..bBbBBbsSSSSbBb.",
]


def head(eye0, eye1, cheek, mouth, chin):
    return TOP + [
        "bBbBdBBd" + eye0 + "bBb.",
        "..bsdBBd" + eye1 + "dBb.",
        "..brdbBd" + cheek + "dBb.",
        ".b..dbBb" + mouth + "dBb.",
        ".....dbb" + chin + ".Bb.",
        "......dbrrss..b..",
        "........rrr...b..",
    ]


HEADS = {
    'calm': head("KKSSK", "WKSSK", "sSSSs", "sSSrs", "rsSSs"),
    'shout': head("KSSKK", "WKSKW", "sSSSS", "sSmmS", "rsmms"),
    'pain': head("SSSSS", "KKSKK", "sSSSS", "sSmmS", "rsSSs"),
    'closed': head("SSSSS", "sSSSS", "KKSKK", "sSSrs", "rsSSs"),
}
for rows in HEADS.values():
    assert all(len(row) == 17 for row in rows), [len(row) for row in rows]
NECK = (9, 15)  # head pixel that sits on the neck joint

BASE = dict(hip=(45, 62), lean=1, face='calm', turn=0, armF=(114, 72), armB=(64, 82),
            legF=(69, 88), legB=(110, 96), cloth=0, lift=0, wave=0, sword='back', blade=0,
            footF=0, footB=0, nod=(0, 0))


def pol(o, deg, r):
    return (o[0] + r * math.cos(math.radians(deg)), o[1] + r * math.sin(math.radians(deg)))


def draw(cell=UNITS, **kw):
    p = {**BASE, **kw}
    cv = Canvas(cell)
    hip = p['hip']

    def T(pts):
        return [rot((hip[0] + x, hip[1] + y), p['lean'], hip) for x, y in pts]

    tq = lambda x, y: T([(x, y)])[0]

    def part(polys, ramp, shades=()):
        """Flat shape; where it overlaps what's already drawn, edge it in its own dark tone."""
        m = cv.mask(polys)
        e = np.zeros_like(m)
        e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
        edge = e & ~m & cv.a
        cv.rgb[edge] = ramp[2]
        cv.paint(m, ramp[0])
        for q in shades:
            cv.paint(cv.mask(q) & m, ramp[1])
        return m

    def tube(a, b, ra, rb, ramp):
        """Limb lit from the upper left: shadow runs down the right/under side."""
        return part(limb(a, b, ra, rb), ramp, [limb((a[0] + ra * .95, a[1] + ra * .55), (b[0] + rb * .95, b[1] + rb * .55), ra * .8, rb * .8)])

    def dimmed(ramp):
        return [ramp[1], ramp[2], ramp[2]]

    def arm(sh, angs, back):
        coat, skin = (dimmed(COAT), dimmed(SKIN)) if back else (COAT, SKIN)
        el = pol(sh, angs[0], 7.2)
        ha = pol(el, angs[1], 7)
        tube(ha, pol(ha, angs[1], 2.4), 1.7, 1.6, skin)
        # sleeve is one loose shape, a little wider at the cuff
        cuff = pol(ha, angs[1] + 180, 2.6)
        part([limb(sh, el, 2.5, 2.4), limb(el, cuff, 2.4, 2.7)], coat, [
            limb((sh[0] + 2.2, sh[1] + 1.6), (el[0] + 2, el[1] + 1.4), 1.8, 1.8),
            limb((el[0] + 1.8, el[1] + 1.5), (cuff[0] + 1.8, cuff[1] + 1.5), 1.7, 1.9)])
        return ha

    def leg(h, angs, foot, back):
        pant, wrap, skin = [(dimmed(r) if back else r) for r in (PANT, WRAP, SKIN)]
        kn = pol(h, angs[0], 11)
        an = pol(kn, angs[1], 12)
        tie = pol(kn, angs[1], 3.6)
        heel = pol(an, foot + 90, -.2)
        fwd, down = pol((0, 0), foot, 1), pol((0, 0), foot + 90, 1)
        at = lambda x, y: (heel[0] + fwd[0] * x + down[0] * y, heel[1] + fwd[1] * x + down[1] * y)
        part([at(-1.6, -2.4), at(1.4, -2.4), at(3.4, .2), at(6.4, .8), at(6.4, 2), at(-1.8, 2)], skin, [[at(-2, .4), at(1, .4), at(1, 2), at(-2, 2)]])
        cv.paint(cv.mask([at(-2.2, 1.9), at(6.9, 1.9), at(6.9, 3), at(-2.2, 3)]), WRAP[1])
        cv.paint(cv.mask([at(2, -1.6), at(3.4, -.6), at(3.4, 2), at(2, 2)], .4), WRAP[1])
        cv.paint(cv.mask([at(4.6, .6), at(5.4, .6), at(5.4, 2), at(4.6, 2)], .4), skin[2])
        tube(tie, pol(an, angs[1] + 180, 2.4), 1.6, 1.3, wrap)
        part([limb(h, kn, 3.4, 3.9), limb(kn, tie, 3.9, 3.0)], pant, [
            limb((h[0] + 3, h[1]), (kn[0] + 3.4, kn[1]), 2.4, 2.4),
            limb((tie[0] - 1.6, tie[1] + 2.4), (tie[0] + 3.2, tie[1] + 1.4), 1.3, 1.6),
            limb((kn[0] - 2.2, kn[1] - 1.6), (kn[0] + 1, kn[1] - .4), .6, .5)])

    # sword across the lower back
    if p['sword'] != 'none':
        tip = tq(-17, 5) if p['sword'] == 'back' else tq(-14, 6)
        part(limb(tq(8, -1.6), tip, 1.1, .8), SCAB, [limb(tq(8, -.4), (tip[0], tip[1] + 1.2), .8, .6)])
        if p['sword'] == 'back':
            part(limb(tq(9, -2), tq(16, -3.6), .9, .9), SCAB, [limb(tq(9, -1), tq(16, -2.6), .5, .5)])

    arm(tq(4.6, -13), p['armB'], True)
    leg((hip[0] - 2.6, hip[1] + 2), p['legB'], p['footB'], True)
    leg((hip[0] + 2.8, hip[1] + 2), p['legF'], p['footF'], False)

    # waist cloth: puffy, two overlapping halves
    c, lift = p['cloth'], p['lift']
    part(smooth(T([(0, -3), (5, -3), (7.2, 2), (9.8 - c * .2, 7), (8.4, 10.2), (4, 9.8), (1, 5)])), CLOTH,
         [T([(5.4, 0), (7, 1), (8, 6), (6, 6)]), T([(2.6, 8.4), (11, 8.6), (11, 12), (2, 12)]), T([(0, 2), (1.6, 2), (4.2, 10), (2, 10)])])
    part(smooth(T([(-5, -3), (3.4, -3), (3, 2), (.6 - c * .3, 7), (-3 - c * .7, 10.4 - lift * .5), (-8.4 - c, 10 - lift), (-10 - c, 6.6 - lift), (-7, 1.6)])), CLOTH,
         [T([(-11 - c, 8.8 - lift), (-2 - c * .7, 8.4 - lift * .5), (-2 - c * .7, 12), (-11 - c, 12)]),
          T([(-7.6 - c * .8, 4.4 - lift * .7), (-4 - c * .5, 3.4 - lift * .4), (-3.6 - c * .5, 5 - lift * .4), (-7.4 - c * .8, 6 - lift * .7)]),
          T([(1.6, 0), (3.6, 0), (3, 4), (-.6, 8), (0, 4)])])

    # torso: open pale coat
    m = part(T([(-5.4, -14), (-3, -16), (3.4, -16), (6, -13.8), (6, -8), (5, -2.4), (-4.8, -2.4), (-5.2, -8)]), COAT,
             [T([(4, -15), (7, -14), (7, -2), (3, -2), (4.4, -7)]), T([(-6, -6), (-3.4, -5), (-1, -2), (-6, -2)])])
    chest = cv.mask(T([(-1.2, -17), (4, -17), (3.6, -11.4), (2, -4.6), (.6, -9)])) & m
    cv.paint(chest, SKIN[0])
    cv.paint(cv.mask(T([(-2, -17), (4.6, -17), (3.8, -14.6), (-.6, -14.4)])) & chest, SKIN[1])
    cv.paint(cv.mask(T([(1, -10), (2, -10), (2.8, -4), (1.4, -4)])) & chest, SKIN[1])
    cv.paint(cv.mask(T([(-2.6, -16.4), (-1.2, -16.4), (.9, -8.6), (2.2, -4.4), (1, -4.4), (-.4, -8.4)]), .45) & m & ~chest, COAT[1])

    # sash and its two tails
    part(T([(-5, -2.8), (5.2, -2.8), (5.3, -.8), (-5.1, -.8)]), SASH, [T([(-6, -1.9), (6, -1.9), (6, 0), (-6, 0)])])
    if c > 3:  # moving fast: tails stream straight back like ribbons
        k = c / 6
        for y0, pts in ((-1.0, [(-4, 1.4), (-8, .6), (-13, 2.6)]), (-2.4, [(-4, -1.6), (-9, -1.0), (-15, -3.4)])):
            sx, sy = tq(-4.4, y0)
            path = [(sx, sy)] + [(sx + x * k, sy + y + p['wave'] * (1 if i % 2 else -1)) for i, (x, y) in enumerate(pts)]
            part([limb(path[i], path[i + 1], 1.0 - i * .15, .9 - i * .15) for i in range(3)], SASH,
                 [limb((q[0], q[1] + .9), (w[0], w[1] + .9), .5, .4) for q, w in zip(path, path[1:])])
    else:
        for x0, y1 in ((-1.2, 7.6), (1.8, 5.2)):
            q, w = tq(x0, -.6), tq(x0 + .6 - c * .8, y1)
            part(limb(q, w, .75, .75), SASH, [limb((q[0] + .8, q[1]), (w[0] + .8, w[1]), .45, .45)])

    # neck and head
    n = tq(1.4, -15.4)
    cv.paint(cv.mask(limb(n, (n[0] + .4, n[1] - 2.6), 1.7, 1.7)), SKIN[1])
    ox = round(n[0] + .4 + p['nod'][0]) - NECK[0]
    oy = round(n[1] - 1.2 + p['nod'][1]) - NECK[1]
    for y, row in enumerate(HEADS[p['face']]):
        for x, ch in enumerate(row):
            if ch != '.' and 0 <= oy + y < cell and 0 <= ox + x < cell:
                cv.rgb[oy + y, ox + x] = INK[ch]
                cv.a[oy + y, ox + x] = True

    # front arm (and drawn sword)
    sh = tq(-4.2, -13)
    if p['sword'] == 'hand':
        ha = pol(pol(sh, p['armF'][0], 7.2), p['armF'][1], 7.6)
        a, b, up = pol(ha, p['blade'], 1), pol(ha, p['blade'], 28), p['blade'] + 90
        part(limb(a, b, 1.1, .7), STEEL, [limb(pol(a, up, .9), pol(b, up, .9), .7, .6)])
        part(limb(pol(ha, up, 1.9), pol(ha, up + 180, 1.9), .8, .8), SASH, [])
    arm(sh, p['armF'], False)

    # one dark outline around the whole silhouette
    m = cv.a.copy()
    e = np.zeros_like(m)
    e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
    cv.paint(e & ~m, LINE)

    im = cv.image()
    for _ in range(p['turn'] % 4):
        im = im.transpose(Image.ROTATE_90)
    return im


def frame(cell, **kw):
    ground = kw.pop('ground', True)
    shift = kw.pop('shift', 0)
    im = draw(cell, **kw)
    out = Image.new('RGBA', im.size)
    out.paste(im, (shift, FEET - im.getbbox()[3] if ground else 0))
    return out


def P(**k):
    return k


LUNGE = dict(hip=(40, 72), legF=(16, 92), legB=(150, 160), footB=60)
DOWN = dict(turn=1, shift=-12, sword='none')

# pose -> (fps, loop, frames)
POSES = {
    'IDLE': (4, True, [
        P(), P(nod=(0, .6), cloth=.5), P(nod=(0, 1), cloth=1.2, armF=(113, 82)), P(nod=(0, .6), cloth=.7)]),
    # four-beat run: reach, pass, reach (other leg), pass
    'DASH': (14, True, [
        P(hip=(44, 68), lean=34, armF=(168, 150), armB=(40, -10), legF=(18, 64), legB=(140, 176), cloth=5, lift=5),
        P(hip=(44, 66), lean=36, armF=(140, 100), armB=(80, 30), legF=(62, 118), legB=(70, 168), cloth=6, lift=6, wave=1.2),
        P(hip=(44, 68), lean=34, armF=(60, 0), armB=(160, 150), legF=(136, 176), legB=(22, 66), cloth=5, lift=5),
        P(hip=(44, 66), lean=36, armF=(100, 50), armB=(130, 100), legF=(58, 164), legB=(66, 122), cloth=6, lift=6, wave=1.2)]),
    'WINDUP': (8, True, [
        P(hip=(46, 74), lean=36, armF=(142, 108), armB=(104, 142), legF=(8, 118), legB=(150, 62), cloth=2, lift=2),
        P(hip=(46, 74), lean=37, armF=(142, 105), armB=(104, 140), legF=(8, 118), legB=(150, 62), cloth=3.4, lift=4)]),
    'ATTACK': (16, False, [
        P(hip=(44, 69), lean=-10, face='shout', sword='hand', blade=-140, armF=(-128, -96), armB=(30, -10), legF=(50, 96), legB=(122, 100), cloth=1),
        P(**LUNGE, lean=30, face='shout', sword='hand', blade=-6, armF=(22, 0), armB=(176, 190), cloth=6, lift=6),
        P(**LUNGE, lean=36, face='calm', sword='hand', blade=140, armF=(80, 130), armB=(176, 200), cloth=5, lift=3)]),
    'CHASE': (16, False, [
        P(**LUNGE, lean=28, face='shout', armF=(120, 40), armB=(170, 190), cloth=6, lift=6),
        P(**LUNGE, lean=38, face='shout', armF=(22, 4), armB=(180, 196), cloth=7, lift=4, wave=.8)]),
    'CAST': (8, True, [
        P(hip=(44, 69), lean=10, armF=(24, 0), armB=(140, 110), legF=(44, 92), legB=(128, 106), cloth=2, lift=1)]),
    'HURT': (10, False, [
        P(hip=(47, 69), lean=-22, face='pain', armF=(60, 10), armB=(40, -10), legF=(52, 84), legB=(104, 84), cloth=-2, nod=(-1, 1))]),
    'AIR': (6, True, [
        P(**DOWN, lean=-18, face='pain', armF=(196, 218), armB=(184, 200), legF=(92, 136), legB=(118, 156), cloth=2),
        P(**DOWN, lean=-18, face='pain', armF=(188, 206), armB=(176, 192), legF=(84, 126), legB=(110, 146), cloth=3)]),
    'KNOCKDOWN': (1, False, [
        P(**DOWN, lean=0, face='pain', armF=(116, 84), armB=(30, -20), legF=(52, 108), legB=(96, 90), cloth=-3)]),
    'KNOCKBACK': (1, False, [
        P(hip=(50, 71), lean=-34, face='pain', armF=(20, -10), armB=(34, 4), legF=(40, 56), legB=(92, 70), footF=-18, cloth=-3)]),
    'KO': (1, False, [
        P(**DOWN, lean=0, face='closed', armF=(112, 92), armB=(70, 60), legF=(82, 94), legB=(98, 92), cloth=-3)]),
}


if __name__ == '__main__':
    from pack import main
    main('lightning_avenger', POSES, frame)
