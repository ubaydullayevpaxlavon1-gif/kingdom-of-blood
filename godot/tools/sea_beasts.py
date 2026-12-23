#!/usr/bin/env python3
"""What lives in the Crimson Sea, as voxel models -> pixel art: every beast in 16 headings, swimming, as a whole
   body (tinted by the water in the game) and as the part of it that breaks the surface. Also the pirates' black sails."""
import numpy as np, json, sys, os
sys.path.insert(0, os.path.dirname(__file__))
import ship_vox as V
from ship_vox import Vox, h3, surf, draw, finish
from sea_vox import noise3
from PIL import Image
O = 'assets/sea/'; UP = 100

def shade(top, belly, z0=0.0, spots=0.0, sc=3):
    top, belly = np.array(top, float), np.array(belly, float)
    def f(X, Y, Z):
        k = np.clip((Z-z0)/3.0+0.5, 0, 1)[:, None]; c = belly*(1-k)+top*k; c = c*(0.92+0.12*h3(X/2, Y/2, Z/2))[:, None]
        if spots: m = (h3(X/sc, Y/sc, Z/sc) > 1-spots)[:, None]; c = np.where(m, c*1.35+12, c)
        return c
    return f
def bend(v, ph, amp, L, vert):
    q = np.clip(0.35-v.X/L, 0, 1.0)**1.6*amp*np.sin(ph+v.X/L*2.6)
    if vert: v.Z = v.Z-q
    else: v.Y = v.Y-q
    return q
def restore(v, q, vert):
    if vert: v.Z = v.Z+q
    else: v.Y = v.Y+q
def shark(ph):
    v = Vox(100, 50, 34, -20); q = bend(v, ph, 13, 84, False); X, Y, Z = v.X, v.Y, v.Z
    u = X/42.0; r = 8.6*np.clip(1-np.abs(u-0.12)**2.3*0.95, 0, 1)*np.where(u < -0.3, 1-(-0.3-u)*0.9, 1); m = (np.abs(u) < 1) & ((Y/np.maximum(r, .1))**2+(Z/np.maximum(r*0.86, .1))**2 <= 1); v.put(m, shade((84, 100, 118), (206, 212, 214), -1))
    f = (X < 8-(Z-6)*0.75) & (X > -7-(Z-6)*0.45) & (np.abs(Y) < 1.3) & (Z > 4) & (Z < 24); v.put(f, shade((70, 84, 102), (70, 84, 102)))
    for s in (-1, 1): p = Y*s; v.put((p > 4) & (p < 23) & (X < 14-p*0.75) & (X > 3-p*0.85) & (np.abs(Z+3+p*0.10) < 1.3), shade((74, 88, 106), (180, 188, 192), -4))
    v.put((X < -33) & (X > -50) & (np.abs(Y) < 1.3) & (np.abs(Z-(-36-X)*1.0) < 4.2) & (Z > -1), shade((74, 88, 106),)*1 if False else (74, 88, 106)); v.put((X < -33) & (X > -45) & (np.abs(Y) < 1.3) & (np.abs(Z+(-36-X)*0.8) < 3.2) & (Z < 1), (74, 88, 106))
    v.put(m & (np.abs(X-33) < 1.6) & (np.abs(Z-1.5) < 1.6) & (np.abs(Y) > r-1.6), (12, 12, 16))
    for g in (18, 21, 24): v.put(m & (np.abs(X-g) < .7) & (np.abs(Z) < 4) & (np.abs(Y) > r-1.5), (44, 54, 66))
    restore(v, q, False); return v
def dolphin(ph):
    v = Vox(66, 40, 26, -16); q = bend(v, ph, 8, 50, True); X, Y, Z = v.X, v.Y, v.Z
    u = X/25.0; r = 6.2*np.clip(1-np.abs(u-0.1)**2.2, 0, 1); m = (np.abs(u) < 1) & (Y**2+Z**2 <= r*r); v.put(m, shade((70, 104, 136), (214, 224, 230), -1.5))
    v.put((X > 18) & (X < 30) & (Y**2+(Z+1)**2 < 3.6), shade((78, 112, 144), (210, 220, 228), -1)); v.put((X < 4-(Z-5)*0.9) & (X > -5-(Z-5)*0.9) & (np.abs(Y) < 1.1) & (Z > 3) & (Z < 13), (56, 86, 116))
    for s in (-1, 1): p = Y*s; v.put((p > 3) & (p < 13) & (X < 11-p*.8) & (X > 4-p*.8) & (np.abs(Z+3) < 1.1), (60, 92, 122))
    v.put((X < -21) & (X > -31) & (np.abs(Z) < 1.2) & (np.abs(Y) < (-20-X)*1.1), (56, 86, 116)); v.put(m & (np.abs(X-17) < 1.1) & (np.abs(Z-1) < 1.1) & (np.abs(Y) > r-1.4), (10, 12, 18)); restore(v, q, True); return v
