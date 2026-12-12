"""Clean, Stardew-style ground materials for Kingdom of Blood.
Each material is a seamless 64x64 tile painted with a small palette: soft large-scale tone patches,
then sparse hand-placed marks (grass strokes, pebbles, cracks). Water and the cobbles are kept from
the original atlas. Output replaces assets/tiles/ground.png (8 x 3 blocks of 64 px)."""
import numpy as np, sys
from PIL import Image

SRC = sys.argv[1]
rng = np.random.default_rng(11)
S = 64

def periodic_noise(freq, seed):
    r = np.random.default_rng(seed)
    g = r.random((freq, freq))
    xs = np.arange(S) / S * freq
    x0 = np.floor(xs).astype(int); fx = xs - x0; x1 = (x0 + 1) % freq
    fx = fx * fx * (3 - 2 * fx)
    a = g[np.ix_(x0, x0)]; b = g[np.ix_(x0, x1)]; c = g[np.ix_(x1, x0)]; d = g[np.ix_(x1, x1)]
    fy = fx[:, None]; fxx = fx[None, :]
    return (a * (1 - fxx) + b * fxx) * (1 - fy) + (c * (1 - fxx) + d * fxx) * fy

def fbm(seed, f0=4, oct=3):
    o = np.zeros((S, S)); amp = 1; tot = 0
    for i in range(oct):
        o += periodic_noise(f0 * 2 ** i, seed + i) * amp; tot += amp; amp *= 0.5
    return o / tot

def hexc(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)

def tile(pal, seed, marks=None, bands=(0.38, 0.52, 0.66)):
    """pal: 4 colours dark->light. Large soft patches quantised to 3-4 tones."""
    n = fbm(seed, 3, 3)
    n = (n - n.min()) / (n.max() - n.min() + 1e-9)
    idx = np.digitize(n, bands)  # 0..3
    img = np.zeros((S, S, 3))
    cols = [hexc(c) for c in pal]
    mean = sum(cols) / 4
    for i in range(4):
        img[idx == i] = mean + (cols[i] - mean) * 0.5
    # soften the boundaries with an ordered dither on a single row so patches read as painted
    if marks:
        marks(img, np.random.default_rng(seed + 99))
    return img

def put(img, x, y, c):
    img[y % S, x % S] = hexc(c) if isinstance(c, str) else c

def grass_marks(dark, light, count=70, tall=True):
    def m(img, r):
        for _ in range(count):
            x, y = r.integers(0, S, 2)
            k = r.random()
            if k < 0.55:
                # a small two-blade tuft
                put(img, x, y, dark); put(img, x, y - 1, dark); put(img, x + 2, y, dark); put(img, x + 2, y - 1, dark)
                put(img, x + 1, y + 1, dark)
                if tall: put(img, x + 2, y - 2, dark)
            elif k < 0.8:
                put(img, x, y, light); put(img, x + 1, y - 1, light)
            else:
                put(img, x, y, dark); put(img, x, y - 1, dark)
    return m

def speck_marks(cols, count=40, size=1):
    def m(img, r):
        for _ in range(count):
            x, y = r.integers(0, S, 2)
            c = cols[r.integers(0, len(cols))]
            put(img, x, y, c)
            if size > 1 and r.random() < 0.5: put(img, x + 1, y, c)
    return m

def dirt_marks(dark, light, count=26):
    def m(img, r):
        for _ in range(count):
            x, y = r.integers(0, S, 2)
            if r.random() < 0.6:
                # pebble: light top, dark underside
                put(img, x, y, light); put(img, x + 1, y, light); put(img, x, y + 1, dark); put(img, x + 1, y + 1, dark)
            else:
                put(img, x, y, dark)
    return m

def ripple_marks(dark, light):
    def m(img, r):
        for row in range(0, S, 8):
            ph = r.random() * 6.28
            for x in range(S):
                y = int(row + 2.0 * np.sin(x / S * 6.283 * 2 + ph))
                put(img, x, y, light); put(img, x, y + 1, dark)
    return m

def combo(*fs):
    def m(img, r):
        for f in fs: f(img, r)
    return m

orig = np.array(Image.open(SRC).convert("RGB")).astype(float)
out = orig.copy()

def place(mid, img):
    bx, by = (mid % 8) * S, (mid // 8) * S
    out[by:by + S, bx:bx + S] = img

M = {}
# 0 town: bright meadow green
M[0] = tile(["4a8a2e", "559a34", "62a83a", "70b444"], 1, grass_marks("3e7a26", "86c652", 80))
# 1 forest: deep cool green
M[1] = tile(["2e5a26", "35662b", "3d7230", "467e36"], 2, grass_marks("244a1e", "58904a", 80))
# 2 snow: soft drifts
M[2] = tile(["c8d4e4", "d6e0ee", "e2eaf4", "eef3f9"], 3, speck_marks(["b8c6da", "ffffff"], 50))
# 3 highlands: grey-green turf
M[3] = tile(["5a6a48", "647452", "6e7e5a", "7a8a64"], 4, combo(grass_marks("4a5a3a", "8a9a72", 50), speck_marks(["8a8a80", "5a5a54"], 20)))
# 4 swamp: murky moss
M[4] = tile(["34422c", "3a4a30", "425434", "4c5e3a"], 5, combo(grass_marks("2a3624", "5a6e44", 60), speck_marks(["566a3a"], 20, 2)))
# 5 hollow: violet moss
M[5] = tile(["3a2e4e", "433657", "4c3e62", "56466e"], 6, combo(grass_marks("2e2440", "6e5a8e", 55), speck_marks(["8a6ab8", "5ad0e0"], 10)))
# 6 desert: sand with wind ripples
M[6] = tile(["d2a86a", "dab274", "e2bc7e", "eac68a"], 7, combo(ripple_marks("c49a5e", "f0d29a"), speck_marks(["b8905a"], 18)), bands=(0.3, 0.5, 0.7))
# 7 japan: fresh green with tiny petals
M[7] = tile(["3e8030", "468c36", "50983c", "5aa444"], 8, combo(grass_marks("347028", "72b456", 70), speck_marks(["f0b8d0", "ffd8e8"], 14)))
# 8 lava: ash and cinders (keep glowing cracks from the original by mixing)
lava = tile(["2a2220", "322826", "3a2e2a", "443632"], 9, speck_marks(["5a4a44", "1e1816"], 40))
glow = (orig[64:128, 0:64].sum(2) > 330)[..., None]
M[8] = np.where(glow, orig[64:128, 0:64], lava)
# 10 blood: dark red earth
M[10] = tile(["4a1a1e", "561f24", "62262a", "6e2e32"], 10, combo(grass_marks("3a1418", "8a3a3a", 45, False), speck_marks(["2a0e10", "8a4a40"], 20)))
# 11 town patch (lighter clover)
M[11] = tile(["5a9a36", "66a83e", "72b446", "80c050"], 12, grass_marks("4a8a2e", "96d062", 70))
# 12 dirt path
M[12] = tile(["8a6a46", "947450", "9e7e58", "a88862"], 13, dirt_marks("6e5236", "c0a07a", 30), bands=(0.3, 0.5, 0.72))
# 14 snow path: trodden slush
M[14] = tile(["a4b0c0", "b0bccc", "bcc6d4", "c8d0dc"], 14, dirt_marks("8a96a8", "dce4ee", 26))
# 15 sand path
M[15] = tile(["c49a62", "cca46c", "d4ae76", "dcb880"], 15, dirt_marks("a88050", "ecd0a0", 24))
for k, v in M.items():
    place(k, v)
img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
img.save(sys.argv[2])
print("ground atlas written", img.size)
