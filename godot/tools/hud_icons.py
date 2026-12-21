"""Hotbar art: painted action icons (20x20), the slot frame (24x24) and the ornate backplate.
Each icon is painted large (x8) with gradients, rim light and glow, then brought down to pixel size
with a box filter and a hardened alpha, so it reads as crisp pixel art with painted shading.
Writes assets/ui/hotbar/*.png
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 8
OUT = "assets/ui/hotbar"
os.makedirs(OUT, exist_ok=True)


class Pic:
    def __init__(self, w, h):
        self.w, self.h = w * S, h * S
        self.ow, self.oh = w, h
        self.c = np.zeros((self.h, self.w, 4), np.float32)

    def mask_poly(self, pts):
        im = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(im).polygon([(x * S, y * S) for x, y in pts], fill=255)
        return np.array(im, np.float32) / 255.0

    def mask_ell(self, cx, cy, rx, ry):
        im = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(im).ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=255)
        return np.array(im, np.float32) / 255.0

    def mask_line(self, pts, width):
        im = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(im).line([(x * S, y * S) for x, y in pts], fill=255, width=int(width * S), joint="curve")
        return np.array(im, np.float32) / 255.0

    def mask_arc(self, cx, cy, r, a0, a1, width):
        im = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(im).arc([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], a0, a1, fill=255, width=int(width * S))
        return np.array(im, np.float32) / 255.0

    def grad(self, c0, c1, ang):
        """Linear gradient across the whole canvas, angle in degrees (0 = left->right)."""
        yy, xx = np.mgrid[0:self.h, 0:self.w].astype(np.float32)
        d = (xx * math.cos(math.radians(ang)) + yy * math.sin(math.radians(ang)))
        d = (d - d.min()) / (d.max() - d.min())
        return np.array(c0, np.float32)[None, None] * (1 - d[..., None]) + np.array(c1, np.float32)[None, None] * d[..., None]

    def fill(self, m, col, light=0.35, ang=225):
        """Fill mask with a colour (or HxWx3 array) and volume: light from the upper left."""
        col = np.array(col, np.float32)
        if col.ndim == 1:
            col = np.broadcast_to(col, (self.h, self.w, 3))
        # rim light: where the mask is present but not when shifted toward the light
        sh = int(1.2 * S)
        m_dn = np.zeros_like(m); m_dn[sh:, sh:] = m[:-sh, :-sh]
        m_up = np.zeros_like(m); m_up[:-sh, :-sh] = m[sh:, sh:]
        rim = np.clip(m - m_dn, 0, 1)
        shade = np.clip(m - m_up, 0, 1)
        c = col * (1 + light * rim[..., None]) * (1 - 0.45 * shade[..., None])
        a = m[..., None]
        self.c[..., :3] = self.c[..., :3] * (1 - a) + np.clip(c, 0, 255) * a
        self.c[..., 3] = np.maximum(self.c[..., 3], m * 255)

    def glow(self, m, col, rad, strength=1.0):
        g = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(rad * S))
        g = np.array(g, np.float32) / 255.0 * strength
        g = np.clip(g, 0, 1)
        col = np.array(col, np.float32)
        a = g * (1 - self.c[..., 3] / 255.0)
        self.c[..., :3] = self.c[..., :3] + col * g[..., None] * (self.c[..., 3:4] / 255.0) * 0.0
        # glow goes under: blend where empty
        self.c[..., :3] = self.c[..., :3] * (1 - a[..., None]) + col * a[..., None]
        self.c[..., 3] = np.maximum(self.c[..., 3], a * 255 * 0.85)

    def save(self, name, outline=(12, 8, 8), hard=0.45):
        im = Image.fromarray(np.clip(self.c, 0, 255).astype(np.uint8), "RGBA")
        # premultiplied box downsample
        arr = np.array(im, np.float32)
        arr[..., :3] *= arr[..., 3:4] / 255.0
        small = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").resize((self.ow, self.oh), Image.BOX)
        s = np.array(small, np.float32)
        a = s[..., 3:4] / 255.0
        s[..., :3] = np.where(a > 0, s[..., :3] / np.maximum(a, 1e-3), 0)
        # solid parts become opaque, glow stays soft
        solid = np.array(Image.fromarray(np.clip(self.c[..., 3], 0, 255).astype(np.uint8)).resize((self.ow, self.oh), Image.BOX), np.float32)
        s[..., 3] = np.where(solid > 255 * hard, 255, s[..., 3] * 0.9)
        if outline:
            op = s[..., 3] >= 255
            ring = np.zeros_like(op)
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ring |= np.roll(np.roll(op, dy, 0), dx, 1)
            ring &= ~op
            s[ring, :3] = outline
            s[ring, 3] = np.maximum(s[ring, 3], 230)
        Image.fromarray(np.clip(s, 0, 255).astype(np.uint8), "RGBA").save(f"{OUT}/{name}.png")


STEEL0, STEEL1 = (240, 244, 248), (120, 128, 140)
GOLD0, GOLD1 = (255, 226, 140), (150, 100, 40)
LEATHER = (92, 56, 36)


def blade_icon(name, tip, hilt, width, guard=5.0, slash=True, gem=(200, 30, 40)):
    p = Pic(20, 20)
    dx, dy = tip[0] - hilt[0], tip[1] - hilt[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    nx, ny = -uy, ux
    base = (hilt[0] + ux * 2.2, hilt[1] + uy * 2.2)
    blade = [(base[0] + nx * width, base[1] + ny * width), (tip[0] - ux * width * 1.6 + nx * width * 0.8, tip[1] - uy * width * 1.6 + ny * width * 0.8), tip,
             (tip[0] - ux * width * 1.6 - nx * width * 0.8, tip[1] - uy * width * 1.6 - ny * width * 0.8), (base[0] - nx * width, base[1] - ny * width)]
    p.fill(p.mask_poly(blade), p.grad(STEEL0, STEEL1, 45), 0.5)
    # fuller (the groove) and the edge glint
    p.fill(p.mask_line([(base[0] + ux, base[1] + uy), (tip[0] - ux * 3.5, tip[1] - uy * 3.5)], width * 0.45), (150, 160, 175), 0.1)
    p.fill(p.mask_line([(base[0] + nx * width * 0.8, base[1] + ny * width * 0.8), (tip[0] - ux * 2 + nx * 0.4, tip[1] - uy * 2 + ny * 0.4)], 0.5), (255, 255, 255), 0)
    # crossguard
    g0 = (base[0] + nx * guard, base[1] + ny * guard)
    g1 = (base[0] - nx * guard, base[1] - ny * guard)
    p.fill(p.mask_line([g0, g1], 1.9), p.grad(GOLD0, GOLD1, 60), 0.6)
    # grip and pommel
    p.fill(p.mask_line([base, (hilt[0] - ux * 0.5, hilt[1] - uy * 0.5)], 1.7), LEATHER, 0.3)
    for k in (0.6, 1.4):
        q = (base[0] - ux * k * 1.2, base[1] - uy * k * 1.2)
        p.fill(p.mask_line([(q[0] + nx * 0.9, q[1] + ny * 0.9), (q[0] - nx * 0.9, q[1] - ny * 0.9)], 0.45), (60, 34, 22), 0)
    pm = (hilt[0] - ux * 1.0, hilt[1] - uy * 1.0)
    p.fill(p.mask_ell(pm[0], pm[1], 1.6, 1.6), p.grad(GOLD0, GOLD1, 45), 0.6)
    p.fill(p.mask_ell(pm[0], pm[1], 0.8, 0.8), gem, 0.8)
    return p


blade_icon("w_sword", (17.2, 2.8), (4.2, 15.8), 1.25).save("w_sword")
blade_icon("w_greatsword", (17.6, 2.2), (3.6, 16.6), 1.85, 6.2).save("w_greatsword")
blade_icon("w_dagger", (15.0, 5.0), (5.4, 14.6), 1.25, 3.6, gem=(60, 150, 220)).save("w_dagger")


def axe():
    p = Pic(20, 20)
    p.fill(p.mask_line([(4, 17), (15, 3.5)], 1.9), p.grad((170, 120, 70), (80, 50, 30), 45), 0.4)
    head = [(11.5, 2.2), (17.8, 0.8), (19.2, 6.5), (18.2, 11.5), (14.2, 8.6), (12.6, 6.0)]
    p.fill(p.mask_poly(head), p.grad(STEEL0, (100, 106, 118), 30), 0.5)
    p.fill(p.mask_line([(17.9, 1.2), (19.0, 6.5), (18.0, 11.0)], 0.55), (255, 255, 255), 0)
    p.fill(p.mask_line([(12.4, 5.8), (15.0, 3.0)], 1.0), p.grad(GOLD0, GOLD1, 60), 0.5)
    for k in (7, 9.5):
        p.fill(p.mask_line([(k - 1.6 + 0.3, 17 - (k - 4) * 1.27 - 1), (k + 0.6, 17 - (k - 4) * 1.27 + 0.6)], 0.5), (50, 30, 20), 0)
    p.save("w_axe")


axe()


def spear():
    p = Pic(20, 20)
    p.fill(p.mask_line([(2.2, 18.5), (13.8, 6.2)], 1.3), p.grad((180, 130, 80), (90, 60, 34), 45), 0.4)
    blade = [(12.6, 7.6), (14.6, 3.6), (18.6, 1.2), (16.4, 5.4), (14.4, 8.8)]
    p.glow(p.mask_poly(blade), (180, 220, 255), 0.7, 0.6)
    p.fill(p.mask_poly(blade), p.grad(STEEL0, STEEL1, 45), 0.6)
    p.fill(p.mask_line([(13.6, 7.4), (17.8, 2.2)], 0.45), (255, 255, 255), 0)
    p.fill(p.mask_ell(13.2, 8.2, 1.3, 1.3), p.grad(GOLD0, GOLD1, 45), 0.5)
    tas = [(12.2, 8.8), (10.6, 12.8), (12.0, 12.0), (12.6, 13.6), (13.2, 10.0)]
    p.fill(p.mask_poly(tas), (190, 30, 34), 0.5)
    p.save("w_spear")


spear()


def bow():
    p = Pic(20, 20)
    limb = p.mask_arc(1.0, 10.0, 10.6, -58, 58, 1.7)
    p.fill(limb, p.grad((200, 140, 80), (100, 60, 30), 0), 0.5)
    p.fill(p.mask_ell(11.6, 10.0, 1.2, 1.8), (60, 36, 24), 0.2)
    p.fill(p.mask_line([(6.6, 1.2), (6.6, 18.8)], 0.4), (235, 228, 210), 0)
    # nocked arrow
    p.fill(p.mask_line([(3.0, 10.0), (17.0, 10.0)], 0.7), (190, 150, 100), 0.2)
    p.fill(p.mask_poly([(16.4, 8.6), (19.4, 10.0), (16.4, 11.4)]), p.grad(STEEL0, STEEL1, 0), 0.6)
    p.fill(p.mask_poly([(2.4, 8.4), (5.0, 9.6), (5.0, 10.4), (2.4, 11.6), (3.4, 10.0)]), (180, 40, 40), 0.4)
    p.save("w_bow")


bow()


def dash(name, live=True):
    p = Pic(20, 20)
    c0 = (170, 230, 255) if live else (90, 110, 130)
    c1 = (60, 120, 220) if live else (50, 60, 80)
    for i, x in enumerate((4.0, 8.6, 13.2)):
        ch = [(x, 3.4), (x + 4.2, 10), (x, 16.6), (x - 2.0, 16.6), (x + 2.2, 10), (x - 2.0, 3.4)]
        m = p.mask_poly(ch)
        if live:
            p.glow(m, (90, 170, 255), 1.0, 0.5 + 0.2 * i)
        k = 0.55 + 0.22 * i
        p.fill(m, p.grad(tuple(min(255, v * (0.7 + 0.4 * k)) for v in c0), c1, 0), 0.6)
    # wind streaks
    for y, x0, x1 in ((6.0, 0.6, 3.2), (10.0, 0.2, 4.4), (14.0, 0.6, 3.2)):
        p.fill(p.mask_line([(x0, y), (x1, y)], 0.55), (220, 240, 255) if live else (90, 100, 120), 0)
    p.save(name, (6, 10, 22))


dash("dash")
dash("dash_cd", False)


def art(name, hot):
    """Weapon art: a blade wreathed in fury-fire."""
    p = Pic(20, 20)
    outer = [(10, 0.6), (13.6, 5.0), (15.6, 9.0), (15.2, 13.6), (12.4, 17.8), (10, 19.0), (7.6, 17.8), (4.8, 13.6), (4.4, 9.0), (6.0, 5.6), (7.6, 8.2), (8.2, 4.0)]
    inner = [(10, 5.0), (12.4, 9.0), (12.6, 13.0), (10, 16.6), (7.4, 13.0), (7.6, 9.6), (8.8, 10.6)]
    core = [(10, 9.4), (11.2, 12.4), (10, 15.0), (8.8, 12.4)]
    if hot:
        p.glow(p.mask_poly(outer), (255, 80, 20), 1.6, 0.9)
        cols = (((255, 170, 60), (200, 30, 10)), ((255, 230, 120), (255, 110, 20)), (255, 255, 230))
    else:
        cols = (((120, 50, 40), (60, 22, 20)), ((150, 74, 50), (90, 36, 26)), (190, 120, 90))
    p.fill(p.mask_poly(outer), p.grad(cols[0][0], cols[0][1], 90), 0.5)
    p.fill(p.mask_poly(inner), p.grad(cols[1][0], cols[1][1], 90), 0.3)
    p.fill(p.mask_poly(core), cols[2], 0.0)
    # the blade standing in the flame
    p.fill(p.mask_poly([(9.3, 2.6), (10.7, 2.6), (10.7, 13.0), (10.0, 14.2), (9.3, 13.0)]), p.grad(STEEL0, STEEL1, 0) if hot else p.grad((150, 150, 160), (80, 80, 90), 0), 0.5)
    p.fill(p.mask_line([(7.2, 14.2), (12.8, 14.2)], 1.2), p.grad(GOLD0, GOLD1, 0), 0.5)
    p.fill(p.mask_line([(10, 14.6), (10, 17.6)], 1.1), LEATHER, 0.3)
    p.save(name, (20, 6, 6))


art("art", False)
art("art_hot", True)


def estus(name, full):
    p = Pic(20, 20)
    body = p.mask_ell(10, 12.2, 6.2, 6.0)
    neck = p.mask_poly([(8.4, 3.6), (11.6, 3.6), (11.6, 7.4), (8.4, 7.4)])
    if full:
        p.glow(body, (255, 160, 40), 1.6, 0.8)
    glass = p.grad((90, 70, 60), (30, 22, 20), 60)
    p.fill(np.clip(body + neck, 0, 1), glass, 0.3)
    if full:
        liq = p.mask_ell(10, 12.6, 5.2, 5.0) * (np.mgrid[0:p.h, 0:p.w][0] > 9.2 * S)
        p.fill(liq, p.grad((255, 236, 150), (220, 90, 10), 90), 0.4)
        p.fill(p.mask_ell(10, 13.4, 2.6, 2.2), (255, 250, 210), 0.0)
    # glass highlight and cork
    p.fill(p.mask_line([(6.4, 10.4), (7.4, 8.4)], 0.9), (255, 255, 255), 0)
    p.fill(p.mask_poly([(8.0, 1.2), (12.0, 1.2), (11.6, 4.0), (8.4, 4.0)]), p.grad((210, 170, 110), (120, 84, 48), 90), 0.4)
    p.fill(p.mask_line([(7.8, 6.2), (12.2, 6.2)], 0.8), p.grad(GOLD0, GOLD1, 0), 0.4)
    p.save(name, (16, 8, 4))


estus("estus", True)
estus("estus_empty", False)


def bag():
    p = Pic(20, 20)
    body = p.mask_poly([(3.4, 7.0), (16.6, 7.0), (17.6, 17.4), (2.4, 17.4)])
    p.fill(body, p.grad((170, 112, 66), (80, 46, 26), 60), 0.4)
    # strap
    p.fill(p.mask_arc(10, 7.8, 5.4, 190, 350, 1.0), (110, 70, 40), 0.3)
    flap = p.mask_poly([(3.0, 6.6), (17.0, 6.6), (16.2, 11.4), (10, 12.8), (3.8, 11.4)])
    p.fill(flap, p.grad((196, 136, 84), (110, 66, 36), 70), 0.5)
    # stitches
    for x in np.arange(4.6, 15.8, 1.6):
        p.fill(p.mask_line([(x, 7.6), (x + 0.6, 7.6)], 0.35), (240, 210, 160), 0)
    # buckle
    p.fill(p.mask_poly([(8.6, 10.8), (11.4, 10.8), (11.4, 13.8), (8.6, 13.8)]), p.grad(GOLD0, GOLD1, 45), 0.6)
    p.fill(p.mask_poly([(9.4, 11.6), (10.6, 11.6), (10.6, 13.0), (9.4, 13.0)]), (60, 34, 18), 0)
    p.save("bag")


bag()


# ------------------------------------------------------------------ frames
def slot(name, hot=False):
    w = h = 24
    c = np.zeros((h, w, 4), np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    # inner well: dark with a soft vignette and a hint of warm light from above
    d = np.hypot((xx - 11.5) / 11.0, (yy - 10.0) / 12.0)
    inner = np.array([34, 24, 26], np.float32) * (1.15 - 0.55 * np.clip(d, 0, 1))[..., None]
    if hot:
        inner += np.array([60, 10, 6], np.float32) * np.clip(1 - d, 0, 1)[..., None]
    c[..., :3] = inner
    c[..., 3] = 245
    # bevel: iron outer ring, gold inner hairline
    edge = (xx == 0) | (yy == 0) | (xx == w - 1) | (yy == h - 1)
    c[edge] = [10, 7, 8, 255]
    ring1 = ((xx == 1) | (yy == 1) | (xx == w - 2) | (yy == h - 2)) & ~edge
    c[ring1] = [74, 64, 62, 255]
    c[ring1 & ((xx == w - 2) | (yy == h - 2))] = [40, 34, 34, 255]       # darker bottom/right
    ring2 = ((xx == 2) | (yy == 2) | (xx == w - 3) | (yy == h - 3)) & ~edge & ~ring1
    gold = np.array([200, 158, 80] if not hot else [220, 70, 50], np.float32)
    c[ring2, :3] = gold * 0.62
    c[ring2 & ((xx == 2) | (yy == 2)), :3] = gold
    c[ring2, 3] = 255
    # corner studs
    for (cx, cy) in ((2, 2), (w - 3, 2)):
        c[cy, cx] = [255, 230, 160, 255] if not hot else [255, 140, 110, 255]
    # top inner glass sheen
    c[3, 3:w - 3, :3] = np.minimum(255, c[3, 3:w - 3, :3] + 22)
    Image.fromarray(c.astype(np.uint8)).save(f"{OUT}/{name}.png")


slot("slot")
slot("slot_hot", True)


def plate(w=178, h=34):
    """The bar the slots sit in: forged iron with a gold rail and a horned crest in the middle."""
    c = np.zeros((h, w, 4), np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    body = (yy >= 6) & (yy <= h - 2) & (xx >= 3) & (xx <= w - 4)
    # chamfered ends
    body &= ~((xx < 3 + (h - 2 - yy) * 0.0) & False)
    rng = np.random.default_rng(3)
    n = rng.random((h, w)).astype(np.float32)
    base = np.array([28, 20, 22], np.float32)
    shade = (1.0 + 0.25 * (1 - (yy - 6) / (h - 8)))
    c[body, :3] = (base * shade[body][..., None]) * (0.92 + 0.16 * n[body][..., None])
    c[body, 3] = 232
    for y, col in ((6, (12, 8, 8)), (7, (200, 158, 80)), (8, (110, 80, 40)), (h - 2, (12, 8, 8)), (h - 3, (130, 96, 48))):
        m = body & (yy == y)
        c[m, :3] = col
        c[m, 3] = 255
    for x in (3, 4, w - 5, w - 4):
        m = body & (xx == x)
        c[m, :3] = (12, 8, 8) if x in (3, w - 4) else (150, 112, 56)
        c[m, 3] = 255
    # end caps: little spikes
    for x0, s in ((3, -1), (w - 4, 1)):
        for k in range(4):
            for yv in range(12 + k, h - 6 - k):
                xv = int(x0 + s * (k + 1))
                if 0 <= xv < w:
                    c[yv, xv] = [150, 112, 56, 255] if k < 3 else [12, 8, 8, 255]
    # crest above the middle: a gold diamond with a blood-red gem and swept wings
    cx = w / 2
    crest = Image.new("L", (w * 4, h * 4), 0)
    d = ImageDraw.Draw(crest)
    d.polygon([((cx) * 4, 0), ((cx + 5) * 4, 5 * 4), ((cx) * 4, 10 * 4), ((cx - 5) * 4, 5 * 4)], fill=255)
    for sgn in (-1, 1):
        d.polygon([((cx + sgn * 4) * 4, 3 * 4), ((cx + sgn * 16) * 4, 4 * 4), ((cx + sgn * 20) * 4, 7 * 4), ((cx + sgn * 12) * 4, 6 * 4), ((cx + sgn * 4) * 4, 7.5 * 4)], fill=255)
    m = np.array(crest.resize((w, h), Image.BOX), np.float32) / 255.0 > 0.45
    c[m, :3] = np.array([220, 174, 90], np.float32) * (0.55 + 0.55 * (1 - yy[m] / 10.0))[..., None]
    c[m, 3] = 255
    gem = np.array(Image.new("L", (1, 1)))
    for (gx, gy, col) in ((int(cx) - 1, 4, (255, 90, 90)), (int(cx), 4, (200, 30, 36)), (int(cx) - 1, 5, (170, 20, 28)), (int(cx), 5, (120, 10, 16))):
        c[gy, gx] = [*col, 255]
    # outline the crest
    op = c[..., 3] >= 255
    ring = np.zeros_like(op)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= np.roll(np.roll(op, dy, 0), dx, 1)
    ring &= ~op & (yy < 11)
    c[ring] = [12, 8, 8, 255]
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(f"{OUT}/plate.png")


plate()
print("hotbar art written")


# ------------------------------------------------------------------ quick-slot consumables
def herb():
    p = Pic(20, 20)
    p.fill(p.mask_line([(10, 18.6), (10, 6.0)], 0.9), (90, 120, 60), 0.3)
    for (x0, y0, x1, y1, ww) in ((10, 14.5, 4.2, 9.4, 2.4), (10, 12.0, 16.0, 7.6, 2.4), (10, 9.0, 5.6, 4.0, 2.0), (10, 7.0, 14.2, 2.6, 2.0), (10, 6.4, 10.2, 1.4, 1.6)):
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy)
        nx, ny = -dy / L * ww, dx / L * ww
        leaf = [(x0, y0), (mx + nx, my + ny), (x1, y1), (mx - nx, my - ny)]
        p.fill(p.mask_poly(leaf), p.grad((170, 210, 120), (60, 110, 50), 45), 0.5)
        p.fill(p.mask_line([(x0, y0), (x1, y1)], 0.35), (210, 235, 170), 0)
    p.fill(p.mask_line([(7.0, 17.4), (13.0, 17.4)], 1.0), (140, 100, 60), 0.3)
    p.save("i_herb")


def bread():
    p = Pic(20, 20)
    p.fill(p.mask_ell(10, 11.5, 8.2, 5.6), p.grad((210, 150, 80), (110, 60, 26), 70), 0.5)
    for x in (6.4, 10, 13.6):
        p.fill(p.mask_line([(x - 1.2, 8.6), (x + 1.4, 12.2)], 0.7), (240, 210, 150), 0)
    p.save("i_bread")


def ember():
    p = Pic(20, 20)
    m = p.mask_poly([(10, 2.6), (15.6, 8.6), (14.2, 16.0), (10, 17.6), (5.8, 16.0), (4.4, 8.6)])
    p.glow(m, (255, 90, 20), 1.6, 0.9)
    p.fill(m, p.grad((90, 40, 30), (30, 14, 12), 60), 0.5)
    for pts in ([(10, 4.6), (11.4, 9.0), (9.0, 12.0), (11.0, 15.4)], [(6.4, 9.0), (8.8, 11.0), (7.4, 14.6)], [(13.6, 8.8), (12.2, 12.4), (13.2, 15.0)]):
        p.fill(p.mask_line(pts, 0.8), (255, 170, 60), 0)
    p.save("i_ember")


def stoneskin():
    p = Pic(20, 20)
    body = p.mask_poly([(6.0, 7.0), (14.0, 7.0), (15.6, 17.0), (4.4, 17.0)])
    p.fill(body, p.grad((120, 120, 128), (50, 50, 58), 60), 0.4)
    p.fill(p.mask_poly([(6.4, 10.0), (13.6, 10.0), (14.8, 16.4), (5.2, 16.4)]), p.grad((170, 170, 160), (90, 90, 86), 90), 0.4)
    p.fill(p.mask_poly([(8.0, 2.0), (12.0, 2.0), (12.0, 7.0), (8.0, 7.0)]), p.grad((160, 120, 80), (100, 70, 40), 90), 0.4)
    p.fill(p.mask_line([(6.8, 11.0), (7.4, 15.6)], 0.8), (240, 240, 240), 0)
    p.save("i_stoneskin")


def soul():
    p = Pic(20, 20)
    m = p.mask_poly([(10, 1.6), (14.4, 7.4), (14.8, 12.6), (10, 18.0), (5.2, 12.6), (5.6, 7.4)])
    p.glow(m, (150, 210, 255), 1.6, 0.9)
    p.fill(m, p.grad((230, 246, 255), (90, 150, 220), 90), 0.5)
    p.fill(p.mask_ell(10, 11.8, 2.6, 3.0), (255, 255, 255), 0)
    p.save("i_soul_s")


herb(); bread(); ember(); stoneskin(); soul()
print("item icons written")
