"""Recover pixel art from a (lossy, rescaled) screenshot of sprites drawn at an integer scale on a magenta key.
Each art pixel is sampled at its centre; magenta -> transparent; colours snapped to a small per-sprite palette.
Usage: python3 tools/shot_unpack.py shot.jpg outdir scale cols viewW viewH  name:w:h ..."""
import sys
import numpy as np
from PIL import Image

shot = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(float)
outd, sc, cols, vw, vh = sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), float(sys.argv[5]), float(sys.argv[6])
fx, fy = shot.shape[1] / vw, shot.shape[0] / vh
specs = [s.split(":") for s in sys.argv[7:]]
for k, (nm, w, h) in enumerate(specs):
    w, h = int(w), int(h)
    ox, oy = (k % cols) * w * sc, (k // cols) * h * sc
    out = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            cx, cy = (ox + (x + 0.5) * sc) * fx, (oy + (y + 0.5) * sc) * fy
            x0, y0 = int(cx), int(cy)
            if y0 >= shot.shape[0] or x0 >= shot.shape[1]:
                continue
            c = shot[y0, x0]
            mag = abs(c[0] - 255) + c[1] + abs(c[2] - 255)
            if mag < 150 or (c[0] > 200 and c[2] > 200 and c[1] < 90):
                continue
            out[y, x, :3] = c
            out[y, x, 3] = 255
    A = out[..., 3] > 0
    if A.any():
        q = Image.fromarray(out[..., :3]).quantize(colors=28, method=Image.Quantize.MEDIANCUT).convert("RGB")
        out[..., :3] = np.asarray(q)
        out[~A] = 0
        # magenta fringe left by jpeg: pixels that are pinkish and on the edge go away
        r, g, b = out[..., 0].astype(int), out[..., 1].astype(int), out[..., 2].astype(int)
        pink = A & (r > 150) & (b > 130) & (g < r - 60)
        out[pink] = 0
        if __import__("os").environ.get("KEEPBIG"):
            from scipy import ndimage
            lab, n = ndimage.label(out[..., 3] > 0)
            if n > 1:
                sz = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
                big = int(np.argmax(sz)) + 1
                keep = np.zeros_like(lab, bool)
                for j in range(1, n + 1):
                    if j == big or sz[j - 1] > sz[big - 1] * 0.25:
                        keep |= lab == j
                out[~keep] = 0
        ys, xs = np.nonzero(out[..., 3])
        if not __import__("os").environ.get("NOCROP"): out = out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    Image.fromarray(out).save("%s/%s.png" % (outd, nm))
    print(nm, out.shape)