def whale(ph, wave=True):
    v = Vox(236, 130, 60, -40); q = bend(v, ph, 13 if wave else 0, 200, True); X, Y, Z = v.X, v.Y, v.Z; n = noise3(v, 9, 4)
    u = X/98.0; r = 26*np.clip(1-np.abs(u-0.30)**2.1*(0.60 if False else 0.62), 0, 1)*np.where(u > .3, np.clip(1-((u-.3)/.72)**3.2, 0, 1), 1); r = np.where(u < -0.1, np.maximum(r*(1-(-0.1-u)*0.95), 4), r)
    m = (np.abs(u) < 1) & ((Y/np.maximum(r, .1))**2+(Z/np.maximum(r*0.80, .1))**2 <= 1)
    v.put(m, shade((46, 62, 84), (188, 198, 204), -9, 0.02, 4)); v.put(m & (Z < -7) & (X > 5) & (np.mod(Y, 5) < 1.4), (120, 134, 146)); v.put(m & (n > 0.68) & (Z > -4) & (X > 30), shade((150, 152, 144), (150, 152, 144)))
    v.put((X < -30-(Z-7)*1.4) & (X > -46-(Z-7)*1.0) & (np.abs(Y) < 2) & (Z > 4) & (Z < 19), (38, 52, 72)); v.put(m & (Z > r*0.72) & (np.abs(X-52) < 4) & (np.abs(np.abs(Y)-2) < 1.1), (10, 14, 20))
    for s in (-1, 1): p = Y*s; v.put((p > 16) & (p < 60) & (X < 42-p*0.62+np.sin(p/4.0)*1.4) & (X > 26-p*0.72) & (np.abs(Z+10+p*0.08) < 2.0), shade((62, 78, 98), (212, 218, 220), -14))
    a = np.abs(Y); v.put((X < -88) & (X > -92-22*np.sin(np.clip(a/40.0, 0, 1)*2.2)) & (X < -84-a*0.22) & (a < 38) & (np.abs(Z) < 2.0) & ~((a < 5) & (X < -100)), shade((42, 58, 80), (190, 198, 202), -1))
    v.put(m & (np.abs(X-62) < 1.8) & (np.abs(Z+3) < 1.8) & (np.abs(Y) > r-2.4), (8, 8, 12)); v.put(m & (np.abs(Z+7-(X-50)*0.10) < 0.8) & (X > 50) & (np.abs(Y) > r*0.4), (24, 34, 48)); restore(v, q, True); return v
def turtle(ph):
    v = Vox(50, 50, 18, -10); X, Y, Z = v.X, v.Y, v.Z; f = np.sin(ph)
    v.put((X/15.0)**2+(Y/12.0)**2+(Z/6.5)**2 <= 1, lambda x, y, z: np.where((np.minimum(np.mod(x+y*.55, 8), np.mod(x-y*.55, 8)) < 1.4)[:, None], [58, 66, 40], [112, 120, 64])*(0.85+.2*h3(x/3, y/3))[:, None]); v.put(((X-19)/5.5)**2+(Y/4.0)**2+(Z/3.5)**2 <= 1, (130, 146, 96))
    for s in (-1, 1):
        p = Y*s; v.put((p > 8) & (p < 25) & (np.abs(X-(12-(p-8)*(0.5+0.45*f))) < 3.8-(p-8)*0.12) & (np.abs(Z+1-(p-8)*0.22*f) < 1.4), (116, 134, 84)); v.put((p > 6) & (p < 14) & (np.abs(X+12+(p-6)*.5) < 2.6) & (np.abs(Z+1) < 1.2), (104, 120, 76))
    return v
def manta(ph):
    v = Vox(90, 110, 30, -16); X, Y, Z = v.X, v.Y, v.Z; a = np.abs(Y); lift = (a/44.0)**1.7*10*np.sin(ph)
    v.put((a < 46) & (X < 20-a*0.30-(a/46.0)**3*6) & (X > -14+a*0.24) & (np.abs(Z-lift) < 3.6*(1-a/52.0)+0.7), shade((38, 44, 66), (206, 210, 218), -1)); v.put((X < -12) & (X > -44) & (a < 1.2) & (np.abs(Z) < 1.2), (30, 36, 54))
    for s in (-1, 1): v.put((np.abs(Y*s-7-(X-18)*0.1) < 1.8) & (X > 14) & (X < 28) & (np.abs(Z) < 1.6), (46, 52, 76)); v.put(((X-6)/8.0)**2+((Y*s-14)/4.0)**2 < 1, shade((170, 178, 194), (206, 210, 218))) if False else None
    return v

