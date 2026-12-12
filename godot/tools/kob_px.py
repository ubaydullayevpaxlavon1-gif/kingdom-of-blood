"""Tiny pixel-art toolkit for hand-coded prop sprites (no anti-aliasing, no resampling).

A Spr holds a colour layer and a glow layer (emissive pixels the game draws additively and pulses).
Finish with .finish(): ordered-dither grain on the colour layer, then a selective dark outline.
"""
import numpy as np
from PIL import Image, ImageDraw
import random, math

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def C(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def K(c, k):
    return tuple(int(max(0, min(255, round(v * k)))) for v in c[:3]) + (c[3],)


def MIX(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3)) + (a[3],)


class Spr:
    def __init__(s, w, h, seed=1):
        s.w, s.h = w, h
        s.im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        s.d = ImageDraw.Draw(s.im)
        s.g = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        s.gd = ImageDraw.Draw(s.g)
        s.nograin = Image.new('L', (w, h), 0)      # pixels that keep a flat colour (glows, glass)
        s.ngd = ImageDraw.Draw(s.nograin)
        s.r = random.Random(seed)

    # ---- primitives (inclusive pixel coords)
    def px(s, x, y, c, glow=False):
        if 0 <= x < s.w and 0 <= y < s.h:
            s.im.putpixel((int(x), int(y)), c)
            if glow:
                s.g.putpixel((int(x), int(y)), c)
                s.nograin.putpixel((int(x), int(y)), 255)

    def rect(s, x0, y0, x1, y1, c, glow=False):
        s.d.rectangle([x0, y0, x1, y1], fill=c)
        if glow:
            s.gd.rectangle([x0, y0, x1, y1], fill=c)
            s.ngd.rectangle([x0, y0, x1, y1], fill=255)

    def poly(s, pts, c, glow=False):
        s.d.polygon([tuple(p) for p in pts], fill=c)
        if glow:
            s.gd.polygon([tuple(p) for p in pts], fill=c)
            s.ngd.polygon([tuple(p) for p in pts], fill=255)

    def ell(s, x0, y0, x1, y1, c, glow=False):
        s.d.ellipse([x0, y0, x1, y1], fill=c)
        if glow:
            s.gd.ellipse([x0, y0, x1, y1], fill=c)
            s.ngd.ellipse([x0, y0, x1, y1], fill=255)

    def line(s, pts, c, w=1, glow=False):
        s.d.line([tuple(p) for p in pts], fill=c, width=w)
        if glow:
            s.gd.line([tuple(p) for p in pts], fill=c, width=w)
            s.ngd.line([tuple(p) for p in pts], fill=255, width=w)

    def flat(s, x0, y0, x1, y1):
        s.ngd.rectangle([x0, y0, x1, y1], fill=255)

    # ---- materials
    def bricks(s, x0, y0, x1, y1, base, bw=6, bh=3, shade_from=None, mortar=None):
        mortar = mortar or K(base, 0.55)
        s.rect(x0, y0, x1, y1, mortar)
        row = 0
        for y in range(y0, y1 + 1, bh):
            off = (bw // 2) if row % 2 else 0
            for x in range(x0 - off, x1 + 1, bw):
                bx0, bx1 = max(x0, x), min(x1, x + bw - 2)
                by1 = min(y1, y + bh - 2)
                if bx1 < bx0:
                    continue
                k = 1.0 + s.r.uniform(-0.09, 0.07)
                if shade_from is not None and (bx0 + bx1) / 2 > shade_from:
                    k *= 0.72
                c = K(base, k)
                s.rect(bx0, y, bx1, by1, c)
                s.d.line([(bx0, y), (bx1, y)], fill=K(c, 1.14))
            row += 1

    def planks(s, x0, y0, x1, y1, base, pw=3, vertical=True, shade_from=None):
        if vertical:
            for x in range(x0, x1 + 1, pw):
                k = 1.0 + s.r.uniform(-0.08, 0.08)
                if shade_from is not None and x > shade_from:
                    k *= 0.72
                c = K(base, k)
                s.rect(x, y0, min(x1, x + pw - 1), y1, c)
                s.d.line([(x, y0), (x, y1)], fill=K(c, 0.62))
        else:
            for y in range(y0, y1 + 1, pw):
                k = 1.0 + s.r.uniform(-0.08, 0.08)
                c = K(base, k)
                s.rect(x0, y, x1, min(y1, y + pw - 1), c)
                s.d.line([(x0, y + pw - 1), (x1, y + pw - 1)], fill=K(c, 0.62))

    def shingles(s, mask_fn, x0, y0, x1, y1, base, rowh=3, light_x=None):
        """Clay-tile rows inside mask_fn(x,y): each row darker at its lower lip, scalloped every 3 px."""
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if not mask_fn(x, y):
                    continue
                ry = (y - y0) % rowh
                k = 1.08 if ry == 0 else (0.94 if ry < rowh - 1 else 0.7)
                if (x + ((y - y0) // rowh) * 2) % 4 == 0 and ry == rowh - 1:
                    k = 0.55
                if light_x is not None:
                    k *= 1.1 if x < light_x else 0.74
                s.px(x, y, K(base, k))

    def foliage(s, cx, cy, rx, ry, base, n=None, dark=None, lit=None):
        """Clumpy canopy: many small blobs, lit upper-left, deep shade lower-right."""
        dark = dark or K(base, 0.55)
        lit = lit or K(base, 1.35)
        n = n or int(rx * ry / 9)
        blobs = []
        for i in range(n):
            a = s.r.uniform(0, math.tau)
            rr = math.sqrt(s.r.uniform(0, 1))
            bx = cx + math.cos(a) * rx * rr * 0.85
            by = cy + math.sin(a) * ry * rr * 0.85
            br = s.r.uniform(2.5, 4.5)
            blobs.append((by, bx, br))
        blobs.sort()
        for by, bx, br in blobs:
            # lower-right darkness by position in the canopy
            t = ((bx - cx) / rx + (by - cy) / ry) * 0.5
            c = MIX(base, dark, max(0, min(1, 0.25 + t * 0.75))) if t > -0.2 else MIX(base, lit, min(1, -t))
            s.ell(bx - br, by - br, bx + br, by + br, K(c, 0.8))
            s.ell(bx - br, by - br, bx + br - 1, by + br - 1, c)
            s.px(bx - br * 0.4, by - br * 0.5, K(c, 1.25))

    def snowcap(s, y_of_x, x0, x1, thick=2):
        """Snow resting on top of whatever is drawn: for each column find the top pixel, lay snow on it."""
        a = np.asarray(s.im)
        for x in range(x0, x1 + 1):
            col = a[:, x, 3]
            ys = np.where(col > 0)[0]
            if len(ys) == 0:
                continue
            y = ys[0]
            t = thick + (1 if s.r.random() < 0.3 else 0)
            for k in range(t):
                s.px(x, y + k, C('eef4fa') if k == 0 else C('c9d9ea'))

    # ---- finishing
    def finish(s, grain=0.07, outline=0.32, outline_glow=False):
        a = np.asarray(s.im).astype(float)
        ng = np.asarray(s.nograin) > 0
        h, w = a.shape[:2]
        if grain > 0:
            yy, xx = np.mgrid[0:h, 0:w]
            n = (BAYER[yy % 4, xx % 4] - 0.5) * 2.0 * grain
            rnd = np.random.RandomState(7).uniform(-0.5, 0.5, (h, w)) * grain
            k = 1.0 + n * 0.6 + rnd
            k[ng] = 1.0
            a[..., :3] = np.clip(a[..., :3] * k[..., None], 0, 255)
        al = a[..., 3] > 0
        out = a.copy()
        if outline:
            for y in range(h):
                for x in range(w):
                    if al[y, x]:
                        continue
                    nb = []
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        yy2, xx2 = y + dy, x + dx
                        if 0 <= yy2 < h and 0 <= xx2 < w and al[yy2, xx2] and (outline_glow or not ng[yy2, xx2]):
                            nb.append(a[yy2, xx2, :3])
                    if nb:
                        c = np.mean(nb, 0) * outline
                        out[y, x, :3] = np.minimum(c, [40, 34, 40])
                        out[y, x, 3] = 255
        s.out = Image.fromarray(out.astype(np.uint8), 'RGBA')
        return s

    def save(s, path):
        s.out.save(path + '.png')
        g = np.asarray(s.g)
        if g[..., 3].max() > 0:
            s.g.save(path + '_glow.png')
        return s.out
