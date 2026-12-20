"""Props of the Underworld (separate y-sorted sprites): stalagmites, basalt, giant mushrooms, crystals,
goblin tents, war drum, totems, racks, banner, braziers, crates, barrels, mine carts, timber posts with
lanterns, the stair down from the Mire, the rope ladder up, cages (back + front bars, shut / broken open)
and the rubble that seals the old shaft. Painted with a little volume: rim light from the upper left,
shade to the lower right, a dark outline, a touch of noise.
Writes assets/underworld/props/<name>.png
"""
import math
import random
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

OUT = "assets/underworld/props"
R = random.Random(5)


def canvas(w, h):
    return np.zeros((h, w, 4), np.float32)


def poly_mask(w, h, pts):
    im = Image.new("L", (w, h), 0)
    ImageDraw.Draw(im).polygon([tuple(p) for p in pts], fill=255)
    return np.array(im) > 0


def ell_mask(w, h, cx, cy, rx, ry):
    yy, xx = np.mgrid[0:h, 0:w]
    return ((xx + 0.5 - cx) / rx) ** 2 + ((yy + 0.5 - cy) / ry) ** 2 <= 1.0


def rect_mask(w, h, x0, y0, x1, y1):
    m = np.zeros((h, w), bool)
    m[max(0, y0):y1, max(0, x0):x1] = True
    return m


def shift(m, dx, dy):
    o = np.zeros_like(m)
    h, w = m.shape
    ys = slice(max(0, dy), h + min(0, dy))
    yd = slice(max(0, -dy), h + min(0, -dy))
    xs = slice(max(0, dx), w + min(0, dx))
    xd = slice(max(0, -dx), w + min(0, -dx))
    o[ys, xs] = m[yd, xd]
    return o


def paint(cv, m, base, round_=0.5, tex=0.12, lit=1.3, dark=0.6, seed=0):
    """Fill mask m with base colour, shaded for volume."""
    base = np.array(base, np.float32)
    d = nd.distance_transform_edt(m)
    dm = d.max() if d.max() > 0 else 1
    r = np.sqrt(np.clip(d / dm, 0, 1))
    n = np.random.default_rng(seed or R.randrange(9999)).random(m.shape).astype(np.float32)
    col = base[None, None, :] * (1.0 - round_ * 0.5 + round_ * 0.5 * r[..., None]) * (1.0 - tex / 2 + tex * n[..., None])
    L = m & ~shift(m, 2, 2)
    D = m & ~shift(m, -2, -2)
    col[L] *= lit
    col[D] *= dark
    cv[m, :3] = np.clip(col[m], 0, 255)
    cv[m, 3] = 255


def outline(cv, c=(16, 12, 12)):
    a = cv[..., 3] > 0
    ring = nd.binary_dilation(a) & ~a
    cv[ring, :3] = c
    cv[ring, 3] = 255


def save(cv, name):
    Image.fromarray(np.clip(cv, 0, 255).astype(np.uint8)).save(f"{OUT}/{name}.png")


def shadow(cv, cx, cy, rx, ry, a=110):
    m = ell_mask(cv.shape[1], cv.shape[0], cx, cy, rx, ry) & (cv[..., 3] == 0)
    cv[m] = [0, 0, 0, a]


# ------------------------------------------------------------------ rock
def stalag(name, w, h, col, bands=True):
    cv = canvas(w + 4, h + 4)
    cx = (w + 4) / 2
    pts = [(cx - w / 2, h + 1), (cx - w * 0.32, h * 0.55), (cx - w * 0.12, h * 0.15), (cx + 0.5, 1), (cx + w * 0.16, h * 0.3), (cx + w * 0.36, h * 0.62), (cx + w / 2, h + 1)]
    m = poly_mask(w + 4, h + 4, pts)
    paint(cv, m, col, 0.9, 0.18)
    if bands:
        for y in range(4, h, 5):
            row = m[y]
            cv[y, row, :3] *= 0.78
    # drip highlights
    for i in range(3):
        x = int(cx + R.uniform(-w * 0.2, w * 0.1))
        for y in range(int(h * 0.25), int(h * 0.8)):
            if m[y, x]:
                cv[y, x, :3] = np.minimum(255, cv[y, x, :3] * 1.25)
    outline(cv)
    shadow(cv, cx + 2, h + 1, w * 0.7, 3)
    save(cv, name)


