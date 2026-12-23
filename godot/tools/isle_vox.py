#!/usr/bin/env python3
"""Landmarks of the six far isles, voxel models -> pixel art + glow layers (see sea_vox.py)."""
import numpy as np, json, sys, os
sys.path.insert(0, os.path.dirname(__file__))
import sea_vox as S
from sea_vox import *
O = 'assets/sea/'
ICE = (120, 214, 255); FIRE = (255, 128, 40); GOLD = (255, 214, 120); RED = (255, 60, 60); GREEN = (150, 255, 120)

def tint(v, col, glow, mix=0.85, gam=1.0, keep=None):
    """repaint a model in another stone and another light"""
    c = v.c.astype(np.float32); lum = c.mean(-1, keepdims=True)/105.0; n = np.clip(lum**gam*np.array(col, np.float32), 0, 255)
    e = v.e; q = c*(1-mix)+n*mix
    if e.any(): q[e] = np.clip(np.array(glow, np.float32)*(0.75+0.25*lum[e]/2.2), 0, 255)
    if keep is not None: q[keep] = c[keep]
    v.c = q.astype(np.uint8); return v
def spire(v, x, y, r, z0, h, col, glow=None):
    z = v.Z-z0; q = np.maximum(np.abs(v.X-x), np.abs(v.Y-y)); v.put((q <= r*(1-z/h)) & (z >= 0) & (z < h), col)

# ---- Hrimfell, the isle that froze in a night
def icegate():
    v = Vox(250, 110, 270, 0); w = temple(); a = tuple(slice(0, s) for s in w.sh); ox = v.o-w.o
    s = tuple(slice(ox[i], ox[i]+w.sh[i]) for i in range(3)); v.m[s] = w.m; v.c[s] = w.c; v.e[s] = w.e; tint(v, (150, 184, 214), ICE)
    ic = lambda X, Y, Z: np.array([176., 220, 246])[None]*(0.72+0.35*h3(X/3, Y/3, Z/9))[:, None]
    for x, r, h, z in ((-90, 13, 92, 146), (90, 12, 70, 116), (0, 10, 78, 158), (-44, 8, 52, 136), (44, 8, 46, 136)): spire(v, x, -12, r, z, h, ic)
    n = noise3(v, 7, 3)
    for x in range(-80, 82, 5):
        l = 8+16*h3(np.array([x]), np.array([2]))[0]; v.put((np.hypot(v.X-x, v.Y-15) < 2.4*(1-(114-v.Z)/l)) & (v.Z < 114) & (v.Z > 114-l), (206, 236, 255))
    up = v.m & ~np.roll(v.m, -1, 2) & ~v.e & (n > .35); v.c[up] = (232, 242, 252); return v
def icespike(): return tint(crystal(), (150, 205, 240), (150, 224, 255))
def iceking(): return tint(face(), (150, 182, 212), ICE, 0.9)
def iceship():
    v = wreck(); tint(v, (128, 160, 190), ICE, 0.6); up = v.m & ~np.roll(v.m, -1, 2) & (noise3(v, 9, 2) > .38); v.c[up] = (226, 238, 250)
    for x, y, h in ((-60, 34, 40), (-20, -36, 54), (50, 30, 34), (70, -28, 44), (-88, 6, 36)): spire(v, x, y, 9, 0, h, lambda X, Y, Z: np.array([170., 216, 244])[None]*(0.7+0.35*h3(X/3, Y/3, Z/8))[:, None])
    return v
def brazier(st=(110, 124, 142), fl=ICE):
    v = Vox(44, 44, 92, 0); v.put(box(v, -11, 12, -11, 12, 0, 7), stone(st, 7, 4)); v.put(cyl(v, 0, 0, 6-0, 7, 40), stone(np.array(st)*0.9, 6, 6)); r = np.hypot(v.X, v.Y)
    v.put((r < 7+(v.Z-40)*0.6) & (v.Z >= 40) & (v.Z < 54), np.array(st)*0.7); n = noise3(v, 6, 9)
    v.put((r < 12*(1-(v.Z-52)/34.0)+(n-.5)*7) & (v.Z >= 52) & (v.Z < 86), lambda X, Y, Z: np.where((np.hypot(X, Y) < 5)[:, None], [255, 255, 240], np.array(fl, float)), True)
    for s in (-1, 1): v.put((np.abs(v.X-s*9) < 2) & (np.abs(v.Y-9) < 2) & (v.Z < 24), np.array(st)*1.15)
    return v

# ---- Skarn, the Burning Crown
def forge():
    v = temple(); tint(v, (86, 74, 78), FIRE); n = noise3(v, 10, 8); g = v.m & (np.abs(n-.5) < .018) & (v.Y > 4) & (v.Z > 24); v.c[g] = (255, 120, 30); v.e[g] = True
    for s in (-1, 1): v.put((np.hypot(v.X-s*90, v.Y+10) < 15*(1-(v.Z-(150 if s < 0 else 122))/40.0)+(n-.5)*8) & (v.Z >= (146 if s < 0 else 114)) & (v.Z < 196), lambda X, Y, Z: np.where((h3(X/3, Y/3, Z/5) > .5)[:, None], [255, 190, 70], [255, 96, 24]), True)
    return v
