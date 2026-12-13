import numpy as np, json, os, sys
from PIL import Image
from scipy import ndimage
import trees as T, houses as H
R = '/home/claude/oga_raw/'
OUT = '/home/claude/kob/godot/assets/env/oga/'
os.makedirs(OUT, exist_ok=True)
def harden(im):
    a = np.asarray(im).copy(); a[..., 3] = np.where(a[..., 3] > 110, 255, 0); return Image.fromarray(a)
def trim(im):
    bb = im.getbbox(); return im.crop(bb)
def single(path, box=None, k=1.0):
    im = Image.open(R + path).convert('RGBA')
    if box: im = im.crop(box)
    a = np.asarray(im).copy(); solid = a[..., 3] > 200
    lab, n = ndimage.label(ndimage.binary_dilation(solid, iterations=2), structure=np.ones((3, 3)))
    sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1)); keep = 1 + int(np.argmax(sizes))
    a[(lab != keep) | ~solid] = 0
    im = trim(Image.fromarray(a))
    if k != 1.0: im = harden(im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS))
    return im
names = {}
def center_trunk(im):
    a = np.asarray(im)[..., 3] > 0
    rows = [y for y in range(a.shape[0] - 1, -1, -1) if a[y].any()][:6]
    xs = np.concatenate([np.nonzero(a[y])[0] for y in rows])
    cx = int(round(xs.mean())); w = im.width
    left, right = cx, w - cx
    W = 2 * max(left, right)
    out = Image.new('RGBA', (W, im.height)); out.alpha_composite(im, (W // 2 - cx, 0))
    return out
def save(name, im, grade):
    im = center_trunk(H.grade(im, **grade))
    im.save(OUT + name + '.png'); names[name] = im.size
GREEN = dict(sat=0.74, mul=(0.8, 0.86, 0.8), gamma=1.15)
AUT = dict(sat=0.7, mul=(0.86, 0.78, 0.74), gamma=1.12)
DEAD = dict(sat=0.62, mul=(0.8, 0.76, 0.76), gamma=1.15)
BLOOD = dict(sat=0.9, mul=(0.95, 0.62, 0.62), gamma=1.1)
lg = T.comps('oga_lpc-trees/lpc-trees/trees-green.png')
ld = T.comps('oga_lpc-trees/lpc-trees/trees-dead.png')
lb = T.comps('oga_lpc-trees/lpc-trees/trees-brown.png')
lo = T.comps('oga_lpc-trees/lpc-trees/trees-orange.png')
for i in [6, 9, 10, 13, 14, 16, 17, 21, 23, 24, 25, 26, 27, 30]: save('lg%d' % i, lg[i], GREEN)
for i in [12, 19, 20]: save('lpine%d' % i, lg[i], GREEN)
def sc(im, k): return harden(im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS))
for i in [31, 32]: save('lgiant%d' % i, sc(lg[i], 0.62), GREEN)
for i in [5, 8, 10, 11, 12, 13, 15, 16, 17, 19, 20, 22, 25, 26, 27, 33, 34, 35, 38]: save('ldead%d' % i, ld[i], DEAD)
for i in [6, 9, 30, 31]: save('laut%d' % i, ld[i], AUT)
save('laut36', sc(ld[36], 0.62), AUT)
for i in [9, 23, 26, 30]: save('lbrown%d' % i, lb[i], AUT)
for i in [14, 23, 30]: save('lorange%d' % i, lo[i], AUT)
for i in [22, 33, 34, 17, 26]: save('lblood%d' % i, ld[i], BLOOD)
S = 'oga_stendhal_trees-7e096de/PNG/32x32/'
save('spine0', single(S + 'pine_tree.png'), GREEN); save('spine1', single(S + 'pine_tree_1.png'), GREEN)
save('sdead1', single(S + 'dead-1.png'), DEAD); save('sdead2', single(S + 'dead-2.png'), DEAD)
save('sent', single(S + 'old_ent.png', (0, 0, 128, 128)), GREEN)
for i, n in enumerate(['chestnut-001', 'chestnut-002', 'chestnut-003']):
    save('chest%d' % i, single('oga_chestnut_trees-1.0/PNG/32x32/%s.png' % n, (0, 0, 64 * (3 - i) if False else None, 160) if False else None), GREEN)
save('ydead', single('oga_dead_tree-1.0/PNG/32x32/dead_tree-001.png'), DEAD)
save('creepy', single('oga_pixeltroid_tree.png', (0, 0, 306, 368), k=0.55), dict(sat=0.8, mul=(0.75, 0.62, 0.62), gamma=1.15))
for i, box in enumerate([(3, 1227, 161, 1363), (3, 1387, 161, 1494), (163, 1224, 254, 1334), (0, 1537, 62, 1616), (73, 1544, 122, 1614)]):
    save('swamp%d' % i, single('oga_dead-swamp-v4.png', box), dict(sat=0.7, mul=(0.78, 0.8, 0.74), gamma=1.12))
json.dump(names, open('/home/claude/oga_tools/trees_out.json', 'w'))
print(len(names), names)
