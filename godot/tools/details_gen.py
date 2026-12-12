"""Stardew-style ground detail sprites: chunky grass tufts, wildflowers, ferns, reeds, mushrooms and
pebbles, each its own 16x16 sprite with 3 shades and a dark outline. Writes over the matching cells of
assets/env/details.png and keeps the rest (bones, graves, crystals...)."""
import numpy as np, sys, math
from PIL import Image

atlas = np.array(Image.open(sys.argv[1]).convert("RGBA"))
cells = {"grass_a": 0, "grass_b": 1, "grass_dark": 2, "grass_dry": 3, "grass_snow": 4, "grass_purple": 5, "grass_red": 6,
         "flowers_red": 7, "flowers_yellow": 8, "flowers_white": 9, "flowers_blue": 10, "flowers_purple": 11, "flowers_pink": 12,
         "fern": 13, "fern_dark": 14, "reeds": 15, "grass_swamp": 16, "grass_sakura": 17,
         "mush_red": 32, "mush_brown": 33, "mush_glow": 34, "mush_violet": 35, "pebbles": 36, "pebbles_sand": 37}

def H(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)] + [255], np.uint8)

class Spr:
    def __init__(self): self.a = np.zeros((16, 16, 4), np.uint8)
    def px(self, x, y, c):
        x = int(round(x)); y = int(round(y))
        if 0 <= x < 16 and 0 <= y < 16: self.a[y, x] = c
    def outline(self, c):
        a = self.a; o = a.copy()
        op = a[..., 3] > 0
        for y in range(16):
            for x in range(16):
                if op[y, x]: continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < 16 and 0 <= yy < 16 and op[yy, xx]:
                        o[y, x] = c; break
        self.a = o

def blade(s, x0, y0, length, lean, cols, width=1):
    # a curved blade from the base (x0,y0) upward; dark at the base, light at the tip
    for i in range(length):
        t = i / max(1, length - 1)
        x = x0 + lean * (t ** 1.6) * length * 0.5
        y = y0 - i
        c = cols[0] if t < 0.35 else (cols[1] if t < 0.75 else cols[2])
        s.px(x, y, c)
        if width > 1 and t < 0.6: s.px(x + (1 if lean >= 0 else -1), y, cols[0] if t < 0.35 else cols[1])

def tuft(pal, seed, n=7, tall=9):
    r = np.random.default_rng(seed); s = Spr()
    cols = [H(c) for c in pal]
    leans = np.linspace(-1.3, 1.3, n) + r.uniform(-0.2, 0.2, n)
    for i, ln in enumerate(leans):
        x0 = 8 + ln * 2.2
        L = int(tall - abs(ln) * 2.2 + r.integers(-1, 2))
        blade(s, x0, 14, max(4, L), ln, cols, 2 if abs(ln) < 0.5 else 1)
    s.outline(H(pal[3]))
    return s.a

def flowers(petal, center, leaf, seed):
    r = np.random.default_rng(seed); s = Spr()
    lc = [H(c) for c in leaf]
    # leaves at the base
    for i, ln in enumerate((-1.1, -0.4, 0.5, 1.2)):
        blade(s, 8 + ln * 2.5, 14, 4 + (i % 2), ln, lc)
    heads = [(5, 7), (10, 5), (8, 9)] if seed % 2 == 0 else [(4, 8), (8, 5), (12, 8)]
    for hx, hy in heads:
        # stem
        for y in range(hy + 2, 14): s.px(hx + (0 if y > hy + 4 else 0), y, lc[1])
        pc = H(petal); pd = (H(petal).astype(int) * 0.72).astype(np.uint8); pd[3] = 255
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)): s.px(hx + dx, hy + dy, pc)
        s.px(hx - 1, hy + 1, pd); s.px(hx + 1, hy + 1, pd)
        s.px(hx, hy, H(center))
    s.outline(H(leaf[3]))
    return s.a

def fern(pal, seed):
    s = Spr(); cols = [H(c) for c in pal]
    for side, ang in ((-1, 0.9), (1, 0.9), (-1, 0.35), (1, 0.35), (0, 0)):
        L = 10 if side == 0 else 8
        for i in range(L):
            t = i / L
            x = 8 + side * (i * ang * 0.8) + (0 if side else 0)
            y = 14 - i * (1.0 - abs(side) * ang * 0.35)
            c = cols[0] if t < 0.3 else (cols[1] if t < 0.7 else cols[2])
            s.px(x, y, c)
            if i % 2 == 0 and i > 1:  # leaflets
                s.px(x - 1 if side >= 0 else x + 1, y - 1, cols[1])
                s.px(x + 1 if side >= 0 else x - 1, y + 1, cols[2] if t > 0.5 else cols[1])
    s.outline(H(pal[3]))
    return s.a