def obsid(): v = crystal(); k = h3(v.X/2, v.Y/2, v.Z/4) > .80; tint(v, (70, 60, 74), (40, 34, 46)); v.e[:] = False; g = v.m & k & (v.Z > 4); v.c[g] = (255, 110, 30); v.e[g] = True; return v
def fireface(): return tint(face(), (92, 80, 82), FIRE, 0.92)
def columns():
    v = Vox(100, 60, 110, 0); rg = np.random.default_rng(5)
    for i in range(-4, 5):
        for j in range(-2, 3):
            x = i*10+(j % 2)*5; y = j*8; h = 92*np.exp(-(x/34.0)**2-(y/26.0)**2)+rg.uniform(0, 16); b = 0.75+rg.uniform(0, .4)
            v.put((np.maximum(np.abs(v.X-x), np.abs(v.X-x)*.5+np.abs(v.Y-y)*.9) < 5.4) & (v.Z < h), lambda X, Y, Z: np.array([72., 66, 74])[None]*(b*(0.8+0.25*(np.mod(Z, 12) > 1)+.1*h3(X, Y, Z/4)))[:, None])
            v.put((np.maximum(np.abs(v.X-x), np.abs(v.X-x)*.5+np.abs(v.Y-y)*.9) < 5) & (np.abs(v.Z-h) < 1.2), np.array([112., 104, 112])*b)
    return v
def dskull():
    v = Vox(210, 110, 120, 0); X, Y, Z = v.X, v.Y, v.Z; n = noise3(v, 8, 4); bone = lambda X, Y, Z: np.array([206., 194, 166])[None]*(0.70+0.2*h3(X/5, Y/5, Z/4)+0.16*h3(X, Y, Z))[:, None]
    v.put(((X+30)/42.0)**2+(Y/34.0)**2+((Z-40)/34.0)**2 < 1+.1*(n-.5), bone); v.put(((X-34)/58.0)**2+(Y/22.0)**2+((Z-32)/18.0)**2 < 1+.1*(n-.5), bone); v.put((X > -20) & (X < 88-np.abs(Y)*.6) & (np.abs(Y) < 20) & (Z > 1) & (Z < 9+X*.03), bone)
    v.cut((X > 0) & (X < 86) & (np.abs(Z-15) < 5.5+X*.02) ); 
    for x in range(4, 88, 9):
        for s in (-1, 1): v.put((np.hypot(X-x, Y-s*(18-x*.08)) < 3*(1-np.abs(Z-20)/11.0)+1) & (np.abs(Z-15) < 7), (232, 224, 200))
    e = ((X+12)/12.0)**2+((Z-46)/9.0)**2 < 1; v.cut(e & (np.abs(Y) > 17)); v.put(e & (np.abs(Y) > 13) & (np.abs(Y) < 18), (36, 22, 22)); v.put((((X+12)/5.0)**2+((Z-46)/4.0)**2 < 1) & (np.abs(np.abs(Y)-19) < 2), FIRE, True); v.cut((((X-78)/6.0)**2+((Z-40)/4.0)**2 < 1) & (np.abs(Y) > 5))
    for s in (-1, 1):
        for i in range(60): t = i/60.0; p = (-50-58*t, s*(20+20*np.sin(t*2)), 62+44*t-20*t*t); v.line(p, p, (150, 134, 110), 6*(1-t)+1.2)
    return v

