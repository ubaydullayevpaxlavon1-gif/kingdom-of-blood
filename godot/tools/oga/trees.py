import numpy as np, json
from PIL import Image, ImageDraw
from scipy import ndimage
R = '/home/claude/oga_raw/'
def comps(path, minh=44, minw=20):
    im = Image.open(R + path).convert('RGBA'); a = np.asarray(im)
    solid = a[..., 3] > 200
    lab, n = ndimage.label(ndimage.binary_dilation(solid, iterations=2), structure=np.ones((3, 3)))
    out = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        h = sl[0].stop - sl[0].start; w = sl[1].stop - sl[1].start
        if h >= minh and w >= minw:
            sub = a[sl].copy()
            m = (lab[sl] == i + 1) & (sub[..., 3] > 200)
            sub[~m] = 0
            out.append((sl[1].start, sl[0].start, Image.fromarray(sub)))
    out.sort(key=lambda t: (t[1] // 40, t[0]))
    return [Image.fromarray(np.asarray(o[2])) for o in out]
