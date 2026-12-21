"""Cut the AI-painted Shadowmane sheets (ElevenLabs / gpt-image) into game frames.
  assets/hero/src/shadowmane_sheet.png  3 rows x 6, side view facing right: idle+graze, walk, gallop
  assets/hero/src/shadowmane_fb.png     4 rows x 6: front walk, front gallop, back walk, back gallop
Background keyed out, frames aligned on one ground line and the torso centre, area-downscaled to game
scale, palette tightened, a cool rim light on the top edges (so the black coat reads at night) and a
1px dark outline. Writes assets/hero/sm_<anim>.png (6 frames side by side) and sm.json.
"""
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd

OUT = {}


def bands_of(mask, min_h=60):
    rows = mask.any(1)
    out, s = [], None
    for y, v in enumerate(rows):
        if v and s is None:
            s = y
        if not v and s is not None:
            if y - s >= min_h:
                out.append((s, y))
            s = None
    if s is not None:
        out.append((s, len(rows)))
    return out


def cut(src, names, scale, cw, ch):
    raw = np.array(Image.open(src).convert("RGBA")).astype(np.int32)
    im = raw[..., :3]
    has_alpha = raw[..., 3].min() < 10
    bg = np.median(np.concatenate([im[:4].reshape(-1, 3), im[-4:].reshape(-1, 3), im[:, :4].reshape(-1, 3)]), axis=0)
    d = np.abs(im - bg).sum(2)
    mx, mn = im.max(2), im.min(2)
    sat = mx - mn
    mask = (d > 34) & ~((sat < 12) & (mx > 95))
    if has_alpha:
        mask = raw[..., 3] > 128
    mask = nd.binary_opening(mask, iterations=1)
    bands = bands_of(mask)
    assert len(bands) == len(names), (src, bands)
    for (y0, y1), name in zip(bands, names):
        m = mask[y0:y1]
        lab, n = nd.label(m)
        sizes = nd.sum(m, lab, range(1, n + 1))
        big = [i + 1 for i, s in enumerate(sizes) if s > 1200]
        cents = {i: nd.center_of_mass(m, lab, i) for i in big}
        big.sort(key=lambda i: cents[i][1])
        owner = np.zeros(n + 1, np.int32)
        for i in range(1, n + 1):
            if i in big:
                owner[i] = i
            else:
                cy, cx = nd.center_of_mass(m, lab, i)
                owner[i] = min(big, key=lambda b: abs(cents[b][1] - cx))
        lab2 = owner[lab]
        frames = []
        for b in big[:6]:
            fm = lab2 == b
            ys, xs = np.nonzero(fm)
            ground = ys.max()
            top = ys.min()
            mid = (ys > top + (ground - top) * 0.35) & (ys < top + (ground - top) * 0.6)
            cx = xs[mid].mean()
            rgb = im[y0:y1].astype(np.float32)
            a = fm.astype(np.float32)
            sw, sh = int(cw / scale), int(ch / scale)
            X0 = int(round(cx - sw * 0.5))
            Y0 = int(ground - sh + 3)
            buf = np.zeros((sh, sw, 4), np.float32)
            for yy in range(sh):
                sy = Y0 + yy
                if 0 <= sy < rgb.shape[0]:
                    xs0 = max(0, X0); xs1 = min(rgb.shape[1], X0 + sw)
                    buf[yy, xs0 - X0:xs1 - X0, :3] = rgb[sy, xs0:xs1] * a[sy, xs0:xs1, None]
                    buf[yy, xs0 - X0:xs1 - X0, 3] = a[sy, xs0:xs1]
            pm = Image.fromarray(np.clip(buf[..., :3], 0, 255).astype(np.uint8))
            am = Image.fromarray((buf[..., 3] * 255).astype(np.uint8))
            small_c = np.array(pm.resize((cw, ch), Image.BOX), np.float32)
            small_a = np.array(am.resize((cw, ch), Image.BOX), np.float32) / 255.0
            col = small_c / np.maximum(small_a[..., None], 1e-3)
            alpha = small_a > 0.45
            col = np.clip((col - 128) * 1.18 + 128 + 24, 0, 255)
            # crisp pixel look: snap to a small palette
            q = Image.fromarray(col.astype(np.uint8)).quantize(28, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
            col = np.array(q, np.float32)
            # cool rim light along the top edge of the silhouette
            up = np.zeros_like(alpha); up[1:] = alpha[:-1]
            rim = alpha & ~up
            col[rim] = col[rim] * 0.55 + np.array([150, 150, 180]) * 0.45
            res = np.zeros((ch, cw, 4), np.uint8)
            res[alpha, :3] = col[alpha].astype(np.uint8)
            res[alpha, 3] = 255
            ring = nd.binary_dilation(alpha) & ~alpha
            res[ring] = [10, 8, 12, 255]
            frames.append(res)
        sheet = np.concatenate(frames, axis=1)
        Image.fromarray(sheet).save(f"assets/hero/{name}.png")
        OUT[name] = [cw, ch, len(frames)]
        print(name, len(frames), sheet.shape)


cut("assets/hero/src/shadowmane_sheet.png", ["sm_idle", "sm_walk", "sm_gallop"], 0.25, 72, 44)
import os
if os.path.exists("assets/hero/src/shadowmane_fb.png"):
    cut("assets/hero/src/shadowmane_fb.png", ["sm_walk_s", "sm_gallop_s", "sm_walk_n", "sm_gallop_n"], 0.25, 44, 48)
if os.path.exists("assets/hero/src/kael_riding.png"):
    cut("assets/hero/src/kael_riding.png", ["kr_idle", "kr_walk", "kr_gallop"], 0.25, 72, 60)
json.dump(OUT, open("assets/hero/sm.json", "w"))
