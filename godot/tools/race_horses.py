"""Eight rival riders for the horse races, recoloured from Shadowmane's own sheets (assets/hero/kr_*, sm_*), rider and all.
out: assets/race/h0..h7.png  - 6 columns of 72x60: rows idle, walk, gallop (side), then 6 columns of 44x60 rows south, north (gallop)"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import harmonize as Hz
import numpy as np, sys
from PIL import Image
A = 'assets/hero/'; F = 'assets/folk/'
L = lambda n, d=A: np.array(Image.open(d + n + '.png').convert('RGBA')).astype(np.float32)
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))
# coat dark/mid/light, mane dark/light, silks dark/mid/light, cap
RIV = [
 (('2e120a', '8a4320', 'd08a4c'), ('2a0e08', 'b8662c'), ('5a3c08', 'c8941c', 'ffe07a'), 'man'),
 (('26282e', '8c929c', 'dfe4ea'), ('3a3c44', 'b8bec8'), ('101c4a', '2c56b0', '86b4f4'), 'guard'),
 (('4a2c0c', 'c08c3c', 'f2d088'), ('b09468', 'fff4d8'), ('0c3014', '2e7a34', '8cd070'), 'man'),
 (('08080c', '2a2a34', '5c5c70'), ('0c0c12', '44445a'), ('280c3c', '6a2c98', 'c08cf0'), 'commander'),
 (('5a6070', 'cfd6e2', 'ffffff'), ('9aa4b8', 'ffffff'), ('1c4450', '5cb0c4', 'd8f8ff'), 'guard'),
 (('200c08', '6a2a18', 'a85c38'), ('080404', '30201c'), ('54200a', 'd8641c', 'ffb468'), 'man'),
 (('1a222c', '4c5e70', '92a6b6'), ('0c1016', '34424e'), ('06322e', '14807a', '6ce0cc'), 'commander'),
 (('3a2814', '96744a', 'd2b88a'), ('140c08', '3c2a1c'), ('4a0a10', 'e8e4dc', 'ffffff'), 'guard')]
def ramp(v, cs, lo, hi):
    k = np.clip((v - lo) / (hi - lo), 0, 1); xs = np.linspace(0, 1, len(cs)); c = np.array([hx(c) for c in cs], float)
    return np.stack([np.interp(k, xs, c[:, i]) for i in range(3)], -1)
def recolor(a, riv, rider=None, cloth=None):
    r, g, b, al = [a[..., i] for i in range(4)]; v = a[..., :3].max(-1); lum = a[..., :3].mean(-1); o = a.copy(); on = al > 0
    red = on & (r > g * 1.55) & (r > 44); edge = on & (v < 30)
    skin = on & ~red & (r > b * 1.22) & (r > 60)
    ride = on & ~red & (rider if rider is not None else np.zeros_like(on)); cl = red & (cloth if cloth is not None else np.zeros_like(on))
    coat = on & ~red & ~ride
    o[coat, :3] = ramp(lum, riv[0], 26, 92)[coat]; o[red & ~cl, :3] = ramp(r, riv[1], 50, 190)[red & ~cl]; o[cl, :3] = ramp(r, riv[2], 50, 185)[cl]
    rc = ride & ~skin; o[rc, :3] = ramp(lum, riv[2], 22, 74)[rc]
    sk = ride & skin; o[sk, :3] = ramp(lum, ('6a4028', 'c08a62', 'f0c090'), 50, 120)[sk]
    e = edge; o[e, :3] = o[e, :3] * .22 + np.array([10, 8, 12]) * .78
    return o
def box(sh, fw, x0, x1, y0, y1):
    m = np.zeros(sh, bool)
    for f in range(sh[1] // fw): m[y0:y1, f * fw + x0:f * fw + x1] = True
    return m
sheets = {n: L(n) for n in ('kr_idle', 'kr_walk', 'kr_gallop', 'sm_gallop_s', 'sm_gallop_n')}
for i, rv in enumerate(RIV):
    W, H = 432, 300; o = np.zeros((H, W, 4), np.float32)
    for k, n in enumerate(('kr_idle', 'kr_walk', 'kr_gallop')):
        a = sheets[n]; g = n == 'kr_gallop'
        ri = box(a.shape[:2], 72, 21, 47, 10, 31) | box(a.shape[:2], 72, 33, 46, 30, 41) & (a[..., 0] > a[..., 2] * 1.2) if g else box(a.shape[:2], 72, 28, 47, 10, 31) | box(a.shape[:2], 72, 34, 47, 30, 41) & (a[..., 0] > a[..., 2] * 1.2)
        o[k * 60:k * 60 + 60] = recolor(a, rv, ri, box(a.shape[:2], 72, 30, 47, 30, 50))
    for k, vw in enumerate(('s', 'n')):
        hs = recolor(sheets['sm_gallop_' + vw], rv, None, box((48, 264), 44, 15, 29, 18 if vw == 's' else 12, 30 if vw == 's' else 24))
        fk = L('pl_%s_%s' % (rv[3], vw), F); ys, xs = np.nonzero(fk[..., 3]); fk = fk[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        # his coat takes the silks' colours, face and hands stay
        lum = fk[..., :3].mean(-1); sk = (fk[..., 0] > 120) & (fk[..., 0] > fk[..., 2] * 1.25) & (np.arange(fk.shape[0])[:, None] < fk.shape[0] * .36)
        m = (fk[..., 3] > 0) & ~sk & (np.arange(fk.shape[0])[:, None] > fk.shape[0] * .16); fk[m, :3] = ramp(lum, rv[2], 14, 150)[m]
        for f in range(6):
            cell = np.zeros((60, 44, 4), np.float32); bob = [0, -1, -2, -1, 0, 1][f]
            def put(src, x, y):
                h, w = src.shape[:2]; y0 = max(0, -y); d = cell[max(0, y):y + h, x:x + w]; sr = src[y0:y0 + d.shape[0], :d.shape[1]]; q = sr[..., 3] > 0; d[q] = sr[q]
            hc = hs[:, f * 44:f * 44 + 44]; fx = 22 - fk.shape[1] // 2; seat = 34 + bob - fk.shape[0] + 10
            if vw == 's': put(fk, fx, seat); put(hc, 0, 12)
            else:
                t = hc.copy(); t[21:] = 0; put(t, 0, 12); put(fk[:int(fk.shape[0] * .8)], fx, seat + 3); t = hc.copy(); t[:21] = 0; put(t, 0, 12)
            o[180 + k * 60:240 + k * 60, f * 44:f * 44 + 44] = cell
    o[..., 3] = np.where(o[..., 3] > 127, 255, 0)
    u8 = np.clip(o, 0, 255).astype(np.uint8); l_ = Hz.lab(u8[..., :3]); c_ = np.hypot(l_[..., 1], l_[..., 2]); k_ = np.where(c_ > 24, (24 + (c_ - 24) * .5) / np.maximum(c_, 1), 1.0); l_[..., 1:] *= k_[..., None]; l_[..., 0] *= .95
    o = np.dstack([Hz.snap(l_, None, 0.0), u8[..., 3]])
    Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)).save('assets/race/h%d.png' % i)