# ---- Verdance, the Emerald Crown
def pyramid():
    v = Vox(270, 130, 190, 0); s = (150, 146, 112); n = noise3(v, 11, 4)
    for i in range(7): w = 122-i*14; v.put((np.abs(v.X) < w) & (v.Y > -58+i*3) & (v.Y < 58-i*7) & (v.Z >= i*17) & (v.Z < i*17+17), stone(np.array(s)*(0.86+.03*i), 15, 8)); v.put((np.abs(v.X) < w+2) & (v.Y > -58) & (v.Y < 60-i*7) & (np.abs(v.Z-i*17-15) < 2.4), np.array(s)*1.18)
    for i in range(119): y = 60-i*0.41; v.put((np.abs(v.X) < 17) & (v.Y < y) & (v.Y > y-5) & (v.Z <= i) & (v.Z > i-6), np.array(s)*(1.12 if i % 5 < 3 else .7))
    for sg in (-1, 1): v.put((np.abs(v.X-sg*20) < 3.4) & (np.abs(v.Y-(62-v.Z*.41)) < 5) & (v.Z < 119), np.array(s)*1.3)
    v.put(box(v, -34, 35, -40, 12, 119, 158), stone(np.array(s)*1.05, 13, 8)); v.put(box(v, -38, 39, -42, 15, 154, 161), np.array(s)*1.25); v.put(box(v, -11, 12, 8, 13.5, 119, 146), (22, 26, 22)); v.put((np.abs(np.abs(v.X)-13) < 1.4) & (v.Y > 9) & (v.Y < 14) & (v.Z > 120) & (v.Z < 148), GREEN, True); v.put((np.hypot(v.X, v.Z-151) < 5) & (v.Y > 9) & (v.Y < 16), (255, 226, 110), True)
    # the door at the foot of the stair
    v.put((np.abs(v.X) < 13) & (v.Z < 32-np.abs(v.X)**2/22.0) & (v.Y > 50) & (v.Y < 66), stone(np.array(s)*1.2, 7, 6)); v.put((np.abs(v.X) < 8) & (v.Z < 24-np.abs(v.X)**2/16.0) & (v.Y > 60) & (v.Y < 67), (16, 22, 18)); v.put((np.abs(np.abs(v.X)-9.5) < 1) & (v.Z < 24) & (v.Y > 64) & (v.Y < 67.5), GREEN, True)
    iv = v.m & (n > .56) & ~v.e & (h3(v.X/2, v.Z/2, v.Y/3) > .25) & (np.abs(v.X) > 20); v.c[iv] = (np.array((66, 122, 58))*(0.65+.6*h3(v.X, v.Y, v.Z)[iv])[:, None]).astype(np.uint8); return v
def blossom(pet=(236, 90, 140), core=(255, 220, 110)):
    v = Vox(96, 80, 84, 0); X, Y, Z = v.X, v.Y, v.Z; r = np.hypot(X, Y); a = np.arctan2(Y, X)
    for k in range(6): an = k*1.047+.3; L = 40; t = (X*np.cos(an)+Y*np.sin(an)); q = np.abs(-X*np.sin(an)+Y*np.cos(an)); v.put((t > 2) & (t < L) & (q < 9*np.sin(np.clip(t/L, 0, 1)*3.0)+1) & (np.abs(Z-(4+12*np.sin(t/L*2.6))) < 1.6), (58, 124, 62))
    v.put((r < 4) & (Z < 36), (84, 140, 74))
    for ring, (R, h, n, cc) in enumerate(((34, 34, 7, 1.0), (24, 44, 6, 1.18))):
        lob = np.abs(np.cos(a*n/2.0+ring*.6)); q = r/(R*(0.55+.45*lob)); hh = h+15*np.clip(q, 0, 1.2)**2; v.put((q < 1) & (np.abs(Z-hh) < 1.8), lambda X, Y, Z: (np.array(pet, float)[None]*(0.70+.5*np.hypot(X, Y)/R)[:, None]*cc*(0.94+.1*h3(X, Y))[:, None]))
    v.put((X**2+Y**2+((Z-46)*1.2)**2 < 60), np.array(core), True)
    for k in range(9): an = k*.7; v.line((5*np.cos(an), 5*np.sin(an), 48), (12*np.cos(an), 12*np.sin(an), 62), (255, 236, 170), 0.8, True)
    return v
def serpent():
    v = Vox(150, 110, 150, 0); st = rockc((128, 134, 104), 0.28)
    pts = [np.array([-52+20*np.cos(i/14.0), -20+16*np.sin(i/9.0), i*.95+4]) if i < 80 else np.array([-52+20*np.cos(80/14.0)+(i-80)*1.35, -20+16*np.sin(80/9.0)+(i-80)*.5, 80-((i-80)/40.0)**2*16]) for i in range(122)]
    pts = [p+np.array([22, 0, 0]) for p in pts]
    for i, p in enumerate(pts): R = 17-0.02*i if i > 6 else 20; v.put((v.X-p[0])**2+(v.Y-p[1])**2+(v.Z-p[2])**2 < R*R, st)
    h = pts[-1]+[6, 4, -2]; X, Y, Z = v.X-h[0], v.Y-h[1], v.Z-h[2]; v.put((X/30.0)**2+(Y/21.0)**2+(Z/17.0)**2 < 1, st); v.cut((X > 2) & (np.abs(Z+5) < 2.5+X*.12) & (Y > -30)); v.put((X > 2) & (X < 26) & (np.abs(Y) < 12) & (np.abs(Z+5) < 1.4+X*.1), (70, 34, 34))
    for s in (-1, 1): v.put((X-4)**2+(Y-s*17)**2+(Z-6)**2 < 14, GREEN, True); v.line(h+[24, s*8, -3], h+[25, s*8, -14], (226, 222, 196), 1.6)
    for i in range(12, 118, 7): p = pts[i]; v.put((np.abs(v.X-p[0]) < 3) & (np.abs(v.Y-p[1]) < 3) & (np.abs(v.Z-p[2]-17) < 3), np.array((156, 160, 120)))
    v.put((v.X/66.0)**2+((v.Y+8)/44.0)**2+(v.Z/11.0)**2 < .9, rockc((92, 100, 76), .5)); return v
