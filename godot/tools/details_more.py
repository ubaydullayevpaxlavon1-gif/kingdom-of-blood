"""Extra hand-made ground details for the details atlas (16x16 cells), drawn as 8x8 pixel art and Scale2x'd."""
import json, sys, os
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scale2x import scale2x
P = {".": None, "k": "16141a", "g": "2e5a26", "G": "4c8a34", "l": "7cbc48", "y": "f2d250", "w": "f4f0e4", "r": "d8404a",
     "p": "b06ad8", "b": "5a8ae8", "o": "e88a3a", "n": "6a4a2a", "N": "9a6e40", "s": "7a7a84", "S": "a8a8b0", "m": "c8a070",
     "M": "e8d0a0", "v": "8a5ac8", "V": "b890e8", "d": "1e3a1a", "c": "c83a3a", "C": "f07060", "t": "3a7a7a"}
ART = {
 "meadow_a": ["..r...y.", ".rGr.yGy", "..g.w.g.", ".gGgwGg.", "gGlGgGlg", ".gGgGgg.", "..g.g...", "........"],
 "meadow_b": ["b.....p.", "Gb.y.pGp", ".g.yGy..", "gGlgGlg.", ".gGgGgGg", "gGgGlGg.", ".g..g...", "........"],
 "lavender": [".v...V..", ".V.v.v.V", ".v.V.V.v", "vg.g.vg.", ".g.g.g.g", "gGgGgGg.", ".g.g.g..", "........"],
 "tallgrass": ["..l...l.", ".lG..lG.", ".gG.lGg.", "lgGlgGgl", "gGgGgGgG", "dgGgdgGd", ".d.d.d..", "........"],
 "clover":   ["........", "..w..w..", ".GlG.Gl.", "GgGgGgG.", ".gGlgGgG", "gGgGgGg.", "........", "........"],
 "berrybush": ["..gGGg..", ".gGcGGg.", "gGGgCcGg", "gcGGgGGg", "gGGcGgCg", ".gGgGGg.", "..dggd..", "........"],
 "mush_cluster": ["........", ".cC.....", "cCCc.mM.", ".MM.mMMm", ".Mk..MM.", "gMg.gMg.", ".g...g..", "........"],
 "mossrock": ["........", "..ssss..", ".sSSlls.", "sSSllGls", "sSlGGlss", "ssGgGss.", ".gssssg.", "........"],
 "fern_big": ["...l....", "l.lG.l.l", "Gl.G.lG.", ".GlGlG..", "lGgGgGl.", ".gGgGg..", "..g.g...", "........"],
 "pond_reeds": ["..n.n...", ".nN.N.n.", ".N.lN.N.", "lG.G.lG.", ".tGtGt..", "ttttttt.", ".tttt...", "........"],
}
def cell(rows):
    a = np.zeros((8, 8, 4), np.uint8)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r[:8]):
            c = P.get(ch)
            if c:
                a[y, x] = [int(c[i:i + 2], 16) for i in (0, 2, 4)] + [255]
    return scale2x(a)
atlas = np.array(Image.open(sys.argv[1]).convert("RGBA"))
cells = json.load(open(sys.argv[2]))
used = set(cells.values())
free = [i for i in range(64) if i not in used]
for name, rows in ART.items():
    if name in cells:
        idx = cells[name]
    else:
        idx = free.pop(0); cells[name] = idx
    x, y = (idx % 16) * 16, (idx // 16) * 16
    atlas[y:y + 16, x:x + 16] = cell(rows)
Image.fromarray(atlas).save(sys.argv[1])
json.dump(cells, open(sys.argv[2], "w"))
print(len(cells), "cells")
