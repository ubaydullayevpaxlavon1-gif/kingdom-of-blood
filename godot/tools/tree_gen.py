"""Top-down painterly trees for Kingdom of Blood.
Each canopy is a heap of leaf clusters seen from straight above: a height field lit from the upper left,
dark hollows between clumps, grainy leaf texture and an irregular, ragged rim. Pines are radial tiers of
needles; winter trees carry cold lavender-white snow on their upper faces; dead trees are grey branch fans.
Writes RGBA sprites into assets/env/ under the existing names (the game picks them up unchanged).
Usage: python3 tools/tree_gen.py assets/env"""
import numpy as np
import sys
import os, sys, math
from PIL import Image

OUT = sys.argv[1]
L = np.array([-0.55, -0.62, 0.56]); L /= np.linalg.norm(L)


def H(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(t, cols):
    cols = [H(c) for c in cols]
    n = len(cols) - 1
    x = np.clip(t, 0, 1) * n
    i = np.minimum(np.floor(x).astype(int), n - 1)
    f = (x - i)[..., None]
    A = np.stack(cols)
    return A[i] * (1 - f) + A[i + 1] * f


def shade_field(h, W, Hh, rng, pal, snow=None, grain=0.1, specks=None, ao=0.5):
    gy, gx = np.gradient(h)
    n = np.stack([-gx, -gy, np.ones_like(h) * 1.2], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    lam = np.clip((n * L).sum(-1), 0, 1)
    hn = h / (h.max() + 1e-9)
    t = 0.12 + 0.7 * lam * (0.55 + 0.45 * hn) + (rng.random(h.shape) - 0.5) * grain
    # hollows between clumps fall into shadow
    t -= ao * np.clip(0.35 - hn, 0, 1)
    col = ramp(t, pal)
    if specks is not None:
        m = (rng.random(h.shape) < specks[1]) & (lam > 0.55)
        col[m] = col[m] * 0.4 + H(specks[0]) * 0.6
    if snow is not None:
        up = (n[..., 2] > 0.72) & (lam > 0.5) & (rng.random(h.shape) < snow[1])
        sc = ramp(np.clip(lam * 1.1 + (rng.random(h.shape) - 0.5) * 0.2, 0, 1), snow[0])
        col[up] = sc[up]
    return col


def finish(h, col, W, Hh, rng, name, rim=True):
    a = (h > 0.4).astype(float)
    # ragged rim: eat a few edge pixels away
    edge = (h > 0.4) & (h < 2.2)
    a[edge & (rng.random(h.shape) < 0.45)] = 0
    if rim:
        # darken the outer ring slightly so canopies read against bright ground
        col[edge] *= 0.78
    img = np.zeros((Hh, W, 4), np.uint8)
    img[..., :3] = np.clip(col, 0, 255)
    img[..., 3] = (a * 255).astype(np.uint8)
    Image.fromarray(img).save("%s/%s.png" % (OUT, name))


def clusters_field(W, Hh, cx, cy, items):
    yy, xx = np.mgrid[0:Hh, 0:W].astype(float)
    h = np.zeros((Hh, W))
    for (x, y, r, z) in items:
        d2 = (xx - x) ** 2 + (yy - y) ** 2
        v = np.sqrt(np.clip(r * r - d2, 0, None))
        v = np.where(d2 < r * r, v + z, 0)
        h = np.maximum(h, v)
    return h


def micro(W, Hh, rng, cell=2.6):
    """Small leaf clumps: bilinear-upsampled random grid, ~cell px per bump."""
    gw, gh = int(W / cell) + 2, int(Hh / cell) + 2
    g = rng.random((gh, gw))
    ys = np.arange(Hh) / cell; xs = np.arange(W) / cell
    y0 = np.floor(ys).astype(int); x0 = np.floor(xs).astype(int)
    fy = (ys - y0)[:, None]; fx = (xs - x0)[None, :]
    fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
    a = g[np.ix_(y0, x0)]; b = g[np.ix_(y0, x0 + 1)]; c = g[np.ix_(y0 + 1, x0)]; d = g[np.ix_(y0 + 1, x0 + 1)]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


class Canvas:
    def __init__(self, W, Hh):
        self.W, self.Hh = W, Hh
        self.col = np.zeros((Hh, W, 3))
        self.a = np.zeros((Hh, W))

    def disk_dark(self, cx, cy, R, c, rng):
        yy, xx = np.mgrid[0:self.Hh, 0:self.W].astype(float)
        d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
        m = d < R * (0.9 + (rng.random(d.shape) - 0.5) * 0.15)
        self.col[m] = H(c) * (0.8 + rng.random((m.sum(), 1)) * 0.3)
        self.a[m] = 1

    def clump(self, x, y, r, pal, t0, rng, snow=None, hue=None):
        x0, x1 = int(max(0, x - r - 1)), int(min(self.W, x + r + 2))
        y0, y1 = int(max(0, y - r - 1)), int(min(self.Hh, y + r + 2))
        if x0 >= x1 or y0 >= y1:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(float)
        nx = (xx - x) / r; ny = (yy - y) / r
        d2 = nx * nx + ny * ny
        # leafy rim: the clump's edge is broken by a little noise
        m = d2 < 1.0 - rng.random(d2.shape) * 0.35
        if not m.any():
            return
        nz = np.sqrt(np.clip(1 - d2, 0, 1))
        lam = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1)
        t = t0 + 0.55 * lam - 0.18 + (rng.random(d2.shape) - 0.5) * 0.12
        c = ramp(t, pal)
        if hue is not None:
            c = c * hue
        if snow is not None:
            sm = (ny < 0.25) & (lam > 0.38) & (rng.random(d2.shape) < snow[1])
            sc = ramp(np.clip(lam * 1.05 - 0.05, 0, 1), snow[0])
            c[sm] = sc[sm]
        reg = self.col[y0:y1, x0:x1]
        reg[m] = c[m]
        self.a[y0:y1, x0:x1][m] = 1

    def save(self, name):
        img = np.zeros((self.Hh, self.W, 4), np.uint8)
        img[..., :3] = np.clip(self.col, 0, 255)
        img[..., 3] = (self.a * 255).astype(np.uint8)
        im = Image.fromarray(img)
        if getattr(self, "half", False):
            # 8-bit finish: a small palette (clean colour clusters) and every art pixel doubled -> one world block
            a = im.getchannel("A").point(lambda v: 255 if v > 100 else 0)
            q = im.convert("RGB").quantize(colors=self.ncol, method=Image.Quantize.MEDIANCUT).convert("RGB")
            q.putalpha(a)
            sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
            from scale2x import scale2x
            big = scale2x(np.array(q.convert("RGBA")))
            A = big[..., 3] > 0
            ring = np.zeros_like(A)
            ring[1:, :] |= A[:-1, :]; ring[:-1, :] |= A[1:, :]; ring[:, 1:] |= A[:, :-1]; ring[:, :-1] |= A[:, 1:]
            ring &= ~A
            big[ring] = (14, 16, 14, 255)
            im = Image.fromarray(big)
        im.save("%s/%s.png" % (OUT, name))


def broadleaf(name, W, Hh, R, seed, pal, n=26, snow=None, specks=None, squash=1.0, rmin=1.8, rmax=3.6):
    """Hundreds of small leaf clumps heaped into a crown, painted from the lowest to the highest."""
    rng = np.random.default_rng(seed)
    cx, cy = W / 2, Hh - R - 2
    cv = Canvas(W, Hh)
    cv.disk_dark(cx, cy, R * 0.92, pal[0], rng)
    # the crown is a few lobes; clumps follow them
    lobes = [(cx + math.cos(a) * R * 0.35, cy + math.sin(a) * R * 0.35 * squash, R * rng.uniform(0.55, 0.7))
             for a in [rng.random() * math.tau for _ in range(max(3, n // 8))]] + [(cx, cy, R * 0.7)]
    count = int(R * R * 1.15)
    cl = []
    for i in range(count):
        lx, ly, lr = lobes[rng.integers(0, len(lobes))]
        a = rng.random() * math.tau
        d = lr * math.sqrt(rng.random())
        x = lx + math.cos(a) * d; y = ly + math.sin(a) * d * squash
        dd = math.hypot(x - cx, y - cy) / R
        if dd > 1.0:
            continue
        r = rng.uniform(rmin, rmax) * (1.0 - 0.25 * dd)
        z = (1 - dd) ** 0.8 + rng.random() * 0.25
        cl.append((z, x, y, r))
    cl.sort()
    for z, x, y, r in cl:
        hue = np.array([1.0 + rng.uniform(-0.06, 0.08), 1.0 + rng.uniform(-0.05, 0.05), 1.0 + rng.uniform(-0.08, 0.04)])
        cv.clump(x, y, r, pal, 0.18 + 0.42 * min(z, 1.1), rng, snow, hue)
    if specks is not None:
        m = (cv.a > 0) & (rng.random(cv.a.shape) < specks[1] * 0.6)
        cv.col[m] = cv.col[m] * 0.4 + H(specks[0]) * 0.6
    cv.save(name)


def pine(name, W, Hh, R, seed, pal, snow=None, arms=9):
    """A conifer from above: arms of small needle clumps radiating from a dark crown, upper tiers lighter."""
    rng = np.random.default_rng(seed)
    cx, cy = W / 2, Hh - R - 2
    cv = Canvas(W, Hh)
    cv.disk_dark(cx, cy, R * 0.7, pal[0], rng)
    cl = []
    tiers = 4
    for t in range(tiers):
        k = arms - t * 2
        off = rng.random() * math.tau
        rr = R * (1 - t * 0.28)
        for a_i in range(k):
            a = off + a_i / k * math.tau + rng.uniform(-0.15, 0.15)
            steps = int(rr / 1.6)
            for sidx in range(steps):
                d = 1.5 + sidx * 1.6
                f = d / rr
                for side in (-1, 1):
                    w = (1 - f) * R * 0.22 + 1.0
                    ox = math.cos(a + side * 1.57) * rng.uniform(0, w)
                    oy = math.sin(a + side * 1.57) * rng.uniform(0, w)
                    x = cx + math.cos(a) * d + ox; y = cy + math.sin(a) * d + oy
                    z = t * 0.5 + (1 - f) * 0.45 + rng.random() * 0.1
                    cl.append((z, x, y, rng.uniform(1.8, 3.2) * (1 - 0.3 * f)))
    for i in range(6):
        cl.append((tiers * 0.5 + 0.4, cx + rng.uniform(-1.5, 1.5), cy + rng.uniform(-1.5, 1.5), 2.0))
    cl.sort()
    for z, x, y, r in cl:
        cv.clump(x, y, r, pal, 0.12 + 0.3 * min(z / (tiers * 0.5), 1.2), rng, snow)
    cv.save(name)


def dead(name, W, Hh, R, seed, cols, charred=False):
    rng = np.random.default_rng(seed)
    cx, cy = W / 2, Hh - R - 2
    img = np.zeros((Hh, W, 4), np.uint8)

    def put(x, y, c, a=255):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < W and 0 <= y < Hh:
            img[y, x, :3] = c; img[y, x, 3] = a

    def branch(x, y, ang, ln, depth):
        steps = int(ln)
        for i in range(steps):
            t = i / max(1, steps)
            c = H(cols[0]) * (1 - t) + H(cols[1]) * t
            c *= 0.9 + rng.random() * 0.2
            put(x, y, c)
            if depth < 2 and t < 0.3:
                put(x + 1, y, c * 0.8)
            x += math.cos(ang); y += math.sin(ang)
            ang += rng.uniform(-0.25, 0.25)
        if depth < 3:
            for k in range(2):
                branch(x, y, ang + rng.uniform(-0.8, 0.8), ln * rng.uniform(0.45, 0.65), depth + 1)

    for a_i in range(6):
        a = a_i / 6 * math.tau + rng.uniform(-0.3, 0.3)
        branch(cx, cy, a, R * rng.uniform(0.45, 0.6), 0)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            put(cx + dx, cy + dy, H(cols[0]) * 0.8)
    if charred:
        m = img[..., 3] > 0
        img[m, :3] = (img[m, :3] * 0.35).astype(np.uint8)
    Image.fromarray(img).save("%s/%s.png" % (OUT, name))


def willow(name, W, Hh, R, seed, pal):
    broadleaf(name, W, Hh, R, seed, pal, n=30, rmin=1.6, rmax=3.0)
    im = np.array(Image.open("%s/%s.png" % (OUT, name))).astype(float)
    rng = np.random.default_rng(seed + 1)
    cx, cy = W / 2, Hh - R - 2
    for k in range(90):
        a = rng.random() * math.tau
        d0 = R * rng.uniform(0.25, 0.75)
        for st in range(int(R * 0.4)):
            x = int(cx + math.cos(a) * (d0 + st)); y = int(cy + math.sin(a) * (d0 + st))
            if 0 <= x < W and 0 <= y < Hh and im[y, x, 3] > 0:
                im[y, x, :3] *= 0.7
    Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save("%s/%s.png" % (OUT, name))


# palettes: dark -> light
GREEN_GOLD = ["141c0e", "2a3816", "4e5a22", "7e7a30", "a49a44"]      # ref 1: yellow-green birch & oak
DEEP = ["10180c", "223416", "3c5420", "627630", "949040"]
AUTUMN = ["1e160c", "3e2c14", "6a4a1e", "8e6a2a", "a68a46"]
GIANT = ["0a120a", "182812", "2e461a", "4c6026", "7a7a34"]
PINE = ["132019", "21382a", "33523a", "4a704e", "6e9070"]
SNOW = ["8a8cba", "a8aad2", "c6c6e2", "dcdcf0"]
SAKURA = ["2a1c22", "4e3440", "7a5664", "9a7884", "b49aa4"]
HOLLOW = ["141018", "241e2c", "383044", "4e4658", "68647a"]
BLOOD = ["16080a", "2c1014", "461a1e", "602628", "7a3a36"]
SWAMP = ["10120a", "1c2010", "2c3218", "3e4422", "52562e"]


# ---------------------------------------------------------------- 3/4-view trees
# The houses are drawn in a three-quarter view, so the trees are too: a real trunk with root flare and bark,
# limbs reaching into the crown, and a crown built from lit leaf masses - bright top-left, a dark underside
# that shades the trunk, ragged sub-lobes on the silhouette and the odd gap showing branches behind.

def bark(cv, cx, base_y, top_y, w0, w1, cols, rng, lean=0.0):
    for y in range(int(top_y), int(base_y) + 1):
        f = (base_y - y) / max(1.0, base_y - top_y)
        w = w0 + (w1 - w0) * f
        if f < 0.18:
            w += (0.18 - f) / 0.18 * w0 * 0.9          # root flare
        xc = cx + lean * f * (base_y - top_y)
        x0, x1 = int(round(xc - w / 2)), int(round(xc + w / 2))
        for x in range(x0, x1 + 1):
            if 0 <= x < cv.W and 0 <= y < cv.Hh:
                u = (x - x0) / max(1, x1 - x0)
                t = 0.75 - 0.6 * u + (rng.random() - 0.5) * 0.25
                if (x + int(y * 0.4)) % 3 == 0:
                    t -= 0.18                           # bark furrows
                cv.col[y, x] = ramp(np.array(t), cols)
                cv.a[y, x] = 1


def limb(cv, x, y, ang, ln, wid, cols, rng, depth=0, maxd=2):
    for i in range(int(ln)):
        for k in range(-int(wid // 2), int(wid // 2) + 1):
            px, py = int(round(x + k * math.sin(ang))), int(round(y))
            if 0 <= px < cv.W and 0 <= py < cv.Hh:
                cv.col[py, px] = ramp(np.array(0.45 - 0.2 * (k > 0) + rng.random() * 0.1), cols)
                cv.a[py, px] = 1
        x += math.cos(ang); y += math.sin(ang)
        ang += rng.uniform(-0.18, 0.18)
    wid = max(1, wid - 1)
    if depth < maxd:
        for side in (-1, 1):
            if rng.random() < 0.85:
                limb(cv, x, y, ang + side * rng.uniform(0.35, 0.8), ln * rng.uniform(0.5, 0.7), wid, cols, rng, depth + 1, maxd)


BARK = ["1a120c", "2e2014", "4a3420", "6a5034", "86704e"]
BARK_GREY = ["1c1a1a", "2e2a28", "46403a", "625a50", "807868"]
BARK_DARK = ["0e0a0a", "1a1414", "2a2220", "3a302c", "4a403a"]


def oak3q(name, W, Hh, seed, pal, barkc=BARK, crown=0.7, trunk_w=5, specks=None, snow=None, droop=False):
    rng = np.random.default_rng(seed)
    W, Hh, trunk_w = W // 2, Hh // 2, max(2, trunk_w // 2)
    cv = Canvas(W, Hh)
    cv.half = True; cv.ncol = 11
    cx = W / 2
    base = Hh - 2
    Rx = W * 0.46
    Ry = Hh * crown * 0.5
    cy = 2 + Ry + 1
    trunk_top = cy + Ry * 0.2
    lean = rng.uniform(-0.06, 0.06)
    bark(cv, cx, base, trunk_top, trunk_w, trunk_w * 0.55, barkc, rng, lean)
    tx = cx + lean * (base - trunk_top)
    for a in [-2.2, -1.57, -0.9] + [rng.uniform(-2.6, -0.5) for _ in range(2)]:
        limb(cv, tx, trunk_top + 3, a, Ry * rng.uniform(0.35, 0.55), max(2, trunk_w // 2), barkc, rng, 0, 1)
    # crown: a cauliflower of leaf masses. Each mass is its own lit volume (bright top-left, dark bottom-right),
    # so the crown reads as heavy, clumped foliage; masses lower in the crown sit in front of the upper ones.
    nl = 6 + int(W / 10)
    lobes = []
    for i in range(nl):
        a = rng.uniform(0, math.tau)
        rr = math.sqrt(rng.uniform(0.0, 1.0)) * 0.62
        lr = rng.uniform(0.3, 0.46)
        lobes.append((cx + math.cos(a) * Rx * rr, cy + math.sin(a) * Ry * rr * 0.95, lr))
    lobes.append((cx, cy - Ry * 0.25, 0.5))
    lobes.sort(key=lambda l: l[1])
    for li, (lx, ly, lr) in enumerate(lobes):
        cl = []
        lrx, lry = lr * Rx, lr * Ry * 1.05
        for i in range(int(lrx * lry * 2.2)):
            a = rng.random() * math.tau
            d = math.sqrt(rng.random())
            x = lx + math.cos(a) * d * lrx
            y = ly + math.sin(a) * d * lry
            ex = (x - lx) / lrx; ey = (y - ly) / lry
            lit = -0.55 * ex - 0.62 * ey + 0.56 * math.sqrt(max(0.0, 1 - ex * ex - ey * ey))
            gy = (y - cy) / Ry
            gx = (x - cx) / Rx
            rr2 = min(1.0, gx * gx + gy * gy)
            clit = -0.55 * gx - 0.62 * gy + 0.56 * math.sqrt(1 - rr2)     # the whole crown as one lit sphere
            z = 0.32 * lit + 0.62 * clit + 0.1 * rng.random()
            cl.append((d, x, y, z, gy))
        cl.sort(key=lambda c: -c[0])           # rim of the mass first, its centre on top
        for d, x, y, z, gy in cl:
            r = rng.uniform(1.3, 2.4) * (W / 28) ** 0.3
            t0 = 0.12 + 0.72 * z - 0.2 * max(0.0, gy - 0.15) - 0.16 * d * d   # deep crevices between masses
            hue = np.array([1 + rng.uniform(-0.05, 0.07), 1 + rng.uniform(-0.04, 0.04), 1 + rng.uniform(-0.07, 0.03)])
            cv.clump(x, y, r, pal, t0, rng, snow if z > 0.25 else None, hue)
    # a few gaps where the limbs show through
    for i in range(int(W / 18)):
        gx = cx + rng.uniform(-Rx * 0.5, Rx * 0.5); gy = cy + rng.uniform(0.0, Ry * 0.6)
        limb(cv, gx, gy, rng.uniform(-2.4, -0.7), rng.uniform(3, 6), 1, barkc, rng, 2)
    if droop:
        # willow: curtains of hanging leaves below the crown
        for i in range(int(W * 0.9)):
            x = cx + rng.uniform(-Rx * 0.95, Rx * 0.95)
            y = cy + Ry * rng.uniform(0.1, 0.7) * (1 - abs(x - cx) / Rx * 0.4)
            ln = int(rng.uniform(4, Hh * 0.32))
            for k in range(ln):
                py = int(y + k); px = int(round(x + math.sin(k * 0.3 + i) * 0.6))
                if 0 <= px < W and 0 <= py < Hh:
                    cv.col[py, px] = ramp(np.array(0.25 + 0.4 * (1 - k / ln) + rng.random() * 0.1), pal)
                    cv.a[py, px] = 1
    if specks is not None:
        m = (cv.a > 0) & (rng.random(cv.a.shape) < specks[1]) & (np.arange(Hh)[:, None] < cy + Ry * 0.5)
        cv.col[m] = cv.col[m] * 0.4 + H(specks[0]) * 0.6
    # crown shadow falls on the upper trunk
    yy = np.arange(Hh)[:, None]
    sh = (yy > cy + Ry * 0.6) & (yy < cy + Ry * 1.35)
    cv.col[np.broadcast_to(sh, cv.a.shape) & (cv.a > 0) & (yy > cy + Ry * 0.85)] *= 0.62
    outline(cv)
    cv.save(name)


def outline(cv):
    """Pixel-art finish: a dark lower-right rim so the silhouette reads against any ground."""
    a = cv.a > 0
    sh = np.zeros_like(a)
    sh[:-1, :] |= a[1:, :] & ~a[:-1, :]
    rim = a & ~np.roll(a, -1, 0) | a & ~np.roll(a, -1, 1)
    cv.col[rim] *= 0.55


def pine3q(name, W, Hh, seed, pal, snow=None, tiers=5):
    rng = np.random.default_rng(seed)
    W, Hh = W // 2, Hh // 2
    cv = Canvas(W, Hh)
    cv.half = True; cv.ncol = 9
    cx = W / 2
    base = Hh - 2
    trunk_top = Hh * 0.62
    bark(cv, cx, base, trunk_top, 2, 2, BARK, rng)
    top = 1
    bottom = Hh * 0.86
    span = bottom - top
    for t in range(tiers):
        f0 = t / tiers
        ty_top = top + span * (f0 * 0.82)
        ty_bot = top + span * min(1.0, (f0 + 1.0 / tiers) * 1.0 + 0.06)
        wbot = W * 0.47 * (0.32 + 0.68 * (ty_bot - top) / span)
        cl = []
        n = int(wbot * (ty_bot - ty_top) * 0.9) + 8
        for i in range(n):
            v = math.sqrt(rng.random())                 # more clumps toward the skirt
            y = ty_top + v * (ty_bot - ty_top)
            hw = wbot * v
            x = cx + rng.uniform(-hw, hw)
            # drooping skirt: the edges hang lower
            y += (abs(x - cx) / max(1, wbot)) ** 2 * 3.0
            ex = (x - cx) / max(1.0, wbot)
            z = 0.55 * (1 - v) + 0.25 * (-ex) + 0.2 * rng.random()
            cl.append((z, x, y, rng.uniform(1.0, 1.7), v))
        cl.sort()
        for z, x, y, r, v in cl:
            t0 = 0.3 + 0.5 * z - 0.2 * max(0, v - 0.75)
            cv.clump(x, y, r, pal, t0 + 0.1 * (t / tiers), rng, snow if v < 0.7 else None)
        # the tier above casts a band of shade on this one's top
    outline(cv)
    cv.save(name)


def dead3q(name, W, Hh, seed, cols, charred=False):
    rng = np.random.default_rng(seed)
    W, Hh = W // 2, Hh // 2
    cv = Canvas(W, Hh)
    cv.half = True; cv.ncol = 7
    cx = W / 2
    base = Hh - 2
    top = Hh * 0.45
    bark(cv, cx, base, top, 3, 1, cols, rng, rng.uniform(-0.08, 0.08))
    for a in [-1.57 + rng.uniform(-0.2, 0.2), -2.1, -1.0, -2.6, -0.5]:
        limb(cv, cx + rng.uniform(-1, 1), top + rng.uniform(0, Hh * 0.2), a + rng.uniform(-0.15, 0.15), Hh * rng.uniform(0.22, 0.34), 2, cols, rng, 0, 3)
    if charred:
        cv.col *= 0.45
        m = (cv.a > 0) & (rng.random(cv.a.shape) < 0.03)
        cv.col[m] = H("c04a1a")                          # embers still glowing in the cracks
    outline(cv)
    cv.save(name)


GREEN_GOLD = ["141c0e", "2a3816", "4e5a22", "7e7a30", "a49a44"]
for i, s in enumerate([11, 12, 13, 14]):
    oak3q("oak%d" % i, 56, 72, s, GREEN_GOLD, specks=("b4aa50", 0.04))
for i, s in enumerate([21, 22, 23]):
    oak3q("doak%d" % i, 64, 84, s, DEEP, trunk_w=6, specks=("8e8a3a", 0.03))
for i, s in enumerate([31, 32]):
    oak3q("autumn%d" % i, 56, 72, s, AUTUMN, specks=("c89a50", 0.05))
for i, s in enumerate([41, 42]):
    oak3q("giant%d" % i, 108, 136, s, GIANT, crown=0.66, trunk_w=12, specks=("6e7036", 0.03))
for i, s in enumerate([51, 52, 53]):
    pine3q("pine%d" % i, 40, 68, s, PINE)
for i, s in enumerate([61, 62, 63]):
    pine3q("snowpine%d" % i, 42, 70, s, PINE, snow=(SNOW, 0.85))
for i, s in enumerate([71, 72]):
    oak3q("sakura%d" % i, 56, 70, s, SAKURA, barkc=BARK_DARK, specks=("e4c4d0", 0.07))
for i, s in enumerate([81, 82]):
    oak3q("hollow%d" % i, 52, 70, s, HOLLOW, barkc=BARK_GREY, specks=("8a94b4", 0.03))
for i, s in enumerate([91, 92]):
    oak3q("bloodtree%d" % i, 52, 70, s, BLOOD, barkc=BARK_DARK, specks=("8a4438", 0.03))
for i, s in enumerate([101, 102]):
    oak3q("swamptree%d" % i, 62, 78, s, SWAMP, barkc=BARK_GREY, crown=0.55, droop=True)
for i, s in enumerate([111, 112, 113]):
    dead3q("dead%d" % i, 46, 62, s, BARK_GREY)
for i, s in enumerate([121, 122]):
    dead3q("charred%d" % i, 46, 62, s, BARK_DARK, charred=True)
# bushes: small low canopies
for name, pal, sp in [("bush_oak", GREEN_GOLD, "a49a44"), ("bush_darkoak", DEEP, "6a6e34"), ("bush_autumn", AUTUMN, "a68a46"),
                      ("bush_swamp", SWAMP, "52562e"), ("bush_hollow", HOLLOW, "68647a"), ("bush_blood", BLOOD, "7a3a36"),
                      ("bush_sakura", SAKURA, "b49aa4")]:
    broadleaf(name, 24, 22, 10, hash(name) % 997, pal, n=9, specks=(sp, 0.05), squash=0.85)
broadleaf("bush_pine", 24, 22, 10, 7, PINE, n=9, snow=(SNOW, 0.55), squash=0.85)
def rock(name, W, Hh, R, seed, pal, snow=None, flat=0.7):
    rng = np.random.default_rng(seed)
    cx, cy = W / 2, Hh - R * flat - 2
    cv = Canvas(W, Hh)
    cl = []
    for i in range(int(R * R * 0.5) + 6):
        a = rng.random() * math.tau
        d = R * 0.7 * math.sqrt(rng.random())
        x = cx + math.cos(a) * d; y = cy + math.sin(a) * d * flat
        cl.append(((1 - d / R) + rng.random() * 0.2, x, y, rng.uniform(R * 0.25, R * 0.45)))
    cl.sort()
    for z, x, y, r in cl:
        cv.clump(x, y, r, pal, 0.15 + 0.4 * z, rng, snow)
    cv.save(name)

STONE = ["1e1e22", "34343a", "4e4e56", "6a6a72", "8a8a92"]
SAND = ["2a2218", "463a2a", "62523c", "7a6a50", "948466"]
ICE = ["2a3448", "44506a", "62708a", "8290a8", "a8b4c8"]
for i, s in enumerate([131, 132, 133]):
    rock("rock%d" % i, 20, 16, 8 + i, s, STONE)
for i, s in enumerate([141, 142]):
    rock("snowrock%d" % i, 22, 18, 9, s, STONE, snow=(SNOW, 0.9))
for i, s in enumerate([151, 152]):
    rock("sandrock%d" % i, 22, 18, 9, s, SAND)
for i, s in enumerate([161, 162]):
    rock("icerock%d" % i, 22, 18, 9, s, ICE)
print("trees written")
