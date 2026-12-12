"""Kael as an 8-bit sprite: 12x16 art pixels, drawn at x2 so each art pixel is one world block.
3 rows (front / side / back) x 4 walk frames. Bold outline and clear colours so he reads on any ground."""
from PIL import Image
import sys
PAL = {
    ".": None, "K": "07070a",
    "r": "4e5262", "R": "2b2d38", "D": "16171e",        # black cloak + hood, cold sheen on the lit folds
    "s": "e2b48e", "S": "a87458", "e": "1a1012",        # face
    "L": "3c363a", "l": "201c22", "Y": "e8c050",        # black leather, belt, gold buckle
    "M": "c8d2da", "m": "6e7a86",                        # steel pauldrons / sword
    "P": "2a2a34", "p": "17171e", "B": "1c1612",        # dark trousers, boots
}
FRONT = [
    "....KKKK....",
    "...KrRRRK...",
    "..KrRRRRDK..",
    "..KRssssDK..",
    "..KResesDK..",
    "..KRSssSDK..",
    ".KrrRRRRDDK.",
    "KrMMLLLLMmDK",
    "KrRLLlLLlRDK",
    "KrRlllYllRDK",
    "KsRLLLLLLDsK",
    ".KRDLLLLDDK.",
]
SIDE = [
    "....KKKK....",
    "...KrRRRK...",
    "..KrRRRRRK..",
    "..KRRRSssK..",
    "..KRRRSseK..",
    "..KDRRSSsK..",
    ".KrRRRRRK...",
    "KrRMMLLLK...",
    "KrRmLLLLsK..",
    "KrRlllYlK...",
    "KrRLLLLLK...",
    ".KDDLLLK....",
]
BACK = [
    "....KKKK....",
    "...KrRRRK...",
    "..KrRRRRDK..",
    "..KRRRRRDK..",
    "..KRRRRRDK..",
    "..KRRRRRDK..",
    ".KrrRRRRDDK.",
    "KrMMRRRRMmDK",
    "KrRRRRRmRRDK",
    "KrRRRRmRRRDK",
    "KsRRRmRRRDsK",
    ".KRDmDDDDDK.",
]
LEG_FB = [
    ["..KDPPpPDK..", "...KPpKPpK..", "...KBBKBBK..", "...KKKKKKK.."],
    ["..KDPPpPDK..", "...KPpKBBK..", "...KBBKKKK..", "...KKKK....."],
    ["..KDPPpPDK..", "...KPpKPpK..", "...KBBKBBK..", "...KKKKKKK.."],
    ["..KDPPpPDK..", "...KBBKPpK..", "...KKKKBBK..", "......KKKK.."],
]
LEG_S = [
    ["..KDPPpK....", "...KPpK.....", "...KBBBK....", "...KKKKK...."],
    ["..KDPPpK....", "..KPpKPpK...", ".KBBK.KBBK..", ".KKKK.KKKK.."],
    ["..KDPPpK....", "...KPpK.....", "...KBBBK....", "...KKKKK...."],
    ["..KDPpPK....", "..KpPKpPK...", ".KBBK.KBBK..", ".KKKK.KKKK.."],
]
WIDE_FB = ["..KDPPpPDK..", "..KPpK.KPpK.", "..KBBK.KBBK.", "..KKKK.KKKK."]
BALL = [
    "....KKKK....",
    "..KKrRRRKK..",
    ".KrrRRRRRDK.",
    ".KrRMMRRRDK.",
    "KrRRLLLLRRDK",
    "KrRLlYlLLRDK",
    "KRRLLLLLRRDK",
    "KDRRssRRRDDK",
    ".KDRRRRRDDK.",
    ".KDDPPBBDDK.",
    "..KKDDDDKK..",
    "....KKKK....",
]

def grid(rows):
    return [list(r) for r in rows]

