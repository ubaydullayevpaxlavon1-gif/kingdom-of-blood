"""Painterly ground materials for Kingdom of Blood (the 'cold ancient forest' look).
Every material is a seamless 64x64 tile: a softly blended, grainy base, then thousands of tiny brush strokes
(grass blades, twigs, snow crust) placed with uneven density so meadows look wild rather than tiled.
Palette: muted olive and forest greens, dusty greys, cold lavender-blue snow, dark charcoal water.
Usage: python3 tools/paint_gen.py assets/tiles/ground.png assets/tiles/ground.png"""
import numpy as np, sys, math
from PIL import Image

S = 64
SRC, DST = sys.argv[1], sys.argv[2]
orig = np.array(Image.open(SRC).convert("RGB")).astype(float)
out = orig.copy()


def pnoise(freq, seed):
    r = np.random.default_rng(seed)
    g = r.random((freq, freq))
    xs = np.arange(S) / S * freq
    x0 = np.floor(xs).astype(int); fx = xs - x0; x1 = (x0 + 1) % freq
    fx = fx * fx * (3 - 2 * fx)
    a = g[np.ix_(x0, x0)]; b = g[np.ix_(x0, x1)]; c = g[np.ix_(x1, x0)]; d = g[np.ix_(x1, x1)]
    fy = fx[:, None]; fxx = fx[None, :]
    return (a * (1 - fxx) + b * fxx) * (1 - fy) + (c * (1 - fxx) + d * fxx) * fy


def fbm(seed, f0=2, octs=4):
    o = np.zeros((S, S)); amp = 1.0; tot = 0.0
    for i in range(octs):
        o += pnoise(f0 * 2 ** i, seed + i * 7) * amp; tot += amp; amp *= 0.55
    o /= tot
    return (o - o.min()) / (o.max() - o.min() + 1e-9)


