"""Kael from PixelLab (character 56c76788…, 68x68 animation frames) -> assets/hero/kael_pl.png
Rows: 0 south, 1 east (west is mirrored in game), 2 north, 3 roll.
Cols: 0-7 walk cycle, 8 wind-up, 9 strike, 10 hurt, 11 idle, 12-19 slash (east row only; others reuse walk).
Frames are recovered from screenshots by tools/shot_unpack.py into a folder of s0..s7 / e0..e7 / n0..n7 / a0..a7.
Usage: python3 tools/kael_pl.py frames_dir out_dir scale"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

src, outd, S = sys.argv[1], sys.argv[2], float(sys.argv[3])
N = 68
C = int(round(N * S))


def load(n):
    p = "%s/%s.png" % (src, n)
    return np.asarray(Image.open(p).convert("RGBA")) if os.path.exists(p) else None


def down(a):
    if S == 1.0:
        return a.copy()
    pm = a.astype(float)
    pm[..., :3] *= pm[..., 3:] / 255
    sm = np.asarray(Image.fromarray(pm.astype(np.uint8)).resize((C, C), Image.LANCZOS)).astype(float)
    al = sm[..., 3]
    A = al > 120
    col = np.where(al[..., None] > 1, sm[..., :3] * 255 / np.maximum(al[..., None], 1), 0).clip(0, 255)
    col = np.asarray(Image.fromarray(col.astype(np.uint8)).filter(ImageFilter.UnsharpMask(1, 70, 2))).astype(float)
    out = np.zeros((C, C, 4), np.uint8)
    out[..., :3] = col.clip(0, 255)
    out[..., 3] = A * 255
    return out


def shift(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape[:2]
    xs, xd = (0, dx) if dx >= 0 else (-dx, 0)
    ys, yd = (0, dy) if dy >= 0 else (-dy, 0)
    o[yd:h - ys, xd:w - xs] = a[ys:h - yd, xs:w - xd]
    return o


def outline(a):
    A = a[..., 3] > 0
    ring = np.zeros_like(A)
    ring[1:] |= A[:-1]; ring[:-1] |= A[1:]; ring[:, 1:] |= A[:, :-1]; ring[:, :-1] |= A[:, 1:]
    ring &= ~A
    o = a.copy()
    o[ring] = (10, 9, 12, 255)
    return o


sheet = np.zeros((4 * C, 20 * C, 4), np.uint8)
for r, p in enumerate("sen"):
    walk = [load("%s%d" % (p, i)) for i in range(8)]
    cells = [down(w) for w in walk]
    k = max(1, int(round(S)))
    idle = cells[0]
    wind = shift(cells[2], -k if p == "e" else 0, -k)
    strike = shift(cells[6], 2 * k if p == "e" else 0, k)
    hurt = shift(cells[0], -k if p == "e" else 0, 0)
    row = cells + [wind, strike, hurt, idle]
    slash = [load(("a%d" if p == "e" else p + "a%d") % i) for i in range(8)]
    for i, s in enumerate(slash):
        row.append(down(s) if s is not None else (cells[i] if p != "e" else strike))
    for c, img in enumerate(row):
        sheet[r * C:(r + 1) * C, c * C:(c + 1) * C] = outline(img) if S != 1.0 else img
# roll: the south idle tucked and turned in quarter steps (crisp, no resampling)
ball = down(load("s0"))
for q in range(4):
    sheet[3 * C:4 * C, q * C:(q + 1) * C] = np.rot90(ball, -q)
# row 3 extras from PixelLab when present: cols 4-11 dodge roll (r0..r7, east), 12-19 death (d0..d7, east)
for base, pre in ((4, "r"), (12, "d")):
    for i in range(8):
        a = load("%s%d" % (pre, i))
        if a is not None:
            sheet[3 * C:4 * C, (base + i) * C:(base + i + 1) * C] = outline(down(a)) if S != 1.0 else down(a)
Image.fromarray(sheet).save(outd + "/kael_pl.png")
white = sheet.copy()
white[white[..., 3] > 0, :3] = 255
Image.fromarray(white).save(outd + "/kael_pl_white.png")
print("cell", C, "sheet", sheet.shape)