def jtree(): v = tree(); g = v.e.copy(); tint(v, (74, 150, 66), (255, 150, 190), 0.8); w = (v.Z < 78) & ~g; v.c[w] = (v.c[w]*np.array([1.5, .72, .8])).clip(0, 255).astype(np.uint8); return v
def totem(k=0):
    v = Vox(50, 46, 110, 0); cs = [(150, 70, 50), (70, 128, 108), (176, 140, 66), (96, 76, 130)]
    for i in range(4):
        z = i*23; c = np.array(cs[(i+k) % 4], float); v.put((np.hypot(v.X, v.Y) < 12-i) & (v.Z >= z) & (v.Z < z+22), boards(c, 5)); v.put((np.hypot(v.X, v.Y) < 13.5-i) & (np.abs(v.Z-z-21) < 1.6), c*1.35)
        for s in (-1, 1): v.put((np.abs(v.X-s*5) < 2.6) & (v.Y > 6) & (np.hypot(v.X, v.Y) < 13-i) & (np.abs(v.Z-z-13) < 2.4), (24, 18, 18)); v.put((np.abs(v.X-s*5) < 1.2) & (v.Y > 8) & (np.hypot(v.X, v.Y) < 13.6-i) & (np.abs(v.Z-z-13) < 1.2), GREEN, True)
        v.put((np.abs(v.X) < 6) & (v.Y > 6) & (np.hypot(v.X, v.Y) < 13-i) & (np.abs(v.Z-z-6) < 1.6), (230, 222, 196))
    for s in (-1, 1): v.put((v.X*s > 8) & (v.X*s < 24) & (np.abs(v.Y) < 2) & (np.abs(v.Z-80-v.X*s*.5) < 5), np.array(cs[k]))
    return v

# ---- Avalorn, where it is always the last hour of summer
def goldtree(): v = tree(); g = v.e.copy(); tint(v, (214, 158, 52), (255, 236, 150), 0.86); w = (v.Z < 78) & ~g; v.c[w] = np.clip(v.c[w]*np.array([.95, 1.0, 2.4])+18, 0, 255).astype(np.uint8); return v
def marble(): v = temple(); return tint(v, (206, 200, 186), GOLD, 0.9, .8, keep=v.m & ~v.e & (v.c[..., 1] > v.c[..., 2]+14))
def angel():
    v = Vox(120, 70, 170, 0); m = lambda X, Y, Z: np.array([214., 208, 196])[None]*(0.78+.16*(np.sin((X+Y)*.8) > 0)+.1*h3(X/2, Y/2, Z/3))[:, None]; f = lambda X, Y, Z: np.array([218., 212, 200])[None]*(0.86+.14*h3(X/3, Y/3, Z/3))[:, None]
    v.put(box(v, -24, 25, -18, 19, 0, 18), stone((176, 170, 158), 12, 9)); v.put(box(v, -27, 28, -21, 22, 16, 20), (222, 200, 150))
    r = 13-(v.Z-20)*.07; v.put((v.X/r)**2+(v.Y/(r*.8))**2 < 1, m) if False else v.put(((v.X/np.maximum(r, 1))**2+(v.Y/np.maximum(r*.8, 1))**2 < 1) & (v.Z >= 20) & (v.Z < 82), m)
    v.put((v.X/13.0)**2+(v.Y/8.5)**2+((v.Z-84)/14.0)**2 < 1, f); v.put((v.X/7.0)**2+((v.Y-1)/7.0)**2+((v.Z-106)/9.0)**2 < 1, f); v.put((np.abs(np.hypot(v.X, v.Z-114)-11) < 1.2) & (np.abs(v.Y+4) < 1.4), GOLD, True)
    for s in (-1, 1):
        for i in range(9): a = .35+i*.17; L = 58-abs(i-3)*4; v.line((s*7, -8, 86), (s*(7+L*np.cos(a)), -14, 78+L*np.sin(a)-i*1.5), (226, 222, 212) if i % 2 else (190, 186, 178), 2.8)
        v.line((s*12, 2, 90), (s*5, 12, 72), (208, 202, 190), 3.2)
    v.line((0, 13, 20), (0, 13, 78), (196, 200, 210), 1.6); v.put(box(v, -9, 10, 11, 15, 70, 73), (222, 190, 110)); return v