def H(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(t, cols):
    """t in 0..1 -> smooth gradient through the colours."""
    cols = [H(c) for c in cols]
    n = len(cols) - 1
    x = np.clip(t, 0, 1) * n
    i = np.minimum(np.floor(x).astype(int), n - 1)
    f = (x - i)[..., None]
    A = np.stack(cols)
    return A[i] * (1 - f) + A[i + 1] * f


def base(seed, cols, grain=0.05):
    r = np.random.default_rng(seed)
    t = fbm(seed, 2, 4) * 0.75 + fbm(seed + 50, 8, 2) * 0.25
    img = ramp(t, cols)
    img *= 1.0 + (r.random((S, S, 1)) - 0.5) * grain * 2
    return img


def strokes(img, seed, pal, count, length=(2, 6), lean=0.35, dens_seed=None, dens_pow=1.5, tip=None, width1=0.15, ang0=-math.pi / 2, floor=0.08):
    """Short brush strokes, wrapped around the tile. Density follows a noise field so vegetation clumps."""
    r = np.random.default_rng(seed)
    dens = fbm(dens_seed if dens_seed is not None else seed + 3, 2, 3) ** dens_pow
    cols = [H(c) for c in pal]
    placed = 0
    tries = 0
    while placed < count and tries < count * 8:
        tries += 1
        x, y = r.random() * S, r.random() * S
        if r.random() > dens[int(y) % S, int(x) % S] + floor:
            continue
        placed += 1
        L = r.integers(length[0], length[1] + 1)
        a = ang0 + (r.random() - 0.5) * 2 * lean
        c = cols[r.integers(0, len(cols))] * (0.9 + r.random() * 0.2)
        for i in range(L):
            t = i / max(1, L - 1)
            px = int(round(x + math.cos(a) * i)) % S
            py = int(round(y + math.sin(a) * i)) % S
            col = c
            if tip is not None and t > 0.66:
                col = c * 0.5 + H(tip) * 0.5
            elif t < 0.25:
                col = c * 0.82
            img[py, px] = col
            if r.random() < width1 and t < 0.5:
                img[py, (px + 1) % S] = col * 0.9


def dots(img, seed, pal, count, cluster=None):
    r = np.random.default_rng(seed)
    cols = [H(c) for c in pal]
    for _ in range(count):
        x, y = r.integers(0, S, 2)
        if cluster is not None and r.random() > cluster[y, x]:
            continue
        c = cols[r.integers(0, len(cols))]
        img[y, x] = c
        if r.random() < 0.35:
            img[(y + 1) % S, x] = c * 0.75


def pebbles(img, seed, count, light, dark):
    r = np.random.default_rng(seed)
    for _ in range(count):
        x, y = r.integers(0, S, 2)
        w = r.integers(1, 3)
        for dx in range(w + 1):
            img[y % S, (x + dx) % S] = H(light) * (0.9 + r.random() * 0.15)
            img[(y + 1) % S, (x + dx) % S] = H(dark)


def place(mid, img):
    bx, by = (mid % 8) * S, (mid // 8) * S
    out[by:by + S, bx:bx + S] = img


def desat(img, k):
    l = img.mean(axis=2, keepdims=True)
    return l + (img - l) * k


T = {}
# 0 town meadow: olive with yellow-green tall grass, dark gaps and the odd lavender flower (ref: autumn meadow)
m = base(100, ["2e3a22", "3e4a2a", "4e5a30", "5c6436"])
strokes(m, 101, ["24301c", "2c3820"], 520, (2, 5), 0.3)
strokes(m, 102, ["62683a", "6e723e", "566236", "5a6648"], 620, (3, 6), 0.35)
strokes(m, 103, ["8c8c44", "989450", "7e803e"], 200, (2, 5), 0.3, dens_seed=104, dens_pow=2.6)
strokes(m, 105, ["6c7486", "7a7e8e"], 40, (2, 4), 0.3)
dots(m, 106, ["8a74a8", "9a86b4", "b0a2c4"], 26)
T[0] = m
# 11 capital patch: same meadow, a little trodden
m = base(110, ["343e26", "424c2c", "50582f", "5c6234"])
strokes(m, 111, ["283420"], 380, (2, 4), 0.3)
strokes(m, 112, ["6a7238", "767a3a"], 420, (2, 5), 0.35)
strokes(m, 113, ["928e48"], 160, (2, 4), 0.3, dens_pow=2.5)
T[11] = m
# 1 forest floor: deep green, dark tangles, scattered yellow leaves
m = base(120, ["1a2414", "222e18", "2c3a1e", "364424"])
strokes(m, 121, ["141c10", "1c2614"], 500, (2, 5), 0.5)
strokes(m, 122, ["3e4e26", "485828", "3a4a2a"], 520, (2, 5), 0.4)
strokes(m, 123, ["7e7e34", "8e8a3a", "6e5e2e"], 150, (1, 3), 0.9, dens_pow=2.6)
dots(m, 124, ["5e4a2a", "7a6230"], 50)
T[1] = m
# 2 snow: cold lavender drifts with crusted highlights and dark grass poking through (ref: winter river)
m = base(130, ["7c80b0", "9498c4", "aeb0d6", "c6c6e2"], grain=0.03)
hl = fbm(131, 4, 2)
m += (np.clip(hl - 0.62, 0, 1) * 70)[..., None] * np.array([1.0, 1.0, 1.05])
strokes(m, 132, ["cfcfe8", "d8d8ee"], 30, (1, 3), 1.2, ang0=0.0, dens_pow=1.2)
strokes(m, 133, ["2e3424", "3a3e2a", "4a4632"], 20, (2, 4), 0.35, dens_seed=134, dens_pow=4.0, floor=0.0)
strokes(m, 135, ["5c5240", "6a5e48"], 14, (1, 3), 0.8, dens_seed=134, dens_pow=4.0, floor=0.0)
T[2] = m
# 14 snow path: trodden grey-lavender slush with footprints
m = base(140, ["6c6e8e", "7e809e", "9092ae", "a2a2bc"], grain=0.04)
pebbles(m, 141, 22, "b8b8cc", "5a5a74")
dots(m, 142, ["58586e", "4e4e64"], 60)
T[14] = m
# 3 highlands: dusty grey-green turf with stones
m = base(150, ["3a4034", "464c3c", "525844", "60644e"])
strokes(m, 151, ["30362a"], 360, (2, 4), 0.4)
strokes(m, 152, ["6a6e52", "767858", "5c6248"], 380, (2, 5), 0.4)
pebbles(m, 153, 18, "8a8a84", "3a3a36")
T[3] = m
# 4 swamp: murky olive-brown moss, wet dark patches
m = base(160, ["1e2016", "282a1a", "323420", "3c3c24"])
strokes(m, 161, ["4a4a28", "545230", "3e4224"], 420, (2, 5), 0.5)
strokes(m, 162, ["161810"], 300, (1, 3), 1.0)
dots(m, 163, ["5a5a34", "68623a"], 40)
T[4] = m
# 5 hollow: grey-violet dead moss
m = base(170, ["262230", "2e2a38", "38323f", "423c48"])
strokes(m, 171, ["4e4658", "585062", "463e50"], 420, (2, 5), 0.5)
strokes(m, 172, ["1e1a24"], 260, (1, 3), 1.0)
dots(m, 173, ["6a6a8a", "7a86a0"], 24)
T[5] = m
# 6 desert: dusty muted sand, faint ripples and grit
m = base(180, ["7a6a50", "88765a", "968466", "a29072"], grain=0.04)
rip = np.sin((np.arange(S)[:, None] / S * 2 * math.pi * 6) + fbm(181, 2, 2) * 6)
m *= (1 + rip * 0.035)[..., None]
dots(m, 182, ["6a5a44", "b0a084"], 90)
T[6] = m
# 15 sand path
m = base(185, ["6e604a", "7a6a52", "86765c", "928266"], grain=0.05)
pebbles(m, 186, 18, "a89a80", "5a4c3a")
T[15] = m
# 7 japan: muted green with pale petals
m = base(190, ["2e3a26", "36442a", "40502e", "4a5834"])
strokes(m, 191, ["566640", "5e6c44", "4c5c3a"], 520, (2, 5), 0.35)
strokes(m, 192, ["26301e"], 300, (2, 4), 0.4)
dots(m, 193, ["c8a8b4", "d4b8c2", "b89aa8"], 60)
T[7] = m
# 9 sunken: wet teal-grey moss
m = base(200, ["1e2a2a", "263232", "2e3a38", "38443e"])
strokes(m, 201, ["40524a", "4a5a50", "3a4c46"], 420, (2, 5), 0.5)
strokes(m, 202, ["162020"], 260, (1, 3), 1.0)
T[9] = m
# 10 blood: dark maroon-brown earth with dead grass
m = base(210, ["24141a", "2e1a1e", "382024", "42262a"])
strokes(m, 211, ["4e2e2c", "5a3632", "46282a"], 380, (2, 5), 0.5)
strokes(m, 212, ["1a0e10"], 240, (1, 3), 1.0)
T[10] = m
# 12 dirt path: dusty brown-grey, pebbles, a few stray blades
m = base(220, ["423a30", "4e4438", "5a5040", "665a48"], grain=0.06)
pebbles(m, 221, 26, "7e7462", "2e2820")
strokes(m, 222, ["3e4628", "4a5230"], 40, (1, 3), 0.5, dens_pow=3.0)
dots(m, 223, ["36302a", "706656"], 80)
T[12] = m
# 17 water: dark charcoal-navy, slow lighter streaks
m = base(230, ["10141e", "161b28", "1c2232", "222a3c"], grain=0.02)
strokes(m, 231, ["2a3244", "303a4e"], 60, (3, 7), 0.15, ang0=0.0)
T[17] = m
# 18 swamp water: black-olive
m = base(240, ["14160e", "1a1c12", "202216", "26281a"], grain=0.02)
strokes(m, 241, ["2e3020", "34361e"], 50, (3, 6), 0.2, ang0=0.0)
T[18] = m
# 19 deep: near black blue
m = base(250, ["0a0e18", "0e1220", "121828", "161c2e"], grain=0.02)
strokes(m, 251, ["1e2638"], 40, (3, 7), 0.15, ang0=0.0)
T[19] = m

for k, v in T.items():
    place(k, v)
# keep lava glow, cobbles and basalt from the old atlas but pull them into the muted palette
for k, kk in ((8, 0.6), (13, 0.55), (16, 0.6)):
    bx, by = (k % 8) * S, (k // 8) * S
    blk = out[by:by + S, bx:bx + S]
    out[by:by + S, bx:bx + S] = desat(blk, kk) * 0.85
img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
img.save(DST)
print("painterly ground atlas written", img.size)