def reeds(seed):
    s = Spr(); g = [H("4a6a2a"), H("5e823a"), H("7a9a4a")]
    for x0, L in ((5, 12), (8, 14), (11, 11), (7, 9)):
        for i in range(L):
            s.px(x0 + (1 if i > L * 0.7 else 0), 14 - i, g[0] if i < L * 0.4 else g[1])
    for x0, L in ((5, 12), (8, 14), (11, 11)):
        for k in range(3):
            s.px(x0 + 1, 14 - L + k + 1, H("6a4024")); s.px(x0 + 2, 14 - L + k + 1, H("4a2a16"))
    s.outline(H("24361a"))
    return s.a

def mushroom(cap, spots, seed, glow=False):
    s = Spr(); c = H(cap); cd = (H(cap).astype(int) * 0.7).astype(np.uint8); cd[3] = 255
    cl = np.minimum(255, H(cap).astype(int) * 1.25).astype(np.uint8); cl[3] = 255
    for mx, my, r in ((6, 10, 3), (11, 12, 2)):
        for y in range(my + 1, 15): s.px(mx, y, H("e8dcc4")); s.px(mx + 1, y, H("c8bca4"))
        for dy in range(-r, 1):
            w = int(math.sqrt(max(0, r * r - dy * dy))) + 1
            for dx in range(-w, w + 1):
                s.px(mx + dx, my + dy, cl if dy == -r else (cd if dy == 0 else c))
        s.px(mx - 1, my - r + 1, H(spots)); s.px(mx + 1, my - 1, H(spots))
    s.outline(H("2a1a14"))
    return s.a

def pebbles(pal, seed):
    r = np.random.default_rng(seed); s = Spr()
    for cx, cy, w in ((5, 12, 3), (10, 13, 2), (8, 10, 2)):
        for y in range(-1, 2):
            for x in range(-w, w):
                c = pal[0] if y < 0 else (pal[2] if y > 0 else pal[1])
                if abs(x) + abs(y) <= w: s.px(cx + x, cy + y, H(c))
    s.outline(H(pal[3]))
    return s.a

GREEN = ["4e8e30", "62a83c", "84c858", "2e5a1e"]
SPR = {
    "grass_a": tuft(GREEN, 1), "grass_b": tuft(["58983a", "6eb446", "92d466", "36662a"], 2, 6, 8),
    "grass_dark": tuft(["2e5a24", "3c7030", "56904a", "1a3416"], 3, 8, 10),
    "grass_dry": tuft(["8a8040", "a49a52", "c4ba6e", "5a5228"], 4, 6, 8),
    "grass_snow": tuft(["6a8a70", "8aaa90", "e8f0f4", "3e5a48"], 5, 5, 7),
    "grass_purple": tuft(["4a3a6e", "5e4a8a", "8a6ab8", "2a2040"], 6, 7, 9),
    "grass_red": tuft(["5a1e24", "7a2a30", "a84048", "2e0e12"], 7, 6, 8),
    "grass_swamp": tuft(["3a5030", "4e6a3a", "6e8a4e", "222e1a"], 8, 8, 11),
    "grass_sakura": tuft(["4a8a36", "5ea042", "80c05a", "2a5220"], 9, 7, 9),
    "flowers_red": flowers("d83a3a", "f8d84a", GREEN, 10), "flowers_yellow": flowers("f0c830", "c86a1a", GREEN, 11),
    "flowers_white": flowers("f4f0e4", "f0c040", GREEN, 12), "flowers_blue": flowers("4a7ae0", "f8f0a0", GREEN, 13),
    "flowers_purple": flowers("a050d0", "f8e070", GREEN, 14), "flowers_pink": flowers("f08ab8", "fff0a0", ["4a8a36", "5ea042", "80c05a", "2a5220"], 15),
    "fern": fern(["3a7a2e", "4e9a3a", "72bc52", "1e4218"], 16), "fern_dark": fern(["24502a", "306a34", "4a8a46", "122a14"], 17),
    "reeds": reeds(18),
    "mush_red": mushroom("c83a32", "f4ecd8", 19), "mush_brown": mushroom("9a6a3a", "d8c09a", 20),
    "mush_glow": mushroom("4ac8e0", "e8ffff", 21), "mush_violet": mushroom("9a5ad0", "f0d8ff", 22),
    "pebbles": pebbles(["9a968c", "84807a", "66625c", "3a3834"], 23), "pebbles_sand": pebbles(["dcc08a", "c8aa74", "a8885a", "6a5432"], 24),
}
for name, a in SPR.items():
    c = cells[name]; x, y = (c % 16) * 16, (c // 16) * 16
    atlas[y:y + 16, x:x + 16] = a
Image.fromarray(atlas).save(sys.argv[2])
print("details written")
