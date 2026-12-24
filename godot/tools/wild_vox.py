#!/usr/bin/env python3
"""What grows and stands in the thirteen wild lands, voxel models -> pixel art + glow layers (see sea_vox.py)."""
import numpy as np, json, sys, os
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sea_vox as S
from sea_vox import *
import isle_vox as IV
from isle_vox import tint, spire, blossom, totem, pyramid, brazier, dskull, ribs, mausoleum, hangtree, serpent, columns
O = 'assets/sea/'
A3 = lambda *c: np.array(c, float)
def grain(c, lo=.62, hi=.5): c = np.array(c, float); return lambda X, Y, Z: c[None]*(lo+hi*h3(X/2, Y/2, Z/2))[:, None]
def trunk(v, h, r, flare=14, col=(92, 66, 48), lean=0.0, bend=0.0, ribs_=5, moss=.0):
    a = np.arctan2(v.Y, v.X); cx = lean*v.Z+bend*np.sin(v.Z/24.0); R = r*(1-.35*v.Z/max(h, 1))+flare*np.exp(-v.Z/(5+flare*.55))
    v.put((np.hypot(v.X-cx, v.Y) < R*(1+(.10+.16*np.exp(-v.Z/24.0))*np.sin(a*ribs_+v.Z/11.0))) & (v.Z < h), rockc(col, moss)); return lambda z: np.array([lean*z+bend*np.sin(z/24.0), 0., z])
def limb(v, p, d, L, w, col, rg, n=9, up=.04, wob=.12):
    d = np.array(d, float); d /= np.linalg.norm(d); p = np.array(p, float)
    for i in range(n): q = p+d*L/n; v.line(p, q, np.array(col, float)*(.9+.2*(i % 2)), max(.7, w*(1-i/n*.62))); d = d+[0, 0, up]; d[:2] += rg.normal(0, wob, 2); p = q
    return p
def leaf(v, n, c, R, col, flat=.62, dens=.2, glow=None, gp=.955, rough=1.5):
    m = ((v.X-c[0])/R)**2+((v.Y-c[1])/(R*.86))**2+((v.Z-c[2])/(R*flat))**2 <= 1+rough*(n-.5); m &= h3(v.X/3, v.Y/3, v.Z/2) > dens; col = np.array(col, float)
    v.put(m, lambda X, Y, Z: col[None]*(.52+.62*h3(X/2, Y/2, Z/2)+.34*np.clip((Z-c[2])/(R*flat)+.2, -1, 1)*.6)[:, None])
    if glow is not None: s = m & (h3(v.X/2, v.Y/2, v.Z/2+9) > gp); v.c[s] = glow; v.e[s] = True
def vines(v, rg, p, k, col, L=(20, 52), glow=None):
    for _ in range(k):
        q = np.array(p)+rg.normal(0, 13, 3)*[1.3, 1, 0]; ln = int(rg.uniform(*L))
        for z in range(ln):
            if z % 6 != 5: x = q[0]+np.sin(z/7)*1.5; g = glow is not None and z % 9 == 0; v.line((x, q[1]+10, q[2]-8-z), (x, q[1]+10, q[2]-8-z), glow if g else np.array(col)*(.8+.4*(z % 3 == 0)), .7 if z % 4 else 1.3, g)
def cap_(v, n, x, y, h, r, cap, stem=(214, 200, 176), spot=None, glow=False, tall=.62, rim=None, spots=.74, gill=None, lean=0.0):
    X = v.X-x-lean*v.Z; Y = v.Y-y; q = np.hypot(X, Y); z = v.Z-h; v.put((q < 1.6+r*.15+r*.16*np.exp(-v.Z/(r*.35+2))) & (v.Z < h), lambda X_, Y_, Z_: np.array(stem, float)[None]*(.72+.2*(np.sin(np.arctan2(Y_-y, X_-x-lean*Z_)*9) > 0)+.12*h3(X_, Y_, Z_/4))[:, None])
    u = q/r; dome = r*tall*np.sqrt(np.clip(1-u*u, 0, 1)); m = (u <= 1) & (z >= -r*.10) & (z <= dome); c = np.array(cap, float)
    v.put(m, lambda X_, Y_, Z_: c[None]*(.62+.5*np.clip((Z_-h)/(r*tall), 0, 1)+.10*h3(X_/2, Y_/2, 3))[:, None])
    v.put((u < .92) & (np.abs(z+r*.12) < 1.3), np.array(gill if gill is not None else np.array(stem)*.75))
    if spot is not None:
        ang = np.arctan2(Y, X); s = m & (z > r*.04) & (h3(np.floor(X/(r*.26)+.5), np.floor(Y/(r*.26)+.5), x+r) > spots) & (np.hypot(X/(r*.26)-np.floor(X/(r*.26)+.5), Y/(r*.26)-np.floor(Y/(r*.26)+.5)) < .40); v.put(s, spot, glow)
    if rim is not None: v.put((u <= 1.0) & (u > .88) & (np.abs(z+r*.06) < 1.2), rim, True)
    vr = (q > r*.5) & (q < r*.95) & (z < 0) & (z > -r*.10-3) & (h3(np.floor(np.arctan2(Y, X)*7), 4, x) > .6)
def shards(v, L, cols, glow=True, base=(62, 56, 78), bw=34):
    if base is not None: v.put((v.X/bw)**2+(v.Y/(bw*.6))**2+(v.Z/9.0)**2 < 1, rockc(base))
    for i, (x, y, h, tx, r) in enumerate(L):
        q = np.maximum(np.abs(v.X-x-tx*v.Z), .86*np.abs(v.Y-y)+.5*np.abs(v.X-x-tx*v.Z)); w = r*np.clip((h-v.Z)/(h*.28), 0, 1); bc = np.array(cols[i % len(cols)], float)
        v.put(q < w, lambda X, Y, Z, x=x, tx=tx, r=r, h=h, bc=bc: np.clip(bc[None]*(.50+.52*((X-x-tx*Z) < -r*.2)+.40*Z/h+.10*(((X-x-tx*Z) > r*.45)))[:, None], 0, 255), glow)

# ================================ XOCHITAN, the jungle without end
G1, G2, G3 = (52, 128, 58), (34, 104, 56), (92, 150, 52)
def kapok():
    v = Vox(250, 170, 268, 0); n = noise3(v, 13, 2); rg = np.random.default_rng(21); f = trunk(v, 176, 13, 34, (112, 96, 78), bend=5, ribs_=6, moss=.10); T = []
    for k in range(6):       # the great plank roots
        a = k*1.047+.3; t = v.X*np.cos(a)+v.Y*np.sin(a); s = np.abs(-v.X*np.sin(a)+v.Y*np.cos(a)); v.put((s < 2.6) & (t > 0) & (t < 52) & (v.Z < 58*np.clip(1-t/52.0, 0, 1)**1.7+2), rockc((118, 100, 80), .16))
    for k in range(12): an = k*2.4+.4; z0 = 112+k*5.4; T.append(limb(v, f(z0), (np.cos(an), np.sin(an)*.72, .52), rg.uniform(52, 92), 5, (104, 88, 70), rg))
    T.append(f(196))
    for i, p in enumerate(T):
        for j in range(3): leaf(v, n, p+rg.normal(0, 13, 3)*[1.3, .9, .5], rg.uniform(19, 30), [G1, G2, G3, (44, 118, 70)][(i+j) % 4], .52, .2, (255, 120, 90) if j == 0 else None, .985)
        vines(v, rg, p, 4, (66, 128, 60), (30, 84))
    return v
