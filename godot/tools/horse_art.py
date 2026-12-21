"""Shadowmane, Kael's warhorse: coal-black coat, crimson mane and tail, ember eyes, a blood-red saddle
cloth with gold trim. Drawn at the 8-bit hero's texel size (1 texel = 2x2 world pixels) in three views:
side (facing right, flipped for left), front (facing down: body layer + head layer that goes over the
rider) and back (facing up). Frame 0 stands; frames 1-4 are a gallop.
Writes assets/hero/horse_e.png, horse_s_body.png, horse_s_head.png, horse_n.png (frames side by side)
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw

OUT = "assets/hero"
os.makedirs(OUT, exist_ok=True)
COAT = (40, 34, 46)
COAT_HI = (78, 70, 92)
COAT_SH = (22, 18, 26)
FAR = (26, 22, 30)
OUTL = (8, 6, 10)
MANE = (138, 22, 30)
MANE_HI = (204, 52, 44)
HOOF = (92, 84, 76)
EYE = (255, 70, 40)
CLOTH = (110, 18, 24)
CLOTH_HI = (160, 34, 34)
GOLD = (214, 168, 82)
LEATHER = (70, 44, 28)


class C:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def poly(self, pts, c):
        self.d.polygon([(round(x), round(y)) for x, y in pts], fill=c + (255,))

    def ell(self, x0, y0, x1, y1, c):
        self.d.ellipse([round(x0), round(y0), round(x1), round(y1)], fill=c + (255,))

    def line(self, pts, c, w=1):
        self.d.line([(round(x), round(y)) for x, y in pts], fill=c + (255,), width=w)

    def px(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.im.putpixel((int(x), int(y)), c + (255,))

    def shade(self, top_band=2):
        """Light from above: the top rows of every coat area lighter, the bottom rows darker."""
        a = np.array(self.im)
        coat = (a[..., 0] == COAT[0]) & (a[..., 1] == COAT[1]) & (a[..., 2] == COAT[2]) & (a[..., 3] > 0)
        solid = a[..., 3] > 0
        up = np.zeros_like(solid); up[1:] = solid[:-1]
        up2 = np.zeros_like(solid); up2[2:] = solid[:-2]
        dn = np.zeros_like(solid); dn[:-1] = solid[1:]
        hi = coat & (~up | (~up2 & (top_band > 1)))
        sh = coat & ~dn
        a[hi, :3] = COAT_HI
        a[sh, :3] = COAT_SH
        self.im = Image.fromarray(a)
        self.d = ImageDraw.Draw(self.im)

    def outline(self):
        a = np.array(self.im)
        s = a[..., 3] > 0
        ring = np.zeros_like(s)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ring |= np.roll(np.roll(s, dy, 0), dx, 1)
        ring &= ~s
        a[ring] = OUTL + (255,)
        self.im = Image.fromarray(a)
        self.d = ImageDraw.Draw(self.im)


def leg(c, hip, a1, a2, l1, l2, col, hoof=True):
    """Upper leg from the hip at angle a1 (radians, 0 = straight down), lower leg bent by a2."""
    kx, ky = hip[0] + math.sin(a1) * l1, hip[1] + math.cos(a1) * l1
    fx, fy = kx + math.sin(a1 + a2) * l2, ky + math.cos(a1 + a2) * l2
    c.line([hip, (kx, ky)], col, 2)
    c.line([(kx, ky), (fx, fy)], col, 1)
    c.line([(kx + 0.6, ky), (fx + 0.6, fy)], col, 1)
    if hoof:
        c.px(round(fx), round(fy), HOOF)
        c.px(round(fx) + 1, round(fy), HOOF)


# gallop cycle: (front near, front far, hind near, hind far) -> (hip angle, knee bend)
GAIT = [
    [(0.0, 0.0), (0.0, 0.0), (0.0, 0.0), (0.0, 0.0)],
    [(0.7, -0.9), (0.45, -0.6), (-0.55, 0.6), (-0.35, 0.3)],
    [(0.25, -1.4), (0.6, -1.0), (0.0, 0.5), (-0.5, 0.4)],
    [(-0.45, 0.0), (-0.2, -0.3), (0.6, -0.2), (0.35, 0.0)],
    [(-0.2, -0.5), (-0.5, 0.0), (0.35, 0.6), (0.65, -0.1)],
]
BOB = [0, -1, -2, 0, 1]


def side(f):
    c = C(32, 26)
    g = GAIT[f]
    by = BOB[f] + 2
    # far legs first (behind the body)
    leg(c, (21, 14 + by), g[1][0], g[1][1], 4, 5, FAR)
    leg(c, (9, 14 + by), g[3][0], g[3][1], 4, 5, FAR)
    # tail streaming back
    sw = [0, 1, 2, 1, 0][f]
    c.poly([(7, 9 + by), (4, 9 + by + sw * 0.3), (1, 12 + by + sw), (2, 16 + by + sw), (4, 14 + by), (6, 11 + by)], MANE)
    c.line([(5, 10 + by), (2, 13 + by + sw)], MANE_HI)
    # body, chest, neck, head
    c.ell(6, 8 + by, 23, 15 + by, COAT)
    c.poly([(19, 10 + by), (22, 6 + by), (24, 2 + by), (27, 3 + by), (25, 8 + by), (23, 12 + by)], COAT)
    c.poly([(23, 2 + by), (25, 0 + by), (28, 3 + by), (30, 6 + by), (29, 7 + by), (26, 6 + by), (24, 5 + by)], COAT)
    c.poly([(24, 1 + by), (24, -1 + by), (26, 1 + by)], COAT)
    # near legs
    leg(c, (20, 14 + by), g[0][0], g[0][1], 4, 5, COAT)
    leg(c, (10, 14 + by), g[2][0], g[2][1], 4, 5, COAT)
    c.shade()
    # mane along the neck
    c.poly([(19, 8 + by), (22, 4 + by), (24, 1 + by), (25, 2 + by), (22, 7 + by), (20, 10 + by)], MANE)
    c.line([(21, 6 + by), (24, 2 + by)], MANE_HI)
    c.px(18, 9 + by, MANE)
    # saddle cloth and saddle
    c.poly([(12, 8 + by), (18, 8 + by), (18, 13 + by), (12, 13 + by)], CLOTH)
    c.line([(12, 13 + by), (18, 13 + by)], GOLD)
    c.line([(12, 9 + by), (18, 9 + by)], CLOTH_HI)
    c.poly([(13, 7 + by), (17, 7 + by), (17, 9 + by), (13, 9 + by)], LEATHER)
    c.line([(15, 10 + by), (15, 15 + by)], LEATHER)
    c.px(15, 15 + by, GOLD)
    # bridle and the ember eye
    c.line([(25, 4 + by), (29, 6 + by)], LEATHER)
    c.line([(25, 4 + by), (21, 9 + by)], LEATHER)
    c.px(26, 3 + by, EYE)
    c.px(29, 5 + by, OUTL)
    c.outline()
    return c.im


def front(f):
    """Facing down (toward the camera). Returns (body, head): the head and neck go over the rider."""
    body = C(22, 28)
    by = BOB[f]
    lift = [(0, 0), (-2, 0), (0, -2), (-1, 0), (0, -1)][f]
    # hind legs, further back and to the sides
    body.line([(5, 14 + by), (5, 21 + by)], FAR, 2)
    body.line([(16, 14 + by), (16, 21 + by)], FAR, 2)
    body.ell(3, 8 + by, 18, 18 + by, COAT)          # barrel of the body seen end-on
    # front legs
    body.line([(8, 17 + by), (8, 25 + by + lift[0])], COAT, 2)
    body.line([(13, 17 + by), (13, 25 + by + lift[1])], COAT, 2)
    body.shade()
    for x, l in ((8, lift[0]), (13, lift[1])):
        body.px(x, 25 + by + l, HOOF); body.px(x + 1, 25 + by + l, HOOF)
    # saddle cloth hanging on both flanks
    body.poly([(3, 10 + by), (6, 9 + by), (6, 16 + by), (3, 15 + by)], CLOTH)
    body.poly([(15, 9 + by), (18, 10 + by), (18, 15 + by), (15, 16 + by)], CLOTH)
    body.line([(3, 15 + by), (6, 16 + by)], GOLD)
    body.line([(15, 16 + by), (18, 15 + by)], GOLD)
    body.outline()
    head = C(22, 28)
    # neck rising from the chest, the long head pointing at the camera
    head.poly([(8, 12 + by), (13, 12 + by), (13, 17 + by), (8, 17 + by)], COAT)
    head.poly([(8, 14 + by), (13, 14 + by), (12, 22 + by), (9, 22 + by)], COAT)
    head.poly([(7, 13 + by), (7, 11 + by), (8, 12 + by)], COAT)
    head.poly([(14, 13 + by), (14, 11 + by), (13, 12 + by)], COAT)
    head.shade(1)
    head.poly([(9, 12 + by), (12, 12 + by), (11, 15 + by), (10, 15 + by)], MANE)   # forelock
    head.px(9, 16 + by, EYE); head.px(12, 16 + by, EYE)
    head.line([(9, 21 + by), (12, 21 + by)], COAT_SH)
    head.line([(8, 18 + by), (13, 18 + by)], LEATHER)
    head.outline()
    return body.im, head.im


def back(f):
    c = C(22, 30)
    by = BOB[f] + 2
    lift = [(0, 0), (0, -2), (-2, 0), (0, -1), (-1, 0)][f]
    # ears and head peeking over the shoulders, far away
    c.poly([(9, 1 + by), (10, -1 + by), (11, 1 + by), (12, -1 + by), (13, 1 + by), (13, 5 + by), (9, 5 + by)], FAR)
    c.line([(6, 15 + by), (6, 23 + by + lift[0])], COAT, 2)
    c.line([(15, 15 + by), (15, 23 + by + lift[1])], COAT, 2)
    c.ell(3, 6 + by, 18, 18 + by, COAT)            # the rump
    c.shade()
    for x, l in ((6, lift[0]), (15, lift[1])):
        c.px(x, 23 + by + l, HOOF); c.px(x + 1, 23 + by + l, HOOF)
    sw = [0, 1, -1, 1, 0][f]
    c.poly([(9, 10 + by), (12, 10 + by), (12 + sw, 19 + by), (10 + sw, 21 + by), (9 + sw, 18 + by)], MANE)
    c.line([(11, 11 + by), (11 + sw, 18 + by)], MANE_HI)
    c.poly([(3, 9 + by), (6, 8 + by), (6, 14 + by), (3, 13 + by)], CLOTH)
    c.poly([(15, 8 + by), (18, 9 + by), (18, 13 + by), (15, 14 + by)], CLOTH)
    c.line([(3, 13 + by), (6, 14 + by)], GOLD)
    c.line([(15, 14 + by), (18, 13 + by)], GOLD)
    c.outline()
    return c.im


def sheet(frames, name):
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * w, 0))
    s = s.resize((s.width * 2, s.height * 2), Image.NEAREST)
    s.save(f"{OUT}/{name}.png")


sheet([side(f) for f in range(5)], "horse_e")
fr = [front(f) for f in range(5)]
sheet([a for a, b in fr], "horse_s_body")
sheet([b for a, b in fr], "horse_s_head")
sheet([back(f) for f in range(5)], "horse_n")
print("horse written")