def fountain():
    v = Vox(120, 100, 70, 0); r = np.hypot(v.X, v.Y); s = (204, 198, 184); v.put((r < 46) & (v.Z < 12), stone(s, 12, 6)); v.cut((r < 40) & (v.Z >= 9)); v.put((r < 40) & (v.Z >= 7) & (v.Z < 9.5), lambda X, Y, Z: np.where((h3(X/3, Y/2) > .75)[:, None], [170, 226, 240], [74, 150, 186])); v.put((r < 47.5) & (r > 39.5) & (np.abs(v.Z-12) < 1.6), (226, 206, 160))
    v.put((r < 6) & (v.Z < 34), stone(s, 6, 8)); v.put((r < 6+(v.Z-30)*1.6) & (v.Z >= 30) & (v.Z < 38), np.array(s)); v.put((r < 17) & (np.abs(v.Z-38) < 1), (110, 190, 214)); v.put((r < 3) & (v.Z < 54), np.array(s)*.95); v.put((v.X**2+v.Y**2+(v.Z-57)**2 < 20), GOLD, True)
    for k in range(14): a = k*.449; [v.line((16*np.cos(a)+i*.7*np.cos(a), 16*np.sin(a)+i*.7*np.sin(a), 38-i*i*.26), (16*np.cos(a)+i*.7*np.cos(a), 16*np.sin(a)+i*.7*np.sin(a), 37-i*i*.26), (214, 242, 250), .7) for i in range(11)]
    return v
def wtower():
    v = Vox(90, 90, 210, 0); n = noise3(v, 13, 6); s = (208, 202, 188); r = np.hypot(v.X, v.Y); top = 168+(n-.5)*60-v.X*.9; m = (r < 27-v.Z*.03) & (v.Z < top); v.put(m, stone(s, 13, 8)); v.cut((r < 20) & (v.Z > 100)); v.put((r < 31) & (v.Z < 12), stone(np.array(s)*.85, 12, 6))
    for z in (52, 104): v.put((r < 29.5) & (np.abs(v.Z-z) < 2.6) & (v.Z < top), (224, 196, 130))
    for z, x in ((30, 0), (78, 0), (128, -6)): v.put((np.abs(v.X-x) < 5) & (v.Y > 18) & (r < 28) & (v.Z > z-9) & (v.Z < z+11-(v.X-x)**2/4.0) & (v.Z < top), (40, 38, 48)); v.put((np.abs(v.X-x) < 3) & (v.Y > 20) & (r < 26) & (np.abs(v.Z-z) < 6) & (v.Z < top-6), GOLD, z < 100)
    iv = v.m & (n > .58) & ~v.e & (h3(v.X/2, v.Y/2, v.Z/3) > .3); v.c[iv] = (np.array((150, 128, 46))*(0.7+.5*h3(v.X, v.Y, v.Z)[iv])[:, None]).astype(np.uint8); return v

# ---- the Coral Throne
def coralf(c=(240, 96, 110), seed=2):
    v = Vox(76, 40, 70, 0); rg = np.random.default_rng(seed); v.put((v.X/22.0)**2+(v.Y/13.0)**2+(v.Z/6.0)**2 < 1, rockc((150, 132, 116)))
    def br(p, d, L, r, k):
        q = p+d*L; v.line(p, q, np.clip(np.array(c)*(0.66+.09*(4-k)), 0, 255), r); 
        if k: 
            for s in (-1, 1): e = d+np.array([s*rg.uniform(.35, .7), rg.uniform(-.25, .25), rg.uniform(-.1, .3)]); br(q, e/np.linalg.norm(e), L*.76, r*.74, k-1)
        else: v.put((v.X-q[0])**2+(v.Y-q[1])**2+(v.Z-q[2])**2 < 5, np.clip(np.array(c)*1.3+24, 0, 255), True)
    for x in (-9, 1, 11): br(np.array([x, 0., 2.]), np.array([x*.03, 0, 1.]), 15+rg.uniform(0, 4), 3.2, 3)
    return v
def coralg(): return coralf((250, 160, 70), 7)
def coralb(): return coralf((90, 200, 190), 11)
def clam():
    v = Vox(100, 76, 70, 0); X, Y, Z = v.X, v.Y, v.Z; a = np.arctan2(Y+14, X); rib = 1+.09*np.cos(a*18); r = np.hypot(X/40.0, (Y+6)/28.0)/rib; sh = lambda X, Y, Z: np.array([206., 190, 200])[None]*(0.7+.3*(np.cos(np.arctan2(Y+14, X)*18) > 0)+.08*h3(X, Y, Z))[:, None]
    v.put((r < 1) & (Z < 13*np.sqrt(np.clip(1-r*r, 0, 1))+4) & (Z >= 0), sh); v.cut((r < .84) & (Z > 7)); v.put((r < .86) & (np.abs(Z-7) < 1.2), (226, 128, 156))
    zz = Z-10; yb = -26-zz*.32; rr = np.hypot(X/40.0, (zz)/46.0)/(1+.07*np.cos(np.arctan2(zz, X)*20)); v.put((rr < 1) & (zz > 0) & (np.abs(Y-yb) < 3.4), sh); v.put((rr < .86) & (zz > 0) & (Y-yb > 2) & (Y-yb < 4.6), (234, 150, 176))
    v.put(X**2+(Y+2)**2+(Z-16)**2 < 90, lambda X, Y, Z: np.array([240., 236, 250])[None]*(0.9+.1*h3(X, Y, Z))[:, None], True); return v
