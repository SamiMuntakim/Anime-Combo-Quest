"""Pixel-art character rig.

Characters are drawn from vector parts posed by a small skeleton, then sampled
to a low-res grid part by part. Each part gets a crisp 1px dark outline and
hard-edged cel shading, so the output is clean pixel art (no anti-aliasing).

Coordinates: a 96-unit cell, x right, y down, feet on y = FEET. Facing right.
"""
import math
import numpy as np
from PIL import Image, ImageDraw

UNITS = 96
FEET = 88
SS = 6  # supersampling per output pixel


def rot(p, deg, o=(0, 0)):
    a = math.radians(deg)
    x, y = p[0] - o[0], p[1] - o[1]
    return (o[0] + x * math.cos(a) - y * math.sin(a), o[1] + x * math.sin(a) + y * math.cos(a))


def smooth(pts, n=6):
    """Closed Catmull-Rom curve through pts."""
    out, m = [], len(pts)
    for i in range(m):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % m], pts[(i + 2) % m]
        for k in range(n):
            t = k / n
            out.append(tuple(
                0.5 * (2 * p1[j] + (p2[j] - p0[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t * t
                       + (3 * p1[j] - p0[j] - 3 * p2[j] + p3[j]) * t ** 3) for j in (0, 1)))
    return out


def limb(a, b, ra, rb, n=8):
    """Tapered capsule from a to b."""
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    pts = []
    for k in range(n + 1):
        t = ang + math.pi / 2 + math.pi * k / n
        pts.append((a[0] + ra * math.cos(t), a[1] + ra * math.sin(t)))
    for k in range(n + 1):
        t = ang - math.pi / 2 + math.pi * k / n
        pts.append((b[0] + rb * math.cos(t), b[1] + rb * math.sin(t)))
    return pts


class Canvas:
    def __init__(self, cell):
        self.cell = cell
        self.k = cell / UNITS
        self.rgb = np.zeros((cell, cell, 3), np.uint8)
        self.a = np.zeros((cell, cell), bool)

    def mask(self, polys, threshold=0.5):
        if polys and isinstance(polys[0][0], (int, float)):
            polys = [polys]
        size = self.cell * SS
        img = Image.new('L', (size, size), 0)
        d = ImageDraw.Draw(img)
        for poly in polys:
            d.polygon([(x * self.k * SS, y * self.k * SS) for x, y in poly], fill=255)
        arr = np.asarray(img, np.float32).reshape(self.cell, SS, self.cell, SS).mean((1, 3)) / 255
        return arr >= threshold

    def paint(self, m, color):
        self.rgb[m] = color
        self.a |= m

    def part(self, polys, color, shades=(), outline=None):
        """Base shape + outline, then shade shapes clipped to it."""
        m = self.mask(polys)
        if outline is not None:
            e = np.zeros_like(m)
            e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]
            self.paint(e & ~m, outline)
        self.paint(m, color)
        for polys2, c, *thr in shades:
            self.paint(self.mask(polys2, thr[0] if thr else 0.5) & m, c)
        return m

    def image(self):
        return Image.fromarray(np.dstack([self.rgb, self.a.astype(np.uint8) * 255]), 'RGBA')
