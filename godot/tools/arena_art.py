"""The Coliseum of Blood: turns the AI-painted pictures (ElevenLabs / gpt-image) and the user's knight
sheet into game art.
  src/arena_in.webp        -> arena_in.png (1280x720 floor), arena_fg.png (front wall over the fighters)
  src/arena_out.webp       -> arena_out.png (the facade standing in the world), arena_plaza.png
  src/gladiator_sheet.png  -> glad_0..3.png (4 looks x 14 frames x 3 views), glad_sword.png
                              arena.json (floor polygon, crowd seats, fires)
"""
import json
import math
import numpy as np
from PIL import Image
from scipy import ndimage as nd

S = "assets/arena/src/"
O = "assets/arena/"
rng = np.random.default_rng(4)


def quant(rgb, n):
    q = Image.fromarray(rgb.astype(np.uint8)).quantize(n, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    return np.array(q.convert("RGB"))


# ------------------------------------------------------------------ inside
im = np.array(Image.open(S + "arena_in.webp").convert("RGB")).astype(np.float32)
H, W, _ = im.shape
r, g, b = im[..., 0], im[..., 1], im[..., 2]
sm = np.stack([nd.uniform_filter(im[..., k], 7) for k in range(3)], -1)
sand = (sm[..., 0] > 78) & (sm[..., 0] - sm[..., 2] > 26)
lab, n = nd.label(nd.binary_opening(sand, iterations=2))
sizes = nd.sum(sand, lab, range(1, n + 1))
sand = nd.binary_fill_holes(nd.binary_closing(lab == int(np.argmax(sizes)) + 1, iterations=9))
ys, xs = np.nonzero(sand)
print("sand box", xs.min(), xs.max(), ys.min(), ys.max())
# walkable outline: for every angle the sand edge, smoothed and pulled in a little
cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
pol = []
N = 72
for k in range(N):
    a = math.tau * k / N
    dx, dy = math.cos(a), math.sin(a)
    t = 60.0
    while 0 <= int(cy + dy * t) < H and 0 <= int(cx + dx * t) < W and sand[int(cy + dy * t), int(cx + dx * t)]:
        t += 1.0
    pol.append(t)
pol = np.array(pol)
pol = np.array([np.median(np.take(pol, range(k - 2, k + 3), mode="wrap")) for k in range(N)])
poly = []
for k in range(N):
    a = math.tau * k / N
    t = pol[k] - 10
    poly.append([round(cx + math.cos(a) * t, 1), round(cy + math.sin(a) * t - (4 if math.sin(a) > 0 else -4), 1)])
Image.fromarray(quant(np.clip(im * 1.12, 0, 255), 128)).quantize(128).save(O + "arena_in.png", optimize=True)
# front wall: what stands below the lower sand edge is nearer than the fighters
fg = np.zeros((H, W, 4), np.uint8)
low = np.zeros((H, W), bool)
yy = np.arange(H)
for x in range(W):
    col = np.nonzero(sand[:, x])[0]
    if len(col):
        low[col.max() - 16:, x] = True
    else:
        low[int(cy) + 40:, x] = True
low[: int(cy) + 40] = False
lum = im.max(2)
sandpx = (im[..., 0] > 84) & (im[..., 0] - im[..., 2] > 30)
m = low & ~(sandpx & sand)
fg[..., :3] = quant(np.clip(im * 1.12, 0, 255), 128)
fg[..., 3] = np.where(m, 255, 0)
y0 = int(np.nonzero(m.any(1))[0].min())
Image.fromarray(fg[y0:]).save(O + "arena_fg.png", optimize=True)
# crowd seats: random spots in the stands (dark, outside the wall ring), denser at the top
seats = []
tries = 0
while len(seats) < 190 and tries < 60000:
    tries += 1
    x, y = rng.integers(6, W - 6), rng.integers(10, H - 8)
    a = math.atan2((y - cy) , (x - cx))
    k = int(round(a / math.tau * N)) % N
    d = math.hypot(x - cx, y - cy)
    need = 100 if y < cy else 128
    if d < pol[k] + need or abs(x - W / 2) < 95:
        continue
    if im[y - 3:y + 3, x - 3:x + 3].max() > 150:
        continue
    if any(abs(x - s[0]) < 9 and abs(y - s[1]) < 7 for s in seats):
        continue
    seats.append([int(x), int(y), int(rng.integers(0, 4))])
seats.sort(key=lambda s: s[1])
# fires: bright orange blobs
fire = (im[..., 0] > 225) & (im[..., 1] > 110) & (im[..., 2] < 120)
lab, n = nd.label(nd.binary_dilation(fire, iterations=3))
fires = []
for i in range(1, n + 1):
    s = int(((lab == i) & fire).sum())
    if s > 60:
        c = nd.center_of_mass(fire, lab, i)
        fires.append([int(c[1]), int(c[0]), s])
fires.sort(key=lambda f: -f[2])
print("fires", fires[:8], "seats", len(seats))

# ------------------------------------------------------------------ outside
SC = 0.42
o = np.array(Image.open(S + "arena_out.webp").convert("RGB")).astype(np.float32)
bg = np.median(o[:12].reshape(-1, 3), 0)
d = np.abs(o - bg).sum(2)
back = d < 30
lab, n = nd.label(back)
edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
back = np.isin(lab, list(edge))
mask = nd.binary_opening(~back, iterations=1)
lab, n = nd.label(mask)
sz = nd.sum(mask, lab, range(1, n + 1))
mask = np.isin(lab, [i + 1 for i, s in enumerate(sz) if s > 400])
ys, xs = np.nonzero(mask)
print("facade box", xs.min(), xs.max(), ys.min(), ys.max())
o = o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
mask = mask[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.float32)
w2, h2 = int(o.shape[1] * SC), int(o.shape[0] * SC)
c = np.array([np.array(Image.fromarray((o[..., k] * mask).astype(np.float32)).resize((w2, h2), Image.BOX)) for k in range(3)]).transpose(1, 2, 0)
a = np.array(Image.fromarray(mask).resize((w2, h2), Image.BOX))
c = c / np.maximum(a[..., None], 1e-3)
al = a > 0.5
c = quant(np.clip((c - 110) * 1.1 + 112, 0, 255), 96)
out = np.zeros((h2 + 2, w2 + 2, 4), np.uint8)
A = np.zeros((h2 + 2, w2 + 2), bool); A[1:-1, 1:-1] = al
out[1:-1, 1:-1][al, :3] = c[al]
out[A, 3] = 255
ring = nd.binary_dilation(A) & ~A
out[ring] = [10, 8, 12, 255]
Image.fromarray(out).save(O + "arena_out.png", optimize=True)
ofire = []
f2 = (out[..., 0] > 225) & (out[..., 1] > 110) & (out[..., 2] < 130) & (out[..., 3] > 0)
lab, n = nd.label(nd.binary_dilation(f2, iterations=2))
for i in range(1, n + 1):
    s = int(((lab == i) & f2).sum())
    if s >= 5:
        q = nd.center_of_mass(f2, lab, i)
        ofire.append([int(q[1]), int(q[0]), s])
ofire.sort(key=lambda f: -f[2])
print("facade", out.shape, "fires", ofire[:6])
# paved forecourt: worn flagstones, broken at the rim so it sinks into the grass
pw, ph = 460, 150
P = np.zeros((ph, pw, 4), np.uint8)
yy, xx = np.mgrid[0:ph, 0:pw].astype(np.float32)
nz = nd.gaussian_filter(rng.random((ph, pw)), 5); nz = (nz - nz.min()) / (nz.max() - nz.min())
e = ((xx - pw / 2) / (pw / 2)) ** 2 + (np.maximum(yy - 30, 0) / (ph - 30)) ** 2
row = (yy // 13).astype(int)
bx = ((xx + (row % 2) * 11 + row * 3) // 22).astype(int)
tone = np.array([[(hash((int(q), int(w))) % 100) / 100 for w in range(0, 40)] for q in range(0, 20)])
T = tone[row % 20, bx % 40]
base = np.stack([58 + 16 * T, 52 + 14 * T, 50 + 13 * T], -1) * (0.8 + 0.4 * nz[..., None])
seam = ((yy % 13) < 1) | (((xx + (row % 2) * 11 + row * 3) % 22) < 1)
base[seam] *= 0.55
top = ((yy % 13) == 1) & ~seam
base[top] *= 1.18
blood = nd.gaussian_filter(rng.random((ph, pw)), 7); blood = (blood - blood.min()) / (blood.max() - blood.min())
bl = blood > 0.8
base[bl] = base[bl] * 0.6 + np.array([70, 10, 12]) * 0.4
keep = (e + (T - 0.5) * 0.5 + (nz - 0.5) * 0.4) < 0.92
P[..., :3] = np.clip(base, 0, 255)
P[..., 3] = np.where(keep, 255, 0)
Image.fromarray(P).save(O + "arena_plaza.png", optimize=True)

# ------------------------------------------------------------------ the knight
K = np.array(Image.open(S + "gladiator_sheet.png").convert("RGB")).astype(np.float32)
KS = 0.4
CW, CH = 40, 52
AX, AY = 20, 47           # feet in the cell


def body(x0, x1, y0, y1, holes=(), cutabove=None, keepcol=None):
    """Mask one figure in a box: everything clearly brighter than the dark page, plus its near-black outline."""
    c = K[y0:y1, x0:x1].copy()
    mx = c.max(2)
    m = (np.abs(c - np.array([24, 21, 30])).sum(2) > 24) & (mx > 36)
    for (a0, a1, b0, b1) in holes:
        m[max(0, b0 - y0):b1 - y0, max(0, a0 - x0):a1 - x0] = False
    if cutabove is not None:
        m[: cutabove - y0] = False
    m = nd.binary_closing(m, iterations=2)
    m = nd.binary_fill_holes(m)
    lab, n = nd.label(nd.binary_dilation(m, iterations=4))
    sz = nd.sum(m, lab, range(1, n + 1))
    best = int(np.argmax(sz)) + 1
    m = m & (lab == best)
    return c, m


def cell(c, m, fx=None):
    ys, xs = np.nonzero(m)
    gy = ys.max()
    # feet centre = mean x of the lowest fifth; torso centre keeps lunges honest
    tor = (ys > gy - 62) & (ys < gy - 30)
    ax = xs[tor].mean() if fx is None else fx
    sw, sh = int(CW / KS), int(CH / KS)
    X0, Y0 = int(round(ax - AX / KS)), int(round(gy + 1 - AY / KS))
    buf = np.zeros((sh, sw, 3), np.float32)
    ma = np.zeros((sh, sw), np.float32)
    for y in range(sh):
        sy = Y0 + y
        if 0 <= sy < c.shape[0]:
            a0, a1 = max(0, X0), min(c.shape[1], X0 + sw)
            ma[y, a0 - X0:a1 - X0] = m[sy, a0:a1]
            buf[y, a0 - X0:a1 - X0] = c[sy, a0:a1] * m[sy, a0:a1, None]
    col = np.array([np.array(Image.fromarray(buf[..., k]).resize((CW, CH), Image.BOX)) for k in range(3)]).transpose(1, 2, 0)
    a = np.array(Image.fromarray(ma).resize((CW, CH), Image.BOX))
    col = col / np.maximum(a[..., None], 1e-3)
    al = a > 0.5
    # box filtering softens it: win the contrast back
    lo = nd.gaussian_filter(col, (1.0, 1.0, 0))
    col = np.clip(col + (col - lo) * 0.7, 0, 255) * 1.08
    out = np.zeros((CH, CW, 4), np.float32)
    out[al, :3] = np.clip(col[al], 0, 255)
    out[al, 3] = 255
    ring = nd.binary_dilation(al) & ~al
    out[ring] = [12, 9, 12, 255]
    return out


F = {}
IDLE, WALK, ATT, RET = (76, 192), (254, 366), (412, 556), (632, 738)
# facing the camera
F["s"] = [body(356, 424, *IDLE), body(442, 510, *IDLE)] + [body(a, b_, *WALK) for a, b_ in ((334, 385), (386, 436), (437, 488), (489, 540))] + \
    [body(328, 379, *ATT), body(383, 430, *ATT, holes=[(383, 408, 412, 456)]), body(431, 490, *ATT, cutabove=440), body(492, 543, *ATT)] + \
    [body(a, b_, *RET) for a, b_ in ((348, 402), (406, 460), (464, 518))]
# side on, facing right
F["e"] = [body(842, 908, *IDLE), body(926, 994, *IDLE)] + [body(a, b_, *WALK) for a, b_ in ((815, 866), (867, 920), (921, 973), (974, 1030))] + \
    [body(799, 850, *ATT, holes=[(833, 885, 505, 530)]), body(860, 920, *ATT, holes=[(858, 882, 512, 526)]), body(918, 972, *ATT, cutabove=447), body(974, 1030, *ATT)] + \
    [body(a, b_, *RET) for a, b_ in ((828, 880), (888, 940), (948, 1000))]
# from behind
F["n"] = [body(1086, 1152, *IDLE), body(1174, 1242, *IDLE)] + [body(a, b_, *WALK) for a, b_ in ((1064, 1114), (1116, 1166), (1168, 1219), (1220, 1272))] + \
    [body(1050, 1100, *ATT), body(1172, 1216, *ATT), body(1104, 1164, *ATT, cutabove=449), body(1221, 1275, *ATT)] + \
    [body(a, b_, *RET) for a, b_ in ((1072, 1124), (1132, 1184), (1192, 1244))]
NF = 13
base = np.zeros((CH * 3, CW * NF, 4), np.float32)
for vi, v in enumerate(["s", "e", "n"]):
    for i, (c, m) in enumerate(F[v]):
        base[vi * CH:(vi + 1) * CH, i * CW:(i + 1) * CW] = cell(c, m)


def look(sh, i):
    o = sh.copy()
    rgb = o[..., :3]
    al = o[..., 3] > 0
    mx, mn = rgb.max(2), rgb.min(2)
    red = al & (rgb[..., 0] > rgb[..., 2] * 1.25) & (rgb[..., 0] > 70) & (mx - mn > 36)
    blue = al & ~red & (rgb[..., 2] > rgb[..., 0] * 1.12) & (mx > 45) & (mx < 135)
    steel = al & ~red & ~blue & (mx > 40)
    L = (rgb.mean(2) / 255.0)[..., None]
    if i == 0:      # the recruit: dull iron gone brown, plain green cloth
        rgb[steel] = rgb[steel] * np.array([0.86, 0.74, 0.60])
        rgb[red] = rgb[red] * np.array([0.72, 0.85, 0.7])
        rgb[blue] = (L * np.array([190, 230, 150]) * 1.1)[blue]
    elif i == 2:    # the red knight: smoked steel, crimson tabard
        rgb[steel] = rgb[steel] * np.array([0.66, 0.60, 0.66])
        rgb[blue] = (L * np.array([420, 60, 60]) * 1.15)[blue]
        rgb[red] = rgb[red] * np.array([1.2, 0.8, 0.6])
    elif i == 3:    # the undefeated: black plate edged in old gold, embers behind the visor
        g_ = L ** 1.5
        rgb[steel] = (g_ * np.array([150, 138, 158]) + 10)[steel]
        rgb[red] = np.clip(rgb[red] * np.array([1.45, 1.25, 0.6]), 0, 255)
        rgb[blue] = (L * np.array([300, 30, 40]))[blue]
        hot = steel & (L[..., 0] > 0.8)
        rgb[hot] = np.array([214, 170, 92])
    o[..., :3] = np.clip(rgb, 0, 255)
    if i == 3:
        # two embers behind the visor
        for vi in (0, 1):
            for f in range(NF):
                c = o[vi * CH:(vi + 1) * CH, f * CW:(f + 1) * CW]
                A_ = c[..., 3] > 0
                if vi == 0:
                    if f in (7, 8):
                        continue
                    top = np.nonzero(A_.any(1))[0].min()
                    hx = np.nonzero(A_[top + 3])[0].mean()
                    for ex in (-2, 2):
                        c[top + 6, int(round(hx + ex)), :3] = [255, 84, 30]
                elif f not in (7, 8):
                    top = np.nonzero(A_.any(1))[0].min()
                    hx = np.nonzero(A_[top + 6])[0].max()
                    c[top + 6, hx - 3:hx - 1, :3] = [255, 84, 30]
    q = o.astype(np.uint8)
    al = q[..., 3] > 0
    flat = quant(q[..., :3], 40)
    keep = (q[..., :3] == [255, 84, 30]).all(2)
    q[..., :3] = np.where(keep[..., None], q[..., :3], flat)
    q[~al] = 0
    return q


for i in range(4):
    Image.fromarray(look(base, i)).save(O + f"glad_{i}.png", optimize=True)
# his sword, lying along +x, the grip at (5, 4)
sw = np.zeros((9, 34, 4), np.uint8)
def px(x, y, c): sw[y, x] = [*c, 255]
for x in range(9, 32):
    half = 1 if x < 30 else 0
    for dy in range(-half, half + 1):
        px(x, 4 + dy, {-1: (244, 240, 228), 0: (206, 204, 200), 1: (150, 148, 156)}[dy])
for dy in range(-3, 4):
    px(7, 4 + dy, (176, 112, 56) if abs(dy) < 3 else (110, 64, 36)); px(8, 4 + dy, (214, 150, 80) if abs(dy) < 3 else (110, 64, 36))
for x in range(2, 7):
    px(x, 4, (104, 56, 36) if x % 2 else (72, 38, 28))
px(1, 4, (214, 150, 80)); px(1, 3, (176, 112, 56)); px(1, 5, (110, 64, 36))
A = sw[..., 3] > 0
ring = nd.binary_dilation(A) & ~A
sw[ring] = [12, 9, 12, 255]
Image.fromarray(sw).save(O + "glad_sword.png")
json.dump({"size": [W, H], "c": [640, 370], "rx": 535, "ry": 186, "seats": seats, "fires": [f[:2] for f in fires[:4]],
           "fg_y": y0, "facade": [out.shape[1], out.shape[0]], "ofires": [f[:2] for f in ofire[:2]], "glad": [CW, CH, AX, AY, NF]}, open(O + "arena.json", "w"))
