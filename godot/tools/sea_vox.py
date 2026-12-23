#!/usr/bin/env python3
"""Harbour buildings (4 lands) and the relics of the lost isle, as voxel models -> pixel art + glow layers.
   x right, y toward the camera, z up."""
import numpy as np, json, sys, os
sys.path.insert(0, os.path.dirname(__file__))
import ship_vox as V
from ship_vox import Vox, h3, surf, draw, finish
from PIL import Image
V.KY, V.KZ = 0.55, 0.95
OUT = 'assets/sea/'
TEAL = (90, 255, 220); VIO = (186, 120, 255); WARM = (255, 196, 96)

def stone(base, bw=9, bh=5, var=0.3):
    base = np.array(base, float)
    def f(X, Y, Z):
        r = np.floor(Z/bh); q = X+Y+(r % 2)*bw/2; k = 0.82+var*h3(np.floor(q/bw), r)+0.1*h3(X, Y, Z)
        k = np.where((Z % bh < 1) | (q % bw < 1), k*0.62, k); return base[None]*k[:, None]
    return f
def boards(base, w=5):
    base = np.array(base, float)
    def f(X, Y, Z):
        q = np.floor((X+Y)/w); k = 0.82+0.28*h3(q, 3)+0.08*h3(X, np.floor(Z/5), 1); k = np.where((X+Y) % w < 1, k*0.6, k); return base[None]*k[:, None]
    return f
def shingle(base):
    base = np.array(base, float)
    def f(X, Y, Z):
        r = np.floor(Z/4); q = np.floor((X+(r % 2)*3)/6); k = 0.75+0.4*h3(q, r)+0.05*h3(X, Y, Z); k = np.where(Z % 4 < 1, k*0.6, k); return base[None]*k[:, None]
    return f
def rockc(base, moss=0.0):
    base = np.array(base, float)
    def f(X, Y, Z):
        k = 0.72+0.3*h3(X/5, Y/5, Z/4)+0.22*h3(X/2, Y/2, Z/2); c = base[None]*k[:, None]
        if moss:
            m = (h3(X/4, Y/4, Z/7) > 1-moss)[:, None]; c = np.where(m, np.array([62, 92, 58.])*k[:, None], c)
        return c
    return f
def box(v, x0, x1, y0, y1, z0, z1): return (v.X >= x0) & (v.X < x1) & (v.Y >= y0) & (v.Y < y1) & (v.Z >= z0) & (v.Z < z1)
def cyl(v, x, y, r, z0, z1): return ((v.X-x)**2+(v.Y-y)**2 <= r*r) & (v.Z >= z0) & (v.Z < z1)
def noise3(v, s, seed=0):
    r = np.random.default_rng(seed); g = r.random((12, 12, 12)); q = [np.mod((a+200)/s, 11) for a in (v.X, v.Y, v.Z)]
    i = [np.floor(a).astype(int) for a in q]; f = [a-b for a, b in zip(q, i)]; o = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                o = o+g[i[0]+a, i[1]+b, i[2]+c]*np.where(a, f[0], 1-f[0])*np.where(b, f[1], 1-f[1])*np.where(c, f[2], 1-f[2])
    return o

TH = {'town': dict(st=(128, 120, 112), wd=(96, 64, 46), pl=(176, 158, 130), rf=(118, 44, 40), snow=0, cloth=(150, 34, 38)),
      'forest': dict(st=(92, 98, 86), wd=(74, 54, 40), pl=(120, 96, 66), rf=(54, 78, 58), snow=0, cloth=(56, 100, 66)),
      'snow': dict(st=(120, 134, 150), wd=(84, 66, 58), pl=(132, 122, 120), rf=(66, 84, 112), snow=1, cloth=(60, 100, 150)),
      'desert': dict(st=(196, 158, 108), wd=(126, 84, 52), pl=(214, 176, 122), rf=(168, 92, 52), snow=0, cloth=(206, 132, 44))}

def gable(v, x0, x1, y0, y1, z, h, col, over=4):
    ym = (y0+y1)/2.0; hd = (y1-y0)/2.0+over; dz = h*(1-np.abs(v.Y-ym)/hd)
    v.put((v.X >= x0-over) & (v.X < x1+over) & (np.abs(v.Y-ym) <= hd) & (v.Z >= z+dz-4) & (v.Z <= z+dz), shingle(col))
    v.put((v.X >= x0-over) & (v.X < x1+over) & (np.abs(v.Y-ym) < 2) & (np.abs(v.Z-(z+h)) <= 1.6), np.array(col)*0.6)
def gable_f(v, x0, x1, y0, y1, z, h, col, wall, over=4):      # ridge toward the camera: a gable front
    xm = (x0+x1)/2.0; hd = (x1-x0)/2.0+over; dz = h*(1-np.abs(v.X-xm)/hd)
    v.put((v.Y >= y0) & (v.Y < y1) & (np.abs(v.X-xm) <= (x1-x0)/2.0) & (v.Z >= z) & (v.Z <= z+dz-2), wall)
    v.put((v.Y >= y0-over) & (v.Y < y1+over) & (np.abs(v.X-xm) <= hd) & (v.Z >= z+dz-4) & (v.Z <= z+dz), shingle(col))
    v.put((v.Y >= y1+over-1.5) & (v.Y < y1+over) & (np.abs(v.X-xm) <= hd) & (v.Z >= z+dz-5) & (v.Z <= z+dz), np.array(col)*0.55)