def skullrock():
    v = Vox(260, 120, 210, 0); n = noise3(v, 17, 5); X, Y, Z = v.X, v.Y, v.Z; st = rockc((168, 154, 132), 0.10)
    v.put((X/84.0)**2+((Y+6)/50.0)**2+((Z-112)/80.0)**2 < 1+.10*(n-.5), st); v.put((np.abs(X) < 58) & (np.abs(Y+4) < 44) & (Z < 90), st); v.put(((X/122.0)**2+((Y+14)/46.0)**2+(Z/40.0)**2 < 1+.5*(n-.5)), rockc((140, 130, 112), .22))
    f = -6+50*np.sqrt(np.clip(1-(X/84.0)**2-((Z-112)/80.0)**2, 0, 1))
    for s in (-1, 1): e = ((X-s*32)/20.0)**2+((Z-112-s*X*.06)/18.0)**2 < 1; v.cut(e & (Y > f-20)); v.put(e & (Y > f-24) & (Y <= f-19), (24, 20, 26)); v.put((((X-s*32)/6.0)**2+((Z-110)/6.0)**2 < 1) & (Y > f-20) & (Y < f-16), (255, 150, 60), True); v.put((np.abs(X-s*58) < 13) & (np.abs(Z-86) < 9) & (Y > 0) & (Y < 30), st)
    v.cut((np.abs(X)*1.4+np.abs(Z-84) < 17) & (Z > 76) & (Y > f-14)); v.put((np.abs(X)*1.4+np.abs(Z-84) < 17) & (Z > 76) & (Y > f-18) & (Y <= f-13), (26, 22, 28))
    mo = (np.abs(X) < 34) & (Z < 52-(X**2)/60.0) & (Y > 4); v.cut(mo); v.put((np.abs(X) < 38) & (Z < 54) & (Y > -4) & (Y <= 4), (12, 10, 14))
    for x in range(-30, 31, 12): v.put((np.abs(X-x) < 4.6) & (Z > 40-(X**2)/60.0-abs(x)*.1) & (Z < 60) & (np.abs(Y-34) < 6), (222, 212, 186))
    for s in (-1, 1): v.line((s*48, 48, 0), (s*48, 48, 40), (70, 48, 36), 1.8); v.put((X-s*48)**2+(Y-48)**2+((Z-46)*.7)**2 < 26, (255, 170, 70), True)
    return v

# ---- Gravewater
def mausoleum():
    v = Vox(250, 110, 290, 0); w = temple(); ox = v.o-w.o; s = tuple(slice(ox[i], ox[i]+w.sh[i]) for i in range(3)); v.m[s] = w.m; v.c[s] = w.c; v.e[s] = w.e; tint(v, (92, 84, 100), RED, 0.9)
    sl = shingle((60, 50, 68))
    for x, r, z, h in ((-90, 21, 140, 86), (90, 21, 112, 86), (0, 26, 150, 112)):
        v.put(box(v, x-r+4, x+r-3, -30, 10, z-30, z), stone((96, 88, 104), 9, 7)); spire(v, x, -10, r, z, h, sl); v.line((x, -10, z+h-6), (x, -10, z+h+14), (150, 140, 150), 1); v.line((x-6, -10, z+h+7), (x+6, -10, z+h+7), (150, 140, 150), 1); v.put((np.abs(v.X-x) < 4) & (v.Y > 8) & (v.Y < 12) & (np.abs(v.Z-z+14) < 8), RED, True)
    return v
def ribs():
    v = Vox(260, 130, 120, 0); b = lambda X, Y, Z: np.array([198., 190, 170])[None]*(0.68+.2*h3(X/4, Y/4, Z/4)+.16*h3(X, Y, Z))[:, None]
    for i in range(9):
        x = -96+i*22; R = 50*np.sin((i+1.6)/11.0*np.pi)+8
        for s in (-1, 1):
            for t in np.linspace(0, 1, 60):
                if i in (3, 6) and s > 0 and t > .55: break
                a = t*2.5; p = (x+t*10, s*R*np.sin(a), 6+R*1.5*(1-np.cos(a))/1.8); q = v.X-p[0]; v.put(q**2+(v.Y-p[1])**2+(v.Z-p[2])**2 < (4.6*(1-t)+1.6)**2, b)
    for i in range(24): x = -112+i*9.4; v.put((np.abs(v.X-x) < 3.6) & (np.hypot(v.Y, v.Z-7) < 8) , b); v.put((np.abs(v.X-x) < 2) & (np.abs(v.Y) < 1.6) & (v.Z < 24) & (v.Z > 6), b)
    return v
