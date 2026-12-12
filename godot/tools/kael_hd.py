"""Kael, painted at 8x and brought down to 24x32 the same way the AI monsters were (lanczos -> small palette
-> 1px outline), so the hero shares their soft-shaded, high-detail pixel look.
Sheet layout matches hero_art.gd: 8 cols (walk0-3, wind, strike, hurt, breath) x 4 rows (front, side, back, roll).
Usage: python3 tools/kael_hd.py assets/hero"""
import math, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 8
W, H = 24, 32
OUT = sys.argv[1]


def C(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


CLOAK = C("24252e"); CLOAK_IN = C("14141a"); LEATHER = C("3a3438"); STEEL = C("9aa4b0"); SKIN = C("d8a684")
TROUS = C("26262e"); BOOT = C("1a1512"); GOLD = C("e0b848"); BELT = C("1c1818")


class Canvas:
    def __init__(self):
        self.rgb = np.zeros((H * S, W * S, 3))
        self.a = np.zeros((H * S, W * S))

    def part(self, draw_fn, col, light=0.45, top=0.12, spec=0.0):
        m = Image.new("L", (W * S, H * S), 0)
        d = ImageDraw.Draw(m)
        draw_fn(d)
        mk = np.asarray(m) > 0
        if not mk.any():
            return mk
        ys, xs = np.nonzero(mk)
        x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        yy, xx = np.mgrid[0:H * S, 0:W * S]
        nx = (xx - x0) / max(1, x1 - x0)
        ny = (yy - y0) / max(1, y1 - y0)
        k = 1.0 + light * (0.5 - nx) + top * (0.5 - ny)
        if spec:
            k += spec * np.exp(-((nx - 0.3) ** 2 + (ny - 0.3) ** 2) / 0.02)
        c = col[None, None, :] * k[..., None]
        self.rgb[mk] = c[mk]
        self.a[mk] = 1
        return mk

    def finish(self):
        img = np.zeros((H * S, W * S, 4), np.uint8)
        img[..., :3] = np.clip(self.rgb, 0, 255)
        img[..., 3] = self.a * 255
        im = Image.fromarray(img)
        pm = np.asarray(im).astype(float)
        pm[..., :3] *= pm[..., 3:] / 255
        sm = np.asarray(Image.fromarray(pm.astype(np.uint8)).resize((W, H), Image.LANCZOS)).astype(float)
        al = sm[..., 3]
        A = al > 110
        col = np.where(al[..., None] > 1, sm[..., :3] * 255 / np.maximum(al[..., None], 1), 0).clip(0, 255)
        col = np.asarray(Image.fromarray(col.astype(np.uint8)).filter(ImageFilter.UnsharpMask(1, 80, 2))).astype(float)
        out = np.zeros((H, W, 4), np.uint8)
        out[..., :3] = col.clip(0, 255)
        out[..., 3] = A * 255
        return out


def P(pts):
    return [(x * S, y * S) for x, y in pts]


def E(cx, cy, rx, ry):
    return [(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S]


def leg(c, hx, hy, ang, ln, bend=0.0, boot=True, w=2.3):
    """A leg from the hip, rotated by ang (radians, 0 = straight down); knee bend lifts the foot."""
    kx, ky = hx + math.sin(ang) * ln * 0.5, hy + math.cos(ang) * ln * 0.5
    fa = ang - bend
    fx, fy = kx + math.sin(fa) * ln * 0.5, ky + math.cos(fa) * ln * 0.5
    def seg(ax, ay, bx, by, wd):
        dx, dy = bx - ax, by - ay
        L = math.hypot(dx, dy) or 1
        px, py = -dy / L * wd / 2, dx / L * wd / 2
        return P([(ax + px, ay + py), (bx + px, by + py), (bx - px, by - py), (ax - px, ay - py)])
    c.part(lambda d: d.polygon(seg(hx, hy, kx, ky, w), fill=255), TROUS, 0.5)
    c.part(lambda d: d.polygon(seg(kx, ky, fx, fy, w * 0.92), fill=255), TROUS, 0.5)
    if boot:
        c.part(lambda d: d.polygon(seg(kx + (fx - kx) * 0.45, ky + (fy - ky) * 0.45, fx, fy + 0.6, w * 1.08), fill=255), BOOT, 0.4)
    return fx, fy


def frame(view, fi):
    c = Canvas()
    walk = fi < 4
    ph = fi * math.pi / 2
    bob = -1.0 if (walk and fi % 2 == 1) else (-0.5 if fi == 7 else 0.0)
    wind = fi == 4
    strike = fi == 5
    hurt = fi == 6
    lean = -0.8 if wind else (1.0 if strike else (-0.6 if hurt else 0.0))
    y0 = bob
    hip = 21.5 + y0
    if view == "front" or view == "back":
        sw = math.sin(ph) if walk else 0.0
        # legs: in front/back view a step reads as one foot lifting
        lift_l = max(0.0, sw) * 0.5
        lift_r = max(0.0, -sw) * 0.5
        leg(c, 10.2, hip, 0.05, 9.2 - y0, bend=lift_l * 1.2)
        leg(c, 13.8, hip, -0.05, 9.2 - y0, bend=-lift_r * 1.2)
        if view == "front":
            # cloak behind, open at the front
            c.part(lambda d: d.polygon(P([(6.2, 12 + y0), (17.8, 12 + y0), (19.4, 26.5 + y0 + sw * 0.4), (16, 27 + y0), (8, 27 + y0), (4.6, 26.5 + y0 - sw * 0.4)]), fill=255), CLOAK, 0.55, 0.2)
            c.part(lambda d: d.polygon(P([(8.4, 13 + y0), (15.6, 13 + y0), (15.2, 22.5 + y0), (8.8, 22.5 + y0)]), fill=255), LEATHER, 0.5, 0.15)
            c.part(lambda d: d.rectangle([8.6 * S, (20.2 + y0) * S, 15.4 * S, (21.4 + y0) * S], fill=255), BELT, 0.2)
            c.part(lambda d: d.rectangle([11.2 * S, (20.1 + y0) * S, 12.8 * S, (21.5 + y0) * S], fill=255), GOLD, 0.6, spec=0.5)
            # arms + hands
            a = 0.6 * (math.sin(ph) if walk else 0.0)
            for sx, s in ((6.6, 1), (17.4, -1)):
                hy = 21.0 + y0 - (3.5 if wind else 0)
                c.part(lambda d, sx=sx, s=s: d.polygon(P([(sx - 1.2, 13.5 + y0), (sx + 1.2, 13.5 + y0), (sx + 1.0 + a * s, hy), (sx - 1.0 + a * s, hy)]), fill=255), CLOAK, 0.5)
                c.part(lambda d, sx=sx, s=s: d.ellipse(E(sx + a * s, hy + 0.6, 1.1, 1.0), fill=255), SKIN, 0.4)
            for sx in (7.0, 17.0):
                c.part(lambda d, sx=sx: d.ellipse(E(sx, 13.2 + y0, 2.6, 2.0), fill=255), STEEL, 0.6, 0.4, spec=0.45)
            # hood with face
            c.part(lambda d: d.ellipse(E(12, 7.6 + y0, 4.9, 5.4), fill=255), CLOAK, 0.55, 0.25)
            c.part(lambda d: d.polygon(P([(8.2, 9 + y0), (15.8, 9 + y0), (14.6, 13.2 + y0), (9.4, 13.2 + y0)]), fill=255), CLOAK, 0.5)
            c.part(lambda d: d.ellipse(E(12, 8.9 + y0, 3.0, 3.3), fill=255), CLOAK_IN, 0.2)
            c.part(lambda d: d.ellipse(E(12, 9.8 + y0, 2.3, 2.3), fill=255), SKIN, 0.5, 0.3)
            if not hurt:
                for ex in (10.9, 13.1):
                    c.part(lambda d, ex=ex: d.rectangle([(ex - 0.45) * S, (9.0 + y0) * S, (ex + 0.45) * S, (9.9 + y0) * S], fill=255), C("140c0e"), 0.0)
            else:
                c.part(lambda d: d.rectangle([10.2 * S, (9.4 + y0) * S, 13.8 * S, (9.8 + y0) * S], fill=255), C("5a3020"), 0.0)
        else:
            # back: the cloak hides everything but the boots
            c.part(lambda d: d.polygon(P([(6.0, 11 + y0), (18.0, 11 + y0), (19.4, 27 + y0 + sw * 0.4), (4.6, 27 + y0 - sw * 0.4)]), fill=255), CLOAK, 0.55, 0.25)
            c.part(lambda d: d.line(P([(12, 13 + y0), (11.4, 26 + y0)]), fill=255, width=int(S * 0.5)), CLOAK_IN, 0.1)
            c.part(lambda d: d.line(P([(9, 14 + y0), (8, 26 + y0)]), fill=255, width=int(S * 0.4)), CLOAK_IN, 0.1)
            c.part(lambda d: d.line(P([(15, 14 + y0), (16, 26 + y0)]), fill=255, width=int(S * 0.4)), CLOAK_IN, 0.1)
            for sx in (6.8, 17.2):
                c.part(lambda d, sx=sx: d.ellipse(E(sx, 12.8 + y0, 2.5, 1.9), fill=255), STEEL, 0.6, 0.4, spec=0.4)
            c.part(lambda d: d.ellipse(E(12, 7.4 + y0, 4.9, 5.4), fill=255), CLOAK, 0.55, 0.3)
            c.part(lambda d: d.polygon(P([(12, 1.6 + y0), (13.2, 4 + y0), (10.8, 4 + y0)]), fill=255), CLOAK, 0.4)
    elif view == "side":
        st = math.sin(ph) * 0.55 if walk else (0.35 if strike else (-0.2 if wind else 0.0))
        bend_b = max(0.0, -math.cos(ph)) * 0.9 if walk else 0.0
        # far leg, then cloak, body, near leg
        leg(c, 11.6 + lean * 0.3, hip, -st, 9.2 - y0, bend=-bend_b * 0.6)
        fl = 0.7 * st
        c.part(lambda d: d.polygon(P([(9.6 + lean * 0.5, 11.5 + y0), (14.4 + lean, 12 + y0), (14.0 + lean * 0.4, 22 + y0), (10.2, 27 + y0), (5.2 - fl, 26.5 + y0), (6.6, 18 + y0)]), fill=255), CLOAK, 0.5, 0.2)
        c.part(lambda d: d.polygon(P([(10.4 + lean * 0.8, 13 + y0), (15.0 + lean, 13.4 + y0), (14.6 + lean * 0.5, 22.2 + y0), (10.6, 22.2 + y0)]), fill=255), LEATHER, 0.5, 0.15)
        c.part(lambda d: d.rectangle([10.6 * S, (20.2 + y0) * S, 14.8 * S, (21.4 + y0) * S], fill=255), BELT, 0.2)
        c.part(lambda d: d.rectangle([13.6 * S, (20.1 + y0) * S, 14.9 * S, (21.5 + y0) * S], fill=255), GOLD, 0.6, spec=0.5)
        leg(c, 12.4 + lean * 0.3, hip, st, 9.2 - y0, bend=bend_b)
        # arm: reaches forward on the strike, back on the wind-up
        ax, ay = 12.8 + lean, 14 + y0
        if strike:
            hx, hy = 19.0, 16.5 + y0
        elif wind:
            hx, hy = 8.5, 11.0 + y0
        else:
            sw = -math.sin(ph) * 2.0 if walk else 0.0
            hx, hy = 13.4 + sw, 21 + y0
        dx, dy = hx - ax, hy - ay
        L = math.hypot(dx, dy) or 1
        px, py = -dy / L * 1.2, dx / L * 1.2
        c.part(lambda d: d.polygon(P([(ax + px, ay + py), (hx + px, hy + py), (hx - px, hy - py), (ax - px, ay - py)]), fill=255), CLOAK, 0.5)
        c.part(lambda d: d.ellipse(E(hx, hy, 1.1, 1.0), fill=255), SKIN, 0.4)
        c.part(lambda d: d.ellipse(E(12.8 + lean, 13.2 + y0, 2.6, 2.0), fill=255), STEEL, 0.6, 0.4, spec=0.45)
        # hood in profile, face to the right
        hxo = lean * 1.1
        c.part(lambda d: d.ellipse(E(11.8 + hxo, 7.6 + y0, 4.6, 5.3), fill=255), CLOAK, 0.55, 0.25)
        c.part(lambda d: d.polygon(P([(7.4 + hxo, 7 + y0), (9.4 + hxo, 12.5 + y0), (6.6 + hxo, 12 + y0)]), fill=255), CLOAK, 0.4)
        c.part(lambda d: d.ellipse(E(14.3 + hxo, 8.9 + y0, 2.2, 3.0), fill=255), CLOAK_IN, 0.2)
        c.part(lambda d: d.ellipse(E(15.0 + hxo, 9.8 + y0, 1.5, 2.1), fill=255), SKIN, 0.3, 0.3)
        if not hurt:
            c.part(lambda d: d.rectangle([(15.1 + hxo) * S, (9.0 + y0) * S, (15.9 + hxo) * S, (9.9 + y0) * S], fill=255), C("140c0e"), 0.0)
    return c.finish()


def roll(k):
    c = Canvas()
    c.part(lambda d: d.ellipse(E(12, 22, 7.2, 7.0), fill=255), CLOAK, 0.55, 0.35)
    c.part(lambda d: d.ellipse(E(13.5, 19.5, 2.8, 2.2), fill=255), STEEL, 0.6, 0.4, spec=0.4)
    c.part(lambda d: d.ellipse(E(10.5, 24.5, 2.6, 1.8), fill=255), BOOT, 0.4)
    c.part(lambda d: d.arc(E(12, 22, 5.0, 4.8), 200, 330, fill=255, width=int(S * 0.6)), CLOAK_IN, 0.1)
    im = c.finish()
    sub = im[14:30, 4:20]
    for _ in range(k):
        sub = np.rot90(sub, -1)
    out = np.zeros_like(im)
    out[14:30, 4:20] = sub
    return out


def outline(sheet):
    A = sheet[..., 3] > 0
    ring = np.zeros_like(A)
    ring[1:] |= A[:-1]; ring[:-1] |= A[1:]; ring[:, 1:] |= A[:, :-1]; ring[:, :-1] |= A[:, 1:]
    ring &= ~A
    # keep the outline inside each 24x32 cell
    out = sheet.copy()
    out[ring] = (8, 8, 11, 255)
    return out


rows = []
for view in ("front", "side", "back"):
    rows.append(np.concatenate([np.pad(frame(view, fi)[1:31], ((1, 1), (0, 0), (0, 0))) for fi in range(8)], 1))
rows.append(np.concatenate([np.pad(roll(k)[1:31], ((1, 1), (0, 0), (0, 0))) for k in range(4)] + [np.zeros((32, 24 * 4, 4), np.uint8)], 1))
sheet = np.concatenate(rows, 0)
# per-sheet palette: a shared, small set of colours keeps all frames consistent
rgb = Image.fromarray(sheet[..., :3]).quantize(colors=18, method=Image.Quantize.MEDIANCUT).convert("RGB")
sheet[..., :3] = np.asarray(rgb)
# pad each cell 1px inside so the outline never runs into the neighbour
sheet = outline(sheet)
Image.fromarray(sheet).save(OUT + "/kael8.png")
white = sheet.copy()
white[white[..., 3] > 0, :3] = 255
Image.fromarray(white).save(OUT + "/kael8_white.png")
print("ok", sheet.shape)
