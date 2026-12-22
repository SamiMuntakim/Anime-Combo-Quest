"""Glint Runner: original heliograph signaller who travels along reflected light.

Wide flat hat, long braid, round signal mirror. Draws raw frames for packkit:

    python tools/sprites/glint_runner.py <output folder>
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import rig
from rig import Canvas, limb, rot, smooth

rig.UNITS = 128  # one unit = one pixel of the 128 px pack cell

LINE = (26, 16, 36)
SKIN = [(156, 96, 66), (118, 66, 54), (78, 42, 46)]
HAIR = [(92, 48, 78), (58, 30, 58), (40, 22, 46)]
COAT = [(150, 226, 188), (84, 172, 152), (44, 108, 112)]
PLUM = [(118, 66, 122), (84, 46, 96), (56, 32, 70)]
COPPER = [(244, 160, 96), (204, 104, 62), (136, 62, 50)]
GLASS = [(250, 254, 255), (186, 222, 240), (120, 160, 204)]
CREAM = [(250, 236, 206), (214, 186, 158), (150, 118, 112)]


def pol(o, deg, n):
    a = math.radians(deg)
    return (o[0] + n * math.cos(a), o[1] + n * math.sin(a))


def edge_of(m):
    e = np.zeros_like(m)
    e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
    return e & ~m


BASE = dict(hip=(64, 88), lean=4, armF=(104, 40), armB=(60, -20), legF=(66, 92), legB=(112, 98), footF=0, footB=0,
            mirror="back", grip=0, tilt=0, nod=(0, 0), face="calm", braid=((-3, 6), (-3, 14), (-2, 23)),
            tails=((-4, 5), (-8, 9)), breath=0)


def draw(**kw):
    """Returns the frame, and the pins (hand, offhand, tip) in the same coordinates."""
    p = {**BASE, **kw}
    cv, hip = Canvas(128), p["hip"]
    T = lambda pts: [rot((hip[0] + x, hip[1] + y), p["lean"], hip) for x, y in pts]
    at = lambda x, y: T([(x, y)])[0]
    dim = lambda r: [r[1], r[2], r[2]]

    def part(polys, ramp, shades=()):
        m = cv.mask(polys)
        cv.rgb[edge_of(m) & cv.a] = ramp[2]
        cv.paint(m, ramp[0])
        for q in shades:
            cv.paint(cv.mask(q) & m, ramp[1])

    def tube(a, b, ra, rb, ramp):
        part(limb(a, b, ra, rb), ramp,
             [limb((a[0] + ra * .8, a[1] + ra * .7), (b[0] + rb * .8, b[1] + rb * .7), ra * .8, rb * .8)])

    def ribbon(o, pts, r0, r1, ramp):
        path = [o] + [(o[0] + x, o[1] + y) for x, y in pts]
        n = len(path) - 1
        r = lambda i: r0 + (r1 - r0) * i / n
        part([limb(path[i], path[i + 1], r(i), r(i + 1)) for i in range(n)], ramp,
             [limb((path[i][0], path[i][1] + r(i)), (path[i + 1][0], path[i + 1][1] + r(i + 1)), r(i) * .6, r(i + 1) * .6)
              for i in range(n)])
        return path[-1]

    def disc(o, squash=1.0, r=10.5):
        ring = lambda q: [(o[0] + q * squash * math.cos(t * math.pi / 16), o[1] + q * math.sin(t * math.pi / 16)) for t in range(32)]
        part(ring(r), COPPER, [[(x + 2, y + 3) for x, y in ring(r)]])
        inner = cv.mask(ring(r - 2.4))
        cv.paint(inner, GLASS[1])
        cv.paint(cv.mask([(x + 3, y + 4) for x, y in ring(r - 2.4)]) & inner, GLASS[2])
        for off, w in ((-3.4, 1.8), (.6, .7)):  # two diagonal glints
            cv.paint(cv.mask(limb((o[0] + off - 5, o[1] + 6), (o[0] + off + 5, o[1] - 8), w, w)) & inner, GLASS[0])

    def arm(shoulder, angles, back):
        k = dim if back else (lambda r: r)
        elbow = pol(shoulder, angles[0], 9)
        hand = pol(elbow, angles[1], 9)
        tube(elbow, hand, 2.2, 1.9, k(SKIN))
        tube(pol(elbow, angles[1], 4), pol(elbow, angles[1], 7), 2.4, 2.3, k(CREAM))
        tube(shoulder, elbow, 2.9, 2.4, k(PLUM))
        cv.paint(cv.mask(limb(hand, pol(hand, angles[1], 1), 2.1, 1.9)), k(SKIN)[0])
        return hand

    def leg(h, angles, foot, back):
        k = dim if back else (lambda r: r)
        knee = pol(h, angles[0], 13)
        ankle = pol(knee, angles[1], 13)
        f, d = pol((0, 0), foot, 1), pol((0, 0), foot + 90, 1)
        q = lambda x, y: (ankle[0] + f[0] * x + d[0] * y, ankle[1] + f[1] * x + d[1] * y)
        tube(h, knee, 4.4, 3.3, k(PLUM))
        tube(knee, ankle, 3.1, 2.2, k(CREAM))
        part([q(-2.6, -2.4), q(2.2, -2.4), q(4, -.6), q(7, .4), q(7.2, 2.8), q(-2.8, 2.8)], k(COPPER),
             [[q(-3, 1.2), q(8, 1.2), q(8, 3), q(-3, 3)]])

    b = p["breath"]
    neck = at(1.5, -19 + b)
    head = (neck[0] + 1.5 + p["nod"][0], neck[1] - 6.5 + p["nod"][1])
    H = lambda pts: [rot((head[0] + x, head[1] + y), p["tilt"], head) for x, y in pts]

    if p["mirror"] == "back":
        disc(at(-12.5, -10 + b), .92, 12)
    end = ribbon(H([(-5, 2)])[0], p["braid"], 2.7, 1.8, HAIR)
    part(limb(end, (end[0] - .4, end[1] + 1.4), 2, 1.6), COPPER)
    off = arm(at(4.5, -15 + b), p["armB"], True)
    leg((hip[0] - 2.6, hip[1]), p["legB"], p["footB"], True)
    # split coat tails, behind the front leg
    ribbon(at(-3.5, -1), p["tails"], 3.4, 1.2, COAT)
    leg((hip[0] + 2.6, hip[1]), p["legF"], p["footF"], False)

    part(smooth(T([(-6, -17 + b), (0, -19 + b), (6.4, -17 + b), (6.2, -8), (5.6, 2), (-5.6, 2), (-5, -8)])), COAT,
         [T([(2.6, -20), (9, -20), (9, 4), (2, 4)])])
    part(T([(2.2, -18.6 + b), (4.8, -18 + b), (4.4, -6), (3, -6)]), CREAM)
    part(T([(-5.6, -4.4), (6.2, -4.4), (6.2, -1.4), (-5.6, -1.4)]), COPPER, [T([(1, -3), (7, -3), (7, -1), (1, -1)])])
    cv.paint(cv.mask(limb(neck, (neck[0] + .6, neck[1] - 2), 2, 2)), SKIN[2])

    # head: face, short fringe, then the flat signal hat
    part(smooth(H([(-5.6, -4), (0, -6.4), (5.6, -4), (6.2, 1), (4.4, 5.2), (1, 6.4), (-3.6, 4.4), (-5.8, 0)])), SKIN,
         [H([(-7, 2.8), (-1, 4.6), (7, 4.2), (7, 8), (-7, 8)])])
    part(H([(-6.6, -5), (-1.4, -5), (-2.2, -.6), (-3.2, 3.6), (-6, 3)]), HAIR, [H([(-7, 0), (-1, 0), (-2, 5), (-7, 5)])])
    ex, ey = H([(1.2, .2)])[0]
    ex, ey = round(ex), round(ey)
    def dot(x, y, c):
        if 0 <= ex + x < 128 and 0 <= ey + y < 128:
            cv.rgb[ey + y, ex + x] = c
            cv.a[ey + y, ex + x] = True
    if p["face"] == "shut":
        for x in (0, 1, 3, 4):
            dot(x, 1, LINE)
    else:
        for x in (0, 4):
            dot(x, 0, LINE); dot(x, 1, LINE)
        dot(1, 1, GLASS[0]); dot(3, 1, GLASS[0])
        if p["face"] == "fierce":
            dot(1, -1, LINE); dot(3, -1, LINE)
    dot(2, 4, SKIN[2]); dot(3, 4, SKIN[2])
    if p["face"] == "fierce":
        dot(2, 5, GLASS[0]); dot(3, 5, GLASS[0])

    part(H([(-5.4, -5), (-4.4, -9.8), (4.6, -9.8), (5.6, -5)]), PLUM, [H([(1.4, -11), (7, -11), (7, -4), (1.8, -4)])])
    part(H([(-5.5, -6.8), (5.6, -6.8), (5.8, -5), (-5.6, -5)]), COPPER)
    part(smooth(H([(-13.5, -3.6), (-6, -5.8), (6, -5.8), (14, -3.8), (6, -2.4), (-6, -2.2)])), PLUM,
         [H([(-15, -3.6), (15, -3.6), (15, 0), (-15, 0)])])

    shoulder = at(-4, -15 + b)
    hand = pol(pol(shoulder, p["armF"][0], 9), p["armF"][1], 9)
    tip = None
    if p["mirror"] == "hand":
        centre = pol(hand, p["grip"], 8)
        tip = pol(centre, p["grip"], 10)
        disc(centre, .9)
    arm(shoulder, p["armF"], False)
    cv.paint(edge_of(cv.a), LINE)
    return cv.image(), {"hand": hand, "offhand": off, "tip": tip}


REFERENCE = [dict()]
IDLE = [
    dict(hip=(64, 90), lean=8, armF=(118, 20), armB=(48, -40), legF=(52, 100), legB=(128, 104), breath=b,
         braid=((-3, 6), (-4 - s * .5, 14), (-4 - s, 23)), tails=((-4, 5), (-9 - s, 8)))
    for b, s in ((0, 0), (.9, .6), (1.6, 1.4), (.8, .8))
]
CHASE = [
    # 1 crouch, mirror angled up at the target
    dict(hip=(62, 98), lean=22, armF=(80, 0), armB=(120, 60), legF=(20, 118), legB=(150, 62), footB=20, mirror="hand", grip=-10,
         nod=(1, 1), braid=((-8, 3), (-15, 8), (-20, 16)), tails=((-6, 5), (-12, 10))),
    # 2 folds into the flash
    dict(hip=(64, 92), lean=4, armF=(-120, -92), armB=(150, 80), legF=(20, 130), legB=(60, 150), footF=30, footB=50, mirror="hand",
         grip=-90, face="shut", braid=((-3, 8), (-4, 17), (-2, 26)), tails=((-3, 6), (-4, 11)), air=70),
    # 3 out of the flash above them, mirror overhead
    dict(hip=(60, 80), lean=-14, armF=(-110, -70), armB=(-60, -90), legF=(30, 120), legB=(110, 160), footF=20, footB=60, mirror="hand",
         grip=-80, face="fierce", braid=((-8, -2), (-16, -6), (-24, -8)), tails=((-7, 2), (-14, 0)), air=66),
    # 4 first contact: knee drives in
    dict(hip=(62, 80), lean=-8, armF=(-140, -100), armB=(20, -30), legF=(0, 100), legB=(110, 140), footF=30, footB=60, mirror="hand",
         grip=-110, face="fierce", braid=((-8, -4), (-16, -9), (-23, -14)), tails=((-7, -1), (-14, -5)), air=60, hit=True),
    # 5 spin up for the slam
    dict(hip=(62, 76), lean=-26, armF=(-120, -150), armB=(-10, -50), legF=(50, 150), legB=(90, 170), footF=60, footB=80, mirror="hand",
         grip=-150, face="fierce", braid=((-6, 6), (-14, 9), (-22, 8)), tails=((-6, 5), (-13, 7)), air=64),
    # 6 big contact: mirror slams straight down
    dict(hip=(58, 74), lean=34, armF=(40, 74), armB=(70, 80), legF=(100, 170), legB=(150, 190), footF=70, footB=90, mirror="hand",
         grip=78, face="fierce", nod=(1, 1), braid=((-7, -6), (-13, -14), (-17, -23)), tails=((-6, -5), (-11, -12)), air=70, hit=True),
    # 7 lands low
    dict(hip=(62, 100), lean=26, armF=(70, 30), armB=(110, 70), legF=(10, 112), legB=(160, 50), footB=30, mirror="hand", grip=30,
         nod=(1, 1), braid=((-6, -3), (-13, -3), (-20, 1)), tails=((-7, 0), (-14, 2))),
    # 8 rises into guard
    dict(hip=(64, 92), lean=12, armF=(110, 40), armB=(56, -30), legF=(48, 104), legB=(134, 100),
         braid=((-4, 6), (-6, 14), (-7, 22)), tails=((-5, 4), (-10, 7))),
]


def place(kw):
    """Feet on the ground line, or `air` = lowest pixel height for leaping frames. Never moves sideways."""
    kw = dict(kw)
    air = kw.pop("air", None)
    kw.pop("hit", None)
    image, pins = draw(**kw)
    box = image.getbbox()
    dy = (117 if air is None else 117 - (76 - air)) - box[3]
    out = Image.new("RGBA", image.size)
    out.paste(image, (0, dy))
    return out, {k: [round(v[0]), round(v[1] + dy)] for k, v in pins.items() if v}


# Effects: hard-edged, centred on (64, 64).
def star(d, r, w, color, turn=0):
    pts = []
    for i in range(8):
        a = math.radians(turn + i * 45)
        q = r if i % 2 == 0 else w
        pts.append((64 + q * math.cos(a), 64 + q * math.sin(a)))
    d.polygon(pts, fill=color)


def flash():
    for r, w, bits in ((14, 5, 0), (34, 8, 0), (24, 4, 26), (8, 2, 36)):
        im = Image.new("RGBA", (128, 128)); d = ImageDraw.Draw(im)
        star(d, r, w, COAT[1] + (255,)); star(d, r * .75, w * .8, GLASS[1] + (255,)); star(d, r * .45, w * .7, GLASS[0] + (255,))
        for i in range(8 if bits else 0):
            x, y = pol((64, 64), i * 45 + 22, bits)
            d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=(GLASS[0] if i % 2 else COAT[0]) + (255,))
        yield im


def slam():
    """Mirror impact: shards burst downward and out."""
    for k, core, size in ((10, 15, 7), (20, 11, 6), (30, 0, 5), (39, 0, 3), (46, 0, 1)):
        im = Image.new("RGBA", (128, 128)); d = ImageDraw.Draw(im)
        if core:
            d.ellipse((64 - core * 2, 64 - core * .6, 64 + core * 2, 64 + core * .6), fill=COPPER[0] + (255,))
            d.ellipse((64 - core * 1.4, 64 - core * .4, 64 + core * 1.4, 64 + core * .4), fill=GLASS[0] + (255,))
        for i in range(11):
            ang = -10 + i * 20
            c = pol((64, 64), ang, k * (1 if i % 2 else .72))
            tri = [pol(c, ang, size * 1.8), pol(c, ang + 120, size * .6), pol(c, ang - 120, size * .6)]
            d.polygon(tri, fill=(GLASS[1], GLASS[0], COPPER[0])[i % 3] + (255,))
        yield im


def main(out):
    import json
    pins = {}
    for name, poses in (("reference", REFERENCE), ("idle", IDLE), ("chase", CHASE)):
        folder = out / name
        folder.mkdir(parents=True, exist_ok=True)
        pins[name] = []
        for i, kw in enumerate(poses, 1):
            image, at = place(kw)
            image.save(folder / f"{i:02}.png")
            pins[name].append(at)
    for name, frames in (("glint_flash", flash()), ("mirror_slam", slam())):
        (out / name).mkdir(parents=True, exist_ok=True)
        for i, im in enumerate(frames, 1):
            im.save(out / name / f"{i:02}.png")
    (out / "pins.json").write_text(json.dumps(pins))


if __name__ == "__main__":
    main(Path(sys.argv[1]))