def pitch(S, a):
    p, n, c, e = S; ca, sa = np.cos(a), np.sin(a)
    q = p.copy(); q[:, 0] = p[:, 0]*ca-p[:, 2]*sa; q[:, 2] = p[:, 0]*sa+p[:, 2]*ca; m = n.copy(); m[:, 0] = n[:, 0]*ca-n[:, 2]*sa; m[:, 2] = n[:, 0]*sa+n[:, 2]*ca; return q, m, c, e
def sheet(name, SS, FW, FH, ox, oy, ND=16, zw=None):
    """rows = headings, columns = frames"""
    im = Image.new('RGBA', (FW*len(SS), FH*ND)); tp = Image.new('RGBA', im.size) if zw is not None else None
    for d in range(ND):
        th = 2*np.pi*d/ND
        for i, S in enumerate(SS):
            p, n, c, e = S; q = p.copy(); q[:, 2] += UP
            col, a, z, em = draw((q, n, c, e), th, FW, FH, ox, oy+int(UP*V.KZ)); im.paste(Image.fromarray(finish(col, a, em, z)), (i*FW, d*FH))
            if tp:
                k = p[:, 2] >= zw; col, a, z, em = draw((q[k], n[k], c[k], e[k]), th, FW, FH, ox, oy+int(UP*V.KZ)); tp.paste(Image.fromarray(finish(col, a, em, z)), (i*FW, d*FH))
    im.save(O+name+'.png'); 
    if tp: tp.save(O+name+'_top.png')
    print(name, im.size); return {'fw': FW, 'fh': FH, 'ox': ox, 'oy': oy, 'nf': len(SS), 'nd': ND, 'zw': zw or 0}
if __name__ == '__main__':
    J = {}; P4 = [i*np.pi/2 for i in range(4)]; P6 = [i*np.pi/3 for i in range(6)]
    J['shark'] = sheet('shark', [surf(shark(p)) for p in P6], 112, 104, 56, 56, zw=5)
    J['dolphin'] = sheet('dolphin', [surf(dolphin(p)) for p in P4], 72, 66, 36, 34, zw=2)
    D = surf(dolphin(0.4)); J['dolphin_leap'] = sheet('dolphin_leap', [pitch(D, np.radians(a)) for a in (62, 42, 20, 0, -20, -42, -62)], 72, 80, 36, 42)
    J['whale'] = sheet('whale', [surf(whale(p)) for p in P4], 236, 220, 118, 116, zw=11)
    W = surf(whale(0, False)); J['whale_breach'] = sheet('whale_breach', [pitch(W, np.radians(a)) for a in (74, 60, 42, 22, 4)], 236, 250, 118, 130, ND=1)
    J['turtle'] = sheet('turtle', [surf(turtle(p)) for p in P4], 62, 58, 31, 30, ND=16)
    J['manta'] = sheet('manta', [surf(manta(p)) for p in P6], 104, 100, 52, 52, ND=16)
    # the flukes standing out of the water before a deep dive, seen from behind
    v = Vox(100, 30, 70, -4); X, Y, Z = v.X, v.Y, v.Z; a = np.abs(X); v.put((a < 6+np.clip(10-Z, 0, 10)*.4) & (np.abs(Y) < 4) & (Z < 36), shade((42, 58, 80), (42, 58, 80), 0)); v.put((a < 42) & (np.abs(Y-a*.06) < 2.3) & (Z > 26+a*0.36) & (Z < 34+20*np.sin(np.clip(a/44.0, 0, 1)*2.6)+a*0.22) & ~((a < 5) & (Z > 42)), lambda x, y, z: np.where((h3(x/4, z/4) > .6)[:, None] & (np.abs(x) > 9)[:, None], [170, 182, 190], [58, 76, 98])*(0.9+.12*h3(x, z))[:, None])
    J['fluke'] = sheet('fluke', [surf(v)], 104, 90, 52, 76, ND=1)
    json.dump(J, open(O+'beasts.json', 'w'))
    st = {'sail': (62, 54, 66), "stripe": (96, 22, 28), 'emb': (222, 216, 200), 'flag': (26, 24, 30)}
    V.make('pirate', 206, 62, True, st, only_rig=True); V.make('cutter', 82, 28, False, {'sail': (66, 56, 66), "stripe": (96, 22, 28), 'emb': (0, 0, 0), 'flag': (26, 24, 30)}, only_rig=True)
