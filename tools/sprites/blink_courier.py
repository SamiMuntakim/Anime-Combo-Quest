"""Blink Courier: original teleporting messenger, bright 16-bit style.

Silver ponytail, amber goggles, coral scarf, teal cropped jacket, ring blade.
Same style rules and skeleton poses as lightning_avenger.py.
"""
from rig import *
from lightning_avenger import POSES, FEET, pol

LINE = (20, 14, 30)
SKIN = [(188, 122, 84), (146, 84, 62), (98, 52, 48)]
HAIR = [(226, 230, 244), (164, 170, 204), (104, 106, 150)]
SCARF = [(255, 122, 92), (212, 72, 72), (140, 40, 62)]
JACKET = [(44, 176, 168), (26, 124, 134), (18, 76, 96)]
SHIRT = [(74, 62, 104), (52, 42, 78), (36, 28, 56)]
PANT = [(238, 222, 190), (198, 170, 144), (138, 108, 104)]
BOOT = [(120, 74, 110), (84, 50, 84), (54, 32, 60)]
RING = [(255, 236, 150), (236, 172, 62), (158, 96, 44)]
STEEL = [(240, 248, 255), (170, 186, 220), (96, 104, 150)]
INK = {'H': HAIR[0], 'h': HAIR[1], 'd': HAIR[2], 'S': SKIN[0], 's': SKIN[1], 'r': SKIN[2],
       'g': SHIRT[2], 'A': RING[0], 'a': RING[1], 'W': (255, 255, 255), 'K': (24, 14, 30), 'm': (112, 34, 48)}
TOP = [
    "...H....HH..H....",
    "....HH.HHhHHH.H..",
    ".H.HHHhHHHHhHHH..",
    "..HHhHHHhHHHHhHH.",
    "..dHHhHHHHhHHHHh.",
    "HHhHHdHHhHHHdHHHh",
    ".hHdHHhHdHHhgHdHh",
    "..dhHgdHAdHgAhAH.",
    ".hHhdgaAagHaaAgh.",
]


def head(e0, e1, c, m, j):
    return TOP + ["..dhhsSSSSSSSSs..", "..dsSh" + e0 + "s..", "...srh" + e1 + "s..",
                  "....rs" + c + "s..", ".....r" + m + "s..", "......" + j + "...", ".......rrrrr....."]


HEADS = {
    'calm': head("SKKSSKKS", "SWKSSWKS", "SSSSsSSS", "sSSrrrSS", "rsSSSSSs"),
    'shout': head("KKSSSSKK", "SWKSSWKS", "SSSSsSSS", "sSmWWmSS", "rsSmmSSs"),
    'pain': head("SKSSSSKS", "SSKSSKSS", "SKSSsSKS", "sSSmmmSS", "rsSSSSSs"),
    'closed': head("SSSSSSSS", "SKKSSKKS", "SSSSsSSS", "sSSrrSSS", "rsSSSSSs"),
}
for rows in HEADS.values():
    assert all(len(r) == 17 for r in rows), [len(r) for r in rows]
NECK = (9, 15)
BASE = dict(hip=(45, 62), lean=1, face='calm', turn=0, armF=(114, 72), armB=(64, 82), legF=(69, 88), legB=(110, 96),
            cloth=0, lift=0, wave=0, sword='back', blade=0, footF=0, footB=0, nod=(0, 0))


def edge_of(m):
    e = np.zeros_like(m)
    e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
    return e & ~m