def shift(rows, dx, dy, keep_bottom=4):
    """Move the upper body by (dx, dy), leaving the legs (last keep_bottom rows) planted."""
    g = grid(rows)
    H = len(g)
    top_n = H - keep_bottom
    out = [["."] * 12 for _ in range(H)]
    for y in range(H):
        for x in range(12):
            if y >= top_n:
                out[y][x] = g[y][x]
    for y in range(top_n):
        for x in range(12):
            ny, nx = y + dy, x + dx
            if 0 <= ny < H and 0 <= nx < 12 and g[y][x] != ".":
                if ny >= top_n and out[ny][nx] != ".":
                    continue
                out[ny][nx] = g[y][x]
    if dy < 0:   # body lifted: stretch the waist so it stays attached to the legs
        for x in range(12):
            if out[top_n - 1][x] == "." and g[top_n - 1][x] != ".":
                out[top_n - 1][x] = g[top_n - 1][x]
    return out

def put(g, x, y, ch, ol=True):
    if 0 <= x < 12 and 0 <= y < len(g):
        g[y][x] = ch
        if ol:
            for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + ox, y + oy
                if 0 <= xx < 12 and 0 <= yy < len(g) and g[yy][xx] == ".":
                    g[yy][xx] = "K"

def frames_for(top, legs, side):
    base = top + legs[0]
    walk = []
    for fi in range(4):
        rows = top + legs[fi]
        if fi in (1, 3):
            rows = ["." * 12] + top[:-1] + legs[fi]
        walk.append(grid(rows))
    if side:
        wind = shift(top + legs[0], -1, 0)
        put(wind, 2, 4, "s"); put(wind, 1, 5, "S")                 # sword hand drawn back by the shoulder
        strike = shift(top + legs[1], 1, 1)
        for y in (8,):
            strike[y][10] = "s"; put(strike, 11, y, "s")              # arm thrust forward
        hurt = shift(top + legs[0], -1, 0)
    else:
        wind = shift(top + legs[0], 0, -1)
        for x in (1, 10):                                             # both hands raised to the shoulders
            put(wind, x, 5, "s")
        strike = shift(top + WIDE_FB, 0, 1)
        put(strike, 5, 12, "s"); put(strike, 6, 12, "s")                # blow driven down/forward
        hurt = shift(top + legs[0], 0, -1)
    for row in hurt:
        for i, ch in enumerate(row):
            if ch == "e":
                row[i] = "S"                                          # eyes squeezed shut
    breath = grid(["." * 12] + top[:-1] + legs[0])
    return walk + [wind, strike, hurt, breath]

def ball(k):
    g = grid(["." * 12] * 4 + BALL)
    sub = [row[:] for row in g[4:]]
    for _ in range(k):                                                 # quarter turns: crisp, no resampling
        sub = [list(r) for r in zip(*sub[::-1])]
    return g[:4] + sub

def sheet(white=False):
    im = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    rows = [frames_for(FRONT, LEG_FB, False), frames_for(SIDE, LEG_S, True), frames_for(BACK, LEG_FB, False),
            [ball(k) for k in range(4)]]
    for vi, fr in enumerate(rows):
        for fi, g in enumerate(fr):
            assert len(g) == 16, (vi, fi, len(g))
            for y, r in enumerate(g):
                for x, ch in enumerate(r):
                    c = PAL[ch]
                    if c is None:
                        continue
                    rgb = (255, 255, 255) if white else tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
                    im.putpixel((fi * 12 + x, vi * 16 + y), rgb + (255,))
    return im
import os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scale2x import scale2x
def thin(big):
    """Scale2x doubles the outline: keep only the outer pixel of it, the inner one takes the body colour."""
    K = np.array([0x07, 0x07, 0x0a])
    A = big[..., 3] > 0
    isK = A & (big[..., :3] == K).all(-1)
    nearT = np.zeros_like(A)
    nearT[1:, :] |= ~A[:-1, :]; nearT[:-1, :] |= ~A[1:, :]; nearT[:, 1:] |= ~A[:, :-1]; nearT[:, :-1] |= ~A[:, 1:]
    out = big.copy()
    ys, xs = np.where(isK & ~nearT)
    for y, x in zip(ys, xs):
        for oy, ox in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            yy, xx = y + oy, x + ox
            if 0 <= yy < A.shape[0] and 0 <= xx < A.shape[1] and A[yy, xx] and not isK[yy, xx]:
                out[y, x] = big[yy, xx]
                break
    return out
out = sys.argv[1]
for white, name in ((False, "kael8"), (True, "kael8_white")):
    small = np.array(sheet(white))
    Image.fromarray(thin(scale2x(small)) if not white else scale2x(small)).save(out + "/" + name + ".png")
print("ok")
