"""Cut AI-generated (ElevenLabs / Seedream) monster art into game sprites.
Input: a render of figures on a white background. Each figure is masked, downscaled to its world height,
sharpened, quantized to a small palette and given a 1px dark outline.
Usage: python3 tools/ai_sprites.py render.jpg outdir name:height name:height ..."""
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

src, outd = sys.argv[1], sys.argv[2]
specs = [s.split(":") for s in sys.argv[3:]]
a = np.asarray(Image.open(src).convert("RGB")).astype(float)
bgc = np.median(np.concatenate([a[:4].reshape(-1, 3), a[-4:].reshape(-1, 3)]), 0)
d = np.abs(a - bgc).max(-1)
m = ndimage.binary_fill_holes(ndimage.binary_closing(d > 40, iterations=2))
if all(len(sp) >= 5 for sp in specs):
    # figures touch: name:height:mode:x0:x1 - the largest blob inside each column window
    lab = np.zeros(m.shape, int)
    comps = []
    for k, sp in enumerate(specs):
        x0, x1 = int(sp[3]), int(sp[4])
        w = np.zeros_like(m); w[:, x0:x1] = m[:, x0:x1]
        l2, n2 = ndimage.label(w)
        sizes = ndimage.sum(w, l2, range(1, n2 + 1))
        big = int(np.argmax(sizes)) + 1
        lab[l2 == big] = k + 1
        comps.append((x0, k + 1))
    objs = ndimage.find_objects(lab)
else:
    lab, n = ndimage.label(m)
    objs = ndimage.find_objects(lab)
    comps = sorted((objs[i][1].start, i + 1) for i in range(n) if (lab == i + 1).sum() > 400)
assert len(comps) >= len(specs), (len(comps), len(specs))
for (x, ci), sp in zip(comps, specs):
    nm, hs = sp[0], sp[1]
    sl = objs[ci - 1]
    # "solid": a pale figure (polar bear, ghost) - keep its whole filled silhouette, white inside included
    inside = (lab[sl] == ci) if (len(sp) > 2 and sp[2] == "solid") else (lab[sl] == ci) & (d[sl] > 30)
    al = ndimage.binary_erosion(inside, iterations=2)
    rgb = a[sl]
    th = int(hs)
    tw = max(1, round(al.shape[1] * th / al.shape[0]))
    pm = np.zeros(rgb.shape[:2] + (4,), float)
    pm[..., :3] = rgb * al[..., None]
    pm[..., 3] = al * 255
    small = np.asarray(Image.fromarray(pm.clip(0, 255).astype(np.uint8), "RGBA").resize((tw, th), Image.LANCZOS)).astype(float)
    alpha = small[..., 3]
    A = alpha > 120
    col = np.where(alpha[..., None] > 1, small[..., :3] * 255 / np.maximum(alpha[..., None], 1), 0).clip(0, 255)
    im = Image.fromarray(col.astype(np.uint8)).filter(ImageFilter.UnsharpMask(radius=1, percent=90, threshold=2))
    col = np.asarray(im).astype(float)
    ck = float(__import__("os").environ.get("CONTRAST", "1.1"))
    col = np.clip((col - 105) * ck + 118, 0, 255)
    q = Image.fromarray(col.astype(np.uint8)).quantize(colors=16, method=Image.Quantize.MEDIANCUT).convert("RGB")
    s = np.zeros((th, tw, 4), np.uint8)
    s[..., :3] = np.asarray(q)
    s[..., 3] = A * 255
    s = np.pad(s, ((1, 0), (1, 1), (0, 0)))
    B = s[..., 3] > 0
    ring = np.zeros_like(B)
    ring[1:] |= B[:-1]; ring[:-1] |= B[1:]; ring[:, 1:] |= B[:, :-1]; ring[:, :-1] |= B[:, 1:]
    ring &= ~B
    s[ring] = (10, 9, 12, 255)
    Image.fromarray(s).save("%s/%s.png" % (outd, nm))
    print(nm, s.shape)