def reaper():
    v = Vox(100, 70, 170, 0); X, Y, Z = v.X, v.Y, v.Z; c = lambda X, Y, Z: np.array([74., 70, 86])[None]*(0.68+.24*(np.sin((X*1.1+Y)*.55) > 0)+.14*h3(X/2, Y/2, Z/4))[:, None]; v.put(box(v, -24, 25, -17, 18, 0, 16), stone((104, 98, 112), 11, 8)); r = 19-(Z-16)*.09; v.put(((X/np.maximum(r, 1))**2+(Y/np.maximum(r*.75, 1))**2 < 1) & (Z >= 16) & (Z < 104), c)
    v.put((X/14.0)**2+(Y/10.0)**2+((Z-102)/12.0)**2 < 1, c); v.put((X/10.0)**2+(Y/10.0)**2+((Z-118)/14.0)**2 < 1, c); v.cut((X/6.5)**2+((Y-9)/7.0)**2+((Z-115)/8.5)**2 < 1); v.put(((X/6.0)**2+((Z-115)/8.0)**2 < 1) & (Y > 1) & (Y < 4), (10, 8, 14))
    for s in (-1, 1): v.put((X-s*2.6)**2+(Y-5)**2+(Z-116)**2 < 2.6, RED, True)
    v.line((26, 10, 16), (24, 10, 150), (78, 58, 48), 1.7); a = np.arctan2(Z-120, X-20); rr = np.hypot(X-14, (Z-122)*1.2); v.put((np.abs(rr-34) < 4*(np.clip((24-X)/52.0, 0, 1))**.5+.4) & (X < 24) & (X > -26) & (Z > 126) & (np.abs(Y-10) < 1.3), (176, 180, 196)); v.line((12, 4, 98), (25, 10, 84), (74, 70, 86), 4); v.line((-12, 4, 98), (-18, 12, 76), (74, 70, 86), 4); v.put((X+18)**2+(Y-13)**2+(Z-72)**2 < 16, (206, 200, 184)); return v
def graves():
    v = Vox(120, 60, 50, 0); rg = np.random.default_rng(6)
    for x, y, h, k in ((-44, -12, 26, 0), (-20, -14, 32, 1), (6, -12, 24, 0), (34, -14, 30, 2), (-34, 14, 24, 2), (-6, 16, 28, 0), (22, 14, 22, 1), (48, 14, 26, 0)):
        lean = rg.uniform(-.16, .16); X = v.X-x-lean*v.Z; c = stone((112, 108, 122), 9, 6)
        if k == 0: v.put((np.abs(X) < 8) & (np.abs(v.Y-y) < 2.6) & (v.Z < h-(X**2)/9.0), c)
        elif k == 1: v.put((np.abs(X) < 2.4) & (np.abs(v.Y-y) < 2) & (v.Z < h), c); v.put((np.abs(X) < 8) & (np.abs(v.Y-y) < 2) & (np.abs(v.Z-h*.68) < 2.4), c)
        else: v.put((np.abs(X) < 7-v.Z*.12) & (np.abs(v.Y-y) < 5-v.Z*.08) & (v.Z < h), c)
        v.put(((v.X-x)/11.0)**2+((v.Y-y-8)/9.0)**2+(v.Z/4.0)**2 < 1, rockc((62, 58, 56), .3))
    for x, y in ((-20, -8), (22, 20), (48, 20)): v.put(cyl(v, x+8, y, 1.6, 0, 6), (224, 214, 196)); v.put((v.X-x-8)**2+(v.Y-y)**2+((v.Z-8)*.7)**2 < 3.4, (255, 180, 90), True)
    return v
def hangtree():
    v = Vox(190, 120, 190, 0); rg = np.random.default_rng(4); bark = rockc((58, 50, 60)); a = np.arctan2(v.Y, v.X); r = 9+17*np.exp(-v.Z/13.0)-v.Z*.03; cx = 9*np.sin(v.Z/22.0); v.put((np.hypot(v.X-cx, v.Y) < r*(1+.22*np.sin(a*5+v.Z/8.0))) & (v.Z < 112), bark)
    def br(p, d, L, w, k):
        n = 7
        for i in range(n): q = p+d*L/n; v.line(p, q, (52, 44, 56), max(.7, w*(1-i/n*.3))); d = d+rg.normal(0, .13, 3)*[1, .7, .6]; p = q
        if k:
            for _ in range(2 if k > 1 else 3): e = d+rg.normal(0, .55, 3)*[1, .7, .6]; br(p, e/np.linalg.norm(e), L*.66, w*.6, k-1)
        elif rg.random() < .30 and p[2] > 60:
            l = rg.uniform(12, 34); v.line(p, p-[0, 0, l], (70, 60, 60)); q = p-[0, 0, l+4]; v.put((v.X-q[0])**2+(v.Y-q[1])**2+(v.Z-q[2])**2 < 11, (255, 70, 60), True)
    for i in range(7): an = i*.9+.3; d = np.array([np.cos(an), np.sin(an)*.6, .62]); br(np.array([9*np.sin((70+i*6)/22.0), 0, 70.+i*6]), d/np.linalg.norm(d), 42, 4.4, 2)
    return v

