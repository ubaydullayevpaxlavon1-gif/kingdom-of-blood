#!/usr/bin/env python3
"""Six far isles, none smaller than the whole land of Greenvale: shape, terraces, lakes, lava, roads, landings.
   Writes assets/sea/isle_<k>.dat (tiles), isle_<k>.png (map) and isles.json (what stands where).
   Needs: gcc -O3 -shared -fPIC -o /home/claude/sea/dij.so tools/dij.c"""
import numpy as np, json, zlib, zstandard, ctypes, sys, time
from PIL import Image
from scipy import ndimage as nd
O = 'assets/sea/'
lib = ctypes.CDLL('/home/claude/sea/dij.so')
def fbm(shape, s, seed, octs=4):
    r = np.random.default_rng(seed); o = np.zeros(shape, np.float32); a = 1.0; t = 0
    for i in range(octs):
        g = r.random((int(shape[0]/s)+4, int(shape[1]/s)+4)).astype(np.float32); o += a*nd.zoom(g, (s, s), order=1 if s < 6 else 3)[:shape[0], :shape[1]]; t += a; a *= .5; s = max(2, s//2)
    return o/t
def down_edt(m, f=4):       # distance transform at quarter size, plenty for shores
    H, W = m.shape; q = m[:H//f*f, :W//f*f].reshape(H//f, f, W//f, f).mean((1, 3)) > .5; d = nd.distance_transform_edt(q)*f; d = nd.zoom(d.astype(np.float32), f, order=1); o = np.zeros((H, W), np.float32); o[:d.shape[0], :d.shape[1]] = d; return o
Z = {'snow': 2, 'lava': 8, 'forest': 1, 'high': 3, 'desert': 6, 'hollow': 5, 'japan': 7}
# size in tiles, origin in tiles, theme id for the shader, zone id for the rock, ground palette
I = {
 'hrim': dict(n='Hrimfell', W=1440, H=1080, ox=880, oy=-1535, th=1, z='snow', seed=101, g=(2, 2, 2, 2), beach=2, path=14, lobes=((3, .10, .4), (5, .07, 1.1)), lv=(.62, .36)),
 'skarn': dict(n='Skarn', W=2200, H=1650, ox=2750, oy=-2130, th=2, z='lava', seed=202, g=(8, 8, 10, 8), beach=8, path=12, lobes=((4, .09, .9), (7, .05, .2)), lv=(.66, .46, .29)),
 'verd': dict(n='Verdance', W=1800, H=1350, ox=5260, oy=380, th=3, z='forest', seed=303, g=(1, 0, 11, 9), beach=6, path=12, lobes=((3, .13, 2.2), (4, .08, .1)), lv=(.64, .40, .22)),
 'aval': dict(n='Avalorn', W=2700, H=2000, ox=2080, oy=3150, th=4, z='high', seed=404, g=(11, 0, 3, 11), beach=6, path=13, lobes=((2, .06, .4), (5, .09, 1.9), (9, .03, 0)), lv=(.66, .44, .26)),
 'coral': dict(n='The Coral Throne', W=1800, H=1350, ox=-130, oy=3170, th=5, z='desert', seed=505, g=(6, 11, 6, 9), beach=6, path=15, lobes=((3, .06, 1.0), (6, .05, .3)), lv=(.30,)),
 'grave': dict(n='Gravewater', W=1440, H=1080, ox=-1910, oy=640, th=6, z='hollow', seed=606, g=(5, 5, 3, 5), beach=3, path=13, lobes=((3, .14, .9), (5, .06, 2.4)), lv=(.60, .34)),
}
sys.path.insert(0, 'tools')
from wilds import WILD
I.update(WILD)
def build(k, P):
    new = P.get('new', False)
    t0 = time.time(); W, H = P['W'], P['H']; rng = np.random.default_rng(P['seed']); sd = P['seed']; S = min(W/1440.0, H/1080.0)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); u, v = (xx-W/2)/(W*.47), (yy-H/2)/(H*.47)
    n1 = fbm((H, W), 128, sd); n2 = fbm((H, W), 48, sd+1, 4); n3 = fbm((H, W), 16, sd+2, 3); n4 = fbm((H, W), 8, sd+3, 2)
    a = np.arctan2(v, u); r = (np.abs(u)**2.5+np.abs(v)**2.5)**.4; lob = sum(q*np.sin(a*m+f) for m, q, f in P['lobes'])
    d = r*(1+lob*.55)+(n1-.5)*.42+(n2-.5)*.20+(n3-.5)*.05+.03
    N = lambda x, y, R: np.hypot((u-x)*W/H, v-y)/R
    def bay(x, y, R, k_=.8): return 1.28-N(x, y, R)*k_+(n2-.5)*.35
    def islet(x, y, R): return .5+N(x, y, R)*.5+(n2-.5)*.5
    if k == 'hrim':
        d = np.maximum(d, bay(.05, 1.02, .30)); d = np.maximum(d, bay(-1.0, .1, .26)); 
        for q in ((.86, .8, .11), (-.8, -.82, .12), (.93, -.55, .07)): d = np.minimum(d, islet(*q))
    if k == 'skarn':
        d = np.maximum(d, bay(-.42, 1.0, .24)); d = np.maximum(d, bay(1.02, -.3, .22)); d = np.maximum(d, bay(-1.02, -.35, .2))
        for q in ((.9, .86, .10), (-.9, .84, .08), (.55, .97, .05)): d = np.minimum(d, islet(*q))
    if k == 'verd':
        d = np.maximum(d, bay(-.98, .42, .30)); d = np.maximum(d, bay(.35, 1.0, .22)); d = np.maximum(d, bay(.95, -.6, .22))
        for q in ((-.9, -.84, .10), (.93, .85, .12), (-.7, .95, .07)): d = np.minimum(d, islet(*q))
    if k == 'aval':
        d = np.maximum(d, bay(.0, -1.03, .24)); d = np.maximum(d, bay(-1.0, .35, .22)); d = np.maximum(d, bay(1.0, .1, .2)); d = np.maximum(d, bay(.45, 1.02, .2))
        for q in ((-.92, -.86, .09), (.93, -.82, .10), (.92, .88, .08), (-.9, .9, .10)): d = np.minimum(d, islet(*q))
    if k == 'coral':      # a broken ring of land round a turquoise lagoon, a rock in the middle
        rg = np.hypot(u*1.0, v*1.02); ring = np.abs(rg-.66-.05*np.sin(a*3+1))/.30; d = ring+(n1-.5)*.7+(n2-.5)*.45+(n3-.5)*.1+.10
        d = np.minimum(d, N(0, .02, .30)*.95+(n2-.5)*.5+(n1-.5)*.3)
        aw = a+(n1-.5)*1.1+(n2-.5)*.45
        for an, w in ((.55, .11), (2.5, .09), (4.05, .09)): d = np.maximum(d, np.where(rg > .30, 1.5-np.abs(np.arctan2(np.sin(aw-an), np.cos(aw-an)))/w*.45+(n3-.5)*.3, 0))
        for i in range(16): an = i*.41+.2; d = np.minimum(d, islet(1.0*np.cos(an)*.93, .95*np.sin(an), .035+.03*rng.random()))
    if k == 'grave':
        d = np.maximum(d, bay(.62, 1.0, .26)); d = np.maximum(d, bay(-.4, -1.02, .24)); d = np.maximum(d, bay(-1.02, .4, .22)); d = np.maximum(d, bay(1.02, -.25, .2))
        for q in ((-.86, -.8, .10), (.9, .8, .08), (-.85, .9, .10)): d = np.minimum(d, islet(*q))
    if new:
        for q in P['bays']: d = np.maximum(d, bay(*q))
        for q in P.get('islets', [(.92, .86, .08), (-.9, -.86, .09), (-.92, .88, .06)]): d = np.minimum(d, islet(*q))
    ed = np.minimum(np.minimum(xx, W-1-xx), np.minimum(yy, H-1-yy))+(n2-.5)*60; d = d+np.clip((44-ed)/44.0, 0, 1)*1.8
    land = d < 1; land = nd.binary_opening(land, iterations=2); lab, m = nd.label(land); sz = np.bincount(lab.ravel()); sz[0] = 0; land = (sz > 260)[lab]; land = ~nd.binary_opening(~land, iterations=2)
    lab, m = nd.label(~land); sz = np.bincount(lab.ravel()); hole = (lab != lab[2, 2]) & ~land; land |= hole & (sz[lab] < 500)
    dw, dl = down_edt(~land), down_edt(land)
    M = np.full((H, W), 19, np.uint8); sh = {'coral': 46, 'verd': 26}.get(k, 16); M[(dw < sh*(.55+n2)) & ~land] = 17
    M[-8:] = 19; M[:, -8:] = 19; oc = ~land
    g = P['g']; M[land] = g[0]; M[land & (n1 > .56)] = g[1]; M[land & (n2 > .60) & (n1 < .5)] = g[2]; M[land & (n1 < .36)] = g[3]
    if k == 'coral': M[land & (dl > 26+n2*30)] = 11; M[land & (dl > 30+n2*30) & (n1 > .55)] = 0
    M[land & (dl < (9 if k == 'coral' else 6)+n2*8)] = P['beach']
    if k == 'hrim': M[land & (n2 > .57) & (n1 > .42) & (dl > 20)] = 8          # fields of bare ice
    # terraces
    E = np.zeros((H, W), np.int8); prev = land; er = nd.uniform_filter(land.astype(np.float32), 41) > .97
    core = np.hypot(u*1.0, v*1.08+.06)+(n1-.5)*.75+(n2-.5)*.22 if k != 'coral' else np.hypot(u*2.3, (v-.02)*2.6)+(n1-.5)*.5+(n2-.5)*.2
    for i, lv in enumerate(P['lv']):
        q = (core < lv) & (er if i == 0 else nd.binary_erosion(prev, np.ones((3, 3)), iterations=11)); q = nd.binary_opening(q, np.ones((7, 13))); q = nd.binary_closing(q, np.ones((7, 13))) & prev; lab, m = nd.label(q); sz = np.bincount(lab.ravel()); sz[0] = 0; q = (sz > 1500)[lab]; lab, m = nd.label(~q); sz = np.bincount(lab.ravel()); q |= (sz < 900)[lab] & prev; E[q] = i+1; prev = q
    # scattered mesas
    if k not in ('coral',):
        me = (n2 > .635) & (E == 0) & er & (nd.uniform_filter((E > 0).astype(np.float32), 25) == 0); me = nd.binary_opening(me, np.ones((9, 15))); lab, m = nd.label(me); sz = np.bincount(lab.ravel()); sz[0] = 0; E[(sz > 260)[lab]] = 1
    F = np.zeros((H, W), np.uint8)
    for y in range(1, H-12):
        hi = E[y-1]; lo = E[y]; q = (hi > lo) & (F[y-1] == 0)
        xs = np.nonzero(q)[0]
        for x in xs:
            rr = 3*int(hi[x]-lo[x]); l = lo[x]
            for i in range(rr): F[y+i, x] = (i+1) | (rr << 3); E[y+i, x] = l
    F[(M >= 17)] = 0
    TX, TY = {'hrim': (.02, -.12), 'skarn': (.0, -.10), 'verd': (.05, -.10), 'aval': (.0, -.10), 'coral': (.0, .0), 'grave': (-.02, -.10)}.get(k, (.0, -.10)); TX, TY = int(W/2+TX*W*.47), int(H/2+TY*H*.47)
    def flat(x, y, rx, ry): q = np.s_[max(0, y-ry):y+ry+1, max(0, x-rx):x+rx+1]; return (F[q] == 0).all() and (E[q] == E[y, x]).all() and (M[q] < 17).all()
    def settle(x, y, rx, ry, R=500):
        for rad in range(0, R, 5):
            for an in range(max(1, rad//2)):
                b = an*2*np.pi/max(1, rad//2)+.7; X, Y = int(x+rad*np.cos(b)), int(y+rad*np.sin(b)*.8)
                if 60 < X < W-60 and 60 < Y < H-60 and flat(X, Y, rx, ry): return X, Y
        raise SystemExit('no flat ground on '+k)
    TX, TY = settle(TX, TY, 24, 20)
    lm = {'heart': (TX, TY)}
    cand = {'hrim': [(-.62, -.45), (.62, -.40), (.10, .60)], 'skarn': [(-.62, -.40), (.66, -.42), (.55, .55)], 'verd': [(-.45, -.62), (.62, -.30), (.52, .62), (-.52, .30)],
            'aval': [(-.62, -.45), (.62, -.45), (-.55, .55), (.62, .48), (.02, .72)], 'coral': [(-.62, -.42), (.68, -.05), (-.30, .72)], 'grave': [(-.60, -.35), (.60, -.45), (-.30, .62)]}.get(k) or P['seal']
    for i, (x, y) in enumerate(cand): lm['seal%d' % i] = settle(int(W/2+x*W*.47), int(H/2+y*H*.47), 9, 9)
    # lakes and rivers of fire, on level ground away from everything named
    keep = np.zeros((H, W), bool)
    for x, y in lm.values(): keep |= np.hypot(xx-x, yy-y) < 34
    keep |= (np.abs(xx-TX) < 40) & (np.abs(yy-TY) < 34)
    solid = nd.binary_dilation(F > 0, iterations=5) | keep
    for dx in (-1, 1): solid |= np.roll(E, dx, 1) != E
    solid |= np.roll(E, -1, 0) != E; solid = nd.binary_dilation(solid, iterations=5)
    lk = (n1*.5+n2*.5 < {'hrim': .40, 'skarn': .405, 'verd': .41, 'aval': .42, 'coral': .33, 'grave': .41}.get(k, P.get('lake', .4))) & land & (dl > 18) & ~solid; lk = nd.binary_opening(lk, iterations=3); lab, m = nd.label(lk); sz = np.bincount(lab.ravel()); sz[0] = 0; lk = (sz > 120)[lab]
    if k == 'skarn': lk |= (np.abs(fbm((H, W), 96, sd+9)-.5) < .012) & land & (dl > 14) & ~solid
    if P.get('river'): lk |= (np.abs(fbm((H, W), P['rs'], sd+9)-.5) < P['river']) & land & (dl > 9) & ~solid; lk = nd.binary_opening(lk, iterations=1)
    M[lk] = 18 if k == 'skarn' else (8 if k == 'hrim' else 17)
    ring = nd.binary_dilation(lk, iterations=3) & ~lk & (M < 17) & (F == 0)
    if k in ('verd', 'aval', 'grave'): M[ring] = {'verd': 9, 'aval': 0, 'grave': 9}[k]
    if new: M[ring] = P['g'][3] if P['fx'] != 7 else P['g'][2]
    if P['th'] == 12: r2 = nd.binary_dilation(lk, iterations=9) & ~nd.binary_dilation(lk, iterations=3) & (M < 17) & (F == 0); M[r2] = P['g'][1]
    # moon mere before the marble temple; the crater before the forge
    if k in ('aval', 'skarn', 'grave') or P.get('mere'):
        q = ((np.hypot(xx-TX, (yy-(TY+32))*1.4) < 22) & (np.hypot(xx-TX, (yy-(TY+26))*1.4) > 14)) & (F == 0) & (E == E[TY, TX]) & (yy > TY+14); M[q] = 18 if k == 'skarn' else 17
    land_ports = []
    def shore(x, y, dy):
        while not oc[y:y+dy*26:dy, x].all(): y += dy
        return y
    def jetty(x, y0):
        py = shore(x, y0, 1); q = np.s_[py-16:py, x-18:x+19]; m = M[q]; w = m >= 17; m[w] = P['beach']; F[q] = 0; E[q] = 0
        dr = ((xx-x)/(34+n2*12))**2+((yy-py-16)/(28+n2*10))**2 < 1; dr &= yy >= py; M[dr] = 19; s2 = nd.binary_dilation(dr, iterations=5) & (yy >= py) & ~dr & (M < 17); M[s2] = 17
        ch = (np.abs(xx-x-(yy-py)*.12) < 20+n2*10) & (yy >= py+20); M[ch & (yy > py+20)] = 19
        M[py-7:py, x-10:x+11] = 13; M[py:py+20, x-2:x+3] = 13; land_ports.append(['jetty', x, py]); lm['pier%d' % len(land_ports)] = (x, py-9); return x, py
    def harbour(x, y0):
        py = shore(x, y0, -1)+1; yq = slice(py-29, py); q = np.s_[yq, x-39:x+40]; M[q] = 19; F[q] = 0; E[q] = 0
        fan = (yy < py-20) & (np.abs(xx-x) < 34+(py-yy)*.25+n2*14); M[fan] = 19; F[fan] = 0; E[fan] = 0
        q = np.s_[py:py+34, x-48:x+49]; w = M[q] >= 17; M[q][w] = P['beach']; F[q] = 0; E[q] = 0; M[py:py+17, x-39:x+40] = 13
        for x0, x1, L in ((-3, 2, 24), (-25, -22, 16), (21, 24, 16)): M[py-L:py, x+x0:x+x1+1] = 13
        M[py-26:py-22, x-6:x+6] = 13; M[py-9:py, x-39:x-31] = 13; land_ports.append(['harbour', x, py]); lm['pier%d' % len(land_ports)] = (x, py+18); return x, py
    c = lambda x, y: (int(W/2+x*W*.47), int(H/2+y*H*.47))
    if k == 'hrim': jetty(*c(.05, .3))
    if k == 'skarn': jetty(*c(-.42, .3)); jetty(*c(.45, .3))
    if k == 'verd': jetty(*c(-.45, .5)); jetty(*c(.35, .4))
    if k == 'aval': harbour(*c(.0, -.4)); jetty(*c(.45, .4)); jetty(*c(-.45, .4))
    if k == 'coral': harbour(*c(-.02, -.62)); jetty(*c(.30, .62))
    if k == 'grave': jetty(*c(.62, .3))
    if new: [jetty(*c(*q)) for q in P['jet'][:3 if W > 2400 else 2]]
    # hamlets
    ham = []
    for x, y in {'aval': [(-.35, -.55), (.38, -.60), (-.30, .28), (.40, .22)], 'coral': [(.52, .50)], 'verd': [(-.42, .02)]}.get(k, P.get('ham', [])):
        X, Y = settle(*c(x, y), 26, 22); ham.append((X, Y)); q = ((xx-X)/16.0)**2+((yy-Y)/11.0)**2 < 1+(n4-.5)*.8; M[q] = P['path']; lm['ham%d' % len(ham)] = (X, Y+4)
    side = np.zeros((H, W), bool)
    for dx in (-1, 1): side |= (np.roll(E, dx, 1) > E) & (np.roll(F, dx, 1) == 0) & (F == 0)
    side |= (np.roll(E, -1, 0) > E) & (F == 0)
    RG = M.copy()
    for t_, x, y in land_ports:
        if t_ == 'jetty': RG[y:y+20, x-2:x+3] = 19
        else:
            for x0, x1, L in ((-3, 2, 24), (-25, -22, 16), (21, 24, 16)): RG[y-L:y, x+x0:x+x1+1] = 19
            RG[y-26:y-22, x-6:x+6] = 19; RG[y-9:y, x-39:x-31] = 19
    pr = {n_: M == 13 for n_ in (0,)}[0] | (RG != M); road = np.zeros((H, W), bool)
    def path(a_, b_, w=1):
        cc = 1+n3*3.2+n4*1.5; cc[M >= 17] = 9 if k not in ('skarn',) else 14; cc[M == 19] = 1e9; cc[RG != M] = 1; cc[F > 0] = 22; cc[side] = 1e9; cc[road] = .35; cc = cc.astype(np.float32).copy(); out = np.zeros(W*H, np.int32)
        m = lib.dij(cc.ctypes.data_as(ctypes.c_void_p), np.ascontiguousarray(F).ctypes.data_as(ctypes.c_void_p), W, H, int(a_[1]*W+a_[0]), int(b_[1]*W+b_[0]), out.ctypes.data_as(ctypes.c_void_p))
        if not m: print('  NO PATH', k, a_, b_); return 0
        for i in out[:m]:
            y, x = divmod(int(i), W); ww = 2 if F[y, x] else w
            for dy in range(-w, w+1):
                for dx in range(-ww, ww+1):
                    if F[y, x] and dy: continue
                    Y, X = y+dy, x+dx
                    if side[Y, X] or RG[Y, X] != M[Y, X] or (F[Y, X] > 0) != (F[y, x] > 0): continue
                    if F[y, x] or M[y, x] >= 17 or rng.random() < .85 or not (dx or dy): M[Y, X] = P['path']; RG[Y, X] = P['path']; road[Y, X] = True
        return m
    hub = lm['pier1']; tgt = (TX, TY+7); L = [path(hub, tgt)]
    for n_, q in lm.items():
        if n_ not in ('heart', 'pier1'): L.append(path(tgt if n_.startswith('seal') and int(n_[-1]) % 2 else hub, q))
    for n_, (x, y) in lm.items():
        if n_.startswith('seal'): q = ((xx-x)/8.0)**2+((yy-y-1)/5.5)**2 < 1+(n4-.5)*.6; q &= F == 0; M[q] = P['path']; RG[q] = P['path']
    q = (((xx-TX)/22.0)**2+((yy-TY-5)/8.0)**2 < 1+(n4-.5)*.5) & (F == 0) & (E == E[TY, TX]); M[q] = P['path']; RG[q] = P['path']
    rd = ((M >= 12) & (M <= 16)); B = np.zeros((H, W), np.uint8); B[M >= 17] = 2; B[rd] = 1; wall = (F > 0) | side; B[wall & ~rd] = 4
    B[lk & (M == 17)] = 5; B[(np.abs(xx-TX) < 30) & (np.abs(yy-TY-28) < 20) & (M == 17)] = 5      # fresh water
    if k == 'skarn': B[M == 18] = 4
    lab, m = nd.label(B < 2); base = lab[hub[1], hub[0]]; bad = [n_ for n_, (x, y) in lm.items() if lab[y+(7 if n_ == 'heart' else 0), x] != base]
    # wild places: camps, chests, great landmarks
    free = (B == 0) & (lab == base) & ~nd.binary_dilation(rd, iterations=3); 
    for x, y in lm.values(): free[max(0, y-26):y+27, max(0, x-30):x+31] = False
    free &= dl > 9; ys, xs = np.nonzero(free); perm = rng.permutation(len(ys))
    def spread(n_, gap, ok=None):
        out = []; 
        for i in perm:
            p_ = (int(xs[i]), int(ys[i]))
            if all((p_[0]-q[0])**2+(p_[1]-q[1])**2 > gap*gap for q in out) and (ok is None or ok(*p_)): out.append(p_)
            if len(out) >= n_: break
        return out
    ar = land.sum()/1.0e6; camps = spread(int(P.get('cd', 38)*ar), 95 if not new else 120); chests = spread(int((13 if not new else 6)*ar)+4, 150); great = spread(int((9 if not new else 6.5)*ar)+6, 170, lambda x, y: flat(x, y, 9, 8))
    if k == 'coral': 
        ys2, xs2 = np.nonzero((M == 17) & (dw > 6)); pp = rng.permutation(len(ys2)); reef = []
        for i in pp:
            p_ = (int(xs2[i]), int(ys2[i]))
            if all(abs(p_[0]-q[0])+abs(p_[1]-q[1]) > 22 for q in reef): reef.append(p_)
            if len(reef) >= 420: break
    else: reef = []
    # nothing grows where something stands
    def clear(x, y, rx, ry): q = np.s_[max(0, y-ry):y+ry+1, max(0, x-rx):x+rx+1]; B[q] = np.where(B[q] == 0, 1, B[q])
    clear(TX, TY-3, 26, 22)
    for n_, (x, y) in lm.items(): clear(x, y, 9, 8)
    for x, y in ham: clear(x, y, 25, 20)
    for x, y in great: clear(x, y, 8, 7)
    for x, y in chests: clear(x, y, 3, 3)
    for t_, x, y in land_ports: clear(x, y+(14 if t_ == 'harbour' else -8), 44 if t_ == 'harbour' else 14, 22 if t_ == 'harbour' else 10)
    ix = np.nonzero((RG != M).ravel())[0].astype(np.uint32)
    zz = Z[P['z']]; rgb = np.stack([RG, F, (zz*16+E.astype(np.int32)).astype(np.uint8)], -1); body = rgb.tobytes()+B.tobytes()+ix.tobytes()+M.ravel()[ix].tobytes(); open(O+'isle_%s.dat' % k, 'wb').write(np.array([W, H, len(body), len(ix)], np.uint32).tobytes()+zstandard.ZstdCompressor(level=22).compress(body))
    gi = Image.open('assets/tiles/ground.png').convert('RGB'); av = np.array([np.array(gi.crop(((q % 8)*64, (q//8)*64, (q % 8)*64+64, (q//8)*64+64))).reshape(-1, 3).mean(0) for q in range(20)])
    tn = {'hrim': (1.0, 1.04, 1.12), 'skarn': (1.0, .92, .92), 'verd': (.85, 1.18, .80), 'aval': (1.42, 1.12, .62), 'coral': (1.06, 1.05, .98), 'grave': (.95, .82, .92)}.get(k, (1, 1, 1))
    mm = av[RG]*np.array(tn); mm[M == 17] = {'coral': (92, 206, 200), 'verd': (74, 160, 160)}.get(k, (70, 116, 140)); mm[M == 13] = (128, 122, 122)
    if new:
        q = P['pal']; C = np.array(q['c'], float); mm[RG == P['beach']] = np.mean(q['sand'], 0); mm[rd] = np.mean(q['path'], 0)
        for i in (3, 2, 1, 0): mm[RG == P['g'][i]] = (C[i*2]+C[i*2+1])/2
        if P['fx'] == 3: tone = fbm((H, W), 60, sd+30, 3); [mm.__setitem__((RG < 12) & (tone > a_) & (tone <= b_), np.array(c_)) for a_, b_, c_ in ((.60, 1, (206, 96, 132)), (.535, .60, (222, 178, 92)), (.40, .45, (150, 110, 190)), (0, .40, (226, 214, 214)))]
        mm[M == 17] = np.array(q['wat'][:3])*1.05
    if k == 'skarn': mm[M == 18] = (255, 120, 36)
    if k == 'hrim': mm[M == 8] = (150, 200, 226)
    mm[F > 0] *= .5; mm[rd] *= 1.15; mm *= (1+.09*E)[..., None]; al = np.where(M == 19, np.clip(1-(dw-14)/14.0, 0, 1), 1)*255
    im = Image.fromarray(np.dstack([np.clip(mm, 0, 255), al]).astype(np.uint8)); im.resize((W//(3 if not new else 5), H//(3 if not new else 5)), Image.BOX).save(O+'isle_%s.png' % k)
    X = lambda p_: [(P['ox']+p_[0])*16+8, (P['oy']+p_[1])*16+8]
    print('%s %dx%d land %.2fM tiles (Greenvale 1.08M) levels %s bad %s paths %s camps %d  %.0fs' % (k, W, H, ar, np.bincount(E[land]), bad, L, len(camps), time.time()-t0))
    out = dict(n=P['n'], ox=P['ox'], oy=P['oy'], w=W, h=H, th=P['th'], lm={a_: X(q) for a_, q in lm.items()}, ports=[[t_, (P['ox']+x)*16+8, (P['oy']+y)*16] for t_, x, y in land_ports], camps=[X(q) for q in camps], chests=[X(q) for q in chests], great=[X(q) for q in great], reef=[X(q) for q in reef], ham=[X(q) for q in ham])
    if new: out['pal'] = P['pal']; out['g'] = P['g']; out['wild'] = 1
    return out
if __name__ == '__main__':
    only = sys.argv[1:]; J = json.load(open(O+'isles.json')) if only else {}
    for k, P in I.items():
        if not only or k in only: J[k] = build(k, P)
    json.dump(J, open(O+'isles.json', 'w'), separators=(',', ':'))
