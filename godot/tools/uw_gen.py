"""The Underworld: the goblin warrens beneath the Mire of Whispers (Mission I, "The Lost Soldiers").

Writes
  assets/underworld/uw_bg.png    the whole level painted once (floors, cliff faces, rock, lava, water,
                                 chasm, rope bridge, rails, decals) - 2048 x 1536
  assets/underworld/uw_grid.png  one pixel per 16 px tile: 0 rock, 1 floor, 2 lava, 3 water, 4 chasm
  assets/underworld/uw_lava.png  lava / water mask at 1/4 scale for the animated glow shader
  assets/underworld/uw.json      spawn points, props, lights, cages, enemies, path of the escape
Props (things Kael walks behind) are separate sprites: tools/uw_props.py.
"""
import json
import math
import random
import numpy as np
import cv2
from PIL import Image
from scipy import ndimage as nd

T = 16
TW, TH = 128, 96
W, H = TW * T, TH * T
FACE = 30
rng = np.random.default_rng(11)
R = random.Random(11)
OUT = "assets/underworld"

# ------------------------------------------------------------------ layout (tile coords)
# name, cx, cy, rx, ry
CH = {
    "entry":  (64, 85, 10, 6),
    "grotto": (35, 69, 13, 9),
    "niche":  (15, 53, 5, 4),
    "lava":   (70, 52, 19, 9),
    "camp":   (37, 29, 16, 11),
    "den":    (62, 21, 6, 5),
    "prison": (87, 17, 14, 7),
    "shaft1": (110, 31, 6, 5),
    "crev":   (108, 44, 9, 5),
    "shaft2": (104, 59, 7, 5),
    "exit":   (114, 82, 8, 6),
}
TUN = [
    ([(56, 86), (48, 80), (40, 76)], 3.2, "entry"),
    ([(44, 63), (52, 60), (58, 57)], 3.0, "grotto"),
    ([(25, 65), (19, 57)], 2.4, "grotto"),
    ([(65, 44), (60, 38), (51, 34)], 3.0, "lava"),
    ([(52, 24), (58, 22)], 2.6, "camp"),
    ([(67, 20), (74, 18)], 2.6, "den"),
    ([(100, 17), (106, 22), (110, 27)], 3.0, "escape"),
    ([(110, 35), (109, 40)], 3.2, "escape"),
    ([(108, 48), (106, 54)], 3.2, "escape"),
    ([(104, 63), (108, 70), (112, 77)], 3.2, "escape"),
]
REGION_COL = {
    # floor base, face base, rock top
    "entry":  ((74, 70, 58), (70, 66, 56), (34, 32, 28)),
    "grotto": ((52, 60, 66), (56, 58, 70), (26, 28, 34)),
    "niche":  ((60, 62, 70), (58, 58, 70), (28, 28, 34)),
    "lava":   ((58, 46, 42), (66, 50, 44), (30, 24, 22)),
    "camp":   ((84, 66, 48), (74, 62, 50), (34, 30, 26)),
    "den":    ((80, 64, 48), (72, 60, 48), (34, 30, 26)),
    "prison": ((66, 60, 58), (68, 62, 60), (30, 28, 28)),
    "escape": ((70, 62, 52), (70, 64, 54), (32, 30, 26)),
    "shaft1": ((70, 62, 52), (70, 64, 54), (32, 30, 26)),
    "crev":   ((64, 60, 58), (66, 62, 60), (30, 28, 28)),
    "shaft2": ((70, 62, 52), (70, 64, 54), (32, 30, 26)),
    "exit":   ((66, 70, 56), (66, 68, 56), (30, 32, 28)),
}
RNAMES = list(REGION_COL.keys())


