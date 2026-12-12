"""Villagers as 8-bit sprites, in the same 12x16 -> Scale2x style as Kael.
The sheets are palette-INDEXED (red channel = 10 * index): the game recolours them per person with a
small shader, so a handful of sheets covers every villager's clothes, hair, beard, apron and hat.
Sheets: assets/folk/<body>_<head>.png, 192x96 = rows front/side/back x 8 frames
(walk0-3, work-raise, work-strike, hurt, breath).   Usage: python3 tools/folk8.py assets/folk"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scale2x import scale2x

IDX = {".": 0, "K": 1, "s": 2, "S": 3, "e": 4, "H": 5, "h": 6, "T": 7, "t": 8, "L": 9, "l": 10, "B": 11,
       "W": 12, "A": 13, "X": 14, "C": 15, "c": 16, "O": 17, "o": 18}

HEADS = {
    "front": {
        "hair": ["....KKKK....", "...KHHHHK...", "..KHHHHHhK..", "..KHssssHK..", "..KsessesK..", "..KSXXXXSK.."],
        "long": ["....KKKK....", "...KHHHHK...", "..KHHHHHhK..", "..KHssssHK..", ".KHsessesHK.", ".KHSXXXXShK."],
        "bun": ["....KHHK....", "...KHHHHK...", "..KHHHHHhK..", "..KHssssHK..", "..KsessesK..", "..KSXXXXSK.."],
        "hood": ["....KKKK....", "...KOOOOK...", "..KOOOOOoK..", "..KOssssoK..", "..KOesseoK..", ".KOOSXXSooK."],
        "bald": ["............", "....KKKK....", "...KssssK...", "..KsssssSK..", "..KsessesK..", "..KSXXXXSK.."],
        "hat": ["...KKKKKK...", "..KCCCCCcK..", "KcCCCCCCCCcK", "KKcHssssHcKK", "..KsessesK..", "..KSXXXXSK.."],
        "cap": ["....KKKK....", "...KCCCCK...", "..KCCCCCcK..", "..KcssssHK..", "..KsessesK..", "..KSXXXXSK.."],
    },
    "side": {
        "hair": ["....KKKK....", "...KHHHHK...", "..KHHHHHHK..", "..KHHHSssK..", "..KHHHSseK..", "..KhHHSXXK.."],
        "long": ["....KKKK....", "...KHHHHK...", "..KHHHHHHK..", "..KHHHSssK..", ".KHHHHSseK..", ".KHHhHSXXK.."],
        "bun": ["....KKKK....", "..KKHHHHK...", ".KHHHHHHHK..", "..KHHHSssK..", "..KHHHSseK..", "..KhHHSXXK.."],
        "hood": ["....KKKK....", "...KOOOOK...", "..KOOOOOOK..", "..KOOOSssK..", "..KOOOSseK..", ".KOOoOSXXK.."],
        "bald": ["............", "....KKKK....", "...KssssK...", "..KSssssssK.", "..KSSsssseK.", "..KSSSSXXXK."],
        "hat": ["...KKKKK....", "..KCCCCCK...", ".KCCCCCCcK..", "KcccccccccKK", "..KHHHSseK..", "..KhHHSXXK.."],
        "cap": ["....KKKK....", "...KCCCCK...", "..KCCCCCCK..", "..KcHHcccccK", "..KHHHSseK..", "..KhHHSXXK.."],
    },
    "back": {
        "hair": ["....KKKK....", "...KHHHHK...", "..KHHHHHhK..", "..KHHHHHhK..", "..KHHHHHhK..", "..KhHHHHhK.."],
        "long": ["....KKKK....", "...KHHHHK...", "..KHHHHHhK..", "..KHHHHHhK..", ".KHHHHHHHhK.", ".KhHHHHHHhK."],
        "bun": ["....KHHK....", "...KHHHHK...", "..KHHHHHhK..", "..KHHHHHhK..", "..KHHHHHhK..", "..KhHHHHhK.."],
        "hood": ["....KKKK....", "...KOOOOK...", "..KOOOOOoK..", "..KOOOOOoK..", "..KOOOOOoK..", ".KOOOOOOooK."],
        "bald": ["............", "....KKKK....", "...KssssK...", "..KsssssSK..", "..KsssssSK..", "..KSssssSK.."],
        "hat": ["...KKKKKK...", "..KCCCCCcK..", "KcCCCCCCCCcK", "KKcHHHHHHcKK", "..KHHHHHhK..", "..KhHHHHhK.."],
        "cap": ["....KKKK....", "...KCCCCK...", "..KCCCCCcK..", "..KcccccHK..", "..KHHHHHhK..", "..KhHHHHhK.."],
    },
}
TORSO = {
    "front": [".KTTTTTTttK.", "KTTTAAAATttK", "KTtTAAAATtTK", "KTtWWWWWWtTK", "KsTTAAAATtsK", ".KTTAAAAttK."],
    "side": [".KTTTTTTK...", "KTTTTTTTK...", "KTTtTTTTsK..", "KtWWWWWWK...", "KTTTTAAAK...", ".KtTTAAK...."],
    "back": [".KTTTTTTttK.", "KTTTTTTTTttK", "KTtTTTTTTtTK", "KTtWWWWWWtTK", "KsTTTTTTTtsK", ".KTTTTTTttK."],
}
LEGS = {
    "tunic": {
        "fb": [["..KtLLlLtK..", "...KLlKLlK..", "...KBBKBBK..", "...KKKKKKK.."],
               ["..KtLLlLtK..", "...KLlKBBK..", "...KBBKKKK..", "...KKKK....."],
               ["..KtLLlLtK..", "...KLlKLlK..", "...KBBKBBK..", "...KKKKKKK.."],
               ["..KtLLlLtK..", "...KBBKLlK..", "...KKKKBBK..", "......KKKK.."]],
        "s": [["..KtLLlK....", "...KLlK.....", "...KBBBK....", "...KKKKK...."],
              ["..KtLLlK....", "..KLlKLlK...", ".KBBK.KBBK..", ".KKKK.KKKK.."],
              ["..KtLLlK....", "...KLlK.....", "...KBBBK....", "...KKKKK...."],
              ["..KtLlLK....", "..KlLKlLK...", ".KBBK.KBBK..", ".KKKK.KKKK.."]],
    },
    "robe": {
        "fb": [["..KTTAATtK..", "..KTTAATtK..", "..KtTTTTtK..", "...KBKKBK..."],
               ["..KTTAATtK..", "..KTTAATtK..", ".KtTTTTTtK..", "..KBBKK....."],
               ["..KTTAATtK..", "..KTTAATtK..", "..KtTTTTtK..", "...KBKKBK..."],
               ["..KTTAATtK..", "..KTTAATtK..", "..KtTTTTTtK.", ".....KKBBK.."]],
        "s": [["..KTTTAK....", "..KTTTTAK...", "..KtTTTTK...", "...KBBBK...."],
              [".KTTTTAK....", ".KTTTTTAK...", ".KtTTTTTTK..", ".KBK..KBBK.."],
              ["..KTTTAK....", "..KTTTTAK...", "..KtTTTTK...", "...KBBBK...."],
              [".KTTTTAK....", ".KTTTTTAK...", ".KtTTTTTTK..", ".KBBK..KBK.."]],
    },
}


def G(rows):
    g = [list(r) for r in rows]
    for r in g:
        assert len(r) == 12, "".join(r)
    return g


def outline(g):
    H = len(g)
    out = [r[:] for r in g]
    for y in range(H):
        for x in range(12):
            if g[y][x] == ".":
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < 12 and 0 <= yy < H and g[yy][xx] not in ".K":
                        out[y][x] = "K"
                        break
    return out


def frames(view, body, head):
    hv = HEADS[view][head]
    top = hv + TORSO[view]
    legs = LEGS[body]["s" if view == "side" else "fb"]
    fr = []
    for fi in range(4):
        rows = top + legs[fi] if fi in (0, 2) else ["." * 12] + top[:-1] + legs[fi]
        fr.append(G(rows))
    # work: raise the tool hand / strike it down
    w1 = G(top + legs[0]); w2 = G(["." * 12] + top[:-1] + legs[1 if view == "side" else 0])
    if view == "side":
        w1[8][9] = "."; w1[8][8] = "T"; w1[6][9] = "s"; w1[5][9] = "K" if w1[5][9] == "." else w1[5][9]
        w2[9 + 1][9] = "s"
    elif view == "front":
        w1[10][1] = "T"; w1[10][10] = "T"; w1[7][0] = "s"; w1[7][11] = "s"
        w2[11][5] = "s"; w2[11][6] = "s"
    else:
        w1[10][1] = "T"; w1[10][10] = "T"; w1[7][0] = "s"; w1[7][11] = "s"
    hurt = G(top + legs[0])
    for r in hurt:
        for i, ch in enumerate(r):
            if ch == "e":
                r[i] = "S"
    breath = G(["." * 12] + top[:-1] + legs[0])
    return [outline(f) for f in fr + [w1, w2, hurt, breath]]


def thin(big):
    """Scale2x doubles the outline: keep only its outer pixel; the inner one takes the neighbouring colour."""
    A = big > 0
    isK = big == 1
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


def sheet(body, head):
    idx = np.zeros((48, 96), np.uint8)
    for vi, view in enumerate(["front", "side", "back"]):
        for fi, g in enumerate(frames(view, body, head)):
            for y, r in enumerate(g):
                for x, ch in enumerate(r):
                    idx[vi * 16 + y, fi * 12 + x] = IDX[ch]
    rgba = np.zeros((48, 96, 4), np.uint8)
    rgba[..., 0] = idx
    rgba[..., 3] = np.where(idx > 0, 255, 0)
    big = scale2x(rgba)[..., 0]
    big = thin(big)
    out = np.zeros(big.shape + (4,), np.uint8)
    out[..., 0] = big * 10
    out[..., 3] = np.where(big > 0, 255, 0)
    return out


OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
for body in ("tunic", "robe"):
    for head in HEADS["front"]:
        Image.fromarray(sheet(body, head)).save("%s/%s_%s.png" % (OUT, body, head))
print("ok")
