"""Gothic set pieces for the dark-fantasy pass: twisted Blackwood trees, tombstones and a crypt.
Painted at half resolution, quantized, Scale2x'd and outlined like the other 8-bit props.
Usage: python3 tools/gothic_gen.py assets/env"""
import math, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scale2x import scale2x

OUT = sys.argv[1]


def H(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(t, cols):
    cols = [H(c) for c in cols]
    n = len(cols) - 1
    x = float(np.clip(t, 0, 0.9999)) * n
    i = int(x)
    f = x - i
    return cols[i] * (1 - f) + cols[i + 1] * f


class C:
    def __init__(s, W, Hh):
        s.W, s.H = W, Hh
        s.col = np.zeros((Hh, W, 3))
        s.a = np.zeros((Hh, W), bool)

    def px(s, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < s.W and 0 <= y < s.H:
            s.col[y, x] = c
            s.a[y, x] = True

    def disc(s, x, y, r, pal, light=0.0, jitter=0.0, rng=None):
        for yy in range(int(y - r - 1), int(y + r + 2)):
            for xx in range(int(x - r - 1), int(x + r + 2)):
                dx, dy = xx - x, yy - y
                d = math.hypot(dx, dy)
                if d <= r + (rng.random() - 0.5) * jitter if rng is not None else d <= r:
                    nx = dx / max(r, 0.5)
                    t = 0.5 - 0.42 * nx - 0.15 * dy / max(r, 0.5) + light
                    if rng is not None:
                        t += (rng.random() - 0.5) * 0.12
                    s.px(xx, yy, ramp(t, pal))

    def save(s, name, ncol=10, outline=(12, 12, 14)):
        img = np.zeros((s.H, s.W, 4), np.uint8)
        img[..., :3] = np.clip(s.col, 0, 255)
        img[..., 3] = s.a * 255
        im = Image.fromarray(img)
        a = im.getchannel("A")
        q = im.convert("RGB").quantize(colors=ncol, method=Image.Quantize.MEDIANCUT).convert("RGB")
        q.putalpha(a)
        big = scale2x(np.array(q))
        A = big[..., 3] > 0
        ring = np.zeros_like(A)
        ring[1:, :] |= A[:-1, :]; ring[:-1, :] |= A[1:, :]; ring[:, 1:] |= A[:, :-1]; ring[:, :-1] |= A[:, 1:]
        ring &= ~A
        big[ring] = (*outline, 255)
        Image.fromarray(big).save("%s/%s.png" % (OUT, name))


BARK = ["17151a", "2a2628", "433d3a", "5e5650", "7c7268"]
LEAF = ["142420", "223a36", "32504a", "466a5c", "5e8270"]
MOSS = H("3e5a44")


def twisted(name, seed):
    rng = np.random.default_rng(seed)
    W, Hh = 58, 62
    c = C(W, Hh)
    bx, by = W / 2 + rng.uniform(-2, 2), Hh - 3
    tips = []
    # roots clawing at the ground
    for k in range(4):
        ang = math.pi * (0.1 + 0.8 * k / 3) + rng.uniform(-0.15, 0.15)
        x, y, r = bx, by - 1, 2.2
        for i in range(int(rng.uniform(5, 9))):
            x += math.cos(ang) * 1.0
            y += abs(math.sin(ang)) * 0.25
            c.disc(x, y, r, BARK, -0.05, 0.6, rng)
            r = max(0.6, r - 0.25)

    def branch(x, y, ang, r, length, depth, phase):
        n = int(length)
        for i in range(n):
            ang += 0.13 * math.sin(i * 0.45 + phase) + rng.uniform(-0.1, 0.1)
            if y < 8: ang = ang * 0.8 + (-math.pi / 2) * 0.2 + (0.25 if ang < -math.pi / 2 else -0.25)
            ang = min(max(ang, -math.pi + 0.15), -0.15)
            x = min(max(x + math.cos(ang), 3), W - 4)
            y = y + math.sin(ang)
            c.disc(x, y, r, BARK, 0.0, 0.5, rng)
            r = max(0.5, r * 0.955)
            if depth < 4 and i > 2 and rng.random() < 0.08:
                branch(x, y, ang + rng.choice([-1, 1]) * rng.uniform(0.6, 1.2), r * 0.65, length * 0.5, depth + 1, phase + 2)
        tips.append((x, y, depth))
        if depth < 4:
            k = 3 if depth == 0 else 2
            for j in range(k):
                s = (j - (k - 1) / 2) * 2 / max(1, k - 1)
                branch(x, y, ang + s * rng.uniform(0.45, 0.95), r * 0.72, length * rng.uniform(0.5, 0.72), depth + 1, phase + j * 1.7)

    branch(bx, by - 2, -math.pi / 2 + rng.uniform(-0.2, 0.2), 3.8, rng.uniform(14, 18), 0, rng.uniform(0, 6))
    # knot hole
    c.disc(bx + rng.uniform(-1, 1), by - 8, 0.9, ["050404", "0d0a09"], -0.4)
    # sparse, ragged canopy clumps at the tips - the forest is sick, not lush
    for (x, y, d) in tips:
        if d >= 3 and rng.random() < 0.45:
            r = rng.uniform(1.8, 3.2)
            for k in range(3):
                c.disc(x + rng.uniform(-2.5, 2.5), y + rng.uniform(-2, 1.5), r * rng.uniform(0.6, 1.0), LEAF, 0.05, 1.2, rng)
            # hanging moss strands
            if rng.random() < 0.55:
                mx = x + rng.uniform(-2, 2)
                for yy in range(int(y + 2), int(y + 2 + rng.uniform(3, 8))):
                    c.px(mx, yy, MOSS * rng.uniform(0.7, 1.05))
    c.save(name, 12)


STONE = ["2a2c32", "464953", "656873", "868994", "a8abb4"]


def grave(name, kind, seed):
    rng = np.random.default_rng(seed)
    W, Hh = 11, 14
    c = C(W, Hh)
    for y in range(10, 14):
        for x in range(1, 10):
            if ((x - 5) / 4.4) ** 2 + ((y - 11.8) / 2.2) ** 2 < 1:
                t = 0.3 + 0.25 * (y < 12) + rng.uniform(-0.1, 0.1)
                c.px(x, y, ramp(t, ["1e1914", "30271e", "443829", "574836"]))
    def slab(x0, x1, y0, y1, top_round=False):
        for y in range(y0, y1):
            for x in range(x0, x1):
                if top_round:
                    cx = (x0 + x1 - 1) / 2; rr = (x1 - x0) / 2
                    if y < y0 + rr and (x - cx) ** 2 + (y - (y0 + rr)) ** 2 > rr * rr:
                        continue
                t = 0.62 - 0.35 * (x - x0) / max(1, x1 - x0 - 1) + rng.uniform(-0.08, 0.08)
                if x == x0: t += 0.15
                c.px(x, y, ramp(t, STONE))
        for y in range(y0 + 2, y1):
            c.px(x1, y, ramp(0.12, STONE))
    if kind == "round":
        slab(3, 8, 2, 12, True)
        for x in range(4, 7): c.px(x, 6, ramp(0.18, STONE))
    elif kind == "cross":
        slab(5, 6, 0, 12)
        slab(3, 8, 2, 4)
    elif kind == "celtic":
        slab(5, 6, 0, 12)
        slab(3, 8, 2, 4)
        for a in range(0, 360, 30):
            c.px(5 + 1.8 * math.cos(math.radians(a)), 3 + 1.8 * math.sin(math.radians(a)), ramp(0.5, STONE))
    elif kind == "broken":
        slab(3, 8, 5, 12)
        for x in range(3, 8):
            if x % 2: c.px(x, 4, ramp(0.45, STONE))
        c.px(9, 12, ramp(0.4, STONE))
    ys, xs = np.nonzero(c.a)
    for i in range(len(xs)):
        if ys[i] < 10 and rng.random() < 0.07:
            c.col[ys[i], xs[i]] = MOSS * rng.uniform(0.8, 1.1)
    c.save(name, 10)


def crypt(name, seed):
    rng = np.random.default_rng(seed)
    W, Hh = 30, 34
    c = C(W, Hh)
    ROOF = ["131418", "22242a", "34363e", "4a4c56"]
    # body
    for y in range(12, 31):
        for x in range(3, 27):
            t = 0.55 + rng.uniform(-0.07, 0.07) - 0.12 * (y > 26)
            if (y - 12) % 4 == 0 or ((x + (y // 4) * 3) % 7 == 0): t -= 0.14   # masonry joints
            c.px(x, y, ramp(t, STONE))
    # columns
    for cx in (5, 24):
        for y in range(13, 31):
            for x in (cx, cx + 1):
                c.px(x, y, ramp(0.72 if x == cx else 0.4, STONE))
    # door: black iron, faint red glow at the seam
    for y in range(18, 31):
        for x in range(11, 19):
            if y > 18 or 12 <= x <= 17:
                c.px(x, y, H("0b0a0c") if x != 15 else H("1c1214"))
    for y in range(22, 30): c.px(15, y, H("5a1a18"))
    # gable roof (3/4: we see its slope)
    for y in range(2, 13):
        half = (y - 1) * 1.45
        for x in range(int(15 - half), int(15 + half) + 1):
            if 0 <= x < W:
                t = 0.62 - 0.25 * (x > 15) + rng.uniform(-0.06, 0.06) - (0.18 if (y % 3 == 0) else 0)
                c.px(x, y, ramp(t, ROOF))
    for x in range(2, 28): c.px(x, 12, ramp(0.15, STONE))
    # cross on the gable
    for y in range(0, 4): c.px(15, y, ramp(0.7, STONE))
    c.px(14, 1, ramp(0.7, STONE)); c.px(16, 1, ramp(0.5, STONE))
    # steps
    for y in range(31, 34):
        for x in range(9 - (y - 31), 21 + (y - 31)):
            c.px(x, y, ramp(0.5 - 0.1 * (y - 31) + rng.uniform(-0.05, 0.05), STONE))
    # moss
    ys, xs = np.nonzero(c.a)
    for i in range(len(xs)):
        if rng.random() < 0.04:
            c.col[ys[i], xs[i]] = MOSS * rng.uniform(0.7, 1.1)
    c.save(name, 14)


for i in range(3):
    twisted("twisted%d" % i, 900 + i * 37)
for i, k in enumerate(["round", "cross", "celtic", "broken"]):
    grave("grave%d" % i, k, 50 + i)
crypt("crypt0", 7)
print("ok")
