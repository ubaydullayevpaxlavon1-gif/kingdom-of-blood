"""Cut AI-painted pixel-art sheets (2x2 buildings or 4x4 furniture on white) into game sprites.

  python3 tools/ai_houses.py sheet.jpg outdir cols rows width name1 name2 ...

Each cell: white backdrop removed by flood-fill from the cell border (light pixels inside the
building survive), cropped, scaled to `width` px (Lanczos), snapped to a 40-colour palette,
hard alpha and a 1-px charcoal outline, so it sits with the rest of the pixel art.
"""
import sys
from collections import deque
import numpy as np
from PIL import Image


SHADE = int(__import__("os").environ.get("SHADE", "150"))


def unwhite(a, tol=34):
    h, w = a.shape[:2]
    rgb = a[..., :3].astype(int)
    sat = rgb.max(2) - rgb.min(2)
    light = ((rgb.min(2) > 255 - tol) & (sat < 26)) | ((rgb.min(2) > SHADE) & (sat < 13))
    bg = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if light[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if light[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            yy, xx = y + dy, x + dx
            if 0 <= yy < h and 0 <= xx < w and not bg[yy, xx] and light[yy, xx]:
                bg[yy, xx] = True
                q.append((yy, xx))
    return ~bg


def cut(cell, width, colours=96, target_l=88, grade=True):
    a = np.asarray(cell.convert("RGBA")).copy()
    m = unwhite(a)
    rgb0 = a[..., :3].astype(int)
    m &= ~((rgb0.min(2) > 225) & ((rgb0.max(2) - rgb0.min(2)) < 18))
    # drop specks: keep components larger than 1.5% of the biggest
    from scipy import ndimage
    lab, n = ndimage.label(m)
    if n:
        sz = ndimage.sum(m, lab, range(1, n + 1))
        keep = np.isin(lab, [i + 1 for i, s in enumerate(sz) if s > sz.max() * 0.015])
        m &= keep
    ys, xs = np.where(m)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    a[~m] = 0
    a = a[y0:y1, x0:x1]
    im = Image.fromarray(a)
    hgt = max(1, round(im.height * width / im.width))
    # premultiplied resize so the white fringe does not bleed in
    pm = np.asarray(im).astype(float)
    pm[..., :3] *= pm[..., 3:] / 255
    sm = np.asarray(Image.fromarray(pm.astype(np.uint8)).resize((width, hgt), Image.LANCZOS)).astype(float)
    al = sm[..., 3]
    rgb = np.where(al[..., None] > 1, sm[..., :3] * 255 / np.maximum(al[..., None], 1), 0).clip(0, 255).astype(np.uint8)
    from PIL import ImageFilter
    if width < 100:   # small pixel-art cut: crisp the structure back up (beams, window frames, shingles)
        rgb = np.asarray(Image.fromarray(rgb).filter(ImageFilter.UnsharpMask(1.2, 120, 1)))
    A = al > 110
    q = Image.fromarray(rgb)
    if colours:
        q = q.quantize(colours, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert("RGB")
    rgbq = np.asarray(q).astype(int)
    # eat the pale fringe left by the white backdrop: light pixels on the silhouette edge go
    for _ in range(2):
        tr = ~A
        edge = np.zeros_like(A)
        edge[1:] |= tr[:-1]; edge[:-1] |= tr[1:]; edge[:, 1:] |= tr[:, :-1]; edge[:, :-1] |= tr[:, 1:]
        pale = edge & A & (rgbq.min(2) > 135) & ((rgbq.max(2) - rgbq.min(2)) < 40)
        A = A & ~pale
    # match the world's brightness (sprites sit around a mean luma of ~88)
    lum = (rgbq[..., 0] * 0.3 + rgbq[..., 1] * 0.59 + rgbq[..., 2] * 0.11)[A]
    if lum.size and target_l:
        gam = np.log(target_l / 255.0) / np.log(max(lum.mean(), 1) / 255.0)
        gam = float(np.clip(gam, 0.75, 1.0))
        rgbq = (255.0 * (rgbq / 255.0) ** gam).astype(int)
    if grade:
        f = rgbq.astype(float)
        l = (f[..., 0] * 0.3 + f[..., 1] * 0.59 + f[..., 2] * 0.11)[..., None]
        f = l + (f - l) * 0.88                     # desaturate
        mu = l[A].mean() if A.any() else 80.0
        f = mu + (f - mu) * 0.97                   # keep the contrast that carries the pixel detail
        import os
        ground = np.array([float(v) for v in os.environ.get('GROUND', '58,62,44').split(',')])
        sh = np.clip(1.0 - l / 110.0, 0, 1)
        f = f * (1 - 0.22 * sh) + ground * 0.22 * sh   # shadows share the ground's moss tone
        rgbq = f
    out = np.zeros((hgt, width, 4), np.uint8)
    out[..., :3] = np.clip(rgbq, 0, 255)
    out[..., 3] = A * 255
    # outline
    ring = np.zeros_like(A)
    ring[:-1] |= A[1:]; ring[:, 1:] |= A[:, :-1]; ring[:, :-1] |= A[:, 1:]   # above, left, right of the shape
    ring &= ~A
    low = np.zeros_like(A)
    rows = np.where(A.any(1))[0]
    if len(rows):
        low[max(0, rows[-1] - 5):] = True                                     # no outline along the footing
    ring &= ~low
    out[ring] = (24, 22, 20, 255)
    return Image.fromarray(out)


def main():
    src, outd, cols, rows, width = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]
    names = sys.argv[6:]
    widths = [int(x) for x in width.split(",")]
    im = Image.open(src).convert("RGB")
    W, H = im.size
    cw, ch = W / cols, H / rows
    for i, nm in enumerate(names):
        if nm == "-":
            continue
        c, r = i % cols, i // cols
        cell = im.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
        import os
        px = int(os.environ.get("PIX", "1"))
        wd = widths[i] if len(widths) > 1 else widths[0]
        sp = cut(cell, wd // px, colours=int(os.environ.get("COLS", "96")), grade=os.environ.get('NOGRADE') is None)
        if px > 1:
            # chunky pixel art: every art pixel is px x px screen pixels, like the rest of the town
            sp = sp.resize((sp.width * px, sp.height * px), Image.NEAREST)
        sp.save("%s/%s.png" % (outd, nm))
        print(nm, sp.size)


if __name__ == "__main__":
    main()
