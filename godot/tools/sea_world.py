#!/usr/bin/env python3
"""The sea: four harbours cut into the baked kingdom (as a small tile patch), the desert lake, roads to
   the villages, and the lost isle of Ys-Maren out in the north-west. Needs /tmp/world_raw.bin (tests/dump.gd)."""
import numpy as np, json, zlib, heapq
from PIL import Image
from scipy import ndimage as nd
W, H = 4800, 2700
O = 'assets/sea/'
raw = np.fromfile('/tmp/world_raw.bin', np.uint8).reshape(5, H, W).copy()
zmap, mat, blk, elev, face = raw
mat0, blk0 = mat.copy(), blk.copy()
rgbm = mat.copy()                      # what the floor shows (piers keep the water under them)
rng = np.random.default_rng(77)
def fbm(shape, s, seed, octs=4):
    r = np.random.default_rng(seed); o = np.zeros(shape); a = 1.0; t = 0
    for i in range(octs):
        g = r.random((int(shape[0]/s)+4, int(shape[1]/s)+4)); o += a*nd.zoom(g, (s, s), order=3)[:shape[0], :shape[1]]; t += a; a *= .5; s = max(2, s//2)
    return o/t
PORTS = {'town': dict(cx=592, zi=0, base=0, road=12, vil=None, title='Greenvale Harbour'),
         'forest': dict(cx=1964, zi=1, base=1, road=12, title='Blackwood Landing'),
         'snow': dict(cx=2932, zi=2, base=2, road=14, title='Frostmourne Haven'),
         'desert': dict(cx=2936, zi=6, base=6, road=15, title='Port Sarrakh')}
PIERS = [(-3, 2, 24), (-25, -22, 16), (21, 24, 16)]      # tiles x0..x1, length
def setr(y0, y1, x0, x1, m, b, r=None):
    mat[y0:y1, x0:x1] = m; blk[y0:y1, x0:x1] = b; rgbm[y0:y1, x0:x1] = m if r is None else r; face[y0:y1, x0:x1] = 0
for z, p in PORTS.items():
    cx = p['cx']
    if z == 'desert':
        sy = 1440; yy, xx = np.mgrid[sy-60:sy+4, cx-80:cx+80]
        n = fbm(yy.shape, 16, 4); d = ((xx-cx)/60.0)**2+((yy-(sy-23))/25.0)**2+(n-0.5)*0.9
        for lim, m, b in ((1.42, 11, 0), (1.10, 17, 2), (0.86, 19, 2)):
            q = d < lim; s = np.s_[sy-60:sy+4, cx-80:cx+80]
            mat[s][q] = m; blk[s][q] = b; rgbm[s][q] = m; face[s][q] = 0
        q = (np.abs(xx-cx) < 14) & (yy < sy-24) & (yy > sy-46); s = np.s_[sy-60:sy+4, cx-80:cx+80]
        mat[s][q] = 19; blk[s][q] = 2; rgbm[s][q] = 19; face[s][q] = 0
        p['arch'] = [cx*16+8, (sy-44)*16]
    else:
        ys = [int(np.where(mat[:140, x] < 17)[0][0]) for x in range(cx-38, cx+39)]
        sy = int(np.percentile(ys, 70))+1
    p['sy'] = sy
    setr(sy-28, sy, cx-39, cx+40, 19, 2)                          # dredged basin
    for x in list(range(cx-46, cx-39))+list(range(cx+40, cx+47)):  # ragged shoulders
        e = abs(x-cx)-39; s0 = int(sy-28+e*3+rng.integers(0, 3)); m = mat[s0:sy-e//2, x] < 17
        mat[s0:sy-e//2, x][m] = 17; blk[s0:sy-e//2, x][m] = 2; rgbm[s0:sy-e//2, x][m] = 17
    q = np.s_[sy:sy+30, cx-46:cx+47]; w = mat[q] >= 17; mat[q][w] = p['base']; rgbm[q][w] = p['base']; blk[q][w] = 0; face[q] = 0; blk[q][blk[q] == 4] = 0
    setr(sy, sy+17, cx-39, cx+40, 15 if z == 'desert' else 13, 1)
    for x0, x1, L in PIERS: setr(sy-L, sy, cx+x0, cx+x1+1, 13, 1, 19)
    setr(sy-26, sy-22, cx-6, cx+6, 13, 1, 19)                      # the head of the long pier
    setr(sy-9, sy, cx-39, cx-31, 13, 1, 19)                        # the lighthouse mole
    # a road home: cheapest way to the village square
VIL = {'town': (9688//16, 7208//16), 'forest': None, 'snow': None, 'desert': (47912//16, 21464//16)}
VC = json.load(open('/tmp/vil.json'))
for z, p in PORTS.items():
    sx, sy = p['cx'], p['sy']+17; gx, gy = [int(v//16) for v in VC[z]]
    x0, x1, y0, y1 = max(2, min(sx, gx)-130), min(W-2, max(sx, gx)+130), max(2, min(sy, gy)-40), min(H-2, max(sy, gy)+60)
    m, b, f = mat[y0:y1, x0:x1], blk[y0:y1, x0:x1], face[y0:y1, x0:x1]
    road = (m >= 12) & (m <= 16); c = np.full(m.shape, 1.0)+fbm(m.shape, 16, 3+sx)*2.2
    c[b == 3] = 4; c[(b == 4) | (f > 0) | (b == 2)] = 1e9; c[road] = 0.45; c[road & (b == 3)] = 5; c = np.where(c < 1e8, c+3*(nd.uniform_filter((c > 1e8).astype(float), 5) > 0), c); c[road & (c > 1e8)] = 0.45
    D = np.full(m.shape, 1e18); P = np.full(m.shape, -1, np.int64); h = [(0.0, sy-y0, sx-x0)]; D[sy-y0, sx-x0] = 0
    while h:
        d, y, x = heapq.heappop(h)
        if d > D[y, x]: continue
        if (y, x) == (gy-y0, gx-x0) or abs(y+y0-gy)+abs(x+x0-gx) < 6: break
        for dy, dx, k in ((0, 1, 1), (0, -1, 1), (1, 0, 1), (-1, 0, 1), (1, 1, 1.42), (1, -1, 1.42), (-1, 1, 1.42), (-1, -1, 1.42)):
            yy, xx = y+dy, x+dx
            if 0 <= yy < m.shape[0] and 0 <= xx < m.shape[1] and c[yy, xx] < 1e8 and d+c[yy, xx]*k < D[yy, xx]:
                D[yy, xx] = d+c[yy, xx]*k; P[yy, xx] = y*m.shape[1]+x; heapq.heappush(h, (D[yy, xx], yy, xx))
    n = 0; q = y*m.shape[1]+x
    while q >= 0:
        y, x = divmod(q, m.shape[1]); q = P[y, x]; n += 1
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if abs(dy)+abs(dx) == 2 and rng.random() < .5: continue
                yy, xx = y+dy, x+dx
                if m[yy, xx] < 12 and f[yy, xx] == 0 and b[yy, xx] in (0, 3): m[yy, xx] = p['road']; b[yy, xx] = 1; rgbm[y0+yy, x0+xx] = p['road']
    print(z, 'shore', p['sy'], 'road', n, 'reached', D[min(gy-y0, m.shape[0]-1), gx-x0] < 1e17 or abs(y+y0-gy) < 9)
# the desert stays dry: its harbour and lake were taken out again (kept above so the isle's dice fall the same)
q = np.s_[800:, :]; mat[q] = mat0[q]; blk[q] = blk0[q]; rgbm[q] = mat0[q]
ch = np.nonzero(((mat != mat0) | (blk != blk0) | (rgbm != mat0)).ravel())[0].astype(np.uint32)
body = ch.tobytes()+mat.ravel()[ch].tobytes()+rgbm.ravel()[ch].tobytes()+blk.ravel()[ch].tobytes()
z_ = zlib.compress(body, 9); open(O+'patch.dat', 'wb').write(np.array([len(ch), len(body)], np.uint32).tobytes()+z_); print('patch tiles', len(ch), len(z_))

# ================================================================== harbour stonework and piers (drawn, 1 px = 1 px)
def hsh(a, b, c=0): v = np.sin(np.floor(a)*127.1+np.floor(b)*311.7+c*74.7)*43758.5453; return v-np.floor(v)
def harbour(z, wood, st, snow):
    X0, Y0, Wd, Ht = -40*16, -30*16, 81*16, 37*16
    y, x = np.mgrid[0:Ht, 0:Wd]; x = x+X0; y = y+Y0; im = np.zeros((Ht, Wd, 4), np.float32)
    def under(x0, x1, y0, y1, h):       # the shadow a deck throws on the water
        m = (x >= x0+5) & (x < x1+h) & (y >= y0+4) & (y < y1+h); im[m] = (6, 12, 24, 120)
    def quay(x0, x1, y0, y1):
        m = (x >= x0) & (x < x1) & (y >= y0) & (y < y1); r = np.floor(y/12); o = np.mod(r, 2)*11; q = np.floor((x+o)/22); lx = np.mod(x+o, 22); ly = np.mod(y, 12)
        k = 0.80+0.24*hsh(q, r)+0.07*hsh(x, y)+0.06*hsh(x/3, y/3, 2); k = np.where((lx < 1) | (ly < 1), k*0.55, np.where((lx < 2) | (ly < 2), k*1.13, k)); crack = (hsh(q, r, 5) > .86) & (np.abs(lx-ly*1.5-3) < .8); k = np.where(crack, k*.6, k)
        c = np.array(st, float)[None, None]*k[..., None]; pud = hsh(x/40, y/26, 9)
        im[m] = np.concatenate([c, np.full(c.shape[:2]+(1,), 255.)], -1)[m]
        for e in ((m & (y < y0+9)), (m & (x < x0+9)), (m & (x >= x1-9))):     # kerb stones
            kk = 0.98+0.2*hsh((x+y)/18, 1)+0.06*hsh(x, y); im[e, :3] = (np.array(st)[None]*1.12*kk[e][:, None]); im[e & ((np.mod(x+y, 18) < 1)), :3] *= 0.6
        for e in ((m & (y == y0)), (m & (x == x0))): im[e, :3] *= 1.25
        for e in ((m & (y == y0+9)), (m & (x == x0+9)), (m & (x == x1-10))): im[e, :3] *= 0.55
    def pier(x0, x1, y0, y1, ends=True):
        for py in range(int(y0)+6, int(y1), 38):           # pilings with a dark waterline
            for px in (x0-3, x1-2):
                m = (x >= px) & (x < px+5) & (y >= py) & (y < py+15); im[m] = tuple(np.array(wood)*0.5)+(255,); m = (x >= px-1) & (x < px+6) & (y >= py+15) & (y < py+17); im[m] = (190, 214, 220, 120)
        m = (x >= x0) & (x < x1) & (y >= y0) & (y < y1); r = np.floor(y/6); ly = np.mod(y, 6); sp = np.floor((x-x0+np.mod(r*37, 50))/50.0)
        k = 0.78+0.30*hsh(r, sp)+0.08*hsh(x/7, y)+0.05*hsh(x, y); k = np.where(ly < 1, k*0.48, np.where(ly < 2, k*1.16, k)); k = np.where(np.mod(x-x0+np.mod(r*37, 50), 50) < 1, k*.6, k)
        gone = (hsh(r, 3, x0) > .985); k = np.where(gone, k*0.45, k)
        c = np.array(wood, float)[None, None]*k[..., None]; im[m] = np.concatenate([c, np.full(c.shape[:2]+(1,), 255.)], -1)[m]
        nail = m & (ly == 3) & ((x == x0+7) | (x == x1-8)); im[nail, :3] = (38, 32, 34)
        for a in (x0, x1-4):
            e = m & (x >= a) & (x < a+4); im[e, :3] = np.array(wood)*0.82; im[e & (x == a), :3] *= 1.35; im[e & (x == a+3), :3] *= .55; im[e & (np.mod(y, 46) < 1), :3] *= .5
        e = (x >= x0) & (x < x1) & (y >= y1) & (y < y1+7); 
        if ends: im[e] = tuple(np.array(wood)*0.42)+(255,)
        for py in range(int(y0)+6, int(y1), 38):           # post heads with rope
            for px in (x0-3, x1-3):
                m = (x-px-2.5)**2+(y-py)**2 < 11; im[m] = tuple(np.array(wood)*1.05)+(255,); m = (np.abs(x-px-2.5) < 4) & (np.abs(y-py-5) < 1.6); im[m] = (186, 160, 112, 255)
    T = 16
    for a, b, L in PIERS: under(a*T, (b+1)*T, -L*T, 0, 14)
    under(-6*T, 6*T, -26*T, -22*T, 14); under(-39*T, -31*T, -9*T, 0, 14); m = (y >= 0) & (y < 0); 
    quay(-39*T, 40*T, 0, 6*T); quay(-39*T, -31*T, -9*T, 4)
    for a, b, L in PIERS: pier(a*T, (b+1)*T, -L*T, 3, False)
    pier(-6*T, 6*T, -26*T, -22*T)
    for a, b, L in PIERS:                                   # where the timber meets the stone
        m = (x >= a*T-2) & (x < (b+1)*T+2) & (y >= 1) & (y < 5); im[m] = (60, 56, 60, 255)
    for bx in range(-37*T, 39*T, 74):                       # bollards along the kerb
        m = (x-bx)**2+((y-14)*1.3)**2 < 26; im[m] = (52, 48, 56, 255); m = (x-bx+1)**2+((y-11)*1.4)**2 < 12; im[m] = (104, 98, 106, 255)
    # fade the last row of slabs into the cobbles
    fade = np.clip((6*T-y+(hsh(x/6, y/6)-.5)*26)/14.0, 0, 1); f = y > 4*T; im[f, 3] *= np.where(fade[f] > .5, 1, 0)
    if snow:
        n = fbm((Ht, Wd), 32, 9)+0.12*hsh(x, y)*0.4; e = (im[..., 3] > 200) & (n > 0.56); w = np.array([214, 226, 242.]); im[e, :3] = im[e, :3]*0.15+w*0.85*(0.94+.1*hsh(x/2, y/2)[e][:, None]); e2 = (im[..., 3] > 200) & (n > 0.545) & ~e; im[e2, :3] *= 0.8
    q = im.copy(); q[..., :3] = np.round(q[..., :3]/9)*9; Image.fromarray(np.clip(q, 0, 255).astype(np.uint8)).save(O+'harbour_%s.png' % z)
harbour('town', (150, 108, 72), (122, 116, 114), 0); harbour('forest', (112, 86, 60), (92, 98, 90), 0); harbour('snow', (118, 96, 84), (128, 140, 158), 1)

# ================================================================== the lost isle
SC = 1.6; IW, IH = 1024, 768; OX, OY = -1370, -1040
Y_, X_ = np.mgrid[0:IH, 0:IW].astype(float); yy, xx = Y_/SC, X_/SC; n1 = fbm((IH, IW), 96, 21); n2 = fbm((IH, IW), 32, 22, 3); n3 = fbm((IH, IW), 8, 23, 2)
u, v = (xx-320)/285.0, (yy-238)/205.0; ang = np.arctan2(v, u)
d = np.hypot(u, v)*(1+0.10*np.sin(ang*3+0.7)+0.07*np.sin(ang*5+2.1))+(n1-.5)*0.75+(n2-.5)*0.22
# a drowned bay in the south-east where ships come in, a deep fjord in the west, islets around
d = np.maximum(d, 1.25-np.hypot((xx-520)/92.0, (yy-440)/92.0)*0.36+(n2-.5)*.45); d = np.maximum(d, 1.2-np.hypot((xx-30)/120.0, (yy-250)/34.0)*0.5)
for ix, iy, r in ((70, 90, 26), (110, 62, 14), (590, 120, 24), (560, 82, 12), (90, 420, 22), (300, 462, 14), (606, 300, 14)): d = np.minimum(d, 0.55+np.hypot(xx-ix, yy-iy)/r*0.5+(n2-.5)*.6)
edge = np.minimum(np.minimum(xx, 639-xx), np.minimum(yy, 479-yy)); edge = edge+(n1-.5)*95+(n2-.5)*30; d = d+np.clip((34-edge)/34.0, 0, 1)*1.6
land = d < 1.0
land = nd.binary_opening(land, iterations=2); lab, k = nd.label(land); sz = nd.sum(land, lab, range(1, k+1)); land = np.isin(lab, [i+1 for i in range(k) if sz[i] > 120]); land = ~nd.binary_opening(~land, iterations=2)
dw = nd.distance_transform_edt(~land); dl = nd.distance_transform_edt(land)
M = np.full((IH, IW), 19, np.uint8); M[dw < 11+n2*14] = 17; M[land] = 5
reg_c = np.hypot(xx-505, (yy-190)*1.2)+(n2-.5)*90; reg_g = np.hypot(xx-170, yy-235)+(n2-.5)*110; reg_k = np.hypot((xx-330)*0.8, (yy-75)*1.4)+(n2-.5)*80
M[land] = 9; M[land & (reg_g < 125)] = 5; M[land & (n1 > .56) & (reg_g >= 125)] = 1; M[land & (reg_c < 90)] = 8 if False else 5; M[land & (reg_k < 95)] = 3
beach = land & (dl < 5+n2*8); M[beach] = 6
# terraces
E = np.zeros((IH, IW), int)
def smooth(m): m = nd.binary_opening(m, np.ones((5, 9))); m = nd.binary_closing(m, np.ones((5, 9))); lab, k = nd.label(m); s = nd.sum(m, lab, range(1, k+1)); return np.isin(lab, [i+1 for i in range(k) if s[i] > 400])
t1 = smooth((np.hypot((xx-318)/175.0, (yy-205)/112.0)+(n1-.5)*.7+(n3-.5)*.10 < 1) & (dl > 16)); t2 = smooth((np.hypot((xx-318)/98.0, (yy-150)/52.0)+(n1-.5)*.5+(n3-.5)*.10 < 1) & (nd.distance_transform_edt(t1) > 9))
E[t1] = 1; E[t2] = 2
yy, xx = Y_, X_
F = np.zeros((IH, IW), np.uint8)
for x in range(IW):
    for y in range(1, IH-8):
        hi, lo = E[y-1, x], E[y, x]
        if hi > lo and F[y-1, x] == 0:
            r = 3*(hi-lo)
            for i in range(r): F[y+i, x] = (i+1) | (r << 3); E[y+i, x] = lo
B = np.zeros((IH, IW), np.uint8); B[M >= 17] = 2
def disk(cx, cy, r, m=None, b=None, ry=None):
    q = ((xx-cx)/r)**2+((yy-cy)/(ry or r))**2 < 1
    if m is not None: M[q] = m
    if b is not None: B[q] = b
    return q
# the crescent mere before the temple
TX, TY = 508, 222
moonm = (np.hypot((xx-TX), (yy-(TY+36))*1.35) < 30) & (np.hypot((xx-TX), (yy-(TY+27))*1.35) > 24) & (E == 2) & (F == 0)
LM = {'temple': (TX, TY), 'stone_tree': (262, 400), 'stone_face': (528, 100), 'stone_crystal': (808, 312), 'stone_wreck': (400, 652)}
def shore_south(x, y0):   # first water row going south
    y = y0
    while M[y, x] < 17: y += 1
    return y
# the drowned landing: a stone jetty on the bay
px = 800; py = shore_south(px, 480); LM['pier'] = (px, py)
q = np.s_[py-14:py, px-16:px+17]; M[q] = np.where(M[q] >= 17, 6, M[q]); F[q] = 0
dr = (((xx-px)/(30+n2*10))**2+((yy-py-14)/(24+n2*8))**2 < 1) & (yy >= py); M[dr] = 19; dr2 = nd.binary_dilation(dr, iterations=5) & (yy >= py) & ~dr & (M < 17); M[dr2] = 17
ch_ = (np.abs(xx-px-(yy-py)*0.35) < 16+n2*8) & (yy >= py+20); M[ch_] = 19
def path(a, b, w=1):
    sx, sy = a; gx, gy = b; c = 1+n3*3.0; c[(M >= 17)] = 1e9; stair = (F > 0); c[stair] = 26; side = np.zeros_like(c, bool)
    for dx in (-1, 1): side |= (np.roll(E, dx, 1) > E) & (np.roll(F, dx, 1) == 0) & (F == 0)
    side |= (np.roll(E, -1, 0) > E) & (F == 0); c[side] = 1e9; c[(M == 13)] = .4
    D = np.full(c.shape, 1e18); P = {}; h = [(0., sy, sx)]; D[sy, sx] = 0
    while h:
        d0, y, x = heapq.heappop(h)
        if d0 > D[y, x]: continue
        if (x, y) == (gx, gy): break
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            y2, x2 = y+dy, x+dx
            if not (2 <= y2 < IH-2 and 2 <= x2 < IW-2) or c[y2, x2] > 1e8 or (dx and (F[y, x] or F[y2, x2])): continue
            nd_ = d0+c[y2, x2]
            if nd_ < D[y2, x2]: D[y2, x2] = nd_; P[(y2, x2)] = (y, x); heapq.heappush(h, (nd_, y2, x2))
    if D[gy, gx] > 1e17: print('NO PATH', a, b); return
    cur = (gy, gx); L = 0
    while cur != (sy, sx):
        y, x = cur; L += 1; ww = 2 if F[y, x] else w
        for dy in range(-w, w+1):
            for dx in range(-ww, ww+1):
                y2, x2 = y+dy, x+dx
                if F[y, x] and dy: continue
                if M[y2, x2] < 17 and (F[y2, x2] == 0 or F[y, x]) and (F[y, x] or rng.random() < .80 or (dy == 0 and dx == 0)): M[y2, x2] = 13
        cur = P[cur]
    print('path', a, b, L)
for k in ('stone_tree', 'stone_face', 'stone_crystal', 'stone_wreck'):
    x, y = LM[k]
    while M[y, x] >= 17 or F[y-4:y+5, x-5:x+6].any() or (E[y-4:y+5, x-5:x+6] != E[y, x]).any(): x += (1 if x < 512 else -1); y += (1 if y < 384 else -1)
    LM[k] = (x, y)
M[moonm] = 17; B[moonm] = 2
G0 = (px, py-3); TG = (TX, TY+5)
path(G0, (TX+40, TY+34)); path((TX+40, TY+34), TG)
for k in ('stone_crystal', 'stone_wreck', 'stone_tree', 'stone_face'): path(G0 if k in ('stone_crystal', 'stone_wreck') else (TX+40, TY+34), LM[k])
for k in ('stone_tree', 'stone_face', 'stone_crystal', 'stone_wreck'):
    x, y = LM[k]; q = disk(x, y+1, 6, ry=4); M[q & (M < 17) & (F == 0)] = 13
q = disk(TX, TY+4, 18, ry=7); M[q & (F == 0) & (M < 17)] = 13
M[py-6:py, px-9:px+10] = 13; M[py:py+20, px-2:px+3] = 13
RG = M.copy(); RG[py:py+20, px-2:px+3] = 19
rd = (M >= 12) & (M <= 16); B[(M >= 17)] = 2; B[rd] = 1; B[py:py+20, px-2:px+3] = 1
wall = (F > 0)
for dx in (-1, 1): wall |= (np.roll(E, dx, 1) > E) & (np.roll(F, dx, 1) == 0) & (F == 0)
wall |= (np.roll(E, -1, 0) > E) & (np.roll(F, -1, 0) == 0) & (F == 0); B[wall & ~rd] = 4
Z = 12; rgb = np.stack([RG, F, np.full_like(RG, Z*16)+E.astype(np.uint8)], -1)
body = rgb.tobytes()+M.tobytes()+B.tobytes(); open(O+'isle.dat', 'wb').write(np.array([IW, IH, len(body)], np.uint32).tobytes()+zlib.compress(body, 9))
# scenery
free = (B == 0) & (F == 0); free &= ~nd.binary_dilation(rd, iterations=2); free &= ~nd.binary_dilation(wall, iterations=2); free &= ~nd.binary_dilation(M >= 17, iterations=1)
for k in LM.values(): free &= ~(np.hypot(xx-k[0], yy-k[1]) < 9)
free &= ~((np.abs(xx-TX) < 14) & (yy > TY-16) & (yy < TY+8))
items = []; occ = np.zeros((IH, IW), bool)
def scat(kind, n, mask, gap, cnt=0):
    ys, xs = np.nonzero(mask & free); idx = rng.permutation(len(ys)); k = 0
    for i in idx:
        y, x = int(ys[i]), int(xs[i])
        if occ[max(0, y-gap):y+gap+1, max(0, x-gap):x+gap+1].any(): continue
        occ[y, x] = True; items.append([kind, (OX+x)*16+int(rng.integers(3, 13)), (OY+y)*16+int(rng.integers(8, 15))]); k += 1
        if k >= n: break
    return k
nb = M != 6
print({k: scat(k, n, m, g) for k, n, m, g in (
    ('*tree', 100, nb & (reg_g < 170), 11), ('*tree', 60, nb, 14), ('*crystal', 230, (reg_c < 105) & nb, 4), ('*crystal', 110, nb, 8), ('*face', 12, nb & (reg_k < 150), 18), ('*mono', 60, nb, 12),
    ('*shroom', 400, nb & (reg_g < 190), 4), ('*shroom', 190, nb, 7), ('*wreck0', 8, M == 6, 26), ('*wreck1', 7, M == 6, 26),
    ('ruinwall', 132, nb & (E > 0), 7), ('pillar', 154, nb & (E > 0), 5), ('ruinarch', 17, nb, 20), ('twisted', 924, nb, 5), ('hollowtree', 1144, nb & (reg_c > 70), 4), ('mushglow', 352, nb, 5), ('dead', 198, nb & (reg_k < 170), 5), ('rock', 572, free, 4), ('bush', 924, nb, 3), ('palm', 198, M == 6, 5), ('log', 88, nb, 7), ('bones', 88, free, 8))})
wx = lambda p, dy=0: [(OX+p[0])*16+8, (OY+p[1])*16+8+dy]
sp = []; ys, xs = np.nonzero(free & (np.hypot(xx-px, yy-py) > 60) & (dl > 12)); rng2 = np.random.default_rng(8); camps = []
for i in rng2.permutation(len(ys)):
    p = (int(xs[i]), int(ys[i]))
    if all(np.hypot(p[0]-q[0], p[1]-q[1]) > 46 for q in camps): camps.append(p)
    if len(camps) >= 58: break
for i, c in enumerate(camps):
    for k in range(3+i % 2): sp.append([['wraith', 'ghoul', 'zealot', 'fiend'][(i+k) % 4], (OX+c[0])*16+int(rng2.integers(-50, 50)), (OY+c[1])*16+int(rng2.integers(-36, 36))])
sp = [s for s in sp if B[int(s[2]//16-OY), int(s[1]//16-OX)] == 0]
chests = []
for i in rng2.permutation(len(ys)):
    p = (int(xs[i]), int(ys[i]))
    if all(np.hypot(p[0]-q[0], p[1]-q[1]) > 70 for q in chests): chests.append(p)
    if len(chests) >= 26: break
J = {'ox': OX, 'oy': OY, 'w': IW, 'h': IH, 'lm': {k: wx(v_) for k, v_ in LM.items()}, 'items': items, 'spawns': sp, 'chests': [wx(c) for c in chests],
     'ports': {z: {'x': p['cx']*16+8, 'y': p['sy']*16, 'title': p['title'], 'arch': p.get('arch')} for z, p in PORTS.items() if z != 'desert'}}
json.dump(J, open(O+'isle.json', 'w'), separators=(',', ':')); print({k: J[k] for k in ('lm', 'ports')}, len(items), len(sp), 'elev', np.bincount(E[land]))
g = Image.open('assets/tiles/ground.png').convert('RGB'); av = np.array([np.array(g.crop(((m % 8)*64, (m//8)*64, (m % 8)*64+64, (m//8)*64+64))).reshape(-1, 3).mean(0) for m in range(20)])
mm = av[RG]; mm[M == 13] = (118, 116, 124); mm[(F > 0)] *= .5; mm *= (1+.10*E)[..., None]
for k in items:
    if k[0] in ('*tree', '*shroom', '*crystal'): c_ = {'*tree': (64, 190, 180), '*shroom': (70, 130, 220), '*crystal': (150, 110, 230)}[k[0]]; y, x = int(k[2]//16-OY), int(k[1]//16-OX); mm[y-1:y+1, x-1:x+1] = mm[y-1:y+1, x-1:x+1]*.4+np.array(c_)*.6
al = np.where(M == 19, np.clip(1-(dw-14)/10.0, 0, 1), 1)*255; Image.fromarray(np.dstack([np.clip(mm, 0, 255), al]).astype(np.uint8)).save(O+'isle_map.png')
