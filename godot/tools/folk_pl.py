"""PixelLab villagers (48px rotations recovered by shot_unpack.py) -> assets/folk/pl_<name>_<s|e|n>.png at 3/4 size.
Usage: python3 tools/folk_pl.py frames_dir name"""
import sys
import numpy as np
from PIL import Image, ImageFilter
src, name = sys.argv[1], sys.argv[2]
for v in "sen":
    a = np.asarray(Image.open("%s/%s.png" % (src, v)).convert("RGBA"))
    ys, xs = np.nonzero(a[..., 3])
    a = a[:ys.max() + 1]
    C = 36
    h = a.shape[0]
    th, tw = round(h * 0.75), C
    pm = a.astype(float); pm[..., :3] *= pm[..., 3:] / 255
    sm = np.asarray(Image.fromarray(pm.astype(np.uint8)).resize((tw, th), Image.LANCZOS)).astype(float)
    al = sm[..., 3]; A = al > 120
    col = np.where(al[..., None] > 1, sm[..., :3] * 255 / np.maximum(al[..., None], 1), 0).clip(0, 255)
    col = np.asarray(Image.fromarray(col.astype(np.uint8)).filter(ImageFilter.UnsharpMask(1, 70, 2)))
    o = np.zeros((th + 1, tw, 4), np.uint8)
    o[:th, :, :3] = col; o[:th, :, 3] = A * 255
    B = o[..., 3] > 0; r = np.zeros_like(B)
    r[1:] |= B[:-1]; r[:-1] |= B[1:]; r[:, 1:] |= B[:, :-1]; r[:, :-1] |= B[:, 1:]; r &= ~B
    o[r] = (12, 10, 12, 255)
    ys, xs = np.nonzero(o[..., 3])
    o = o[:ys.max() + 1]
    Image.fromarray(o).save("assets/folk/pl_%s_%s.png" % (name, v))
    print(name, v, o.shape)
