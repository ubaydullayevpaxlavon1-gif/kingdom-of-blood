"""Turn a fine-pixel sprite into 8-bit: halve it (box), cut the palette, outline it, double it back (each art
pixel = one 2x2 world block). Size is kept, so the game code needs no changes. Skips files already done."""
import sys
import numpy as np
from PIL import Image
import os
sys.path.insert(0, os.path.dirname(__file__))
from scale2x import scale2x
def is_blocky(im):
    a = np.array(im)
    return a.shape[0] % 2 == 0 and a.shape[1] % 2 == 0 and (a[0::2, 0::2] == a[1::2, 1::2]).all() and (a[0::2, 0::2] == a[0::2, 1::2]).all()
def pixelize(path, ncol=14, outline=True):
    im = Image.open(path).convert("RGBA")
    W, H = im.size
    W2, H2 = (W + 1) // 2, (H + 1) // 2
    pad = Image.new("RGBA", (W2 * 2, H2 * 2), (0, 0, 0, 0)); pad.paste(im, (0, 0))
    arr = np.array(pad).astype(float)
    a = arr[..., 3:4] / 255.0
    pre = arr[..., :3] * a
    blk = lambda x: (x[0::2, 0::2] + x[1::2, 0::2] + x[0::2, 1::2] + x[1::2, 1::2]) / 4.0
    A = blk(a)
    rgb = blk(pre) / np.maximum(A, 1e-4)
    small = np.zeros((H2, W2, 4), np.uint8)
    small[..., :3] = np.clip(rgb, 0, 255)
    small[..., 3] = np.where(A[..., 0] > 0.45, 255, 0)
    s = Image.fromarray(small)
    q = s.convert("RGB").quantize(colors=ncol, method=Image.Quantize.MEDIANCUT).convert("RGB")
    q.putalpha(s.getchannel("A"))
    big = scale2x(np.array(q.convert("RGBA")))
    if outline:   # 1-px dark outline at full resolution, like hand-made sprites
        AA = big[..., 3] > 0
        ring = np.zeros_like(AA)
        ring[1:, :] |= AA[:-1, :]; ring[:-1, :] |= AA[1:, :]; ring[:, 1:] |= AA[:, :-1]; ring[:, :-1] |= AA[:, 1:]
        ring &= ~AA
        big[ring] = (16, 14, 18, 255)
    Image.fromarray(big).crop((0, 0, W, H)).save(path)
    return True
if __name__ == "__main__":
    ol = "--no-outline" not in sys.argv
    n = 0
    for p in sys.argv[1:]:
        if p.startswith("--"): continue
        n += pixelize(p, outline=ol)
    print("pixelized", n)
