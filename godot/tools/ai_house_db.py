"""Register the AI-painted dark-fantasy houses (assets/env/houses/ai_*.png) in houses.json.
Footprint, door, window lights and chimney smoke are measured from each sprite."""
import json
import numpy as np
from PIL import Image
from scipy import ndimage

D = "assets/env/houses"
# name: (kind, door x as a fraction of the width, chimney x fraction or None)
HOUSES = {"thatch": ("cottage", 0.42, 0.21), "twostorey": ("manor", 0.5, None), "tavern": ("cottage", 0.5, 0.53),
          "smithy": ("cottage", 0.66, 0.33), "gmanor": ("manor", 0.47, 0.62), "hovel": ("cottage", 0.55, 0.58),
          "witch": ("cottage", 0.48, 0.63), "longhouse": ("cottage", 0.43, 0.48)}
ZONES = {"town": (["thatch", "tavern", "smithy", "longhouse"], ["twostorey", "gmanor"]),
         "forest": (["thatch", "hovel", "longhouse", "witch"], ["gmanor", "twostorey"]),
         "swamp": (["hovel", "witch", "thatch"], ["gmanor"]),
         "hollow": (["hovel", "witch", "thatch"], ["gmanor"]),
         "blood": (["hovel", "witch", "smithy"], ["gmanor"]),
         "high": (["thatch", "longhouse", "smithy"], ["twostorey"]),
         "capital": (["tavern", "smithy", "thatch"], ["twostorey", "gmanor"])}


def measure(name):
    kind, door, chim = HOUSES[name]
    im = np.asarray(Image.open("%s/ai_%s.png" % (D, name)).convert("RGBA")).astype(int)
    import os
    rawp = "/tmp/aih/raw/%s.png" % name     # windows are found on the ungraded cut (same geometry)
    lit = np.asarray(Image.open(rawp).convert("RGBA")).astype(int) if os.path.exists(rawp) else im
    ih, iw = im.shape[:2]
    fx = 6
    w = iw - 2 * fx
    h = int(ih * 0.78)
    fy = ih - 4 - h
    r, g, b = lit[..., 0], lit[..., 1], lit[..., 2]
    a = im[..., 3]
    warm = (a > 0) & (r > 165) & (g > 90) & (b < 115) & (r - b > 80)
    green = (a > 0) & (g > 150) & (g - r > 50) & (g - b > 10)
    lights = []
    for mask, col in ((warm, "#ffc861"), (green, "#7dffb0")):
        lab, n = ndimage.label(mask)
        for i in range(1, n + 1):
            ys, xs = np.where(lab == i)
            if len(ys) < 4:
                continue
            lights.append([int(xs.mean()) - fx, int(ys.mean()) - fy, col, 0.9 if len(ys) > 10 else 0.7])
    lights = sorted(lights, key=lambda L: -L[1])[:6]
    e = {"w": w, "h": h, "d": int(iw * door) - fx, "fx": fx, "fy": fy, "lights": lights, "file": "ai_" + name}
    if chim is not None:
        cx = int(iw * chim)
        col = np.where(a[:, cx] > 0)[0]
        e["smoke"] = [cx, int(col[0]) if len(col) else 0]
    return kind, e


def main():
    db = json.load(open(D + "/houses.json"))
    for z in ZONES:
        for k in list(db):
            if k.startswith(z + "_cottage_") or k.startswith(z + "_manor_"):
                del db[k]
    for z, (cots, mans) in ZONES.items():
        for i, n in enumerate(cots):
            kind, e = measure(n)
            db["%s_cottage_%d" % (z, i)] = e
        for i, n in enumerate(mans):
            kind, e = measure(n)
            db["%s_manor_%d" % (z, i)] = e
    json.dump(db, open(D + "/houses.json", "w"), indent=0)
    print(len(db), "houses;", {n: measure(n)[1]["lights"].__len__() for n in HOUSES})


if __name__ == "__main__":
    main()
