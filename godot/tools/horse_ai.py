"""Cut the AI-painted Shadowmane sheet (ElevenLabs / gpt-image, 3 rows x 6: idle+graze, walk, gallop) into
game frames: background keyed out, every frame aligned on the same ground line and torso centre, brought
down to game scale with an area filter, alpha hardened, palette tightened and a 1px dark outline added.
Writes assets/hero/sm_idle.png, sm_walk.png, sm_gallop.png (6 frames each, side by side, facing right).
"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

SRC = "assets/hero/src/shadowmane_sheet.png"
SCALE = 0.25
CW, CH = 72, 44          # output cell (world px)
im = np.array(Image.open(SRC).convert("RGB")).astype(np.int32)
H, W, _ = im.shape
bg = np.median(np.concatenate([im[:4].reshape(-1, 3), im[-4:].reshape(-1, 3)]), axis=0)
d = np.abs(im - bg).sum(2)
mx, mn = im.max(2), im.min(2)
sat = mx - mn
# key: not background, and not the flat grey ground shadow under the hooves
mask = (d > 34) & ~((sat < 12) & (mx > 95))
mask = nd.binary_opening(mask, iterations=1)
BANDS = [(40, 232), (258, 444), (474, 650)]
NAMES = ["sm_idle", "sm_walk", "sm_gallop"]
backs = {}
for (y0, y1), name in zip(BANDS, NAMES):
    m = mask[y0:y1]
    lab, n = nd.label(m)
    sizes = nd.sum(m, lab, range(1, n + 1))
    big = [i + 1 for i, s in enumerate(sizes) if s > 1500]
    cents = {i: nd.center_of_mass(m, lab, i) for i in big}
    big.sort(key=lambda i: cents[i][1])
    # small bits (mane wisps, tail tips) join the nearest horse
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
        # torso centre: mean x of the rows in the middle of the body height
        top = ys.min()
        mid = (ys > top + (ground - top) * 0.35) & (ys < top + (ground - top) * 0.6)
        cx = xs[mid].mean()
        rgb = im[y0:y1].astype(np.float32)
        a = fm.astype(np.float32)
        # crop a fixed window around the anchor (in source px)
        sw, sh = int(CW / SCALE), int(CH / SCALE)
        X0 = int(round(cx - sw * 0.5))
        Y0 = int(ground - sh + 3)
        out = np.zeros((sh, sw, 4), np.float32)
        for yy in range(sh):
            sy = Y0 + yy
            if 0 <= sy < rgb.shape[0]:
                xs0 = max(0, X0); xs1 = min(rgb.shape[1], X0 + sw)
                out[yy, xs0 - X0:xs1 - X0, :3] = rgb[sy, xs0:xs1] * a[sy, xs0:xs1, None]
                out[yy, xs0 - X0:xs1 - X0, 3] = a[sy, xs0:xs1]
        # premultiplied area downscale
        pm = Image.fromarray(np.clip(out[..., :3], 0, 255).astype(np.uint8))
        am = Image.fromarray((out[..., 3] * 255).astype(np.uint8))
        small_c = np.array(pm.resize((CW, CH), Image.BOX), np.float32)
        small_a = np.array(am.resize((CW, CH), Image.BOX), np.float32) / 255.0
        col = small_c / np.maximum(small_a[..., None], 1e-3)
        alpha = small_a > 0.42
        # crisp: a touch of contrast, then a 1px dark outline
        col = np.clip((col - 128) * 1.15 + 128 + 22, 0, 255)
        res = np.zeros((CH, CW, 4), np.uint8)
        res[alpha, :3] = col[alpha].astype(np.uint8)
        res[alpha, 3] = 255
        ring = nd.binary_dilation(alpha) & ~alpha
        res[ring] = [10, 8, 12, 255]
        frames.append(res)
        # where the saddle sits in this frame (top of the saddle near the torso centre), for the rider
        colm = alpha[:, CW // 2 + 2:CW // 2 + 6].any(1)
        backs.setdefault(name, []).append(int(np.argmax(colm)))
    sheet = np.concatenate(frames, axis=1)
    Image.fromarray(sheet).save(f"assets/hero/{name}.png")
    print(name, len(frames), sheet.shape)

import json
json.dump({"cw": CW, "ch": CH, "back": backs}, open("assets/hero/sm.json", "w"))
print(backs)
