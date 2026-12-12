"""Kael paper-doll rig: separates the longsword baked into every PixelLab frame from the body.

  python3 tools/kael_rig.py  ->  assets/hero/kael_body.png (+ _white), assets/hero/kael_rig.json
Per frame (key = view*cols+fi): hand pivot (cell px), blade angle (deg), blade length. The game then
redraws the sword itself - at the baked angle for the original frames, at any angle for new poses -
and draws other weapons without a ghost longsword in Kael's hand.
"""
import numpy as np, json
from PIL import Image
from scipy import ndimage

C = 51
SRC = 'assets/hero/kael_pl.png'


def best_line(steel, alpha):
    ys, xs = np.nonzero(steel)
    if len(xs) < 6:
        return None
    best = None
    for deg in range(0, 180, 2):
        th = np.radians(deg)
        d = np.array([np.cos(th), np.sin(th)])
        nrm = np.array([-d[1], d[0]])
        off = xs * nrm[0] + ys * nrm[1]
        for o in np.unique(np.round(off)):
            sel = np.abs(off - o) <= 0.75
            if sel.sum() < 6:
                continue
            t = np.sort(xs[sel] * d[0] + ys[sel] * d[1])
            # longest run with gaps of at most 2.2 px
            gaps = np.diff(t) > 2.2
            starts = np.concatenate([[0], np.nonzero(gaps)[0] + 1])
            ends = np.concatenate([np.nonzero(gaps)[0], [len(t) - 1]])
            for s0, e0 in zip(starts, ends):
                ln = t[e0] - t[s0]
                cnt = e0 - s0 + 1
                score = ln + cnt * 0.6
                if ln >= 8 and (best is None or score > best[0]):
                    best = (score, d, nrm, o, t[s0], t[e0], ln)
    return best


def main():
    im = np.asarray(Image.open(SRC).convert('RGBA')).copy()
    imw = np.asarray(Image.open(SRC.replace('.png', '_white.png')).convert('RGBA')).copy()
    rows, cols = im.shape[0] // C, im.shape[1] // C
    rig = {}
    yy, xx = np.mgrid[0:C, 0:C]
    for v in range(rows):
        for f in range(cols):
            cell = im[v * C:(v + 1) * C, f * C:(f + 1) * C]
            a = cell[..., 3] > 0
            if not a.any():
                continue
            rgb = cell[..., :3].astype(float)
            L = rgb.mean(2)
            sat = rgb.max(2) - rgb.min(2)
            steel = a & (L > 105) & (sat < 45)
            bl = best_line(steel, a)
            if bl is None:
                continue
            _, d, nrm, o, t0, t1, ln = bl
            pt = xx * d[0] + yy * d[1]
            po = xx * nrm[0] + yy * nrm[1] - o
            # the blade with its dark edge, a little past both ends (point and crossguard)
            m = a & (np.abs(po) <= 2.1) & (pt >= t0 - 2.5) & (pt <= t1 + 2.0)
            st = np.ones((5, 5), bool)
            body = ndimage.binary_opening(a & ~m, structure=st)
            # the blade often runs on past what the steel line found (dark tip, pommel): take the thin
            # pixels along the same line a little further out, but never the solid body
            ext = a & ~body & (np.abs(po) <= 2.4) & (pt >= t0 - 9.0) & (pt <= t1 + 9.0)
            m = m | ext
            e0 = d * t0 + nrm * o
            e1 = d * t1 + nrm * o
            by, bx = np.nonzero(body)
            def dist(p):
                return np.min(np.hypot(bx - p[0], by - p[1])) if len(bx) else 0
            hand, tip = (e0, e1) if dist(e0) <= dist(e1) else (e1, e0)
            vv = tip - hand
            rig['%d' % (v * cols + f)] = {"h": [round(float(hand[0]), 1), round(float(hand[1]), 1)],
                                         "a": round(float(np.degrees(np.arctan2(vv[1], vv[0]))), 1), "l": round(float(ln), 1)}
            # remove: outside the body -> transparent; over the body -> fill from the body around it
            inside = ndimage.binary_dilation(body, iterations=1) & m
            for arr in (cell, imw[v * C:(v + 1) * C, f * C:(f + 1) * C]):
                src = arr.copy()
                arr[m & ~inside] = 0
                for (y, x) in zip(*np.nonzero(inside)):
                    acc = []
                    for dy in (-2, -1, 0, 1, 2):
                        for dx in (-2, -1, 0, 1, 2):
                            y2, x2 = y + dy, x + dx
                            if 0 <= y2 < C and 0 <= x2 < C and src[y2, x2, 3] > 0 and not m[y2, x2]:
                                acc.append(src[y2, x2])
                    if acc:
                        arr[y, x] = np.median(np.array(acc), 0).astype(np.uint8)
                    else:
                        arr[y, x] = 0
                # crumbs: anything left floating apart from the body goes
                lab, n = ndimage.label(arr[..., 3] > 0, structure=np.ones((3, 3)))
                if n > 1:
                    sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
                    keep = 1 + int(np.argmax(sizes))
                    for i in range(1, n + 1):
                        if i != keep and sizes[i - 1] < 14:
                            arr[lab == i] = 0
    Image.fromarray(im).save('assets/hero/kael_body.png')
    Image.fromarray(imw).save('assets/hero/kael_body_white.png')
    json.dump({"cols": cols, "cell": C, "f": rig}, open('assets/hero/kael_rig.json', 'w'))
    print(len(rig), 'frames rigged')


if __name__ == '__main__':
    main()