def draw(cell=UNITS, **kw):
    p = {**BASE, **kw}
    cv, hip = Canvas(cell), p['hip']
    T = lambda pts: [rot((hip[0] + x, hip[1] + y), p['lean'], hip) for x, y in pts]
    tq = lambda x, y: T([(x, y)])[0]
    dim = lambda r: [r[1], r[2], r[2]]

    def part(polys, ramp, shades=()):
        m = cv.mask(polys)
        cv.rgb[edge_of(m) & cv.a] = ramp[2]
        cv.paint(m, ramp[0])
        for q in shades:
            cv.paint(cv.mask(q) & m, ramp[1])

    def tube(a, b, ra, rb, ramp):
        part(limb(a, b, ra, rb), ramp, [limb((a[0] + ra * .95, a[1] + ra * .55), (b[0] + rb * .95, b[1] + rb * .55), ra * .8, rb * .8)])

    def ribbon(o, pts, r0, r1, ramp):
        path = [o] + [(o[0] + x, o[1] + y) for x, y in pts]
        n = len(path) - 1
        r = lambda i: r0 + (r1 - r0) * i / n
        part([limb(path[i], path[i + 1], r(i), r(i + 1)) for i in range(n)], ramp,
             [limb((path[i][0] + .4, path[i][1] + r(i) * .9), (path[i + 1][0] + .4, path[i + 1][1] + r(i + 1) * .9), r(i) * .5, r(i + 1) * .5) for i in range(n)])

    def arm(sh, angs, back):
        k = dim if back else (lambda r: r)
        el = pol(sh, angs[0], 7.2)
        ha = pol(el, angs[1], 7)
        tube(el, ha, 1.8, 1.6, k(SKIN))
        tube(pol(el, angs[1], 3.2), pol(ha, angs[1], .4), 2.1, 2.1, k(BOOT))   # long glove
        tube(ha, pol(ha, angs[1], 2.2), 1.7, 1.6, k(SKIN))
        tube(sh, pol(sh, angs[0], 5.6), 2.8, 3.0, k(JACKET))                    # short wide sleeve
        return ha

    def leg(h, angs, foot, back):
        k = dim if back else (lambda r: r)
        kn = pol(h, angs[0], 11)
        an = pol(kn, angs[1], 12)
        fwd, down = pol((0, 0), foot, 1), pol((0, 0), foot + 90, 1)
        at = lambda x, y: (an[0] + fwd[0] * x + down[0] * y, an[1] + fwd[1] * x + down[1] * y)
        part([at(-2.2, -2), at(2, -2), at(3.4, -.4), at(6, .4), at(6.4, 2.6), at(-2.4, 2.6)], k(BOOT), [[at(-3, 1), at(7, 1), at(7, 3), at(-3, 3)]])
        tube(pol(kn, angs[1], 4.6), an, 2.7, 2.1, k(BOOT))
        part(limb(pol(kn, angs[1], 4), pol(kn, angs[1], 4.6), 3, 3), k(SCARF))
        tube(h, kn, 3.5, 3.1, k(PANT))
        tube(kn, pol(kn, angs[1], 2.4), 3.1, 2.8, k(PANT))

    def hoop(o, r):
        ring = lambda q, s: [(q[0] + s * math.cos(t * math.pi / 12), q[1] + s * math.sin(t * math.pi / 12)) for t in range(24)]
        m = cv.mask(ring(o, r)) & ~cv.mask(ring(o, r - 2))
        cv.rgb[edge_of(m) & cv.a] = RING[2]
        cv.paint(m, RING[0])
        cv.paint(m & ~cv.mask(ring((o[0] - 1, o[1] - 1), r)), RING[1])
        for t in (20, 140, 260):  # three hooked blades
            part([pol(o, t - 22, r - .6), pol(o, t + 14, r - .6), pol(o, t + 34, r + 4)], STEEL)

    c, lift, w = p['cloth'], p['lift'], p['wave']
    fast = c > 3
    if p['sword'] == 'back':
        hoop(tq(-6, -6), 6.4)
    # scarf tails and ponytail trail behind the body
    nk = tq(-2, -15)
    if fast:
        ribbon(nk, [(-7, -1 + w), (-14, 1 - w), (-22, -2 + w)], 2.2, 1.2, SCARF)
        ribbon(nk, [(-6, 3 - w), (-12, 5 + w), (-17, 4 - w)], 1.8, 1, SCARF)
    else:
        ribbon(nk, [(-5 - c, 5), (-7 - c * 2, 13), (-6 - c * 3, 22 - lift)], 1.8, 2.4, SCARF)
    n = tq(1.4, -15.4)
    ox, oy = round(n[0] + .4 + p['nod'][0]) - NECK[0], round(n[1] - 1.2 + p['nod'][1]) - NECK[1]
    tail = (ox + 3, oy + 4)
    ribbon(tail, [(-6, -2 + w), (-12, 0 - w), (-18, -1 + w)] if fast else [(-5, 0), (-8 - c, 6), (-7 - c * 1.6, 14)], 2.4, .9, HAIR)

    arm(tq(4.6, -13), p['armB'], True)
    leg((hip[0] - 2.6, hip[1] + 1), p['legB'], p['footB'], True)
    leg((hip[0] + 2.8, hip[1] + 1), p['legF'], p['footF'], False)
    part(T([(-5, -3), (5.4, -3), (6.2, 3), (-5.8, 3)]), PANT, [T([(3, -3), (7, -3), (7, 4), (3.6, 4)])])
    # dark shirt, then the cropped jacket over it
    part(T([(-4.8, -15), (5.6, -15), (5.2, -2), (-4.6, -2)]), SHIRT, [T([(3, -15), (7, -15), (7, -1), (3, -1)])])
    part(T([(-5.6, -14), (-3, -16), (-.4, -16), (.6, -6), (-5.4, -5)]), JACKET, [T([(-6, -7.4), (1, -8), (1, -4), (-6, -4)])])
    part(T([(3.4, -16), (6.2, -13.8), (6, -6), (4, -6)]), dim(JACKET))
    part(T([(-5.2, -3), (5.6, -3), (5.7, -1), (-5.2, -1)]), BOOT)
    cv.paint(cv.mask(T([(.6, -3.4), (3, -3.4), (3, -.8), (.6, -.8)])), RING[0])
    # courier strap
    part(limb(tq(-4, -14), tq(4.8, -4), .8, .8), PANT)

    cv.paint(cv.mask(limb(n, (n[0] + .4, n[1] - 2.6), 1.7, 1.7)), SKIN[1])
    for y, row in enumerate(HEADS[p['face']]):
        for x, ch in enumerate(row):
            if ch != '.' and 0 <= oy + y < cell and 0 <= ox + x < cell:
                cv.rgb[oy + y, ox + x], cv.a[oy + y, ox + x] = INK[ch], True
    # scarf wrapped at the neck
    part(smooth(T([(-5, -16.6), (0, -17.4), (6, -16.8), (6.4, -14.2), (1.6, -12.4), (-4.6, -13.6)])), SCARF,
         [T([(-6, -14.4), (1, -13.8), (7, -15.4), (7, -11), (-6, -11)])])

    sh = tq(-4.2, -12.6)
    if p['sword'] == 'hand':
        ha = pol(pol(sh, p['armF'][0], 7.2), p['armF'][1], 8.6)
        hoop(pol(ha, p['blade'], 5), 6.4)
    arm(sh, p['armF'], False)
    cv.paint(edge_of(cv.a), LINE)
    im = cv.image()
    for _ in range(p['turn'] % 4):
        im = im.transpose(Image.ROTATE_90)
    return im


def frame(cell, **kw):
    ground, shift = kw.pop('ground', True), kw.pop('shift', 0)
    im = draw(cell, **kw)
    out = Image.new('RGBA', im.size)
    out.paste(im, (shift, FEET - im.getbbox()[3] if ground else 0))
    return out


if __name__ == '__main__':
    from pack import main
    main('blink_courier', POSES, frame)