def banana():
    v = Vox(120, 100, 104, 0); rg = np.random.default_rng(4)
    for x, y, h in ((-8, 0, 40), (12, 6, 30), (0, -8, 48)):
        v.put((np.hypot(v.X-x, v.Y-y) < 4.4-v.Z*.03) & (v.Z < h), lambda X, Y, Z: np.array([146., 150, 84])[None]*(.7+.3*(np.mod(Z+X, 9) > 2))[:, None])
        for i in range(6):
            a = i*1.047+x; L = rg.uniform(34, 46); up = rg.uniform(.8, 1.4); pr = np.array([x, y, h], float)
            for j in range(1, 24):
                t = j/23.0; q = np.array([x+np.cos(a)*L*t, y+np.sin(a)*L*t*.9, h+L*(up*t-1.35*t*t)]); w = 8.5*np.sin(np.pi*min(1, t*.86+.1))**.6
                for s in (-1, 1): e = q+[-np.sin(a)*s*w, np.cos(a)*s*w, -w*.25]; v.line(q, e, A3(88, 160, 62)*(1.12 if s > 0 else .82)*(.9 if j % 5 == 0 else 1), .85)
                v.line(pr, q, (170, 194, 96), .8); pr = q
    v.line((4, 8, 40), (12, 16, 26), (120, 130, 60), 1.2); [v.put(((v.X-12-(i % 3)*3+3)/2.0)**2+((v.Y-16)/2.0)**2+((v.Z-26+(i//3)*4)/4.0)**2 < 1, (232, 196, 70)) for i in range(9)]; return v
def heliconia():
    v = Vox(76, 60, 74, 0); rg = np.random.default_rng(2)
    for i in range(9):
        a = i*2.4; L = rg.uniform(18, 28); pr = np.zeros(3)
        for j in range(1, 13):
            t = j/12.0; q = np.array([np.cos(a)*L*t*.8, np.sin(a)*L*t*.7, L*(1.6*t-.9*t*t)]); w = 5*np.sin(np.pi*min(1, t*.9+.08))
            for s in (-1, 1): v.line(q, q+[-np.sin(a)*s*w, np.cos(a)*s*w, 0], A3(58, 138, 62)*(1.1 if s > 0 else .8), .8)
            pr = q
    for x, y, h, sg in ((-8, 6, 54, 1), (9, 2, 62, -1), (2, 10, 44, 1)):
        v.line((x*.3, y*.4, 0), (x, y, h), (98, 150, 70), 1.1)
        for i in range(6): z = h-22+i*4.4; s = sg if i % 2 else -sg; v.line((x, y, z), (x+s*8, y+3, z+5), (226, 60, 48), 1.9); v.line((x+s*7, y+3, z+4), (x+s*9, y+4, z+7), (255, 206, 70), 1.0, True)
    return v
def strangler():
    v = Vox(170, 90, 176, 0); n = noise3(v, 12, 7); rg = np.random.default_rng(8); st = stone((142, 138, 112), 13, 8)
    for x, h in ((-52, 92), (52, 70)): v.put((np.abs(v.X-x) < 13) & (np.abs(v.Y) < 13) & (v.Z < h+(n-.5)*24), st); v.put((np.abs(v.X-x) < 16) & (np.abs(v.Y) < 16) & (v.Z < 9), stone((158, 152, 124), 13, 8))
    v.put((np.abs(v.X) < 66) & (np.abs(v.Y) < 13) & (v.Z > 78-(v.X-6)*.12) & (v.Z < 96-(v.X-6)*.12) & (v.X < 34+n*20), stone((156, 150, 122), 16, 8)); v.put((np.abs(v.X+8) < 12) & (np.abs(v.Y-12) < 3) & (np.abs(v.Z-88) < 9), (120, 116, 94)); v.put((np.hypot(np.abs(v.X+8)-5, v.Z-90) < 2) & (np.abs(v.Y-15) < 2), (150, 255, 120), True)
    for k in range(9):
        p = np.array([-44+rg.uniform(-10, 14), rg.uniform(-4, 8), 100.]); d = np.array([rg.uniform(-.3, .5), rg.uniform(.1, .4), -1.0])
        for i in range(24): q = p+d*5; q[1] = max(q[1], 12) if q[2] < 90 else q[1]; v.line(p, q, (116, 98, 74), 2.6-i*.05); d += rg.normal(0, .15, 3)*[1, .3, .1]; p = q; 
    for i, c in enumerate([(-44, 0, 124), (-66, 4, 112), (-20, 2, 118), (-46, 8, 140), (6, 0, 108)]): limb(v, (-44, 0, 96), np.array(c)-[-44, 0, 90], 34, 4, (110, 92, 70), rg); leaf(v, n, c, 25, [G1, G2, G3][i % 3], .6); vines(v, rg, c, 3, (70, 130, 62), (16, 44))
    iv = v.m & (n > .60) & (h3(v.X/2, v.Y/2, v.Z/3) > .4); v.c[iv] = (A3(58, 116, 56)*(.6+.6*h3(v.X, v.Y, v.Z)[iv])[:, None]).astype(np.uint8); return v
def jaguar():
    v = Vox(140, 110, 120, 0); n = noise3(v, 9, 3); X, Y, Z = v.X, v.Y, v.Z; st = rockc((150, 144, 112), .16)
    v.put((np.abs(X) < 50) & (np.abs(Y) < 36) & (Z < 12), stone((132, 128, 102), 14, 6)); v.put((X/42.0)**2+((Y+2)/32.0)**2+((Z-52)/40.0)**2 < 1+.06*(n-.5), st); v.put((X/24.0)**2+((Y-26)/18.0)**2+((Z-38)/15.0)**2 < 1, st); v.put((X/7.0)**2+((Y-43)/5.0)**2+((Z-46)/5.0)**2 < 1, (72, 66, 56))
    for s in (-1, 1):
        v.put((np.hypot(X-s*32, Z-88) < 13) & (np.abs(Y+4) < 6), st); v.put((np.hypot(X-s*32, Z-88) < 7) & (Y > -1) & (Y < 3), (86, 74, 58)); v.put(((X-s*18)/9.0)**2+((Z-60)/6.0)**2+((Y-25)/6.0)**2 < 1, (40, 36, 30)); v.put(((X-s*18)/4.0)**2+((Z-60)/4.5)**2+((Y-30)/3.0)**2 < 1, (255, 214, 90), True)
        v.line((s*9, 42, 30), (s*9, 43, 17), (232, 226, 200), 2.4); v.put((np.abs(X-s*18) < 11) & (np.abs(Z-69) < 2.6) & (Y > 18) & (Y < 32), st)
    v.cut((np.abs(X) < 15) & (np.abs(Z-27) < 3.4) & (Y > 30)); sp = v.m & ~v.e & (h3(np.floor(X/8), np.floor(Y/8), np.floor(Z/8)) > .72) & (np.hypot(np.mod(X, 8)-4, np.mod(Z, 8)-4) < 3) & (Z > 34); v.c[sp] = (v.c[sp]*.62).astype(np.uint8); v.put((np.abs(X) < 5) & (Z > 78) & (Z < 92) & (Y > 8) & (Y < 20), (96, 190, 120), True); return v
# ================================ MYCELIA, the breathing caps
def shroomr(): v = Vox(130, 110, 124, 0); n = 0; cap_(v, n, 0, 0, 66, 46, (190, 52, 58), spot=(244, 226, 204), tall=.70); cap_(v, n, 34, 26, 26, 17, (204, 70, 60), spot=(244, 226, 204)); cap_(v, n, -36, 22, 18, 12, (182, 48, 60), spot=(244, 226, 204)); return v
def shroomt():
    v = Vox(130, 100, 176, 0)
    for x, y, h, r, l in ((0, -4, 128, 34, .05), (-30, 8, 84, 22, -.04), (28, 12, 62, 18, .04), (8, 24, 34, 11, 0)): cap_(v, 0, x, y, h, r, (52, 78, 176), (150, 160, 196), (130, 230, 255), True, .95, (120, 235, 255), .70, lean=l)
    return v
def shroomp():
    v = Vox(120, 90, 90, 0)
    for x, y, h, r in ((-18, -6, 44, 28), (22, 2, 32, 22), (0, 18, 18, 14), (-40, 16, 12, 9), (44, 18, 10, 7)): cap_(v, 0, x, y, h, r, (150, 70, 176), (206, 186, 214), (255, 170, 240), True, .42, (255, 150, 230), .76)
    return v
def puffball():
    v = Vox(80, 64, 50, 0)
    for x, y, r in ((-12, 0, 19), (14, 6, 14), (0, 18, 8), (28, 18, 6)): v.put(((v.X-x)/r)**2+((v.Y-y)/r)**2+((v.Z-r*.72)/(r*.86))**2 < 1, lambda X, Y, Z, x=x, r=r: np.array([222., 208, 178])[None]*(.66+.3*h3(X/3, Y/3, Z/3)+.1*(Z/r > 1))[:, None]); v.put(((v.X-x)/(r*.22))**2+((v.Y-y)/(r*.22))**2+((v.Z-r*1.55)/(r*.14))**2 < 1, (255, 236, 130), True)
    return v
def sporetower():
    v = Vox(110, 90, 210, 0); n = noise3(v, 11, 4); r = 20-7*np.sin(v.Z/30.0)-v.Z*.05; cx = 7*np.sin(v.Z/38.0); q = np.hypot(v.X-cx, v.Y); v.put((q < r+16*np.exp(-v.Z/12.0)) & (v.Z < 158), rockc((120, 92, 112), .0)); a = np.arctan2(v.Y, v.X-cx)
    g = v.m & (np.abs(n-.5) < .025) & (v.Y > -4); v.c[g] = (120, 255, 200); v.e[g] = True
    for i, (z, an, s) in enumerate(((36, .5, 15), (58, 2.3, 18), (82, .9, 20), (104, 2.0, 16), (126, 1.2, 14))): x = 7*np.sin(z/38.0)+np.cos(an)*16; y = np.sin(an)*14; w = np.hypot(v.X-x, v.Y-y)/s; v.put((w < 1) & (np.abs(v.Z-z-3+w*4) < 3), lambda X, Y, Z: np.array([210., 120, 70])[None]*(.7+.35*h3(X/3, Y/3, 1))[:, None]); v.put((w < 1) & (w > .86) & (np.abs(v.Z-z) < 1.4), (255, 220, 120), True)
    cap_(v, 0, 7*np.sin(158/38.0), 0, 156, 38, (92, 160, 140), spot=(170, 255, 214), glow=True, tall=.9, rim=(150, 255, 210)); return v
# ================================ AMETHRA, the crystal reach
V1, V2, V3 = (150, 84, 226), (226, 100, 206), (98, 120, 240)
def crysbig(): v = Vox(150, 96, 170, 0); shards(v, [(0, 0, 150, .05, 15), (-26, 4, 104, -.26, 11), (28, 6, 112, .25, 11), (-46, 12, 58, -.45, 7), (46, 12, 62, .42, 7), (10, 20, 50, .10, 8), (-10, 20, 36, -.15, 6)], [V1, V2, V3], bw=62); return v
def cryspink(): v = Vox(90, 60, 84, 0); shards(v, [(0, 0, 66, .08, 9), (-16, 4, 46, -.32, 7), (18, 4, 40, .35, 6), (-26, 10, 24, -.5, 4), (6, 12, 26, .1, 5)], [V2, (255, 160, 214), V1]); return v
def crystree():
    v = Vox(170, 120, 170, 0); rg = np.random.default_rng(6); f = trunk(v, 88, 7, 14, (92, 84, 116), bend=4); 
    for k in range(10):
        an = k*2.4; z0 = 50+k*4.6; p = limb(v, f(z0), (np.cos(an), np.sin(an)*.7, .6), rg.uniform(30, 56), 3.4, (104, 94, 132), rg)
        for j in range(6): c = np.array([V1, V2, V3, (196, 170, 255)][(k+j) % 4], float); d = rg.normal(0, 1, 3); d /= np.linalg.norm(d); q = p+rg.normal(0, 7, 3); L = rg.uniform(9, 18); [v.line(q+d*t*L, q+d*(t+.12)*L, np.clip(c*(.7+.5*t), 0, 255), 3.4*(1-abs(t-.35)*1.3), True) for t in np.linspace(0, .88, 8)]
    return v
def geode():
    v = Vox(150, 90, 104, 0); n = noise3(v, 10, 3); q = (v.X/62.0)**2+((v.Y+2)/34.0)**2+((v.Z-36)/50.0)**2; v.put(q < 1+.2*(n-.5), rockc((94, 88, 108))); inn = (v.X/46.0)**2+((v.Z-38)/36.0)**2 < 1; v.cut(inn & (v.Y > 2)); v.put(inn & (v.Y > -3) & (v.Y <= 3), (60, 34, 92)); rg = np.random.default_rng(3)
    for i in range(46): a = rg.uniform(0, 6.28); R = rg.uniform(.55, .98); x, z = 46*R*np.cos(a), 38+36*R*np.sin(a); L = rg.uniform(8, 20)*(1.2-R*.3); d = np.array([-np.cos(a)*.6, .8, -np.sin(a)*.6]); [v.line(np.array([x, 1, z])+d*t*L, np.array([x, 1, z])+d*(t+.2)*L, np.clip(np.array([V1, V2, (210, 180, 255)][i % 3], float)*(.6+.6*t), 0, 255), 2.6*(1-t), True) for t in np.linspace(0, .8, 5)]
    v.put((np.abs(v.X/46.0)**2+((v.Z-38)/36.0)**2 >= 1) & (v.X/50.0)**2+0*v.Z < 0, V1) if False else None; return v
# ================================ SAVARRA, the golden plains
def acacia():
    v = Vox(230, 150, 150, 0); n = noise3(v, 11, 9); rg = np.random.default_rng(5); f = trunk(v, 62, 7, 8, (112, 80, 56), bend=6)
    for k in range(9):
        an = k*2.4+.2; p = limb(v, f(46+k*1.8), (np.cos(an), np.sin(an)*.72, .85), rg.uniform(44, 84), 3.6, (118, 86, 60), rg, up=-.02); leaf(v, n, p+[0, 0, 5], rg.uniform(26, 38), [(142, 148, 58), (118, 134, 52), (164, 158, 66)][k % 3], .24, .16)
    leaf(v, n, f(62)+[0, 0, 52], 46, (150, 152, 60), .22, .14); return v
def baobab():
    v = Vox(190, 140, 210, 0); n = noise3(v, 12, 5); rg = np.random.default_rng(9); r = 30-7*np.sin(np.clip(v.Z/110.0, 0, 1)*np.pi*.9)*-.4-v.Z*.10+12*np.exp(-v.Z/10.0); a = np.arctan2(v.Y, v.X); v.put((np.hypot(v.X, v.Y*1.12) < r*(1+.07*np.sin(a*7+v.Z/20.0))) & (v.Z < 128), rockc((158, 122, 94)))
    v.put((np.abs(v.X+2) < 8) & (v.Y > 14) & (np.hypot(v.X, v.Y*1.12) < 36) & (v.Z < 30-(v.X+2)**2/6.0), (52, 34, 28)); v.put(((v.X+2)**2+(v.Z-16)**2 < 14) & (v.Y > 25) & (v.Y < 38) & v.m, (255, 190, 90), True)
    for k in range(13):
        an = k*2.4; p = limb(v, (np.cos(an)*16, np.sin(an)*12, 116+(k % 4)*4), (np.cos(an), np.sin(an)*.75, .75), rg.uniform(32, 62), 6, (150, 116, 90), rg); 
        for j in range(2): leaf(v, n, p+rg.normal(0, 8, 3), rg.uniform(11, 17), [(120, 146, 60), (148, 158, 72)][j], .6, .22)
    return v
def termite(): v = Vox(70, 56, 96, 0); n = noise3(v, 8, 3); v.put((np.hypot(v.X+3*np.sin(v.Z/9.0), v.Y) < (17-v.Z*.19)*(1+.5*(n-.5))) & (v.Z < 80), rockc((176, 112, 68))); v.put((np.hypot(v.X-16, v.Y-6) < (10-v.Z*.22)*(1+.5*(n-.5))) & (v.Z < 40), rockc((184, 120, 74))); v.put((np.hypot(v.X+18, v.Y-8) < (8-v.Z*.26)*(1+.5*(n-.5))) & (v.Z < 26), rockc((168, 104, 62))); return v
# ================================ ELYSMERE, the sea of flowers
def pinktree():
    v = Vox(190, 140, 176, 0); n = noise3(v, 12, 6); rg = np.random.default_rng(14); f = trunk(v, 84, 8, 13, (112, 78, 70), bend=5)
    for k in range(9):
        an = k*2.4; p = limb(v, f(54+k*4), (np.cos(an), np.sin(an)*.7, .7), rg.uniform(32, 58), 3.8, (118, 84, 74), rg)
        for j in range(3): leaf(v, n, p+rg.normal(0, 10, 3)*[1.2, .9, .6], rg.uniform(17, 25), [(236, 140, 178), (250, 178, 200), (214, 108, 158), (255, 208, 214)][(k+j) % 4], .66, .16, (255, 240, 200), .992)
    return v
def tulips():
    v = Vox(90, 60, 44, 0); rg = np.random.default_rng(3); C = [(226, 60, 66), (250, 190, 60), (240, 120, 170), (236, 232, 226), (150, 80, 190)]
    for i in range(26):
        x, y = rg.uniform(-36, 36), rg.uniform(-18, 18); h = rg.uniform(14, 24); c = np.array(C[int((x+36)//15) % 5], float); v.line((x, y, 0), (x, y, h), (78, 150, 74), .7); 
        for s in (-1, 1): v.line((x, y, 0), (x+s*4, y+1, h*.6), (92, 164, 84), .9)
        q = np.hypot(v.X-x, v.Y-y); z = v.Z-h; v.put((q < 3.1*np.sqrt(np.clip(1-((z-3)/5.0)**2, 0, 1))+.3) & (z >= -1) & (z < 7-(np.cos(np.arctan2(v.Y-y, v.X-x)*3) < 0)*2.5), lambda X, Y, Z, c=c, h=h: np.clip(c[None]*(.72+.06*(Z-h))[:, None], 0, 255))
    return v
def dahlia(): return blossom((226, 70, 120), (255, 226, 120))
def dahlib(): return blossom((250, 176, 80), (255, 250, 180))
def flowerarch():
    v = Vox(150, 60, 130, 0); n = noise3(v, 9, 2); q = np.hypot(v.X/52.0, (v.Z-50)/58.0); m = ((np.abs(q-1) < .13) & (v.Z >= 50)) | ((np.abs(np.abs(v.X)-52) < 7) & (v.Z < 52)); v.put(m & (np.abs(v.Y) < 9) & (n > .30), grain((66, 134, 70))); s = v.m & (h3(np.floor(v.X/4), np.floor(v.Y/4), np.floor(v.Z/4)) > .58); hh = h3(np.floor(v.X/4), np.floor(v.Y/4), np.floor(v.Z/4)+9)
    for i, c in enumerate([(240, 120, 170), (255, 214, 120), (250, 244, 240), (206, 90, 190)]): k = s & (np.floor(hh*4) == i); v.c[k] = c
    return v
# ================================ STORMHALT, where the thunder lives
VOLT = (150, 220, 255)
def rodspire():
    v = Vox(120, 90, 236, 0); n = noise3(v, 10, 8); w = 23-v.Z*.10; X = v.X+.06*v.Z; v.put((np.maximum(np.abs(X), np.abs(v.Y)*1.15) < w*(1+.18*(n-.5))) & (v.Z < 188+(n-.5)*20), rockc((78, 84, 102))); v.put((v.X/46.0)**2+(v.Y/32.0)**2+(v.Z/13.0)**2 < .9+.4*(n-.5), rockc((66, 72, 86), .1))
    g = v.m & (np.abs(noise3(v, 15, 11)-.5) < .016) & (v.Y > 0) & (v.Z > 14); v.c[g] = VOLT; v.e[g] = True
    for z in (60, 112, 158): v.put((np.maximum(np.abs(X), np.abs(v.Y)*1.15) < w+3) & (np.abs(v.Z-z) < 2.6), (150, 128, 84))
    v.line((-11, 0, 184), (-13, 0, 226), (176, 150, 96), 1.6); v.put((v.X+13)**2+v.Y**2+(v.Z-222)**2 < 26, VOLT, True); return v
def floatrock():
    v = Vox(130, 90, 130, 0); n = noise3(v, 10, 2); q = (v.X/46.0)**2+(v.Y/30.0)**2; z = v.Z-84; v.put((q < 1+.3*(n-.5)) & (z < 7+(n-.5)*12) & (z > -40*np.sqrt(np.clip(1-q, 0, 1))*(.6+.8*n)), rockc((92, 96, 112))); t = v.m & ~np.roll(v.m, -1, 2) & (v.Z > 84); v.c[t] = (86, 120, 92)
    g = v.m & (np.abs(noise3(v, 13, 5)-.5) < .02) & (v.Z < 84); v.c[g] = VOLT; v.e[g] = True
    for x, y, h, r in ((-16, 10, 34, 5), (12, 14, 26, 4), (30, 2, 40, 4)): v.put((((v.X-x)/r)**2+((v.Y-y)/r)**2+((v.Z-h)/(r*1.4))**2 < 1), rockc((92, 96, 112)))
    for i in range(5): v.line((-4+np.sin(i*2.1)*5, 4, 44-i*9), (-4+np.sin(i*2.1+2.1)*5, 4, 35-i*9), VOLT, .8, True)
    return v
def stormtree():
    v = Vox(170, 100, 140, 0); rg = np.random.default_rng(2); f = trunk(v, 60, 7, 10, (74, 72, 84), lean=.34); n = noise3(v, 9, 4)
    for k in range(10): p = limb(v, f(34+k*2.8), (1.0, rg.uniform(-.4, .4), rg.uniform(.05, .6)), rg.uniform(30, 66), 3.2, (80, 78, 92), rg, up=-.015); leaf(v, n, p, rg.uniform(10, 16), [(64, 92, 92), (78, 104, 98)][k % 2], .4, .34)
    return v
# ================================ SALMIRE, the mirror of heaven
def saltspire():
    v = Vox(100, 70, 120, 0); n = noise3(v, 7, 3)
    for x, y, h, r in ((0, 0, 100, 15), (-24, 6, 58, 11), (24, 8, 66, 10), (4, 20, 34, 9), (-40, 14, 24, 7)): v.put((np.maximum(np.abs(v.X-x), np.abs(v.Y-y)) < r*(1-.62*v.Z/h)*(1+.25*(n-.5))) & (v.Z < h), lambda X, Y, Z: np.array([238., 230, 234])[None]*(.70+.22*(np.mod(Z, 9) > 2)+.12*h3(X/3, Y/3, Z/3))[:, None])
    s = v.m & (h3(v.X/2, v.Y/2, v.Z/2) > .985); v.c[s] = (255, 214, 226); v.e[s] = True; return v
def saltcube(): v = Vox(80, 60, 50, 0); [v.put(box(v, x, x+s, y, y+s, 0, h), lambda X, Y, Z, c=c: np.array(c, float)[None]*(.78+.22*h3(X/4, Y/4, Z/4))[:, None]) for x, y, s, h, c in ((-22, -8, 18, 24, (244, 214, 222)), (-2, -10, 20, 34, (236, 232, 238)), (14, 4, 14, 16, (248, 202, 212)), (-14, 10, 12, 12, (238, 236, 242)), (-32, 8, 9, 8, (244, 220, 228)))]; return v
def mirrorarch():
    v = Vox(170, 60, 150, 0); q = np.hypot(v.X, v.Z-66); v.put(((np.abs(q-54) < 9) & (v.Z > 10) | (np.abs(v.X) < 66) & (v.Z < 12)) & (np.abs(v.Y) < 9), lambda X, Y, Z: np.array([232., 224, 230])[None]*(.68+.3*(np.mod(np.arctan2(Z-66, X)*9, 1) > .12)+.1*h3(X/3, Y/3, Z/3))[:, None]); v.put((q < 45) & (np.abs(v.Y) < 1.4) & (v.Z > 11), lambda X, Y, Z: np.stack([150+70*(Z/120), 200-10*(Z/120), 236-0*Z], -1)*(.8+.25*(h3(np.floor((X+Z)/14), 3) > .5))[:, None], True); return v
# ================================ HEATHERMOOR
def menhir(): v = Vox(60, 50, 122, 0); n = noise3(v, 9, 2); w = 15-3*np.cos(v.Z/30.0); v.put((np.abs(v.X-.05*v.Z) < w*(1+.2*(n-.5))) & (np.abs(v.Y) < 9) & (v.Z < 100-np.abs(v.X-4)*.7+(n-.5)*8), rockc((128, 126, 134), .10)); a = np.arctan2(v.Z-62, v.X-3); r = np.hypot(v.X-3, v.Z-62); g = v.m & (v.Y > 6) & (np.abs(np.mod(r-a*1.3, 5)-2) < .8) & (r < 11); v.c[g] = (214, 160, 255); v.e[g] = True; return v
def trilith():
    v = Vox(140, 70, 128, 0); n = noise3(v, 10, 5)
    for x in (-34, 34): v.put((np.abs(v.X-x) < 13*(1+.2*(n-.5))) & (np.abs(v.Y) < 12) & (v.Z < 88), rockc((132, 130, 138), .08))
    v.put((np.abs(v.X) < 56*(1+.05*(n-.5))) & (np.abs(v.Y) < 13) & (v.Z >= 87) & (v.Z < 106+(n-.5)*8), rockc((142, 140, 148), .12)); return v
def heather():
    v = Vox(70, 52, 34, 0); rg = np.random.default_rng(6); n = noise3(v, 7, 3); v.put((v.X/28.0)**2+(v.Y/19.0)**2+(v.Z/15.0)**2 < 1+.8*(n-.5), grain((70, 92, 66)))
    for i in range(90): a = rg.uniform(0, 6.28); r = np.sqrt(rg.random()); x, y = 25*r*np.cos(a), 17*r*np.sin(a); z = 14*np.sqrt(max(0, 1-r*r))+2; c = [(178, 96, 190), (206, 120, 206), (150, 78, 172), (226, 160, 220)][i % 4]; v.line((x, y, z-3), (x+rg.normal(0, 1), y, z+rg.uniform(4, 9)), c, 1.0)
    return v
def windpine():
    v = Vox(150, 90, 130, 0); rg = np.random.default_rng(12); n = noise3(v, 9, 7); f = trunk(v, 88, 5.5, 8, (98, 74, 60), lean=.22, bend=4)
    for k in range(9): z = 38+k*7; p = limb(v, f(z), (1.0, rg.uniform(-.5, .5), .18), 46-k*3.6, 2.6, (98, 74, 60), rg, up=0); leaf(v, n, p-[8, 0, -3], 17-k*.8, [(48, 86, 74), (62, 100, 82)][k % 2], .34, .2)
    return v
# ================================ DRAKENGRAVE
BONE = (222, 212, 186)
def wskull(): v = dskull(); return tint(v, (228, 220, 198), (140, 255, 170), .8)
def wribs(): return tint(ribs(), (228, 220, 200), (0, 0, 0), .7)
def bonespike():
    v = Vox(90, 60, 110, 0)
    for x, y, h, b, r in ((0, 0, 92, .9, 7), (-22, 6, 58, -.7, 5.4), (24, 8, 50, .8, 5), (8, 18, 28, -.4, 4)):
        for t in np.linspace(0, 1, 46): p = (x+b*18*t*t, y, h*t); v.put((v.X-p[0])**2+(v.Y-p[1])**2+(v.Z-p[2])**2 < (r*(1-t*.85)+.6)**2, np.array(BONE)*(.78+.2*(int(t*46) % 5 > 0)))
    v.put((v.X/30.0)**2+(v.Y/18.0)**2+(v.Z/6.0)**2 < 1, rockc((150, 142, 130))); return v
def deadwhite():
    v = Vox(160, 110, 160, 0); rg = np.random.default_rng(17); f = trunk(v, 70, 7, 12, (196, 186, 172), bend=5)
    def br(p, d, L, w, k):
        q = limb(v, p, d, L, w, (204, 194, 180), rg, 7, .02, .15)
        if k: [br(q, np.array(d)+rg.normal(0, .6, 3)*[1, .7, .5]+[0, 0, .1], L*.62, w*.55, k-1) for _ in range(2)]
    for i in range(7): a = i*.9+.2; br(f(48+i*4), (np.cos(a), np.sin(a)*.6, .8), 34, 4, 2)
    return v
# ================================ REDMAW, the painted canyons
def strata(cs, sc=9.0):
    cs = np.array(cs, float)
    return lambda X, Y, Z: cs[(np.floor((Z+2.2*np.sin(X/13.0)+1.5*np.sin(Y/9.0))/sc).astype(int)) % len(cs)]*(.74+.2*h3(X/4, Y/4, Z/2)+.1*(np.mod(Z, 4.5) > 1))[:, None]
RED_ = [(196, 96, 58), (222, 136, 84), (170, 72, 50), (232, 170, 116), (184, 84, 56), (206, 112, 70)]
def hoodoo():
    v = Vox(120, 80, 190, 0); n = noise3(v, 11, 3)
    for x, y, h, r in ((-6, 0, 158, 21), (30, 6, 104, 15), (-36, 10, 78, 13)): w = r*(1-.30*v.Z/h+.20*np.sin(v.Z/8.5+x)); w = np.where(v.Z > h-22, r*1.05, w); v.put((np.hypot(v.X-x, (v.Y-y)*1.15) < w*(1+.3*(n-.5))) & (v.Z < h+(n-.5)*8), strata(RED_))
    v.put((v.X/52.0)**2+(v.Y/30.0)**2+(v.Z/12.0)**2 < 1+.4*(n-.5), strata(RED_, 5)); return v
def redarch():
    v = Vox(270, 90, 170, 0); n = noise3(v, 14, 6); q = np.hypot(v.X/86.0, (v.Z-10)/104.0); th = .24+.10*np.abs(v.X/110.0); v.put((np.abs(q-1.02) < th*(1+.5*(n-.5))) & (np.abs(v.Y) < 22*(1+.4*(n-.5))), strata(RED_, 10)); 
    for s in (-1, 1): v.put(((v.X-s*92)/36.0)**2+(v.Y/30.0)**2+(v.Z/40.0)**2 < 1+.4*(n-.5), strata(RED_, 8))
    return v
def saguaro():
    v = Vox(80, 50, 110, 0); c = lambda x: (lambda X, Y, Z: np.array([86., 134, 74])[None]*(.62+.42*(np.sin(np.arctan2(Y, X-x)*9) > -.1)+.06*h3(X, Y, Z))[:, None]); v.put((np.hypot(v.X, v.Y) < 7) & (v.Z < 86) | (v.X**2+v.Y**2+(v.Z-86)**2 < 49), c(0))
    for s, z, h in ((-1, 34, 66), (1, 46, 78)): v.put((np.hypot(v.Y, v.Z-z) < 4.6) & (v.X*s > 4) & (v.X*s < 21), c(0)); v.put((np.hypot(v.X-s*21, v.Y) < 5) & (v.Z >= z-4) & (v.Z < h) | ((v.X-s*21)**2+v.Y**2+(v.Z-h)**2 < 25), c(s*21)); v.put((v.X-s*21)**2+v.Y**2+(v.Z-h-5)**2 < 7, (240, 120, 150))
    v.put(v.X**2+v.Y**2+(v.Z-93)**2 < 9, (250, 214, 120)); return v
def agave():
    v = Vox(76, 60, 90, 0)
    for ring, (nn, L, up) in enumerate(((11, 26, .5), (8, 22, 1.1), (5, 17, 2.0))):
        for i in range(nn): a = i*2*np.pi/nn+ring*.4; d = np.array([np.cos(a), np.sin(a)*.9, up]); d /= np.linalg.norm(d); [v.line(d*L*t, d*L*(t+.1), A3(112, 150, 122)*(.8+.3*t), 3.0*(1-t)+.5) for t in np.linspace(0, .95, 12)]
    v.line((0, 0, 8), (0, 0, 74), (150, 160, 90), 1.4); [v.put((v.X-s*(9-i))**2+v.Y**2+(v.Z-44-i*6)**2 < 12-i, (240, 190, 80)) or v.line((0, 0, 42+i*6), (s*(9-i), 0, 44+i*6), (150, 160, 90), .8) for i in range(6) for s in (-1, 1)]; return v
# ================================ PALEWOOD, under the silver moon
def birch():
    v = Vox(150, 110, 200, 0); n = noise3(v, 11, 3); rg = np.random.default_rng(31); f = trunk(v, 170, 6.5, 7, (226, 226, 224), bend=3); m = v.m & (h3(np.floor(np.arctan2(v.Y, v.X)*3), np.floor(v.Z/4), 2) > .80); v.c[m] = (58, 56, 66)
    for k in range(16):
        an = k*2.4; z0 = 72+k*6.4; p = limb(v, f(z0), (np.cos(an), np.sin(an)*.7, .55), rg.uniform(22, 48)*(1.12-k*.035), 2.2, (206, 206, 208), rg)
        for j in range(2): leaf(v, n, p+rg.normal(0, 8, 3), rg.uniform(12, 19), [(150, 206, 208), (188, 222, 222), (116, 176, 192), (214, 232, 230)][(k+j) % 4], .66, .28, (220, 255, 255), .985)
    return v
def birchy(): v = birch(); g = v.m & (v.c[..., 2] > v.c[..., 0]+14); v.c[g] = np.clip(v.c[g][:, [2, 1, 0]]*np.array([1.0, .96, .9]), 0, 255).astype(np.uint8); return v
def moonbell():
    v = Vox(70, 50, 70, 0); rg = np.random.default_rng(5)
    for i in range(8): a = i*.8; v.line((0, 0, 0), (np.cos(a)*18, np.sin(a)*12, 12), (92, 142, 140), 1.6)
    for x, h, s in ((-9, 50, -1), (6, 58, 1), (14, 40, 1)):
        p = np.array([x*.2, 0, 0.]); q = np.array([x, 2, h*1.]); [v.line(p+(q-p)*t+[np.sin(t*2)*2, 0, 0], p+(q-p)*(t+.1)+[np.sin(t*2+.2)*2, 0, 0], (112, 160, 150), 1.0) for t in np.linspace(0, .9, 10)]
        for j in range(3): c = q+[s*(4+j*5), 0, -2-j*7]; v.line(q-[0, 0, j*3], c+[0, 0, 5], (112, 160, 150), .7); r = np.hypot(v.X-c[0], v.Y-c[1]); z = v.Z-c[2]; v.put((r < 1.5+(4-z)*.55) & (z > -2) & (z < 5), (206, 240, 255), True)
    return v
# ================================ STARFALL
def meteor():
    v = Vox(130, 90, 90, 0); n = noise3(v, 10, 4); q = ((v.X-4)/40.0)**2+((v.Y)/30.0)**2+((v.Z-28)/32.0)**2; v.put(q < 1+.7*(n-.5), rockc((66, 62, 84))); v.put((np.abs(np.hypot(v.X/54.0, v.Y/36.0)-.9) < .16*(1+n)) & (v.Z < 10+n*8), rockc((60, 56, 78))); k = np.abs(noise3(v, 13, 9)-.5); g = v.m & (k < .03) & (v.Z > 3); v.c[g] = (150, 214, 255); v.e[g] = True; g = v.m & (k < .012) & (v.Z > 3); v.c[g] = (255, 250, 220); v.e[g] = True; return v
def starshard(): v = Vox(80, 56, 100, 0); shards(v, [(0, 0, 84, -.10, 8), (-16, 6, 48, -.35, 6), (18, 4, 54, .30, 6), (4, 14, 30, .1, 5)], [(96, 150, 255), (210, 220, 255), (255, 226, 150)], base=(52, 48, 72)); return v
def startree():
    v = Vox(170, 130, 186, 0); n = noise3(v, 12, 5); rg = np.random.default_rng(44); f = trunk(v, 100, 7, 15, (52, 48, 78), bend=8); g = v.m & (np.abs(noise3(v, 12, 9)-.5) < .02); v.c[g] = (140, 190, 255); v.e[g] = True
    for k in range(10):
        an = k*2.4; p = limb(v, f(64+k*4), (np.cos(an), np.sin(an)*.7, .7), rg.uniform(30, 56), 3.6, (58, 54, 86), rg)
        for j in range(2): leaf(v, n, p+rg.normal(0, 10, 3), rg.uniform(15, 23), [(46, 52, 118), (64, 58, 142), (36, 70, 130)][(k+j) % 3], .66, .24, [(255, 244, 190), (170, 214, 255)][j], .95)
    return v
# ================================ MANGLORE, the tide wood
def mangrove():
    v = Vox(170, 130, 150, 0); n = noise3(v, 12, 8); rg = np.random.default_rng(19); v.put((np.hypot(v.X-4*np.sin(v.Z/20.0), v.Y) < 7) & (v.Z > 34) & (v.Z < 92), rockc((104, 80, 66), .1))
    for k in range(13):
        a = k*2.4; R = rg.uniform(22, 46); p = np.array([0, 0, rg.uniform(36, 58)])
        for t in np.linspace(.08, 1, 13): q = np.array([np.cos(a)*R*t, np.sin(a)*R*.7*t, p[2]*(1-t**2.2)]) if t < 1 else np.array([np.cos(a)*R, np.sin(a)*R*.7, 0]); v.line(p if t == .08 else pr, q, A3(116, 90, 74)*(.9+.2*(k % 2)), 2.3-t*.7); pr = q
    for k in range(9):
        an = k*2.4; p = limb(v, (0, 0, 72+k*2.4), (np.cos(an), np.sin(an)*.7, .55), rg.uniform(28, 52), 3.4, (104, 80, 66), rg)
        for j in range(2): leaf(v, n, p+rg.normal(0, 9, 3), rg.uniform(16, 24), [(58, 120, 84), (78, 138, 88), (44, 100, 80)][(k+j) % 3], .52, .2)
        vines(v, rg, p, 2, (92, 128, 80), (18, 46))
    return v
def lotus(): v = blossom((250, 196, 214), (255, 236, 150)); return v
def stilthut():
    v = Vox(120, 90, 130, 0); w = (112, 84, 60)
    for x in (-34, 34):
        for y in (-20, 22): v.line((x, y, 0), (x, y, 70), np.array(w)*.9, 2)
    v.put(box(v, -42, 43, -28, 30, 32, 36), boards(w, 5)); v.put(box(v, -34, 35, -22, 22, 36, 70), boards((150, 124, 84), 3)); v.put((np.abs(v.X) < 46-(v.Z-68)*.9) & (np.abs(v.Y) < 32-(v.Z-68)*.55) & (v.Z >= 66) & (v.Z < 112), lambda X, Y, Z: np.array([164., 140, 88])[None]*(.62+.3*h3(X/2, Y/2, np.floor(Z/6))+.14*(np.mod(Z, 6) > 1))[:, None])
    v.put(box(v, -8, 9, 20, 24, 36, 60), (44, 32, 28)); v.put(box(v, 16, 27, 20, 24, 46, 57), (255, 190, 90), True); [v.line((-6, 30+(36-z)*.5, z), (8, 30+(36-z)*.5, z), w, 1) for z in range(2, 36, 5)]; [v.line((s*7+1, 30, 36), (s*7+1, 48, 0), w, 1.2) for s in (-1, 1)]; lamp(v, -28, 26, 52, 3); return v

def kapokb():
    v = Vox(230, 160, 200, 0); n = noise3(v, 13, 12); rg = np.random.default_rng(77); f = trunk(v, 112, 11, 26, (100, 78, 60), bend=9, ribs_=5, moss=.22); T = []
    for k in range(11): an = k*2.4+.9; z0 = 62+k*4.4; T.append(limb(v, f(z0), (np.cos(an), np.sin(an)*.72, .42), rg.uniform(46, 82), 5, (96, 76, 58), rg))
    T.append(f(130))
    for i, p in enumerate(T):
        for j in range(3): leaf(v, n, p+rg.normal(0, 12, 3)*[1.3, .9, .5], rg.uniform(17, 27), [(38, 110, 72), (62, 136, 66), (30, 92, 62), (206, 96, 64)][3 if (i*3+j) % 11 == 0 else (i+j) % 3], .5, .2)
        vines(v, rg, p, 3, (60, 118, 62), (20, 60))
    return v
def jfalls():
    v = Vox(200, 110, 170, 0); n = noise3(v, 13, 5); n2 = noise3(v, 7, 8); X, Y, Z = v.X, v.Y, v.Z
    v.put(((X/88.0)**2+((Y+14)/36.0)**2+(Z/(138+16*np.sin(X/17.0)))**2 < 1+.6*(n-.5)+.2*(n2-.5)), rockc((112, 104, 86), .30)); v.cut((np.abs(X) < 21+n*10) & (Y > -4) & (Z > 8)); v.cut((np.abs(X) < 15) & (Z > 116) & (Y > -30))
    fl = (np.abs(X) < 15+2*np.sin(Z/9.0)) & (np.abs(Y+4-np.clip(118-Z, 0, 40)*.10) < 2.6) & (Z > 4) & (Z < 118); v.put(fl, lambda X, Y, Z: np.array([120., 196, 206])[None]*(.72+.5*(h3(np.floor(X/2), 1) > .55)+.12*h3(X, np.floor(Z/9)))[:, None].clip(0, 1.25)); v.put((np.abs(X) < 14) & (Y > -30) & (Y < 0) & (np.abs(Z-117) < 2), (110, 186, 200))
    pool = (X/62.0)**2+((Y-24)/26.0)**2 < 1+.3*(n-.5); v.put(pool & (Z < 4), lambda X, Y, Z: np.array([64., 150, 158])[None]*(.8+.3*h3(X/5, Y/3))[:, None]); v.put(pool & ~((X/52.0)**2+((Y-24)/20.0)**2 < 1+.3*(n-.5)) & (Z < 9*n2+3), rockc((116, 110, 92), .3)); v.put((np.hypot(X/22.0, (Y-6)/8.0) < 1) & (Z < 5+6*n2), (224, 240, 240))
    rg = np.random.default_rng(3)
    for x, z in ((-52, 104), (50, 96), (-72, 62), (70, 58), (-34, 124), (36, 120)): leaf(v, n2, (x, 0, z), 17, [G1, G2, G3][x % 3], .5); vines(v, rg, (x, 6, z), 4, (70, 132, 62), (20, 56))
    return v
def ambertree():
    v = Vox(200, 130, 220, 0); n = noise3(v, 11, 4); rg = np.random.default_rng(23); f = trunk(v, 150, 13, 22, (122, 84, 58), bend=6, ribs_=6); k_ = np.abs(noise3(v, 13, 9)-.5); g = v.m & (k_ < .034) & (v.Y > -6); v.c[g] = (255, 176, 60); v.e[g] = True
    for k in range(9):
        an = k*2.4; p = limb(v, f(76+k*8), (np.cos(an), np.sin(an)*.7, .6), rg.uniform(34, 66), 5, (128, 90, 62), rg)
        for j in range(2): leaf(v, n, p+rg.normal(0, 9, 3), rg.uniform(14, 21), [(206, 116, 44), (228, 158, 58), (172, 76, 40)][(k+j) % 3], .55, .3, (255, 214, 110), .975)
        q = p-[0, -6, 6]; v.put(((v.X-q[0])/3.4)**2+((v.Y-q[1])/3.4)**2+((v.Z-q[2]+4)/7.0)**2 < 1, (255, 190, 76), True)
    return v
def amberblob():
    v = Vox(100, 70, 90, 0); n = noise3(v, 10, 6); q = (v.X/32.0)**2+(v.Y/22.0)**2+((v.Z-34)/36.0)**2; v.put(q < 1+.35*(n-.5), lambda X, Y, Z: np.clip(np.array([244., 156, 46])[None]*(.62+.55*np.clip(-X/40.0+Z/70.0, 0, 1)+.12*h3(X/3, Y/3, Z/3))[:, None], 0, 255), True)
    f_ = 22*np.sqrt(np.clip(1-(v.X/32.0)**2-((v.Z-34)/36.0)**2, 0, 1)); a = (v.Y > f_-5); 
    for x, z, r in ((0, 40, 5), (0, 31, 4), (0, 23, 6)): v.put((np.hypot(v.X-x, v.Z-z) < r) & a & v.m, (74, 34, 22))
    for s in (-1, 1): [v.put((np.abs(v.Z-z-(np.abs(v.X)-4)*k) < 1) & (v.X*s > 3) & (v.X*s < 15) & a & v.m, (74, 34, 22)) for z, k in ((40, .6), (32, .1), (26, -.5))]
    v.put((v.X/40.0)**2+(v.Y/28.0)**2+(v.Z/10.0)**2 < 1, rockc((110, 78, 54))); return v
def amberstump(): v = Vox(90, 70, 76, 0); n = noise3(v, 8, 6); a = np.arctan2(v.Y, v.X); q = np.hypot(v.X, v.Y); v.put((q < 20*(1+.1*np.sin(a*7))+12*np.exp(-v.Z/8.0)) & (v.Z < 34+(n-.5)*26), rockc((126, 88, 62))); t = v.m & ~np.roll(v.m, -1, 2) & (v.Z > 18); v.c[t] = (214, 150, 84); t &= np.mod(q, 5) < 1.6; v.c[t] = (255, 186, 80); v.e[t] = True; return v
def terrace():
    v = Vox(200, 130, 96, 0); C = [(228, 222, 206), (232, 190, 122), (206, 132, 78), (226, 214, 190)]; W_ = [(70, 190, 214), (96, 208, 196), (150, 210, 140), (232, 206, 96)]
    for i, (x, y, r, h) in enumerate(((0, -18, 24, 68), (-26, -4, 28, 50), (28, 2, 28, 38), (-8, 16, 34, 26), (-48, 20, 26, 14), (44, 24, 30, 12), (0, 34, 30, 7))):
        a = np.arctan2(v.Y-y, v.X-x); q = np.hypot(v.X-x, (v.Y-y)*1.3)/(1+.10*np.sin(a*4+i*2)+.05*np.sin(a*9)); c = np.array(C[i % 4], float); v.put((q < r+(1-v.Z/max(h, 1))*3) & (v.Z < h), lambda X, Y, Z, c=c: c[None]*(.70+.2*(np.mod(Z, 7) > 2)+.12*h3(X/2, Y/2, Z/4))[:, None]); v.put((q < r-3.5) & (np.abs(v.Z-h+.5) < 1.6), np.array(W_[i % 4]), i < 3)
    return v
def geyser():
    v = Vox(110, 80, 60, 0); n = noise3(v, 8, 5); q = np.hypot(v.X, v.Y*1.2); v.put((q < (34-v.Z*.72)*(1+.3*(n-.5))) & (v.Z < 34), lambda X, Y, Z: np.array([(232, 214, 180), (222, 158, 92), (200, 116, 68)], float)[np.clip(((np.hypot(X, Y*1.2)-8)/9).astype(int), 0, 2)]*(.74+.3*h3(X/3, Y/3, Z/3))[:, None]); v.cut((q < 6) & (v.Z > 22)); v.put((q < 6) & (np.abs(v.Z-24) < 2), (120, 226, 240), True); return v
def rock_(col, moss=0.0, sd=3, st=None):
    def f():
        v = Vox(76, 56, 44, 0); n = noise3(v, 9, sd); m = 0
        for x, y, r, h in ((-6, 0, 19, 24), (13, 4, 13, 16), (-20, 9, 8, 8)): v.put(((v.X-x)/r)**2+((v.Y-y)/(r*.8))**2+(v.Z/h)**2 < 1+.8*(n-.5), strata(st, 5) if st else rockc(col, moss))
        return v
    return f
def bush_(cols, berry=None, sd=4):
    def f():
        v = Vox(76, 56, 48, 0); n = noise3(v, 7, sd)
        for i, (x, y, z, r) in enumerate(((-9, 0, 13, 16), (11, 2, 11, 14), (1, 9, 9, 12), (0, -4, 20, 13))): leaf(v, n, (x, y, z), r, cols[i % len(cols)], .8, .12, None)
        if berry is not None: b = v.m & (h3(np.floor(v.X/2), np.floor(v.Y/2), np.floor(v.Z/2)) > .955); v.c[b] = berry
        return v
    return f
def fir():
    v = Vox(90, 80, 150, 0); n = noise3(v, 7, 6); a = np.arctan2(v.Y, v.X); q = np.hypot(v.X, v.Y); v.put((q < 5) & (v.Z < 26), rockc((98, 72, 52)))
    for i in range(6):
        z0 = 18+i*18; r = 32-i*4.6; z = v.Z-z0; w = r*(1-z/34.0)*(1+.14*np.sin(a*8+i)); v.put((z >= 0) & (z < 34) & (q < w+(n-.5)*5) & (h3(v.X/2, v.Y/2, v.Z/2) > .10), lambda X, Y, Z, z0=z0: np.array([66., 116, 82])[None]*(.50+.022*(34-(Z-z0))*.4+.55*h3(X/2, Y/2, Z/2)+.10)[:, None])
    return v
# ================================ gates and what wakes them
def g_(f, col, glow, mix=.88): return lambda: tint(f(), col, glow, mix)
GATES = dict(gxoch=g_(pyramid, (120, 138, 96), (255, 190, 80), .7), gmyce=g_(mausoleum, (120, 96, 128), (120, 255, 200)), gcrys=g_(temple, (124, 98, 170), (255, 170, 250)), gsava=g_(pyramid, (204, 164, 106), (255, 180, 80), .9), gbloom=g_(temple, (226, 214, 204), (255, 170, 200)), gstorm=g_(mausoleum, (92, 98, 122), (150, 220, 255)),
    gsalt=g_(temple, (232, 222, 230), (170, 230, 255)), gheath=g_(mausoleum, (134, 128, 146), (214, 160, 255)), gbone=g_(mausoleum, (214, 204, 180), (140, 255, 170)), gcany=g_(pyramid, (206, 112, 70), (255, 214, 110), .85), gpale=g_(temple, (196, 206, 216), (220, 255, 255)), gstar=g_(temple, (78, 74, 118), (255, 240, 170)), gamber=g_(mausoleum, (150, 106, 68), (255, 190, 80)), gprism=g_(temple, (214, 196, 170), (90, 220, 240)), gmang=g_(temple, (110, 122, 100), (140, 255, 190), .8))
SEALS = dict(sxoch=lambda: totem(2), smyce=lambda: brazier((128, 104, 132), (130, 255, 200)), scrys=g_(mono, (130, 104, 180), (255, 170, 250)), ssava=lambda: brazier((190, 148, 98), (255, 170, 60)), sbloom=g_(mono, (214, 200, 190), (255, 160, 200)), sstorm=g_(mono, (88, 94, 116), (160, 226, 255)), ssalt=g_(mono, (230, 220, 228), (150, 220, 255)),
    sheath=g_(mono, (134, 130, 144), (214, 160, 255)), sbone=lambda: brazier((206, 196, 172), (140, 255, 170)), scany=lambda: brazier((190, 100, 62), (255, 200, 90)), spale=g_(mono, (200, 210, 218), (220, 255, 255)), sstar=g_(mono, (76, 72, 112), (255, 240, 170)), samber=lambda: brazier((140, 98, 64), (255, 186, 70)), sprism=g_(mono, (212, 190, 160), (90, 220, 240)), smang=lambda: brazier((104, 114, 92), (150, 255, 180)))
FL = dict(rockg=rock_((122, 120, 118), .22), rockv=rock_((92, 88, 122), 0, 7), rockr=rock_(0, 0, 5, RED_), rockw=rock_((198, 188, 172), 0, 9), bushg=bush_([(58, 116, 58), (78, 138, 64), (46, 98, 56)]), bushy=bush_([(150, 142, 62), (128, 126, 54), (172, 156, 78)]), bushf=bush_([(70, 128, 66), (88, 148, 72)], (240, 130, 170)), fir=fir, kapokb=kapokb, jfalls=jfalls, ambertree=ambertree, amberblob=amberblob, amberstump=amberstump, terrace=terrace, geyser=geyser, kapok=kapok, banana=banana, heliconia=heliconia, strangler=strangler, jaguar=jaguar, shroomr=shroomr, shroomt=shroomt, shroomp=shroomp, puffball=puffball, sporetower=sporetower, crysbig=crysbig, cryspink=cryspink, crystree=crystree, geode=geode, acacia=acacia, baobab=baobab, termite=termite,
    pinktree=pinktree, tulips=tulips, dahlia=dahlia, dahlib=dahlib, flowerarch=flowerarch, rodspire=rodspire, floatrock=floatrock, stormtree=stormtree, saltspire=saltspire, saltcube=saltcube, mirrorarch=mirrorarch, menhir=menhir, trilith=trilith, heather=heather, windpine=windpine, wskull=wskull, wribs=wribs, bonespike=bonespike,
    deadwhite=deadwhite, hoodoo=hoodoo, redarch=redarch, saguaro=saguaro, agave=agave, birch=birch, birchy=birchy, moonbell=moonbell, meteor=meteor, starshard=starshard, startree=startree, mangrove=mangrove, lotus=lotus, stilthut=stilthut)
ALL = {**FL, **GATES, **SEALS}
def one(k):
    V = S.V
    if k in ('wskull', 'wribs'): V.KY, V.KZ = .7, .85; r = render(k, ALL[k](), th=.35); V.KY, V.KZ = .55, .95
    else: r = render(k, ALL[k]())
    print(k, r['w'], r['h'], flush=True); return k, r
if __name__ == '__main__':
    only = sys.argv[1:] or list(ALL)
    with ProcessPoolExecutor(2) as ex: R = list(ex.map(one, only))
    J = json.load(open(O+'props.json')); J.update(dict(R)); json.dump(J, open(O+'props.json', 'w'))