stalag("stalag_a", 16, 30, (104, 92, 80))
stalag("stalag_b", 22, 40, (94, 86, 82))
stalag("stalag_c", 11, 20, (110, 98, 86))


def basalt():
    w, h = 30, 40
    cv = canvas(w, h)
    for (x0, top, ww) in ((3, 12, 9), (11, 4, 9), (19, 16, 8)):
        body = rect_mask(w, h, x0, top + 3, x0 + ww, h - 3)
        paint(cv, body, (52, 46, 48), 0.6, 0.15)
        topm = ell_mask(w, h, x0 + ww / 2, top + 3, ww / 2, 2.6)
        paint(cv, topm, (98, 88, 86), 0.2, 0.1)
        for y in range(top + 8, h - 4, 6):
            cv[y, x0:x0 + ww, :3] *= 0.7
        # a vein of ember in the crack
        cv[top + 10:h - 6, x0 + ww - 1, :3] = [180, 70, 20]
    outline(cv)
    shadow(cv, 15, h - 3, 14, 3)
    save(cv, "basalt")


basalt()


def rubble():
    w, h = 60, 44
    cv = canvas(w, h)
    rocks = [(14, 32, 11, 9), (30, 34, 12, 9), (46, 32, 11, 9), (22, 22, 10, 8), (38, 22, 10, 8), (30, 12, 9, 7), (8, 38, 6, 5), (52, 38, 6, 5), (44, 12, 6, 5), (17, 13, 5, 4)]
    for i, (cx, cy, rx, ry) in enumerate(rocks):
        m = ell_mask(w, h, cx, cy, rx, ry)
        paint(cv, m, (92 - i * 2, 84 - i * 2, 76 - i), 0.8, 0.2, seed=40 + i)
        # cracks
        cv[cy, cx - rx // 2:cx, :3] *= 0.6
    for i in range(10):
        x, y = R.randint(4, w - 5), R.randint(30, h - 3)
        cv[y:y + 2, x:x + 2] = [120, 108, 96, 255]
    # a broken beam sticking out
    m = poly_mask(w, h, [(36, 6), (40, 4), (54, 24), (50, 26)])
    paint(cv, m, (92, 64, 40), 0.3, 0.2)
    outline(cv)
    save(cv, "rubble")


rubble()

# ------------------------------------------------------------------ glow things
def shroom(name, cap, glow, w=34, h=42):
    cv = canvas(w, h)
    cx = w / 2
    stalk = poly_mask(w, h, [(cx - 3, h - 2), (cx - 4, h * 0.55), (cx - 2, h * 0.38), (cx + 2, h * 0.38), (cx + 4, h * 0.55), (cx + 3, h - 2)])
    paint(cv, stalk, (200, 196, 176), 0.8, 0.12)
    # skirt ring
    ring = ell_mask(w, h, cx, h * 0.55, 5, 1.6)
    paint(cv, ring, (220, 214, 196), 0.3, 0.1)
    capm = ell_mask(w, h, cx, h * 0.33, w / 2 - 1, h * 0.22) & (np.mgrid[0:h, 0:w][0] < h * 0.38)
    paint(cv, capm, cap, 0.9, 0.12, lit=1.4, dark=0.55)
    under = ell_mask(w, h, cx, h * 0.38, w / 2 - 3, 2.2)
    paint(cv, under, tuple(c * 0.45 for c in cap), 0.2, 0.2)
    # glowing spots
    for i in range(7):
        a = R.uniform(math.pi * 1.05, math.pi * 1.95)
        rr = R.uniform(0.3, 0.85)
        x = int(cx + math.cos(a) * (w / 2 - 3) * rr)
        y = int(h * 0.33 + math.sin(a) * h * 0.2 * rr)
        cv[y:y + 2, x:x + 2] = [*glow, 255]
    outline(cv, (10, 12, 16))
    shadow(cv, cx + 1, h - 2, 7, 2)
    save(cv, name)


shroom("shroom_a", (40, 140, 132), (170, 255, 236))


def shroom_cluster():
    w, h = 26, 26
    cv = canvas(w, h)
    for (cx, base, sh, cr) in ((8, 24, 12, 6), (17, 25, 16, 7), (21, 24, 8, 4)):
        st = rect_mask(w, h, cx - 1, base - sh, cx + 2, base)
        paint(cv, st, (196, 186, 200), 0.5, 0.1)
        capm = ell_mask(w, h, cx + 0.5, base - sh, cr, cr * 0.6) & (np.mgrid[0:h, 0:w][0] <= base - sh + 1)
        paint(cv, capm, (130, 60, 170), 0.9, 0.12, lit=1.45)
        cv[int(base - sh - cr * 0.3), int(cx - 1):int(cx + 2)] = [240, 170, 255, 255]
    outline(cv, (12, 8, 16))
    shadow(cv, 14, 24, 11, 2)
    save(cv, "shroom_b")


shroom_cluster()


def crystal(name, col):
    w, h = 26, 32
    cv = canvas(w, h)
    col = np.array(col, np.float32)
    for (bx, by, ww, hh, lean) in ((7, 30, 6, 18, -3), (13, 31, 7, 27, 0), (19, 30, 6, 16, 4), (10, 31, 4, 10, -5), (17, 31, 4, 9, 6)):
        tip = (bx + lean, by - hh)
        left = [(bx - ww / 2, by), (bx - ww / 2 + lean * 0.7, by - hh * 0.78), tip, (bx + lean * 0.5, by)]
        right = [(bx + lean * 0.5, by), tip, (bx + ww / 2 + lean * 0.7, by - hh * 0.78), (bx + ww / 2, by)]
        for pts, k in ((left, 0.55), (right, 1.05)):
            m = poly_mask(w, h, pts)
            cv[m, :3] = np.clip(col * k, 0, 255)
            cv[m, 3] = 255
        # bright edge
        for i in range(int(hh * 0.8)):
            y = int(by - i)
            x = int(bx + lean * 0.5 * (i / hh) * 2)
            if 0 <= x < w and 0 <= y < h:
                cv[y, x, :3] = np.clip(col * 1.6 + 40, 0, 255)
    outline(cv, (14, 12, 22))
    shadow(cv, 13, 30, 11, 2)
    save(cv, name)


crystal("crystal_t", (90, 200, 230))
crystal("crystal_v", (170, 100, 230))


def roots():
    w, h = 30, 22
    cv = canvas(w, h)
    stump = poly_mask(w, h, [(9, 20), (10, 8), (13, 5), (18, 5), (21, 8), (22, 20)])
    paint(cv, stump, (78, 60, 46), 0.6, 0.2)
    top = ell_mask(w, h, 15.5, 6, 5, 2)
    paint(cv, top, (120, 96, 70), 0.2, 0.2)
    for (x0, y0, x1, y1) in ((10, 18, 2, 21), (21, 18, 29, 21), (12, 20, 7, 21), (20, 20, 24, 21)):
        m = poly_mask(w, h, [(x0, y0 - 1), (x1, y1 - 1), (x1, y1), (x0, y0 + 1)])
        paint(cv, m, (70, 54, 40), 0.2, 0.2)
    outline(cv)
    save(cv, "roots")


roots()

# ------------------------------------------------------------------ goblin camp
def tent(name, hide, trim):
    w, h = 60, 50
    cv = canvas(w, h)
    body = poly_mask(w, h, [(4, h - 3), (30, 8), (56, h - 3)])
    paint(cv, body, hide, 0.4, 0.22, lit=1.2, dark=0.7)
    # patches of other hides, stitched
    for i in range(6):
        x, y = R.randint(16, 42), R.randint(20, h - 10)
        m = rect_mask(w, h, x, y, x + R.randint(5, 9), y + R.randint(4, 7)) & body
        cv[m, :3] = np.array(trim) * (0.9 + 0.2 * R.random())
        for xx in range(x, x + 9, 2):
            if 0 <= xx < w and m[y].any():
                cv[y, xx, :3] = [40, 30, 22]
    # right half in shadow
    yy, xx = np.mgrid[0:h, 0:w]
    sh = body & (xx > 30 + (yy - 8) * 0.05)
    cv[sh, :3] *= 0.78
    door = poly_mask(w, h, [(22, h - 3), (30, 22), (38, h - 3)])
    cv[door] = [14, 10, 10, 255]
    flap = poly_mask(w, h, [(30, 22), (38, h - 3), (42, h - 3)])
    paint(cv, flap, tuple(c * 0.8 for c in hide), 0.3, 0.2)
    # poles crossing at the top
    for (a, b) in (((26, 1), (33, 14)), ((34, 1), (27, 14))):
        m = poly_mask(w, h, [a, (a[0] + 2, a[1]), (b[0] + 2, b[1]), b])
        paint(cv, m, (110, 82, 52), 0.3, 0.2)
    # a skull on the ridge
    sk = ell_mask(w, h, 30, 12, 3, 2.6)
    paint(cv, sk, (210, 200, 176), 0.5, 0.05)
    cv[12, 28] = cv[12, 31] = [20, 14, 12, 255]
    outline(cv)
    shadow(cv, 30, h - 3, 28, 3)
    save(cv, name)


tent("tent_a", (118, 92, 66), (90, 70, 52))
tent("tent_b", (96, 84, 70), (128, 104, 70))


def drum():
    w, h = 26, 26
    cv = canvas(w, h)
    body = rect_mask(w, h, 4, 8, 22, 23) | ell_mask(w, h, 13, 23, 9, 2.5)
    paint(cv, body, (120, 46, 36), 0.7, 0.15)
    for i, x in enumerate(range(5, 22, 3)):
        cv[10 + (i % 2) * 8:12 + (i % 2) * 8, x:x + 3, :3] = [200, 180, 140]
        cv[12:20, x, :3] = [180, 160, 120]
    top = ell_mask(w, h, 13, 8, 9, 3)
    paint(cv, top, (196, 168, 128), 0.3, 0.12)
    for (x0, y0, x1, y1) in ((16, 1, 20, 7), (20, 3, 24, 9)):
        m = poly_mask(w, h, [(x0, y0), (x0 + 1, y0), (x1 + 1, y1), (x1, y1)])
        paint(cv, m, (220, 214, 196), 0.2, 0.05)
    outline(cv)
    shadow(cv, 13, 24, 11, 2)
    save(cv, "drum")


drum()


def totem():
    w, h = 18, 50
    cv = canvas(w, h)
    pole = rect_mask(w, h, 7, 10, 11, h - 2)
    paint(cv, pole, (96, 70, 46), 0.6, 0.25)
    for y, c in ((14, (210, 200, 176)), (26, (210, 200, 176)), (38, (150, 40, 32))):
        m = ell_mask(w, h, 9, y, 5, 4.5)
        paint(cv, m, c, 0.7, 0.1)
        cv[y - 1, 7] = cv[y - 1, 10] = [16, 10, 10, 255]
        cv[y + 2, 8:10] = [30, 20, 16, 255]
    # horns
    for pts in ([(5, 12), (1, 4), (3, 3), (7, 10)], [(13, 12), (17, 4), (15, 3), (11, 10)]):
        m = poly_mask(w, h, pts)
        paint(cv, m, (226, 214, 186), 0.3, 0.05)
    # red paint smears
    cv[30:34, 7:11, :3] *= np.array([1.4, 0.5, 0.5])
    # feathers / rags
    for x, y in ((12, 20), (5, 32)):
        m = poly_mask(w, h, [(x, y), (x + 4, y + 6), (x + 2, y + 7)])
        paint(cv, m, (140, 30, 26), 0.2, 0.2)
    outline(cv)
    shadow(cv, 9, h - 2, 7, 2)
    save(cv, "totem")


totem()


def rack():
    w, h = 32, 30
    cv = canvas(w, h)
    for x in (4, 26):
        paint(cv, rect_mask(w, h, x, 6, x + 3, h - 2), (96, 70, 46), 0.4, 0.25)
    paint(cv, rect_mask(w, h, 2, 9, 30, 12), (110, 80, 50), 0.4, 0.25)
    for i, x in enumerate((9, 14, 19, 23)):
        blade = poly_mask(w, h, [(x, 12), (x + 2, 12), (x + 3 if i % 2 else x + 1, 26), (x + 1, 28)])
        paint(cv, blade, (150, 150, 156) if i % 2 == 0 else (120, 96, 80), 0.4, 0.2, lit=1.5)
        cv[10:13, x:x + 3] = [70, 50, 34, 255]
    sp = poly_mask(w, h, [(15, 0), (17, 0), (17, 9), (15, 9)])
    paint(cv, sp, (160, 160, 166), 0.2, 0.1)
    outline(cv)
    shadow(cv, 16, h - 2, 14, 2)
    save(cv, "rack")


rack()


def crates():
    w, h = 24, 26
    cv = canvas(w, h)
    for (x0, y0, s) in ((2, 12, 12), (11, 14, 11), (6, 2, 11)):
        front = rect_mask(w, h, x0, y0 + 3, x0 + s, y0 + s)
        paint(cv, front, (120, 86, 52), 0.2, 0.25)
        top = rect_mask(w, h, x0, y0, x0 + s, y0 + 3)
        paint(cv, top, (156, 116, 72), 0.1, 0.2)
        cv[y0 + 3:y0 + s, x0 + s // 2, :3] *= 0.6
        for k in range(s - 3):
            y = y0 + 3 + k
            x = x0 + int(k * s / (s - 3))
            if x < x0 + s:
                cv[y, x, :3] *= 0.7
    outline(cv)
    shadow(cv, 12, 25, 11, 2)
    save(cv, "crates")


crates()


def barrel():
    w, h = 16, 20
    cv = canvas(w, h)
    body = ell_mask(w, h, 8, 11, 6.5, 8.5) & rect_mask(w, h, 0, 4, w, 19)
    paint(cv, body, (112, 76, 46), 0.9, 0.2)
    for y in (6, 15):
        cv[y][body[y]] = [60, 56, 56, 255]
    top = ell_mask(w, h, 8, 4.5, 5.5, 2)
    paint(cv, top, (88, 60, 38), 0.2, 0.2)
    outline(cv)
    save(cv, "barrel")


barrel()


def banner():
    w, h = 22, 50
    cv = canvas(w, h)
    paint(cv, rect_mask(w, h, 3, 2, 5, h - 2), (96, 70, 46), 0.3, 0.2)
    paint(cv, rect_mask(w, h, 3, 4, 20, 6), (96, 70, 46), 0.3, 0.2)
    cloth = poly_mask(w, h, [(5, 6), (19, 6), (19, 30), (16, 26), (13, 33), (10, 27), (7, 31), (5, 28)])
    paint(cv, cloth, (130, 22, 24), 0.4, 0.2, lit=1.2)
    # crude skull sigil
    sk = ell_mask(w, h, 12, 15, 4, 3.5)
    paint(cv, sk, (216, 204, 176), 0.3, 0.05)
    cv[15, 10] = cv[15, 13] = [40, 10, 10, 255]
    cv[19, 10:15] = [216, 204, 176, 255]
    outline(cv)
    save(cv, "banner")


banner()


def brazier():
    w, h = 18, 26
    cv = canvas(w, h)
    for pts in ([(4, 25), (6, 25), (9, 12), (8, 12)], [(14, 25), (12, 25), (9, 12), (10, 12)], [(8, 25), (10, 25), (10, 12), (8, 12)]):
        paint(cv, poly_mask(w, h, pts), (60, 56, 56), 0.3, 0.1)
    bowl = ell_mask(w, h, 9, 11, 8, 4) & (np.mgrid[0:h, 0:w][0] >= 9)
    paint(cv, bowl, (74, 66, 64), 0.7, 0.1)
    coals = ell_mask(w, h, 9, 9.5, 6.5, 1.8)
    cv[coals] = [255, 120, 30, 255]
    cv[coals & (np.random.default_rng(3).random((h, w)) < 0.4)] = [120, 30, 10, 255]
    outline(cv)
    save(cv, "brazier")


brazier()


def cart():
    w, h = 30, 24
    cv = canvas(w, h)
    body = poly_mask(w, h, [(2, 6), (28, 6), (25, 18), (5, 18)])
    paint(cv, body, (96, 70, 60), 0.4, 0.25)
    for y in (8, 15):
        cv[y][body[y]] = [60, 56, 58, 255]
    ore = ell_mask(w, h, 15, 6, 12, 3.5) & (np.mgrid[0:h, 0:w][0] <= 6)
    paint(cv, ore, (70, 64, 66), 0.8, 0.4)
    for x, y in ((9, 4), (15, 3), (21, 5)):
        cv[y:y + 2, x:x + 2] = [200, 160, 60, 255]
    for x in (8, 22):
        wh = ell_mask(w, h, x, 19, 3.5, 3.5)
        paint(cv, wh, (50, 46, 46), 0.8, 0.1)
        cv[19, x] = [140, 130, 120, 255]
    outline(cv)
    shadow(cv, 15, 22, 13, 2)
    save(cv, "cart")


cart()


def post():
    w, h = 22, 46
    cv = canvas(w, h)
    paint(cv, rect_mask(w, h, 4, 4, 9, h - 2), (104, 74, 46), 0.5, 0.3)
    paint(cv, rect_mask(w, h, 2, 4, 18, 8), (96, 68, 42), 0.4, 0.3)
    cv[14:h - 3:6, 4:9, :3] *= 0.7
    # hook and lantern
    cv[8:14, 15] = [50, 46, 46, 255]
    lan = rect_mask(w, h, 12, 14, 19, 22)
    paint(cv, lan, (60, 56, 56), 0.2, 0.1)
    cv[16:21, 13:18] = [255, 196, 90, 255]
    cv[17:20, 14:17] = [255, 240, 180, 255]
    outline(cv)
    shadow(cv, 7, h - 2, 5, 2)
    save(cv, "post")


post()


def chains():
    w, h = 16, 30
    cv = canvas(w, h)
    paint(cv, rect_mask(w, h, 6, 2, 10, h - 2), (90, 66, 44), 0.5, 0.3)
    for x0 in (3, 12):
        for y in range(6, 22, 3):
            cv[y:y + 2, x0:x0 + 2] = [120, 120, 126, 255]
            cv[y, x0] = [170, 170, 176, 255]
    cv[22:25, 1:5] = [140, 140, 146, 255]
    cv[22:25, 11:15] = [140, 140, 146, 255]
    outline(cv)
    save(cv, "chains")


chains()

# ------------------------------------------------------------------ ways in and out
def stairs():
    w, h = 48, 46
    cv = canvas(w, h)
    # the rock cut, then steps rising into the dark, sunlight from the top
    cut = poly_mask(w, h, [(4, h - 1), (10, 2), (38, 2), (44, h - 1)])
    paint(cv, cut, (40, 36, 32), 0.4, 0.2, lit=1.0, dark=1.0)
    for i in range(9):
        y = h - 2 - i * 5
        x0 = 8 + i * 1.0
        x1 = 40 - i * 1.0
        m = rect_mask(w, h, int(x0), y - 4, int(x1), y)
        k = 1.0 + i * 0.06
        paint(cv, m, (100 * k, 94 * k, 82 * k), 0.2, 0.15, lit=1.2, dark=0.85)
        cv[y - 4, int(x0):int(x1), :3] = np.minimum(255, np.array([150, 142, 124]) * k)
    # light from the surface
    yy, xx = np.mgrid[0:h, 0:w]
    g = np.clip(1.0 - yy / h, 0, 1) ** 2 * cut
    cv[..., :3] = np.minimum(255, cv[..., :3] + g[..., None] * np.array([90, 92, 70]))
    # a rope along the side
    for y in range(4, h - 2):
        x = int(10 + (h - y) * 0.12 + math.sin(y * 0.4))
        cv[y, x] = [150, 120, 80, 255]
    outline(cv)
    save(cv, "stairs")


stairs()


def ladder():
    w, h = 24, 56
    cv = canvas(w, h)
    hole = ell_mask(w, h, 12, 6, 11, 6)
    cv[hole] = [200, 210, 170, 255]
    cv[ell_mask(w, h, 12, 6, 8, 4)] = [240, 246, 220, 255]
    for x in (6, 17):
        for y in range(4, h - 2):
            xx = x + int(math.sin(y * 0.3) * 0.6)
            cv[y, xx] = [150, 116, 72, 255]
            cv[y, xx + 1] = [100, 76, 46, 255]
    for y in range(10, h - 3, 6):
        cv[y, 6:19] = [140, 104, 64, 255]
        cv[y + 1, 6:19] = [86, 62, 40, 255]
    outline(cv)
    save(cv, "ladder")


ladder()


# ------------------------------------------------------------------ cages (back plate + front bars)
def cage():
    w, h = 34, 46
    back = canvas(w, h)
    floor = ell_mask(w, h, 17, 40, 15, 4)
    paint(back, floor, (60, 54, 52), 0.5, 0.2)
    for x in range(4, 31, 5):
        back[8:40, x, :3] = [54, 52, 56]
        back[8:40, x, 3] = 255
    top = ell_mask(w, h, 17, 8, 15, 4)
    paint(back, top, (70, 66, 70), 0.5, 0.1)
    straw = ell_mask(w, h, 17, 40, 11, 2.5)
    back[straw, :3] = [120, 96, 52]
    save(back, "cage_back")

    def front(open_):
        cv = canvas(w, h)
        # roof dome and rings
        dome = ell_mask(w, h, 17, 7, 16, 6) & (np.mgrid[0:h, 0:w][0] <= 8)
        paint(cv, dome, (84, 80, 86), 0.7, 0.1, lit=1.5)
        ring = ell_mask(w, h, 17, 8, 16, 3.4) & ~ell_mask(w, h, 17, 8, 14, 2.2)
        paint(cv, ring, (96, 90, 96), 0.3, 0.1, lit=1.5)
        cv[0:3, 16:18] = [90, 86, 90, 255]
        base = ell_mask(w, h, 17, 41, 16, 3.6) & ~ell_mask(w, h, 17, 41, 14, 2.2)
        paint(cv, base, (80, 76, 80), 0.3, 0.1, lit=1.4)
        xs = list(range(3, 32, 4))
        for i, x in enumerate(xs):
            if open_ and 10 <= x <= 24:
                continue
            for y in range(10, 41):
                cv[y, x] = [112, 108, 116, 255]
                cv[y, x + 1] = [54, 50, 56, 255]
        # mid band
        for y in (24,):
            for x in range(2, 33):
                if not (open_ and 10 <= x <= 25):
                    cv[y, x] = [104, 100, 108, 255]
        if open_:
            # the door torn off, hanging on one hinge
            for k, x in enumerate(range(26, 34)):
                for y in range(14 + k, 40 + k // 2):
                    if (x - 26) % 3 == 0 and y < h:
                        cv[y, x] = [104, 100, 108, 255]
        else:
            # the lock
            lk = rect_mask(w, h, 15, 22, 20, 28)
            paint(cv, lk, (150, 120, 50), 0.4, 0.1, lit=1.5)
            cv[24, 17] = [20, 14, 10, 255]
        outline(cv, (14, 12, 16))
        save(cv, "cage_open" if open_ else "cage_front")

    front(False)
    front(True)


cage()
print("props written")