def win(v, x, y, z, w=5, h=8, fr=(52, 36, 30)):
    v.put(box(v, x-w-1, x+w+2, y-1, y+1, z-1, z+h+2), fr); v.put(box(v, x-w, x+w+1, y, y+1.5, z, z+h+1), WARM, True)
    v.put(box(v, x, x+1, y, y+2, z, z+h+1), fr); v.put(box(v, x-w, x+w+1, y, y+2, z+h//2, z+h//2+1), fr)
def lamp(v, x, y, z, r=3): v.put((v.X-x)**2+(v.Y-y)**2+(v.Z-z)**2 <= r*r, (255, 208, 116), True); v.put(box(v, x-r, x+r+1, y-r, y+r+1, z+r, z+r+2), (40, 34, 38))

IRON = (44, 40, 46)
def flame(v, x, y, z, s=1.0, seed=1):
    """a living fire: ember red at the skirts, white gold at the heart, tongues of uneven height"""
    h = (v.Z-z)/s; sw = 0.5*np.sin(h*0.8+seed)*s
    for R, H, f, c in ((3.4, 11, 0, (206, 66, 26)), (2.5, 8.6, 1.4, (255, 132, 38)), (1.5, 6.0, 2.6, (255, 220, 126))):     # each hotter heart stands a little nearer the eye
        k = np.clip(1-h/H, 0, 1)**0.8*(0.75+0.55*np.sin(np.clip(h/H, 0, 1)*2.7)); q = np.hypot((v.X-x-sw*h/6), v.Y-y-f*s)
        v.put((h >= 0) & (h < H) & (q <= R*s*k), c, True)
def torch(v, x, y, z, s=0.8):
    """a pitch torch in an iron ring on the wall"""
    v.line((x, y-3, z-9), (x, y+1, z-1), (92, 60, 42), 0.9); v.line((x, y-4, z-5), (x, y, z-5), IRON, 0.8)
    v.put(box(v, x-1.6, x+2.2, y-0.6, y+3, z-2, z), IRON); flame(v, x, y+1, z, s)

def lighthouse(t):
    """a beacon tower: bare weathered stone on buttresses, arrow slits, a crown of battlements and an open fire under a pointed roof"""
    v = Vox(120, 80, 240, 0); n = noise3(v, 9, 3); st = np.array(t['st'])*0.92
    v.put(((v.X/50.0)**2+(v.Y/34.0)**2 < 1-v.Z/16.0+0.5*(n-0.5)) & (v.Z < 13), rockc(np.array(t['st'])*0.62))
    r = 23-7*np.clip(v.Z/150.0, 0, 1)
    v.put((v.X**2+v.Y**2 <= r*r) & (v.Z >= 6) & (v.Z < 152), stone(st, 10, 6))
    for a in np.linspace(0, 2*np.pi, 9)[:-1]+0.39:                                            # buttresses, dying into the wall
        ca, sa = np.cos(a), np.sin(a); al = v.X*ca+v.Y*sa; ac = -v.X*sa+v.Y*ca
        v.put((np.abs(ac) < 3.4) & (al > 0) & (al < r+6*np.clip(1-v.Z/78.0, 0, 1)) & (v.Z >= 5) & (v.Z < 78), stone(st*0.86, 7, 6))
    for z in (80, 122): v.put((v.X**2+v.Y**2 <= (r+1.4)**2) & (np.abs(v.Z-z) < 2), st*0.72)       # string courses
    q = np.hypot(v.X, v.Y); an = np.arctan2(v.Y, v.X)
    v.put((q <= 17+(v.Z-144)*0.62) & (v.Z >= 144) & (v.Z < 154) & ((np.floor(an/0.2618) % 2 == 0) | (q < 17)), stone(st*0.8, 6, 4))   # corbels
    v.put((q <= 23) & (v.Z >= 154) & (v.Z < 160), stone(st, 8, 3))
    v.put((q <= 23) & (q > 19.5) & (v.Z >= 160) & (v.Z < np.where(np.floor(an/0.3927) % 2 == 0, 170, 164)), stone(st*1.04, 7, 5))      # battlements
    # the beacon: an iron cradle of burning logs between stone piers
    v.put((q <= 11) & (v.Z >= 160) & (v.Z < 166), stone(st*0.7, 5, 3))
    for a in np.linspace(0, 2*np.pi, 13)[:-1]: v.line((6*np.cos(a), 6*np.sin(a), 166), (9.5*np.cos(a), 9.5*np.sin(a), 175), IRON, 0.8)
    v.put((q <= 8) & (v.Z >= 167) & (v.Z < 172), (196, 60, 26), True); flame(v, 0, 2, 171, 2.0, 2); flame(v, -5, 2, 170, 1.2, 5); flame(v, 5.5, 2, 170, 1.1, 9)
    for a in np.linspace(0, 2*np.pi, 7)[:-1]+0.0: v.put(((v.X-14.5*np.cos(a))**2+(v.Y-14.5*np.sin(a))**2 <= 6.5) & (v.Z >= 160) & (v.Z < 190), stone(st, 5, 5))
    cz = v.Z-190; v.put((q <= 19*np.clip(1-cz/34.0, 0, 1)**1.15) & (cz >= 0) & (cz < 34), shingle(np.array(t['rf'])*0.82)); v.put((q <= 19.5) & (q > 16) & (np.abs(cz) < 1.3), np.array(t['wd'])*0.6)
    v.line((0, 0, 222), (0, 0, 234), IRON, 0.9); v.line((-3.5, 0, 229), (3.5, 0, 229), IRON, 0.8)
    v.put((np.abs(v.X) <= 8.5) & (v.Y > 15) & (q <= 25) & (v.Z >= 8) & (v.Z < 33-(v.X**2)/8.0), stone(st*0.7, 4, 4)); v.put((np.abs(v.X) <= 6) & (v.Y > 15) & (q <= 26) & (v.Z >= 8) & (v.Z < 29-(v.X**2)/8.0), boards((66, 44, 34), 3))
    for z in (14, 23): v.put((np.abs(v.X) <= 6) & (v.Y > 15) & (q <= 26.6) & (np.abs(v.Z-z) < 1), IRON)
    for z, x in ((62, 0), (104, 0), (136, 0)):                                                    # arrow slits with a cross
        m = (v.Y > 8) & (q <= r+0.8) & (q > r-2); v.put(m & (np.abs(v.X-x) <= 2.6) & (np.abs(v.Z-z) <= 8), st*0.6); v.put(m & (np.abs(v.X-x) <= 0.9) & (np.abs(v.Z-z) <= 6), WARM, True); v.put(m & (np.abs(v.X-x) <= 2.2) & (np.abs(v.Z-z-1) <= 0.8), WARM, True)
    zt = v.Z; bl = (np.abs(v.X) <= 6.5) & (v.Y > 8) & (q <= 25) & (q > r-0.5) & (q <= r+1.8) & (zt >= 74+np.abs(v.X)*0.0+(np.abs(v.X) < 3)*0-0) & (zt < 97) & (zt > 72+np.abs(np.abs(v.X)-3.2)*1.6)
    v.put(bl, np.array(t['cloth'])*0.78); v.put(bl & (np.abs(v.X) < 1) & (zt > 79) & (zt < 93), (190, 160, 92)); v.put(bl & (np.abs(v.X) < 3.2) & (np.abs(zt-89) < 1), (190, 160, 92))      # the kingdom's banner
    # keeper's hut
    v.put(box(v, 24, 54, -14, 14, 4, 30), stone(t['pl'], 11, 6, 0.2)); gable(v, 24, 54, -14, 14, 30, 18, t['rf']); win(v, 40, 14, 14, 4, 7)
    torch(v, 16, 24, 27, 0.75)
    return v
def warehouse(t):
    v = Vox(170, 76, 124, 0)
    v.put(box(v, -78, 78, -32, 32, 0, 16), stone(np.array(t['st'])*0.9)); v.put(box(v, -76, 76, -30, 30, 16, 54), boards(np.array(t['wd'])*1.25, 6))
    for x in (-76, -38, 0, 36, 73): v.put(box(v, x, x+4, 29, 33, 0, 54), np.array(t['wd'])*0.75)
    v.put(box(v, -76, 76, 29, 33, 50, 54), np.array(t['wd'])*0.75)
    gable(v, -76, 76, -30, 30, 54, 38, t['rf'], 6)
    # loading dormer with a hoist
    v.put(box(v, -18, 18, 4, 33, 54, 78), boards(np.array(t['wd'])*1.3, 5)); gable_f(v, -18, 18, 2, 34, 76, 16, t['rf'], boards(np.array(t['wd'])*1.3, 5), 3)
    v.put(box(v, -8, 9, 32, 34, 57, 75), (30, 20, 22)); v.line((0, 30, 86), (0, 44, 86), np.array(t['wd'])*0.7, 1.5); v.line((0, 43, 86), (0, 43, 66), (60, 48, 40)); v.put(box(v, -5, 6, 38, 48, 56, 66), boards((150, 108, 66), 4))
    # the great doors, thrown open
    v.put(box(v, -20, 21, 30, 34, 0, 40), (26, 18, 20)); v.put(box(v, -17, 18, 31, 34.5, 0, 9), (60, 40, 30)); v.put(box(v, -10, 0, 31, 35, 0, 16), boards((140, 96, 58), 4)); v.put(cyl(v, 9, 30, 5, 0, 13), boards((130, 84, 50), 3))
    for s in (-1, 1): v.put((np.abs(v.X-s*31) <= 10) & (v.Y >= 33) & (v.Y < 35.5) & (v.Z < 40), boards(np.array(t['cloth'])*0.8, 5)); v.put((np.abs(v.X-s*31) <= 10) & (v.Y >= 35) & (v.Y < 36.5) & ((np.abs(v.Z-8) < 1.5) | (np.abs(v.Z-32) < 1.5)), (58, 48, 48))
    win(v, -58, 32, 28); win(v, 58, 32, 28); torch(v, -46, 35, 36); torch(v, 46, 35, 36)
    return v
def tavern(t):
    v = Vox(140, 80, 152, 0)
    v.put(box(v, -56, 56, -30, 30, 0, 30), stone(t['st'])); v.put(box(v, -60, 60, -32, 33, 30, 62), np.array(t['pl'])*1.02)
    tm = np.array(t['wd'])*0.8
    for x in range(-60, 61, 20): v.put(box(v, x-1.5, x+2.5, 32, 34.5, 30, 62), tm)
    for z in (30, 60): v.put(box(v, -61, 61, 32, 34.5, z, z+3), tm)
    for s in (-1, 1): v.line((s*58, 33.5, 32), (s*42, 33.5, 60), tm, 1.3)
    gable(v, -60, 60, -32, 33, 62, 34, t['rf'], 6)
    gable_f(v, -20, 20, 0, 36, 62, 30, t['rf'], np.array(t['pl'])*1.02, 5); win(v, 0, 35, 66, 6, 11)
    v.put(box(v, 30, 44, -22, -8, 60, 118), stone(np.array(t['st'])*0.85, 7, 5)); v.put(box(v, 28, 46, -24, -6, 116, 120), np.array(t['st'])*0.7)
    v.put(box(v, -9, 10, 29, 32, 0, 24), (46, 30, 26)); v.put(box(v, -11, 12, 30, 33, 24, 27), tm)
    for x in (-40, 38): win(v, x, 30, 9, 8, 10)
    for x in (-50, -30, 30, 50): win(v, x, 34, 40, 4, 10)
    dz = 34-(v.Y-32)*0.55; v.put(box(v, -15, 16, 31, 45, 0, 99) & (np.abs(v.Z-dz) < 1.8), shingle(np.array(t['rf'])*0.95))      # a shingled porch on two posts
    for s in (-1, 1): v.line((s*13.5, 43, 0), (s*13.5, 43, 27), tm, 1.2)
    v.line((50, 34, 30), (50, 50, 30), (50, 42, 44), 0.9); v.put(box(v, 41, 60, 44, 46, 12, 28), boards(np.array(t['wd'])*1.3, 4))     # the anchor sign
    for z in range(15, 26): v.put(box(v, 50, 52, 45, 47.5, z, z+1), (226, 190, 110))
    v.put(box(v, 46, 56, 45, 47.5, 22, 23.5), (226, 190, 110)); 
    for x, z in ((45, 17), (46, 15.5), (48, 14.5), (56, 17), (55, 15.5), (53, 14.5)): v.put(box(v, x, x+2, 45, 47.5, z, z+1.5), (226, 190, 110))
    torch(v, -21, 34, 20, 0.75); torch(v, 23, 34, 20, 0.75)
    v.put(box(v, -52, -30, 38, 44, 5, 7), boards((150, 104, 62), 4)); v.put(box(v, -50, -48, 38, 44, 0, 5), tm); v.put(box(v, -34, -32, 38, 44, 0, 5), tm); v.put(cyl(v, -24, 40, 5, 0, 12), boards((130, 84, 50), 3))
    return v
def crane(t):
    v = Vox(130, 70, 150, 0); w = np.array(t['wd'])
    v.put(box(v, -26, 26, -20, 20, 0, 8), stone(np.array(t['st'])*0.9))
    for x in (-20, 18):
        for y in (-15, 13): v.put(box(v, x, x+4, y, y+4, 8, 62), boards(w*1.1, 4))
    for z in (30, 60):
        v.put(box(v, -22, 24, 12, 18, z, z+4), w*0.8); v.put(box(v, -22, 24, -16, -10, z, z+4), w*0.8)
    for s in (-1, 1): v.line((s*19, 16, 10), (-s*19, 16, 58), w*0.75, 1.2)
    gable(v, -24, 26, -18, 18, 64, 20, t['rf'], 4)
    rr = np.hypot(v.X, v.Z-32); v.put((np.abs(rr-20) < 1.6) & (np.abs(v.Y-3) < 8), boards((150, 106, 64), 3))    # the treadwheel
    for a in np.linspace(0, np.pi, 5)[:-1]: v.line((19*np.cos(a), 11, 32+19*np.sin(a)), (-19*np.cos(a), 11, 32-19*np.sin(a)), (120, 80, 50), 0.9)
    v.line((0, 0, 62), (0, 0, 100), w*0.9, 3); v.line((-12, 0, 82), (58, 0, 140), w, 2.4); v.line((0, 0, 98), (40, 0, 124), w*0.8, 1.2)
    v.line((58, 0, 139), (58, 0, 62), (66, 52, 42)); v.line((58, 0, 139), (-10, 0, 84), (66, 52, 42)); v.line((57, 0, 62), (57, 0, 58), (90, 88, 96), 1.2)
    v.put(((v.X-58)/11.0)**2+((v.Y)/9.0)**2+((v.Z-46)/11.0)**2 <= 1, lambda X, Y, Z: np.where((((X+Z) % 4 < 1) | ((X-Z) % 4 < 1))[:, None], [70, 54, 40], [170, 130, 84]))
    torch(v, 21, 19, 46, 0.75)
    return v
def cargo(t):
    v = Vox(80, 50, 50, 0)
    for x, y, z, s in ((-26, -6, 0, 18), (-8, -8, 0, 16), (-20, -7, 18, 14), (14, -10, 0, 20)):
        m = box(v, x, x+s, y, y+s-2, z, z+s-2); v.put(m, boards((156, 112, 68), 5))
        ed = ((v.X-x < 2) | (x+s-v.X <= 2)).astype(int)+((v.Y-y < 2) | (y+s-2-v.Y <= 2))+((v.Z-z < 2) | (z+s-2-v.Z <= 2)); v.put(m & (ed >= 2), (98, 66, 42))
    for x, y in ((-26, 16), (-15, 18), (26, 14)):
        v.put(cyl(v, x, y, 6, 0, 15), boards((134, 86, 52), 3))
        for z in (3, 11): v.put(cyl(v, x, y, 6.8, z, z+1.6), (72, 68, 74))
    for i in range(5): v.put((np.abs(np.hypot(v.X-4, v.Y-17)-6) < 1.7) & (np.abs(v.Z-1-i*1.5) < 0.9), np.array((196, 164, 108))*(0.85+0.1*(i % 2)))
    v.put(((v.X-16)/12.0)**2+((v.Y-1)/9.0)**2+((v.Z-19)/5.0)**2 <= 1, np.array(t['cloth'])*0.9)
    return v
def rack(t):
    v = Vox(80, 30, 56, 0); w = np.array(t['wd'])
    for x in (-32, 0, 32): v.line((x, -7, 0), (x, 0, 42), w, 1.4); v.line((x, 7, 0), (x, 0, 42), w, 1.4)
    for z in (40, 26): v.line((-35, 0 if z > 30 else 4, z), (35, 0 if z > 30 else 4, z), w*0.8, 1.1)
    for i, x in enumerate(range(-28, 30, 6)):
        if abs(x) < 3: continue
        for z0, y in ((38, 1), (24, 5)):
            if (i*7+z0) % 5 == 0: continue
            v.put(((v.X-x)/2.2)**2+((v.Y-y)/1.6)**2+((v.Z-z0+6)/5.5)**2 <= 1, (152, 168, 176) if (i+z0) % 3 else (190, 146, 120)); v.put(((v.X-x)/3.0)**2+((v.Y-y)/1.2)**2+((v.Z-z0+12)/1.8)**2 <= 1, (112, 126, 138))
    return v
def boatrep(t):
    v = Vox(90, 44, 40, 0); w = np.array(t['wd'])
    for x in (-22, 20): v.put(box(v, x, x+3, -14, 15, 8, 11), w*0.8); v.line((x+1, -12, 0), (x+1, -9, 9), w*0.8, 1.2); v.line((x+1, 13, 0), (x+1, 9, 9), w*0.8, 1.2)
    u = np.abs(v.X/38.0); hb = 15*(1-np.clip(u, 0, 1)**2.4); z = v.Z-11; hh = 14*np.sqrt(np.clip(1-(v.Y/np.maximum(hb, 0.1))**2, 0, 1))*(1-0.25*u)
    v.put((u < 1) & (np.abs(v.Y) <= hb) & (z >= 0) & (z <= hh), V.planks((150, 92, 58), 3, 24)); v.line((-37, 0, 13), (37, 0, 13), (90, 58, 40), 1.2); v.put((u < 0.96) & (np.abs(v.Y) < 1.2) & (z >= hh-1) & (z <= hh+1.5) & (hb > 1), (92, 58, 40))
    v.put((np.abs(v.X-10) < 5) & (np.abs(v.Y-8) < 6) & (z <= hh+0.3) & (z > hh-2) & (np.abs(v.Y) <= hb), (196, 168, 116))
    return v
def post(t):
    """a tarred mooring post: iron fire basket on top, a coil of rope and an iron ring where ships are made fast"""
    v = Vox(30, 26, 76, 0); w = np.array(t['wd'])*1.05; v.put(((v.X-0.5)/6.5)**2+((v.Y-0.5)/6.0)**2+(v.Z/5.0)**2 < 1, rockc(np.array(t['st'])*0.8))
    v.put(box(v, -1.5, 2.5, -1.5, 2.5, 3, 44), boards(w, 2))
    for z in (9, 40): v.put(box(v, -2.4, 3.4, -2.4, 3.4, z, z+2), IRON)
    for i in range(4): v.put((np.abs(np.hypot(v.X-0.5, v.Y-0.5)-3.5) < 1.0) & (np.abs(v.Z-22-i*1.9) < 0.95), np.array((172, 138, 90))*(0.72+0.28*(i % 2)))
    v.line((3.5, 3, 22), (4.2, 3.4, 14), (150, 120, 78), 0.7)
    # the cresset
    for a in np.linspace(0, 2*np.pi, 7)[:-1]+0.26: v.line((0.5+1.6*np.cos(a), 0.5+1.6*np.sin(a), 43), (0.5+4.6*np.cos(a), 0.5+4.6*np.sin(a), 52), IRON, 0.55)
    q = np.hypot(v.X-0.5, v.Y-0.5); v.put((np.abs(q-4.6) < 0.8) & (np.abs(v.Z-51) < 0.7), (74, 66, 70))
    v.put((q < 0.9+(v.Z-44)*0.38) & (v.Z >= 44) & (v.Z < 50), (214, 74, 28), True); v.put((q < 0.6+(v.Z-44)*0.42) & (v.Z >= 47) & (v.Z < 50) & (h3(v.X, v.Y, v.Z) > 0.5), (255, 150, 50), True)
    flame(v, 0.5, 0.5, 50, 1.15, 3); return v
def townlamp(t):
    """village and town light: a crooked timber post with an arm, and a horn lantern in an iron cage on a chain"""
    v = Vox(30, 20, 66, 0); w = np.array((92, 66, 48.)); v.put(((v.X+4)/6.0)**2+(v.Y/5.0)**2+(v.Z/4.0)**2 < 1, rockc((92, 88, 86)))
    v.line((-4, 0, 0), (-4.6, 0, 42), w, 1.7); v.line((-7, 0, 38), (6.5, 0, 40), w*0.9, 1.2); v.line((-4, 0, 31), (2, 0, 39), w*0.8, 0.8); v.put(box(v, -7, -2, -2.4, 2.8, 34, 35.5), IRON)
    v.line((5, 0, 39), (5, 0, 35), IRON, 0.6); v.put((np.abs(v.X-5)+np.abs(v.Y) <= 4.4-(v.Z-32)*1.1) & (v.Z >= 32) & (v.Z < 36), IRON); v.put(box(v, 2, 9, -3, 4, 22, 24), IRON)
    v.put(box(v, 2.6, 8.4, -2.4, 3.4, 24, 32), (255, 186, 84), True); v.put(box(v, 4.4, 6.6, 1, 3.6, 25, 30), (255, 232, 160), True)
    for x in (2, 8):
        for y in (-3, 3): v.put(box(v, x, x+1, y, y+1, 22, 33), IRON)
    return v
# ------------------------------------------------------------------ the lost isle
def temple():
    v = Vox(236, 110, 210, 0); s = (84, 92, 116); n = noise3(v, 14, 4)
    for i in range(6): v.put(box(v, -92+i*4, 93-i*4, -44, 48-i*5, i*4, i*4+4), stone(np.array(s)*(0.85+0.04*i), 14, 4))
    v.put(box(v, -78, 79, -44, 8, 24, 116), stone(s, 16, 8))
    for sg in (-1, 1):       # flanking towers, one of them broken
        x = sg*90; top = 150 if sg < 0 else 118
        m = box(v, x-17, x+18, -36, 14, 0, 200) & (v.Z < top+(n-0.5)*(12 if sg < 0 else 60)); v.put(m, stone(np.array(s)*0.94, 12, 7))
        for z in (52, 90): v.put(box(v, x-19, x+20, -38, 16, z, z+5) & (v.Z < top-8), np.array(s)*1.15)
        v.put(box(v, x-2, x+3, 13, 15, 62, 80), TEAL, True)
    tp = 116+44*(1-np.abs(v.X)/84.0); v.put((np.abs(v.X) < 84) & (v.Y >= -40) & (v.Y < 14) & (v.Z >= 116) & (v.Z < tp), stone(np.array(s)*1.05, 16, 8))
    v.put((np.abs(v.X) < 88) & (v.Y >= -42) & (v.Y < 18) & (v.Z >= tp-1) & (v.Z < tp+5) & (v.Z > 114), np.array(s)*1.25); v.put(box(v, -84, 85, 8, 18, 110, 117), np.array(s)*1.2)
    r = np.hypot(v.X, v.Z-100); v.put((r < 25) & (v.Y >= 6) & (v.Y < 17), np.array(s)*1.2); mo = (r < 20) & (v.Y >= 10) & (v.Y < 18.5); v.put(mo, (24, 30, 48)); cres = mo & (np.hypot(v.X-8, v.Z-104) > 15); v.put(cres, (190, 255, 240), True)
    for x in (-66, -44, 44, 66):
        ht = 110 if x != 66 else 74
        v.put(cyl(v, x, 18, 7, 24, ht) & (v.Z < ht-4+n*8), lambda X, Y, Z: np.array(s)[None]*1.12*(0.8+0.25*(np.sin(np.arctan2(Y-18, X-x)*9) > 0)+0.1*h3(X, Y, Z))[:, None])
        for z in (24, ht-6): v.put(box(v, x-9, x+10, 9, 28, z, z+6) & (v.Z < ht), np.array(s)*1.2)
    dm = (np.abs(v.X) <= 21) & (v.Z >= 24) & (v.Z < 74-np.abs(v.X)**2/40.0)
    v.put((np.abs(v.X) <= 27) & (v.Z >= 24) & (v.Z < 82-np.abs(v.X)**2/60.0) & (v.Y >= 6) & (v.Y < 14), stone(np.array(s)*1.2, 8, 8)); v.put(dm & (v.Y >= 8) & (v.Y < 15), stone((44, 50, 70), 21, 12, 0.15)); v.put(dm & (np.abs(v.X) < 1) & (v.Y >= 8) & (v.Y < 15.5), (14, 16, 26))
    rr = np.hypot(v.X, v.Z-48); g = dm & (v.Y >= 13) & (v.Y < 16) & ((np.abs(rr-13) < 1.1) | ((rr < 8) & (np.hypot(v.X-3, v.Z-50) > 6.5)) | ((np.abs(np.abs(v.X)-17) < 1.2) & (v.Z % 7 < 4) & (h3(v.Z/7, v.X > 0, 2) > 0.2))); v.put(g, TEAL, True)
    iv = v.m & (v.Y > 5) & (n > 0.60) & (h3(v.X/2, v.Z/3, 5) > 0.35) & ~v.e; v.c[iv] = (np.array((48, 82, 62))*(0.7+0.6*h3(v.X, v.Z, 1)[iv])[:, None]).astype(np.uint8)
    return v
def face():
    v = Vox(140, 130, 150, 0); n = noise3(v, 11, 8); st = rockc((108, 118, 116), 0.18)
    X, Y, Z = v.X*1.0, v.Y*1.0, v.Z*1.0; Xr = X*0.985+Z*0.17-8; Zr = Z*0.985-X*0.17
    hd = (Xr/44.0)**2+((Y+8)/34.0)**2+((Zr-54)/60.0)**2 <= 1+0.05*(n-0.5); v.put(hd, st)
    v.put(((Xr/49.0)**2+((Y+8)/39.0)**2 < 1) & (Zr > 88) & (Zr < 104+(n-0.5)*8), stone((96, 104, 112), 12, 6))                    # a crown band
    for i in range(-3, 4): v.put((np.abs(Xr-i*13) < 4) & (np.abs(Y+8-np.sqrt(max(0, 1-(i*13/49.0)**2))*36) < 5) & (Zr >= 100) & (Zr < 118-abs(i)*2+(n-.5)*12), stone((104, 112, 120), 6, 5))
    f = -8+34*np.sqrt(np.clip(1-(Xr/44.0)**2-((Zr-54)/60.0)**2, 0, 1))                                                          # the surface of the face
    for s in (-1, 1):
        sk = (((Xr-s*18)/12.5)**2+((Zr-64)/8.0)**2 < 1) & (Y > f-5); v.cut(sk)
        v.put(sk & (Y < f-2) | (((Xr-s*18)/11.0)**2+((Zr-62)/5.5)**2 < 1) & (Y > f-6) & (Y < f+0.5), rockc((92, 100, 104)))
        v.put((np.abs(Xr-s*18) < 11) & (np.abs(Zr-59.5-((Xr-s*18)/9.0)**2) < 1.2) & (Y > f-6) & (Y < f+1.6), (20, 24, 32))                 # closed lids
        v.put((np.abs(Xr-s*18) < 15) & (np.abs(Zr-75+((Xr-s*14)/10.0)**2) < 3.2) & (Y > f-6) & (Y < f+6), st)                        # brows
        v.put(((Xr-s*47)/6.0)**2+((Y+8)/9.0)**2+((Zr-60)/19.0)**2 < 1, st)
    v.put((np.abs(Xr) < 4+(74-Zr)*0.12) & (Zr > 42) & (Zr < 76) & (Y > f-6) & (Y < f+3+(76-Zr)*0.33), st)
    v.put((np.abs(Xr) < 15-np.abs(Zr-29)*0.6) & (np.abs(Zr-29) < 6) & (Y > f-5) & (Y < f+4), rockc((102, 110, 110), .1)); v.put((np.abs(Xr) < 14) & (np.abs(Zr-29) < 0.9) & (Y > f-5) & (Y < f+4.8), (20, 24, 32))
    ck = np.abs(noise3(v, 15, 21)-0.5) < 0.012; g = v.m & ck & (Y > 0) & (Xr > 4); v.c[g] = TEAL; v.e[g] = True
    for s in (-1, 1):
        g = (np.abs(Xr-s*18-1) < 1) & (Zr < 58) & (Zr > 34) & (Y > f-3) & (Y < f+1.2); v.put(g, TEAL, True)                       # it has been weeping light
    v.put((X/64.0)**2+((Y+2)/50.0)**2+(Z/16.0)**2 <= 0.85+0.4*(n-0.5), rockc((66, 74, 62), 0.55)); return v
def tree():
    v = Vox(210, 150, 226, 0); n = noise3(v, 12, 2); rg = np.random.default_rng(12)
    bark = rockc((62, 48, 70)); r = 12+20*np.exp(-v.Z/16.0); cx = 8*np.sin(v.Z/26.0)
    a = np.arctan2(v.Y, v.X-cx); v.put((np.hypot(v.X-cx, v.Y) <= r*(1+0.22*np.sin(a*5+v.Z/9.0))) & (v.Z < 122), bark)
    tips = []
    for k in range(11):
        an = k*2.4+0.4; z0 = 78+k*4; L = rg.uniform(46, 80); p = np.array([8*np.sin(z0/26.0), 0, z0], float); d = np.array([np.cos(an), np.sin(an)*0.7, 0.62])
        for i in range(10): q = p+d*L/10; v.line(p, q, (58, 44, 66), 4.2-0.33*i); d += [0, 0, 0.05]; d[:2] += rg.normal(0, .12, 2); p = q
        tips.append(p)
    tips.append(np.array([6, 0, 168.]))
    for i, p in enumerate(tips):
        for j in range(3):
            c = p+rg.normal(0, 13, 3)*[1.2, 0.9, 0.55]; R = rg.uniform(17, 27)
            m = ((v.X-c[0])/R)**2+((v.Y-c[1])/(R*0.85))**2+((v.Z-c[2])/(R*0.62))**2 <= 1+1.5*(n-0.5); m &= h3(v.X/3, v.Y/3, v.Z/2) > 0.2
            bc = np.array([(30, 122, 128), (74, 66, 156), (38, 146, 134), (104, 74, 176)][(i+j) % 4], float)
            v.put(m, lambda X, Y, Z: bc[None]*(0.55+0.75*h3(X/2, Y/2, Z/2)+0.012*(Z-c[2]))[:, None])
            sp = m & (h3(v.X/2, v.Y/2, v.Z/2+9) > 0.955); v.c[sp] = (150, 255, 236) if (i+j) % 2 else (212, 168, 255); v.e[sp] = True
        for _ in range(4):
            q = p+rg.normal(0, 13, 3)*[1.3, 1, 0]; ln = rg.uniform(24, 58)
            for z in range(int(ln)):
                if z % 5 != 4: v.line((q[0]+np.sin(z/7)*1.5, q[1]+10, q[2]-10-z), (q[0]+np.sin(z/7)*1.5, q[1]+10, q[2]-10-z), (60, 170, 160) if z % 3 else (150, 255, 236), 0.6, z % 3 == 0)
    g = v.m & (v.Z < 105) & (np.abs(noise3(v, 13, 31)-0.5) < 0.022) & (v.Y > 0); v.c[g] = (120, 240, 220); v.e[g] = True
    return v
def mono():
    v = Vox(50, 40, 100, 0); n = noise3(v, 8, 6); w = 15-3*v.Z/84.0; top = 84-np.abs(v.X+5)*0.7+(n-.5)*6
    v.put((np.abs(v.X) < w) & (np.abs(v.Y) < 8) & (v.Z < top), rockc((78, 86, 108), 0.14)); v.put(((v.X/22.0)**2+(v.Y/15.0)**2+(v.Z/8.0)**2) < 0.9+0.5*(n-.5), rockc((66, 76, 70), .4))
    r = np.hypot(v.X, v.Z-60); g = (v.Y >= 7) & (v.Y < 9) & (((r < 8) & (np.hypot(v.X-3.5, v.Z-62) > 6.6)) | ((np.abs(v.X) < 7) & (v.Z > 14) & (v.Z < 46) & (v.Z % 7 < 4.5) & (h3((v.X+20)/2, v.Z/1.5, 1) > 0.5) & (np.abs(v.X) > 0.5))); v.put(g & (v.Z < top), TEAL, True); return v
def wreck():
    v = V.build(206, 62, True); n = noise3(v, 12, 9); X, Y, Z = v.X, v.Y, v.Z
    v.cut(((X > -14) & (X < 22) & (Z > 1+n*9)) | (X > 74+n*22) | ((Z > 7+n*34) & (n > 0.42)) | (n > 0.74)); v.e[:] = False
    v.c = (v.c*0.72+np.array((16, 22, 20))).astype(np.uint8)
    for x in range(-12, 22, 7):
        for s in (-1, 1): v.line((x, s*24, 0), (x, s*30, 14+((x*7) % 11)), (84, 60, 46), 1.3)
    return v
def arch():
    v = Vox(440, 150, 300, 0); K = 1.55; keep = (v.X, v.Y, v.Z); v.X, v.Y, v.Z = v.X/K, v.Y/K, v.Z/K
    ln0 = v.line; v.line = lambda a, b, c, r=0.6, emit=False: ln0([q*K for q in a], [q*K for q in b], c, r*K, emit)
    n = noise3(v, 17, 5); n2 = noise3(v, 7, 6); X, Y, Z = v.X, v.Y, v.Z
    m = ((X/128.0)**2+((Y+8)/36.0)**2+(Z/(150+30*np.sin(X/30.0)))**2 < 1+0.55*(n-0.5)+0.2*(n2-.5)); v.put(m, rockc((74, 82, 92), 0.12))
    hole = (np.abs(X) < 46) & (Z < 98-(X**2)/42.0) & (Y > -14); v.cut(hole); v.put((np.abs(X) < 52) & (Z < 106-(X**2)/46.0) & (Y > -20) & (Y <= -14), (8, 10, 16)); 
    ring = (np.abs(X) < 56) & (Z < 112-(X**2)/46.0) & ~((np.abs(X) < 46) & (Z < 98-(X**2)/42.0)) & (Y > 0) & (Y < 34); v.put(ring, stone((108, 114, 124), 11, 9))
    for s in (-1, 1):           # the drowned kings
        cx = s*80; v.put(box(v, cx-19, cx+20, 0, 42, 0, 14), stone((96, 102, 112), 12, 7)); b = ((X-cx)/(15+0.05*(60-Z)))**2+((Y-20)/14.0)**2 < 1
        v.put(b & (Z >= 14) & (Z < 78), lambda X, Y, Z: np.array([112., 118, 126])[None]*(0.72+0.3*(np.sin((X-cx)*0.9) > 0)+0.1*h3(X, Y, Z))[:, None]); v.put(((X-cx)/21.0)**2+((Y-19)/13.0)**2+((Z-74)/11.0)**2 < 1, rockc((116, 122, 130)))
        v.put(((X-cx)/9.0)**2+((Y-22)/9.0)**2+((Z-94)/12.0)**2 < 1, rockc((126, 132, 138))); v.put((np.hypot(X-cx, Y-22) < 10) & (Z >= 101) & (Z < 106+4*(np.sin(np.arctan2(Y-22, X-cx)*6) > 0)), (150, 132, 84)); v.put((np.abs(np.abs(X-cx)-3.5) < 1.6) & (Y > 26) & (Y < 33) & (np.abs(Z-95) < 1.2) & v.m, TEAL, True)
        v.line((cx, 36, 14), (cx, 36, 82), (90, 92, 100), 1.8); v.put(box(v, cx-9, cx+10, 34, 38, 66, 70), (90, 92, 100))
        lamp(v, s*50, 36, 60, 4)
    v.X, v.Y, v.Z = keep
    return v
def crystal():
    v = Vox(80, 50, 90, 0); rg = np.random.default_rng(3); v.put((v.X/34.0)**2+(v.Y/20.0)**2+(v.Z/10.0)**2 < 1, rockc((60, 58, 78)))
    for x, y, h, tx, r, c in ((0, 0, 74, 0.05, 8, 0), (-14, 3, 50, -0.3, 6, 1), (14, 4, 54, 0.28, 6, 0), (-24, 8, 28, -0.5, 4, 0), (24, 8, 30, 0.45, 4, 1), (5, 12, 26, 0.1, 5, 1)):
        q = np.maximum(np.abs(v.X-x-tx*v.Z), 0.86*np.abs(v.Y-y)+0.5*np.abs(v.X-x-tx*v.Z)); w = r*np.clip((h-v.Z)/(h*0.3), 0, 1); bc = np.array([(60, 200, 190), (140, 90, 220)][c], float)
        v.put((q < w), lambda X, Y, Z: bc[None]*(0.55+0.5*((X-x-tx*Z) < -r*0.2)+0.35*Z/h)[:, None], True)
    return v
def shroom():
    v = Vox(80, 50, 76, 0)
    for x, y, h, r in ((-6, -4, 54, 22), (20, 4, 34, 14), (-26, 6, 28, 12), (6, 14, 18, 9), (30, 14, 13, 6)):
        v.put(np.hypot(v.X-x-2*np.sin(v.Z/9.0), v.Y-y) < 2.5+r*0.10+2*np.exp(-v.Z/5.0), (170, 178, 190)) if False else v.put((np.hypot(v.X-x, v.Y-y) < 2.0+r*0.12+2*np.exp(-v.Z/5.0)) & (v.Z < h), (150, 164, 184))
        q = np.hypot(v.X-x, v.Y-y)/r; z = v.Z-h; m = (q <= 1) & (z >= -2) & (z <= r*0.62*np.sqrt(np.clip(1-q*q, 0, 1)))
        v.put(m, lambda X, Y, Z: np.array([40., 96, 190])[None]*(0.7+0.03*(Z-h)+0.12*h3(X/2, Y/2))[:, None]); v.put(m & (h3((v.X-x)/3.5, (v.Y-y)/3.5, r) > 0.74), (130, 236, 255), True); v.put((q <= 1.0) & (q > 0.86) & (np.abs(z+1) < 1.1), (110, 226, 255), True)
    return v

def snowcap(S):
    p, n, c, e = S; k = np.clip((n[:, 2]-0.45)*3, 0, 1)*(~e); w = np.array([222, 232, 246.])*(0.9+0.1*h3(p[:, 0]/2, p[:, 1]/2))[:, None]
    return p, n, c*(1-k[:, None])+w*k[:, None], e
def render(name, v, snow=False, th=0.0):
    S = surf(v)
    if snow: S = snowcap(S)
    W = v.sh[0]+40; H = int(v.sh[1]*0.6+v.sh[2]*0.98)+30; ox = v.o[0]+20; oy = H-int(v.sh[1]*0.55*0.5)-10
    if th: W = H = 340; ox = 170; oy = 230
    c, a, z, em = draw(S, th, W, H, ox, oy); im = finish(c, a, em, z)
    from scipy import ndimage
    lb, nl = ndimage.label(im[..., 3] > 0, np.ones((3, 3)))
    if nl > 1:
        sz = ndimage.sum(im[..., 3] > 0, lb, range(1, nl+1))
        for q in range(nl):
            if sz[q] < sz.max()*0.03: im[lb == q+1] = 0
    ys, xs = np.where(im[..., 3] > 0); x0, x1, y0, y1 = xs.min(), xs.max()+1, ys.min(), ys.max()+1
    Image.fromarray(im[y0:y1, x0:x1]).save(OUT+name+'.png'); r = {'w': int(x1-x0), 'h': int(y1-y0), 'ax': int(ox-x0), 'ay': int(oy-y0)}
    if em.any():
        g = im.copy(); g[~em] = 0; Image.fromarray(g[y0:y1, x0:x1]).save(OUT+name+'_glow.png'); r['glow'] = 1
    return r
if __name__ == '__main__':
    J = {}
    only = sys.argv[1:]
    if only and only[0] == 'harbour':          # just the four lands' harbour pieces that carry fire
        J = json.load(open(OUT+'props.json'))
        for t, d in TH.items():
            if t == 'desert': continue
            for f in (lighthouse, warehouse, tavern, crane, post): J['%s_%s' % (f.__name__, t)] = render('%s_%s' % (f.__name__, t), f(d), d['snow'])
        json.dump(J, open(OUT+'props.json', 'w'))
        OUT = 'assets/env/'; print('lamppost', render('lamppost', townlamp(TH['town']))); sys.exit()
    if only: J = json.load(open(OUT+"props.json"))
    for t, d in ({} if only else {k: v for k, v in TH.items() if k != 'desert'}).items():
        for f in (lighthouse, warehouse, tavern, crane, cargo, rack, boatrep, post): J['%s_%s' % (f.__name__, t)] = render('%s_%s' % (f.__name__, t), f(d), d['snow'])
    for f in [q for q in (temple, face, tree, mono, arch, crystal, shroom) if not only or q.__name__ in only]: J[f.__name__] = render(f.__name__, f())
    V.KY, V.KZ = 0.84, 0.80
    J['wreck0'] = render('wreck0', wreck(), th=0.5); J['wreck1'] = render('wreck1', wreck(), th=3.7)
    json.dump(J, open(OUT+'props.json', 'w'))
