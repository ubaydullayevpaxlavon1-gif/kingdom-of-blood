"""Makes a painting speak the game's own language: flat clusters instead of brush noise, thin outlines, a hand-stippled grain,
muted dark-fantasy colours - and every last pixel taken from the palette the rest of the world is already drawn with."""
import os, glob
import numpy as np, cv2
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
def lab(a): return cv2.cvtColor(a.astype(np.float32) / 255, cv2.COLOR_RGB2LAB)
def rgb(l): return np.clip(cv2.cvtColor(l.astype(np.float32), cv2.COLOR_LAB2RGB) * 255 + .5, 0, 255).astype(np.uint8)
def _pal():
    P = []
    src = [('env/castle/*.png', 14000), ('env/*.png', 22000), ('tiles/ground.png', 14000), ('sea/tavern_*.png', 9000), ('sea/warehouse_*.png', 9000), ('sea/harbour_*.png', 6000), ('outpost/*.png', 14000), ('env/kob/*.png', 7000), ('env/oga/*.png', 7000), ('hero/kr_*.png', 5000)]
    rng = np.random.default_rng(1)
    for g, n in src:
        q = []
        for f in sorted(glob.glob(os.path.join(A, g))):
            if 'glow' in f: continue
            a = cv2.imread(f, cv2.IMREAD_UNCHANGED)
            if a is None: continue
            p = cv2.cvtColor(a[..., :3], cv2.COLOR_BGR2RGB); q.append(p[a[..., 3] > 200] if a.shape[2] == 4 else p.reshape(-1, 3))
        if q: q = np.concatenate(q); P.append(q[rng.integers(0, len(q), n)])
    l = lab(np.concatenate(P).reshape(1, -1, 3))[0]; cv2.setRNGSeed(5)
    _, _, c = cv2.kmeans(l, 150, None, (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 40, .2), 2, cv2.KMEANS_PP_CENTERS)
    return c
PAL = _pal()
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16 - .5
def flat(p, n=2):
    """brush noise away, edges kept"""
    for _ in range(n): p = cv2.bilateralFilter(p, 7, 26, 4)
    return p
def fires(a):
    h = cv2.cvtColor(a, cv2.COLOR_RGB2HSV).astype(int); k = ((h[..., 0] > 8) & (h[..., 0] < 32) & (h[..., 1] > 150) & (h[..., 2] > 205)).astype(np.uint8)
    k = cv2.morphologyEx(k, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)); return (k > 0) | ((cv2.dilate(k, np.ones((5, 5), np.uint8)) > 0) & (h[..., 2] > 215) & (h[..., 0] > 5) & (h[..., 0] < 42))
def grade(a, chroma=.66, dark=.94, green=True, keep_fire=True):
    """in: RGB. The painting's sunny oranges fall to the world's browns, its olive leaves to the world's cold greens."""
    l = lab(a); f = fires(a) if keep_fire else np.zeros(a.shape[:2], bool); L, x, y = l[..., 0].copy(), l[..., 1].copy(), l[..., 2].copy()
    g = (x < 2) & (y > 7) & green
    o = l.copy(); C = np.hypot(x, y); k = chroma * np.where(C > 28, (28 + (C - 28) * .36) / np.maximum(C, 1), 1.0)
    o[..., 0] = np.where(L > 60, 60 + (L - 60) * .72, L) * dark; o[..., 1] = x * k; o[..., 2] = y * k - .5
    o[..., 1][g] = -13 - .10 * C[g]; o[..., 2][g] = 8 + .16 * C[g]; o[..., 0][g] = (L[g] * .84)
    o[..., 0][f] = L[f]; o[..., 1][f] = x[f] * .9; o[..., 2][f] = y[f] * .92
    return o, f
def snap(o, f=None, grain=3.0):
    """every pixel to the nearest colour the game already owns; the grain of the grass runs through it"""
    h, w = o.shape[:2]; q = o.copy(); q[..., 0] += np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w] * grain
    fl = q.reshape(-1, 3); wt = np.array([1.0, 1.25, 1.25], np.float32); out = np.zeros((len(fl), 3), np.float32); pw = PAL * wt
    for i in range(0, len(fl), 60000):
        s = fl[i:i + 60000] * wt; d = ((s[:, None] - pw[None]) ** 2).sum(2); out[i:i + 60000] = PAL[d.argmin(1)]
    r = rgb(out.reshape(h, w, 3))
    if f is not None: r[f] = rgb(o)[f]
    return r
def thin(a, lim=30):
    """heavy outlines lose a pixel on every side"""
    d = (a.max(2) < lim).astype(np.uint8); core = cv2.erode(d, np.ones((3, 3), np.uint8)); rim = (d > 0) & (core == 0)
    # only lines: a rim with something light close by
    _, idx = cv2.distanceTransformWithLabels(d, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.nonzero(d == 0); tab = np.zeros((idx.max() + 1, 3), np.uint8); tab[idx[ys, xs]] = a[ys, xs]; o = a.copy(); o[rim] = (tab[idx[rim]] * .62).astype(np.uint8); return o
def specks(a):
    """no lonely pixels"""
    p = np.pad(a.astype(np.int32), ((1, 1), (1, 1), (0, 0)), 'edge'); c = p[..., 0] * 65536 + p[..., 1] * 256 + p[..., 2]; m = c[1:-1, 1:-1]; n = [c[:-2, 1:-1], c[2:, 1:-1], c[1:-1, :-2], c[1:-1, 2:]]
    alone = np.all([m != q for q in n], 0); two = (n[0] == n[1]) | (n[2] == n[3]); src = np.where(n[2] == n[3], n[2], n[0]); k = alone & two; o = a.copy(); s = src[k]; o[k] = np.stack([s >> 16, (s >> 8) & 255, s & 255], -1); return o