def vnoise(w, h, cell, seed):
    g = np.random.default_rng(seed).random((h // cell + 3, w // cell + 3)).astype(np.float32)
    big = cv2.resize(g, ((g.shape[1]) * cell, (g.shape[0]) * cell), interpolation=cv2.INTER_CUBIC)
    return big[cell:cell + h, cell:cell + w]


def fbm(w, h, cell, seed, oct=4):
    v = np.zeros((h, w), np.float32)
    a, tot = 1.0, 0.0
    for o in range(oct):
        c = max(1, cell >> o)
        v += a * vnoise(w, h, c, seed + o * 17)
        tot += a
        a *= 0.5
    return v / tot


# ------------------------------------------------------------------ carve (continuous field at pixel level)
yy_, xx_ = np.mgrid[0:H, 0:W].astype(np.float32)
TX, TY = (xx_ + 0.5) / T, (yy_ + 0.5) / T
wob = fbm(W, H, 40, 3, 3)
wob2 = fbm(W, H, 12, 4, 2)
FIELD = np.full((H, W), 9.0, np.float32)      # < 1 is open
REGF = np.full((H, W), -1, np.int16)
best = np.full((H, W), 9.0, np.float32)


def put(v, name):
    global FIELD
    ri = RNAMES.index(name)
    m = v < best
    best[m] = v[m]
    REGF[m] = ri
    FIELD = np.minimum(FIELD, v)


for n, (cx, cy, rx, ry) in CH.items():
    dx, dy = (TX - cx) / rx, (TY - cy) / ry
    a = np.arctan2(dy, dx)
    rr = 1.0 + 0.16 * np.sin(a * 3 + cx) + 0.1 * np.sin(a * 5 + cy) + 0.07 * np.sin(a * 9 + cx * 0.3)
    v = np.sqrt(dx * dx + dy * dy) / rr + (wob - 0.5) * 0.35 + (wob2 - 0.5) * 0.12
    put(v, n)
for pts, w, n in TUN:
    dmin = np.full((H, W), 99.0, np.float32)
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        vx, vy = bx - ax, by - ay
        L2 = vx * vx + vy * vy
        t = np.clip(((TX - ax) * vx + (TY - ay) * vy) / L2, 0, 1)
        d = np.hypot(TX - (ax + vx * t), TY - (ay + vy * t))
        dmin = np.minimum(dmin, d)
    v = dmin / (w * 0.78) + (wob - 0.5) * 0.45 + (wob2 - 0.5) * 0.15
    put(v, n)
O = FIELD < 1.0
O[:3 * T] = False; O[-2 * T:] = False; O[:, :2 * T] = False; O[:, -2 * T:] = False
# tiles: walkable when the tile is (almost) all open
ot = cv2.resize(O.astype(np.float32), (TW, TH), interpolation=cv2.INTER_AREA)
G = (ot > 0.72).astype(np.uint8)
REG = cv2.resize(REGF.astype(np.float32), (TW, TH), interpolation=cv2.INTER_NEAREST).astype(np.int16)
REG[G == 0] = -1
LAVA_Y = lambda x: 52.0 + 1.6 * math.sin(x * 0.33) + 0.8 * math.sin(x * 0.71 + 1.0)
li = RNAMES.index("lava")
lav_f = (np.abs(TY - (52.0 + 1.6 * np.sin(TX * 0.33) + 0.8 * np.sin(TX * 0.71 + 1.0))) / 2.1 + (wob2 - 0.5) * 0.5) < 1.0
lav_f &= ~((TX > 67.6) & (TX < 72.2))
lav_f |= (((TX - 84) / 3.2) ** 2 + ((TY - 58) / 2.1) ** 2 + (wob2 - 0.5) * 0.6) < 1.0
lav_f &= (REGF == li) & O
wat_f = ((((TX - 28) / 5.5) ** 2 + ((TY - 72) / 3.2) ** 2) + (wob2 - 0.5) * 0.5 < 1.0) & O
ci = RNAMES.index("crev")
ch_f = ((np.abs(TY - (44 + 0.8 * np.sin(TX * 0.6))) / 1.5 + (wob2 - 0.5) * 0.5) < 1.0) & (REGF == ci) & O
BRIDGE = (107 * T, 110 * T, 42 * T, 46 * T + 8)
bx0, bx1, by0, by1 = BRIDGE
ch_f[by0 - 8:by1 + 8, bx0:bx1] = False
LAVA, WATER, CHASM = lav_f, wat_f, ch_f
# tiles touched by lava / water / chasm are solid (code 2/3/4)
for m, code in ((LAVA, 2), (WATER, 3), (CHASM, 4)):
    tt = cv2.resize(m.astype(np.float32), (TW, TH), interpolation=cv2.INTER_AREA) > 0.08
    G[tt & (ot > 0.3)] = code
edge_n = fbm(W, H, 24, 5, 3)
walk_t = None

# region per pixel (nearest open tile's region)
src = REGF.copy()
src[~O] = -1
small = cv2.resize(src.astype(np.float32), (W // 4, H // 4), interpolation=cv2.INTER_NEAREST).astype(np.int16)
idx = nd.distance_transform_edt(small < 0, return_distances=False, return_indices=True)
small = small[idx[0], idx[1]]
RP = cv2.resize(small.astype(np.float32), (W, H), interpolation=cv2.INTER_NEAREST).astype(np.int16)
RP[O & (REGF >= 0)] = REGF[O & (REGF >= 0)]

# face depth: rock pixels with open ground straight below
fd = np.zeros((H, W), np.int16)
for k in range(1, FACE + 1):
    below = np.zeros_like(O)
    below[:-k] = O[k:]
    m = below & ~O & (fd == 0)
    fd[m] = k
FACEM = fd > 0
ROCK = ~O & ~FACEM
d_open = nd.distance_transform_edt(~O)          # in rock: how far from the cave
d_wall = nd.distance_transform_edt(O)           # in the cave: how far from rock

img = np.zeros((H, W, 3), np.float32)


def rcol(i, k):
    return np.array(REGION_COL[RNAMES[i]][k], np.float32)


base_f = np.zeros((H, W, 3), np.float32)
base_w = np.zeros((H, W, 3), np.float32)
base_r = np.zeros((H, W, 3), np.float32)
for i, n in enumerate(RNAMES):
    m = RP == i
    base_f[m] = rcol(i, 0)
    base_w[m] = rcol(i, 1)
    base_r[m] = rcol(i, 2)
# soften the region seams
base_f = cv2.GaussianBlur(base_f, (0, 0), 14)
base_w = cv2.GaussianBlur(base_w, (0, 0), 14)
base_r = cv2.GaussianBlur(base_r, (0, 0), 14)

n_lo = fbm(W, H, 64, 21, 4)
n_mid = fbm(W, H, 12, 22, 3)
n_hi = rng.random((H, W)).astype(np.float32)

# ---- rock tops: dark, fractured, sinking into black away from the cave
rock = base_r * (0.75 + 0.5 * n_lo[..., None]) * (0.85 + 0.3 * n_mid[..., None])
cr = (np.abs(fbm(W, H, 18, 31, 3) - 0.5) < 0.012)
rock[cr] *= 0.55
fall = np.clip(1.0 - (d_open - 2) / 70.0, 0.08, 1.0)
rock *= fall[..., None]
# rim light along the lip of every cliff and cave edge
rim = (d_open > 0) & (d_open < 3.0)
rock[rim] = rock[rim] * 0.6 + np.array([96, 90, 82], np.float32) * 0.4 * (1.0 + 0.2 * n_mid[rim][..., None])
img[ROCK] = rock[ROCK]

# ---- cliff faces: strata, vertical fractures, light from above, shade at the foot
fy = np.arange(H, dtype=np.float32)[:, None].repeat(W, 1)
strata = np.sin((fy + n_lo * 40.0 + n_mid * 6.0) * 0.55) * 0.5 + 0.5
vfr = fbm(W, H, 4, 41, 2)
xs = np.arange(W, dtype=np.float32)[None, :].repeat(H, 0)
blocks = np.sin(xs * 0.21 + n_lo * 9.0) * 0.5 + 0.5
face = base_w * (0.72 + 0.22 * strata[..., None] + 0.16 * n_mid[..., None])
dep = fd.astype(np.float32)
topk = np.clip((dep - FACE + 6) / 6.0, 0, 1)            # near the lip: lit
footk = np.clip((6 - dep) / 6.0, 0, 1)                  # near the floor: shadow
face *= (1.0 + 0.35 * topk[..., None] - 0.45 * footk[..., None])
face[(vfr < 0.22) & FACEM] *= 0.62
face[(np.abs(blocks - 0.5) < 0.04) & FACEM & (dep < FACE - 3)] *= 0.7
face[(np.abs(strata - 0.5) < 0.06)] *= 0.82
# the lip itself
lip = FACEM & (dep >= FACE - 1)
face[lip] = face[lip] * 0.5 + np.array([120, 112, 100], np.float32) * 0.5
img[FACEM] = face[FACEM]

# ---- floors
fl = base_f * (0.78 + 0.32 * n_lo[..., None]) * (0.9 + 0.18 * n_mid[..., None]) * (0.96 + 0.08 * n_hi[..., None])
# flagstones in the prison, packed earth and straw in the camp
pr = RP == RNAMES.index("prison")
gx = (xs + (n_mid * 6).astype(np.int32)) % 22
gy = (fy + (n_mid * 5).astype(np.int32)) % 16
seam = (gx < 1.2) | (gy < 1.2)
fl[pr & seam] *= 0.62
camp = (RP == RNAMES.index("camp")) | (RP == RNAMES.index("den"))
straw = (fbm(W, H, 10, 51, 2) > 0.74) & camp
fl[straw] = fl[straw] * 0.72 + np.array([140, 112, 58], np.float32) * 0.28 * (0.8 + 0.4 * n_hi[straw][..., None])
dark = fbm(W, H, 90, 55, 3)
fl *= (0.78 + 0.4 * dark)[..., None]
# crack network
cra = (np.abs(fbm(W, H, 26, 61, 3) - 0.5) < 0.008) & O
fl[cra] *= 0.55
# ambient occlusion against the walls
ao = np.clip(d_wall / 14.0, 0, 1) ** 0.6
fl *= (0.45 + 0.55 * ao)[..., None]
img[O] = fl[O]

# ---- pebbles and stones
def pebble(cx, cy, rr, c, hl=1.25):
    y0, y1 = max(0, cy - rr - 1), min(H, cy + rr + 2)
    x0, x1 = max(0, cx - rr - 1), min(W, cx + rr + 2)
    for yy in range(y0, y1):
        for xx in range(x0, x1):
            dx, dy = (xx - cx) / rr, (yy - cy) / (rr * 0.75)
            dd = dx * dx + dy * dy
            if dd <= 1.0 and O[yy, xx] and not (LAVA[yy, xx] or WATER[yy, xx] or CHASM[yy, xx]):
                k = 1.0 + (hl - 1.0) * max(0.0, -dx * 0.6 - dy * 0.8) - 0.25 * dd
                img[yy, xx] = np.clip(np.array(c) * k, 0, 255)
            elif dd <= 1.6 and dy > 0 and O[yy, xx] and not LAVA[yy, xx]:
                img[yy, xx] *= 0.75


open_pts = np.argwhere(O & (d_wall > 3))
for i in range(5200):
    y, x = open_pts[R.randrange(len(open_pts))]
    b = base_f[y, x]
    pebble(int(x), int(y), R.choice([1, 1, 1, 2, 2, 3]), tuple(b * R.uniform(0.85, 1.35)))
# bigger rocks hugging the walls
wall_pts = np.argwhere(O & (d_wall > 1) & (d_wall < 6))
for i in range(900):
    y, x = wall_pts[R.randrange(len(wall_pts))]
    b = base_w[y, x]
    pebble(int(x), int(y), R.choice([3, 4, 5]), tuple(b * R.uniform(0.9, 1.25)))

# ---- lava: a crust of cooling plates over a molten glow
if LAVA.any():
    ln = fbm(W, H, 20, 71, 4)
    cells = fbm(W, H, 6, 72, 2)
    hot = np.clip((ln - 0.35) * 2.2, 0, 1)
    lav = np.zeros((H, W, 3), np.float32)
    lav[..., 0] = 200 + 55 * hot
    lav[..., 1] = 50 + 150 * hot ** 1.5
    lav[..., 2] = 10 + 60 * hot ** 3
    crust = (cells < 0.38) & (ln < 0.55)
    lav[crust] = np.array([46, 28, 24], np.float32) * (0.8 + 0.5 * n_mid[crust][..., None])
    dl = nd.distance_transform_edt(LAVA)
    edge = LAVA & (dl < 3)
    lav[edge] = lav[edge] * 0.5 + np.array([255, 210, 120], np.float32) * 0.5
    img[LAVA] = lav[LAVA]
    # the glow it throws on floor and walls
    d_l = nd.distance_transform_edt(~LAVA)
    g = np.clip(1.0 - d_l / 90.0, 0, 1) ** 2
    g[LAVA] = 0
    img += (g[..., None] * np.array([110, 40, 8], np.float32))

# ---- water: black-teal, a glint of the mushrooms on it
if WATER.any():
    wn = fbm(W, H, 10, 81, 3)
    wat = np.zeros((H, W, 3), np.float32)
    wat[...] = np.array([14, 30, 36], np.float32)
    wat *= (0.8 + 0.5 * wn[..., None])
    rip = (np.sin(xs * 0.5 + wn * 12) > 0.93)
    wat[rip] = np.array([60, 120, 130], np.float32)
    dw = nd.distance_transform_edt(WATER)
    shore = WATER & (dw < 2.5)
    wat[shore] = np.array([70, 96, 90], np.float32)
    img[WATER] = wat[WATER]

# ---- the crevasse: a cliff dropping into nothing
if CHASM.any():
    # depth below the top edge of the crack
    dc = np.zeros((H, W), np.float32)
    acc = np.zeros(W, np.float32)
    for y in range(H):
        row = CHASM[y]
        acc = np.where(row, acc + 1, 0)
        dc[y] = acc
    ch = np.zeros((H, W, 3), np.float32)
    k = np.clip(1.0 - dc / 20.0, 0, 1)
    ch[...] = (base_w * (0.4 + 0.5 * strata[..., None])) * k[..., None]
    ch += np.array([4, 4, 8], np.float32)
    img[CHASM] = ch[CHASM]

# ---- the rope bridge over the crevasse
for y in range(by0 - 4, by1 + 4):
    for x in range(bx0 + 3, bx1 - 3):
        if (y - by0) % 5 < 4:
            c = np.array([96, 66, 40], np.float32) * (0.85 + 0.3 * n_hi[y, x])
            if (y - by0) % 5 == 3:
                c *= 0.7
            img[y, x] = c
        else:
            img[y, x] = np.array([10, 8, 10])
for x in (bx0 + 3, bx1 - 4):
    img[by0 - 6:by1 + 6, x] = np.array([150, 120, 80])
    img[by0 - 6:by1 + 6, x + 1] = np.array([90, 70, 44])

# ---- mine rails along the escape (sleepers and two iron lines)
def polyline_pts(pts, step=2.0):
    out = []
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        L = math.hypot(bx - ax, by - ay)
        n = max(1, int(L / step))
        for i in range(n):
            t = i / n
            out.append((ax + (bx - ax) * t, ay + (by - ay) * t, (bx - ax) / L, (by - ay) / L))
    return out


RAIL = [(100, 17), (106, 22), (110, 28), (110, 35), (109, 41), (108, 47), (106, 54), (104, 59), (104, 63), (108, 70), (112, 77), (114, 81)]
rail_px = [(x * T + 8, y * T + 8) for x, y in RAIL]
for i, (x, y, dx, dy) in enumerate(polyline_pts(rail_px, 1.0)):
    nx, ny = -dy, dx
    if CHASM[int(y), int(x)]:
        continue
    if i % 9 < 3:
        for s in range(-7, 8):
            px_, py_ = int(x + nx * s), int(y + ny * s)
            if 0 <= px_ < W and 0 <= py_ < H and O[py_, px_]:
                img[py_, px_] = np.array([70, 50, 34]) * (0.9 + 0.2 * n_hi[py_, px_])
    for s in (-4, 4):
        px_, py_ = int(x + nx * s), int(y + ny * s)
        if 0 <= px_ < W and 0 <= py_ < H and O[py_, px_]:
            img[py_, px_] = np.array([120, 112, 108])
            if 0 <= py_ + 1 < H:
                img[py_ + 1, px_] = np.array([50, 44, 44])

# ---- decals
def splat(cx, cy, r, c, a=0.6, sq=0.7):
    for yy in range(int(cy - r), int(cy + r) + 1):
        for xx in range(int(cx - r), int(cx + r) + 1):
            if 0 <= xx < W and 0 <= yy < H and O[yy, xx] and not LAVA[yy, xx] and not WATER[yy, xx]:
                d = ((xx - cx) / r) ** 2 + ((yy - cy) / (r * sq)) ** 2
                if d < 1.0 and R.random() < 0.9 - d * 0.5:
                    img[yy, xx] = img[yy, xx] * (1 - a) + np.array(c) * a


def bone(cx, cy, ang, L=6):
    for s in range(-L, L + 1):
        x, y = int(cx + math.cos(ang) * s), int(cy + math.sin(ang) * s * 0.7)
        if 0 <= x < W and 0 <= y < H and O[y, x]:
            img[y, x] = np.array([170, 160, 140])
            if y + 1 < H:
                img[y + 1, x] = np.array([110, 100, 86])
    for e in (-L, L):
        x, y = int(cx + math.cos(ang) * e), int(cy + math.sin(ang) * e * 0.7)
        for ox, oy in ((0, -1), (0, 1), (1, 0), (-1, 0)):
            if 0 <= x + ox < W and 0 <= y + oy < H and O[y + oy, x + ox]:
                img[y + oy, x + ox] = np.array([180, 170, 150])


def skull(cx, cy):
    for yy in range(-3, 3):
        for xx in range(-3, 4):
            if xx * xx + yy * yy * 1.3 < 11 and O[cy + yy, cx + xx]:
                img[cy + yy, cx + xx] = np.array([206, 198, 176]) * (1.1 if yy < 0 else 0.85)
    img[cy - 1, cx - 2] = img[cy - 1, cx + 1] = np.array([20, 14, 12])
    img[cy + 1, cx] = np.array([40, 30, 26])


def region_pts(name, inner=3):
    i = RNAMES.index(name)
    return np.argwhere((RP == i) & O & (d_wall > inner) & ~LAVA & ~WATER & ~CHASM)


for name, nb, ns, nblood in (("camp", 18, 5, 6), ("den", 6, 2, 2), ("prison", 14, 6, 14), ("lava", 8, 2, 0), ("grotto", 4, 1, 0), ("escape", 8, 2, 4), ("entry", 3, 1, 0), ("niche", 4, 2, 0)):
    pts = region_pts(name)
    for i in range(nb):
        y, x = pts[R.randrange(len(pts))]
        bone(int(x), int(y), R.uniform(0, math.pi), R.randint(3, 6))
    for i in range(ns):
        y, x = pts[R.randrange(len(pts))]
        skull(int(x), int(y))
    for i in range(nblood):
        y, x = pts[R.randrange(len(pts))]
        splat(x, y, R.uniform(4, 10), (70, 8, 10), 0.55)
# trampled dirt paths through the camp
for i in range(30):
    pts = region_pts("camp", 4)
    y, x = pts[R.randrange(len(pts))]
    splat(x, y, R.uniform(10, 22), (60, 46, 34), 0.25, 0.55)
# moss and glowing lichen in the grotto, damp near the entry
for name, c, n in (("grotto", (40, 96, 80), 60), ("entry", (60, 84, 40), 40), ("niche", (70, 60, 110), 20), ("exit", (60, 84, 40), 30)):
    pts = region_pts(name, 1)
    for i in range(n):
        y, x = pts[R.randrange(len(pts))]
        splat(x, y, R.uniform(3, 9), c, 0.45)
# burrows: goblin holes in the escape tunnel walls (they come out of these)
BURROWS = [(105, 24), (113, 30), (106, 40), (111, 52), (101, 58), (110, 68), (110, 74)]
for bxp, byp in BURROWS:
    cx, cy = bxp * T + 8, byp * T + 8
    for yy in range(cy - 9, cy + 10):
        for xx in range(cx - 12, cx + 13):
            d = ((xx - cx) / 11.0) ** 2 + ((yy - cy) / 8.0) ** 2
            if d < 1.0 and O[yy, xx]:
                img[yy, xx] = img[yy, xx] * (0.15 + 0.6 * d)
            elif d < 1.8 and O[yy, xx]:
                img[yy, xx] = img[yy, xx] * 0.8 + np.array([70, 56, 42]) * 0.2

# ---- sunlight pools under the shafts to the surface
SUN = [(70 * T + 8, 80 * T), (116 * T + 8, 77 * T)]
for sx, sy in SUN:
    yy, xx = np.mgrid[0:H, 0:W]
    d = ((xx - sx) / 60.0) ** 2 + ((yy - sy - 30) / 34.0) ** 2
    k = np.clip(1.0 - d, 0, 1) ** 1.5 * O
    img += k[..., None] * np.array([70, 74, 60], np.float32)

# ------------------------------------------------------------------ pixel polish: dither + palette crunch
img = np.clip(img, 0, 255)
# quantise softly so it reads as pixel art, not a photo
q = 6.0
img = np.floor(img / q + (n_hi[..., None] - 0.5) * 0.6) * q
img = np.clip(img, 0, 255).astype(np.uint8)
Image.fromarray(img).save(f"{OUT}/uw_bg.png")

# masks for the game
Image.fromarray((G * 40).astype(np.uint8)).save(f"{OUT}/uw_grid.png")
lm = np.zeros((H // 4, W // 4, 4), np.uint8)
lm[..., 0] = cv2.resize(LAVA.astype(np.uint8) * 255, (W // 4, H // 4), interpolation=cv2.INTER_AREA)
lm[..., 1] = cv2.resize(WATER.astype(np.uint8) * 255, (W // 4, H // 4), interpolation=cv2.INTER_AREA)
lm[..., 3] = 255
Image.fromarray(lm).save(f"{OUT}/uw_lava.png")

# ------------------------------------------------------------------ objects
def P(tx, ty, ox=8, oy=8):
    return [tx * T + ox, ty * T + oy]


def free_tile(tx, ty):
    return 0 <= tx < TW and 0 <= ty < TH and G[ty, tx] == 1


props = []          # [sprite, x, y]  (bottom-centre)


def scatter(name, sprites, n, inner=3, away=None, seed=0):
    rr = random.Random(seed or hash(name) % 1000)
    i = RNAMES.index(name)
    cand = np.argwhere((REG == i) & (G == 1))
    placed = 0
    tries = 0
    while placed < n and tries < 2000:
        tries += 1
        ty, tx = cand[rr.randrange(len(cand))]
        # keep to the edges: at least one rock tile within `inner`
        near = G[max(0, ty - inner):ty + inner + 1, max(0, tx - inner):tx + inner + 1]
        if (near == 0).sum() == 0:
            continue
        if not all(free_tile(tx + dx, ty + dy) for dx in (-1, 0, 1) for dy in (-1, 0)):
            continue
        p = P(tx, ty, 8, 14)
        if any(math.hypot(p[0] - q[1], p[1] - q[2]) < 30 for q in props):
            continue
        if away and any(math.hypot(p[0] - a[0], p[1] - a[1]) < a[2] for a in away):
            continue
        props.append([rr.choice(sprites), p[0], p[1]])
        placed += 1


KEEP = [  # spots that must stay clear (paths, set pieces) [x, y, r]
    P(70, 82) + [60], P(87, 20) + [70], P(37, 30) + [70], P(69, 52) + [40], P(108, 44) + [40], P(116, 79) + [50],
]
# hand-placed set pieces
CAGES = [P(x, 12, 8, 14) for x in (77, 81, 85, 89, 93, 97)]
for i, c in enumerate(CAGES):
    # nudge each cage down until it stands on floor with floor around it
    tx, ty = (c[0] - 8) // T, (c[1] - 14) // T
    while not (free_tile(tx, ty) and free_tile(tx, ty - 1)) and ty < 20:
        ty += 1
    CAGES[i] = P(tx, ty, 8, 14)
RUBBLE = P(100, 17, 0, 14)
camp_c = P(37, 30)
props += [["tent_a", *P(27, 24, 8, 14)], ["tent_b", *P(46, 22, 8, 14)], ["tent_a", *P(25, 35, 8, 14)], ["tent_b", *P(48, 36, 8, 14)],
          ["drum", *P(41, 27, 8, 14)], ["totem", *P(32, 26, 8, 14)], ["totem", *P(43, 33, 8, 14)], ["rack", *P(30, 31, 8, 14)],
          ["crates", *P(52, 28, 8, 14)], ["barrel", *P(53, 30, 8, 14)], ["crates", *P(60, 19, 8, 14)], ["barrel", *P(64, 24, 8, 14)],
          ["banner", *P(37, 21, 8, 14)],
          ["rack", *P(79, 21, 8, 14)], ["brazier", *P(82, 19, 8, 14)], ["brazier", *P(92, 19, 8, 14)], ["crates", *P(95, 22, 8, 14)],
          ["cart", *P(110, 66, 8, 14)], ["cart", *P(104, 26, 0, 14)],
          ["stairs", *P(70, 80, 8, 6)], ["ladder", *P(116, 77, 8, 6)]]
for x in (101, 112, 109, 106, 107, 113):
    pass
POSTS = [P(103, 21), P(111, 32), P(110, 50), P(103, 56), P(107, 66), P(113, 73)]
for p in POSTS:
    props.append(["post", p[0], p[1] + 6])
scatter("lava", ["stalag_a", "stalag_b", "stalag_c", "basalt"], 16, 2, KEEP, 3)
scatter("grotto", ["shroom_a", "shroom_b", "shroom_a", "crystal_t", "stalag_b"], 16, 2, KEEP, 4)
scatter("niche", ["crystal_v", "crystal_t", "shroom_b"], 5, 2, KEEP, 5)
scatter("entry", ["stalag_a", "stalag_c", "roots"], 7, 2, KEEP, 6)
scatter("camp", ["stalag_a", "stalag_b", "crates", "barrel"], 7, 2, KEEP, 7)
scatter("prison", ["stalag_c", "chains"], 5, 2, KEEP, 8)
scatter("crev", ["stalag_a", "crystal_v"], 5, 2, KEEP, 9)
scatter("exit", ["stalag_a", "roots", "stalag_c"], 6, 2, KEEP, 10)
scatter("shaft2", ["stalag_b", "crystal_t"], 4, 2, KEEP, 11)
scatter("shaft1", ["stalag_c", "crates"], 3, 2, KEEP, 12)

lights = []         # [x, y, r, g, b, energy, scale, flicker]
for p in props:
    if p[0] == "brazier":
        lights.append([p[1], p[2] - 18, 1.0, 0.55, 0.25, 1.1, 1.0, 1])
    elif p[0] == "post":
        lights.append([p[1] + 6, p[2] - 26, 1.0, 0.7, 0.35, 0.9, 0.8, 1])
    elif p[0] == "shroom_a":
        lights.append([p[1], p[2] - 22, 0.35, 1.0, 0.85, 0.75, 0.7, 0])
    elif p[0] == "shroom_b":
        lights.append([p[1], p[2] - 18, 0.85, 0.4, 1.0, 0.7, 0.6, 0])
    elif p[0] in ("crystal_t", "crystal_v"):
        lights.append([p[1], p[2] - 12, 0.4, 0.8, 1.0, 0.6, 0.55, 0] if p[0] == "crystal_t" else [p[1], p[2] - 12, 0.75, 0.45, 1.0, 0.6, 0.55, 0])
lights.append([camp_c[0], camp_c[1] - 8, 1.0, 0.55, 0.22, 1.6, 1.8, 1])
for x in range(52, 90, 7):
    y = LAVA_Y(x)
    if G[int(y), x] == 2:
        lights.append([x * T + 8, int(y * T), 1.0, 0.42, 0.12, 1.2, 1.5, 2])
lights.append([84 * T + 8, 58 * T, 1.0, 0.45, 0.15, 1.2, 1.2, 2])
for sx, sy in SUN:
    lights.append([sx, sy + 20, 0.85, 0.9, 0.75, 0.9, 1.4, 0])

G_ = lambda tx, ty, k="goblin", lv=1, extra=None: [k, *P(tx, ty), lv] + ([extra] if extra else [])
enemies = [
    G_(34, 66), G_(40, 72), G_(30, 64), G_(17, 52),
    G_(60, 57), G_(76, 56), G_(72, 47), G_(64, 47), G_(80, 47, "orc", 2),
    G_(33, 27), G_(41, 32), G_(29, 33), G_(46, 27), G_(39, 24), G_(24, 30, "goblin", 2), G_(50, 33, "orc", 2), G_(36, 37),
    G_(61, 23), G_(63, 19),
    G_(83, 22), G_(93, 21),
]
JAILER = P(88, 21)
CHEST = P(14, 52)
data = {
    "size": [W, H], "tile": T, "tiles": [TW, TH],
    "entry": P(70, 83), "exit": P(116, 79), "jailer": JAILER, "cages": CAGES, "rubble": RUBBLE,
    "camp_fire": camp_c, "chest": CHEST, "bridge": list(BRIDGE),
    "burrows": [P(x, y) for x, y in BURROWS],
    "escape_path": [P(x, y) for x, y in [(96, 18), (100, 17), (106, 22), (110, 28), (110, 35), (109, 41), (108, 44), (108, 48), (106, 54), (104, 59), (104, 63), (108, 70), (112, 77), (116, 79)]],
    "back_spawns": [P(x, y) for x, y in [(87, 18), (80, 22), (94, 23), (100, 17), (106, 22), (110, 30), (109, 40), (107, 52), (104, 60), (108, 70)]],
    "props": props, "lights": lights, "enemies": enemies,
    "regions": {n: [CH[n][0] * T, CH[n][1] * T] for n in CH},
}
json.dump(data, open(f"{OUT}/uw.json", "w"), default=lambda o: o.item() if hasattr(o, "item") else str(o))
print("open tiles", int((G == 1).sum()), "props", len(props), "lights", len(lights))
for c in CAGES:
    print("cage", c)
