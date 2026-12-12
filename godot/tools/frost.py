"""Frostmourne variants of stone sprites: pale blue-grey stone, snow heaped on every upward ledge, icicles."""
import sys, numpy as np
from PIL import Image
rng = np.random.default_rng(3)
for name in sys.argv[2:]:
    a = np.asarray(Image.open("%s/%s.png" % (sys.argv[1], name)).convert("RGBA")).astype(float)
    A = a[..., 3] > 100
    rgb = a[..., :3]
    L = rgb @ np.array([0.299, 0.587, 0.114])
    # cold stone: desaturate, lift, tint blue
    g = L[..., None]
    rgb = (g * 0.75 + rgb * 0.25) * np.array([0.92, 1.0, 1.16]) * 1.25 + np.array([6, 10, 18])
    H, W = A.shape
    out = rgb.copy()
    snow_hi, snow_mid, snow_lo = np.array([236, 242, 255]), np.array([200, 212, 236]), np.array([150, 164, 196])
    for x in range(W):
        y = 0
        while y < H:
            if A[y, x] and (y == 0 or not A[y - 1, x]):
                # a top surface: 2-3 px of snow, brightest on top
                d = 3 + int(rng.integers(0, 3))
                for k in range(d):
                    if y + k < H and A[y + k, x]:
                        out[y + k, x] = snow_hi if k == 0 else (snow_mid if k < d - 1 else snow_lo)
                # icicles hanging under ledges
                y2 = y + d
                while y2 < H and A[y2, x]: y2 += 1
                if y2 < H and y2 - y > 4 and rng.random() < 0.3:
                    for k in range(int(rng.integers(1, 4))):
                        if y2 + k < H and not A[y2 + k, x]:
                            out[y2 + k, x] = np.array([190, 220, 250]); A[y2 + k, x] = True
                y = y2
            else:
                y += 1
    # frost speckle on faces
    m = A & (rng.random(A.shape) < 0.04)
    out[m] = out[m] * 0.5 + np.array([220, 232, 250]) * 0.5
    img = np.zeros((H, W, 4), np.uint8)
    img[..., :3] = np.clip(out, 0, 255)
    img[..., 3] = np.where(A, 255, a[..., 3])
    Image.fromarray(img).save("%s/%s_snow.png" % (sys.argv[1], name))
print("ok")