def palm(lean=.35, h=92, seed=1, L=40, n=9):
    v = Vox(170, 120, h+50, 0); rg = np.random.default_rng(seed); top = None; ph = rg.uniform(0, 6)
    for z in np.arange(0, h, 1.0):
        t = z/h; x = lean*h*.55*(t**1.7)*2-lean*22; r = 5.4-2.6*t+4*np.exp(-z/5.0); k = 0.72+.28*(int(z) % 6 > 1); v.put((np.hypot(v.X-x, v.Y) < r) & (np.abs(v.Z-z) < .8), np.array([150, 112, 76.])*k); top = np.array([x, 0, z])
    for i in range(n):
        a = ph+i*2*np.pi/n+rg.uniform(-.15, .15); d = np.array([np.cos(a), np.sin(a)*.95]); up = rg.uniform(.35, .75); l = L*rg.uniform(.85, 1.12); g = rg.uniform(.82, 1.1); prev = top
        for j in range(1, 23):
            t = j/22.0; q = top+np.array([d[0]*l*t, d[1]*l*t, l*(up*t*1.5-1.25*t*t)]); v.line(prev, q, np.array([126, 160, 66.])*g, .9)
            w = 13*np.sin(np.pi*min(1, t*.92+.06))**.7
            for sd in (-1, 1):
                e = q+np.array([-d[1]*sd*w+d[0]*4, d[0]*sd*w+d[1]*4, -w*.55]); v.line(q, e, np.array([70, 138, 62.] if j % 3 else [104, 170, 74.])*g*(1.06-.35*t if sd > 0 else .86-.2*t), .75)
            prev = q
    for i in range(4): a = i*1.7+ph; v.put((v.X-top[0]-5*np.cos(a))**2+(v.Y-5*np.sin(a))**2+(v.Z-top[2]+4)**2 < 12, (122, 78, 44))
    return v
def fern(seed=3):
    v = Vox(80, 70, 44, 0); rg = np.random.default_rng(seed)
    for i in range(13):
        a = i*2.4; l = rg.uniform(20, 32); up = rg.uniform(.9, 1.5); g = rg.uniform(.75, 1.15); prev = np.zeros(3)
        for j in range(1, 15):
            t = j/14.0; q = np.array([np.cos(a)*l*t, np.sin(a)*l*t*.9, l*(up*t-1.05*t*t)]); v.line(prev, q, np.array([90, 150, 60.])*g, .8); w = 6*np.sin(np.pi*min(1, t*.9+.08))
            for sd in (-1, 1): v.line(q, q+np.array([-np.sin(a)*sd*w, np.cos(a)*sd*w, -w*.4]), np.array([64, 150, 70.])*g*(1.1 if sd > 0 else .85), .7)
            prev = q
    return v

ALL = dict(palma=palm, palmb=lambda: palm(-.45, 78, 5, 36, 8), palmc=lambda: palm(.12, 112, 9, 42, 10), palmd=lambda: palm(-.2, 54, 12, 32, 8), fern=fern, icegate=icegate, icespike=icespike, iceking=iceking, iceship=iceship, brazier=brazier, forge=forge, obsid=obsid, fireface=fireface, columns=columns, dskull=dskull, anvil=lambda: brazier((92, 80, 84), FIRE), pyramid=pyramid, blossom=blossom, blossomv=lambda: blossom((150, 110, 240), (200, 255, 200)), serpent=serpent, jtree=jtree, totem=lambda: totem(0), totemb=lambda: totem(1), totemc=lambda: totem(2), totemd=lambda: totem(3),
    goldtree=goldtree, marble=marble, angel=angel, fountain=fountain, wtower=wtower, singer=lambda: tint(mono(), (200, 194, 180), GOLD), coralf=coralf, coralg=coralg, coralb=coralb, clam=clam, skullrock=skullrock, mausoleum=mausoleum, ribs=ribs, reaper=reaper, graves=graves, hangtree=hangtree, gbell=lambda: brazier((86, 78, 92), RED))
if __name__ == '__main__':
    J = json.load(open(O+'props.json')); only = sys.argv[1:]
    for k, f in ALL.items():
        if only and k not in only: continue
        if k == 'iceship': V.KY, V.KZ = 0.84, 0.80; J[k] = render(k, f(), th=0.5); V.KY, V.KZ = 0.55, 0.95
        elif k in ('dskull', 'ribs'): V.KY, V.KZ = 0.7, 0.85; J[k] = render(k, f(), th=.35); V.KY, V.KZ = 0.55, 0.95
        else: J[k] = render(k, f())
    json.dump(J, open(O+'props.json', 'w'))
