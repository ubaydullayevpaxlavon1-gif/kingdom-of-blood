#!/usr/bin/env python3
"""Outposts: nine peoples, each with its own palisade, towers, huts, hall and place of worship.
Voxel models -> one atlas per style (assets/outpost/<style>.png) and kit.json. x right, y toward the camera, z up."""
import sys, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import sea_vox as S
from sea_vox import Vox, h3, surf, draw, finish, stone, boards, shingle, rockc, box, cyl, noise3, gable, gable_f, win, flame, torch, IRON, WARM, snowcap
import ship_vox as V
from PIL import Image
KY, KZ = 0.55, 0.95; V.KY, V.KZ = KY, KZ
OUT = 'assets/outpost/'; os.makedirs(OUT, exist_ok=True)
A = np.array
ST = {   # wall kind, wood, roof, roof kind, stone, cloth, fire, extras
 'bandit': dict(wall='log', wd=(92, 64, 46), rf=(82, 56, 52), rk='plank', st=(104, 98, 94), cl=(140, 28, 32), sp='stocks', snow=0, moss=0),
 'witch':  dict(wall='crook', wd=(74, 58, 54), rf=(78, 66, 60), rk='shingle', st=(98, 92, 112), cl=(104, 38, 74), sp='cauldron', snow=0, moss=.24),
 'orc':    dict(wall='bone', wd=(104, 70, 44), rf=(122, 92, 62), rk='hide', st=(104, 96, 84), cl=(150, 70, 30), sp='totem', snow=0, moss=.06),
 'dead':   dict(wall='stone', wd=(62, 56, 64), rf=(64, 66, 92), rk='shingle', st=(92, 92, 108), cl=(52, 96, 96), sp='crypt', snow=0, moss=.12),
 'frost':  dict(wall='log', wd=(94, 78, 72), rf=(74, 88, 112), rk='shingle', st=(122, 134, 150), cl=(54, 104, 150), sp='icethrone', snow=1, moss=0),
 'ronin':  dict(wall='bamboo', wd=(80, 50, 40), rf=(52, 62, 70), rk='shingle', st=(112, 112, 110), cl=(170, 40, 40), sp='torii', snow=0, moss=.05),
 'demon':  dict(wall='basalt', wd=(70, 46, 42), rf=(66, 44, 46), rk='hide', st=(66, 56, 62), cl=(178, 60, 24), sp='lavaaltar', snow=0, moss=0),
 'pirate': dict(wall='drift', wd=(118, 104, 88), rf=(140, 118, 76), rk='thatch', st=(110, 116, 112), cl=(34, 34, 42), sp='wreckhut', snow=0, moss=.1),
 'zealot': dict(wall='iron', wd=(76, 50, 44), rf=(96, 34, 38), rk='shingle', st=(112, 102, 102), cl=(126, 20, 30), sp='pyre', snow=0, moss=0)}

def wood(t, k=1.0, w=4):
    f = boards(A(t['wd'])*k, w)
    if not t['moss']: return f
    def g(X, Y, Z):
        c = f(X, Y, Z); m = (h3(X/3, Y/3, Z/3) < t['moss']*0.7)[:, None]; return np.where(m, c*0.35+A([62, 80, 46])*0.6, c)
    return g
def logc(base):
    base = A(base, float)
    def f(X, Y, Z): return base[None]*(0.74+0.30*h3(np.floor(X/2), np.floor(Z/9), 4)+0.12*h3(X, Y, Z/3))[:, None]
    return f
def roofc(t):
    b = A(t['rf'], float)
    if t['rk'] == 'plank':
        def f(X, Y, Z):
            q = np.floor(X/5); k = 0.76+0.36*h3(q, 7)+0.08*h3(X, np.floor(Z/4), 3); k = np.where(X % 5 < 1, k*0.58, k); k = np.where(h3(q, np.floor(Z/9), 2) > .95, k*.55, k); return b[None]*k[:, None]
    elif t['rk'] == 'hide':
        def f(X, Y, Z):
            q = np.floor((X+Z*.4)/13); r = np.floor((Z-X*.15)/9); k = 0.72+0.42*h3(q, r)+0.08*h3(X, Y, Z); e = ((X+Z*.4) % 13 < 1) | ((Z-X*.15) % 9 < 1); k = np.where(e & (h3(X/2, Z/2) > .3), k*.55, k); return b[None]*k[:, None]
    elif t['rk'] == 'thatch':
        def f(X, Y, Z): return b[None]*(0.66+0.5*h3(X, np.floor(Z/7), 3)*(0.6+0.4*((Z % 7)/7)))[:, None]
    else:
        g = shingle(b)
        def f(X, Y, Z):
            c = g(X, Y, Z)
            if t['moss']: m = (h3(X/4, Y/4, Z/3) < t['moss'])[:, None]; c = np.where(m, c*0.35+A([66, 84, 48])*0.62, c)
            return c
    return f
def roof(v, t, x0, x1, y0, y1, z, h, over=5):
    ym = (y0+y1)/2.; hd = (y1-y0)/2.+over; dz = h*(1-np.abs(v.Y-ym)/hd)
    if t['wall'] == 'bamboo': dz = dz+np.clip(np.abs(v.Y-ym)/hd-.6, 0, 1)*8+np.clip(np.abs(v.X-(x0+x1)/2)/((x1-x0)/2+over)-.72, 0, 1)*14      # upturned eaves
    m = (v.X >= x0-over) & (v.X < x1+over) & (np.abs(v.Y-ym) <= hd) & (v.Z >= z+dz-4) & (v.Z <= z+dz)
    if t['wall'] in ('crook', 'drift'): m &= ~((h3(np.floor(v.X/7), np.floor(v.Z/6), 11) > .93) & (v.Y > ym))                       # holes
    v.put(m, roofc(t)); v.put((v.X >= x0-over) & (v.X < x1+over) & (np.abs(v.Y-ym) < 2) & (np.abs(v.Z-(z+dz)) <= 1.6), A(t['wd'])*0.7)
    if t['wall'] == 'bone':
        for s in (x0-over, x1+over): v.line((s, ym, z+h-2), (s, ym-9, z+h+9), (214, 204, 176), 1.2); v.line((s, ym, z+h-2), (s, ym+9, z+h+9), (214, 204, 176), 1.2)
def wallsof(t): return stone(A(t['st'])*.95, 9, 5) if t['wall'] in ('stone', 'basalt', 'iron') else wood(t, 1.12, 5)
def door(v, t, x, y, h=20, w=6):
    v.put(box(v, x-w-2, x+w+3, y-1, y+1.4, 0, h+3), A(t['wd'])*.62); v.put(box(v, x-w, x+w+1, y, y+2, 0, h), boards(A(t['wd'])*.95, 3))
    for z in (4, h-5): v.put(box(v, x-w, x+w+1, y, y+2.6, z, z+1.5), IRON)
def hut(t, L, D, H, R, seed=1):
    v = Vox(L+30, D+34, H+R+34, 0); x = L/2.; y = D/2.; v.put(box(v, -x, x, -y, y, 0, H), wallsof(t)); v.put(box(v, -x-1, x+1, -y-1, y+1, 0, 4), stone(A(t['st'])*.8, 7, 4))
    for s in (-x, x-3): v.put(box(v, s, s+3.5, y-1.5, y+1.8, 0, H), A(t['wd'])*.66)
    roof(v, t, -x, x, -y, y, H, R)
    gx = -L*.2 if seed % 2 else L*.18; door(v, t, gx, y, min(20, H-4)); win(v, -gx*1.35, y, 9, 4, 7)
    if L > 56: win(v, gx-18 if gx < 0 else gx+18, y, 9, 3, 7)
    if t['wall'] == 'bone': skull(v, gx, y+3, H-1, 3)
    return v, L, D
def skull(v, x, y, z, r):
    v.put(((v.X-x)/r)**2+((v.Y-y)/r)**2+((v.Z-z)/r)**2 <= 1, (218, 208, 182)); v.put((np.abs(v.X-x) < r*.6) & (np.abs(v.Y-y-r*.2) < r*.7) & (v.Z >= z-r*1.5) & (v.Z < z-r*.4), (196, 184, 156))
    for s in (-1, 1): v.put((v.X-x-s*r*.42)**2+(v.Z-z+r*.05)**2+((v.Y-y-r*.8)*.6)**2 <= (r*.36)**2, (28, 18, 22))
def spike(v, x, y, h, r, col, lean=(0, 0)):
    k = np.clip(v.Z/h, 0, 1); tip = np.clip((h-v.Z)/(r*2.6), 0, 1); v.put(((v.X-x-lean[0]*k)**2+(v.Y-y-lean[1]*k)**2 <= (r*tip)**2) & (v.Z >= 0) & (v.Z < h), col)
def fence(v, t, pts, front=True):
    """the ring wall, stake by stake"""
    w = t['wall']; wd = A(t['wd'], float)
    if w in ('stone', 'iron'):
        xs = [p[0] for p in pts]; ys = [p[1] for p in pts]; m = box(v, min(xs)-3, max(xs)+3, min(ys)-3, max(ys)+3, 0, 19); n = noise3(v, 9, 5)
        v.put(m & (v.Z < (15+n*7 if w == 'stone' else 17)), stone(t['st'], 8, 5))
        if w == 'iron': v.put(box(v, min(xs)-4, max(xs)+4, min(ys)-4, max(ys)+4, 17, 19), A(t['st'])*1.15)
        for i, p in enumerate(pts):
            if w == 'iron' or i % 2 == 0: v.line((p[0], p[1], 15), (p[0], p[1], 31-(i % 2)*3), IRON, .75); v.put((np.abs(v.X-p[0])+np.abs(v.Y-p[1]) <= np.clip(35-(i % 2)*3-v.Z, 0, 2)) & (v.Z > 29-(i % 2)*3), (96, 88, 94))
        return
    for i, p in enumerate(pts):
        a, b, c = h3(A([p[0]]), A([p[1]]), 1)[0], h3(A([p[0]]), A([p[1]]), 2)[0], h3(A([p[0]]), A([p[1]]), 3)[0]
        if w == 'basalt': spike(v, p[0], p[1], 20+a*18, 3.6+b*1.2, rockc(t['st']), ((b-.5)*8, (c-.5)*5)); 
        elif w == 'bamboo': v.put(cyl(v, p[0], p[1], 2.3, 0, 27+(i % 2)*2), logc((128, 132, 84) if a > .3 else (146, 134, 86))); 
        elif w == 'drift': spike(v, p[0], p[1], 17+a*13, 2.9, logc(wd*(.8+.35*c)), ((b-.5)*7, (c-.5)*4))
        elif w == 'crook': spike(v, p[0], p[1], 18+a*13, 2.7, logc(wd*(.8+.3*c)), ((b-.5)*6, (c-.5)*4))
        elif w == 'bone' and i % 4 == 2: v.line((p[0], p[1], 0), (p[0]+(b-.5)*4, p[1]+3, 18), (206, 196, 166), 1.8); v.line((p[0]+(b-.5)*4, p[1]+3, 18), (p[0]+(b-.5)*7, p[1]-1, 33), (222, 212, 186), 1.2)
        else: spike(v, p[0], p[1], 26+a*5, 3.1, logc(wd*(.86+.26*c)))
    if w == 'bamboo':
        for i in range(4, 28, 8): 
            for p in pts: v.put(cyl(v, p[0], p[1], 2.6, i, i+1), (92, 92, 58))
    if w != 'basalt':
        q0, q1 = pts[0], pts[-1]
        for z in (8, 18):
            if w == 'crook' and z == 18: continue
            off = 3 if abs(q1[0]-q0[0]) > abs(q1[1]-q0[1]) else 0; ox = 0 if off else 3
            v.line((q0[0]+ox, q0[1]+off, z), (q1[0]+ox, q1[1]+off, z+(2 if w in ('crook', 'drift') else 0)), wd*.62, 1.1)
def wallh(t, L=48, n=0):
    v = Vox(L+26, 30, 54, 0); st = 5.0 if t['wall'] not in ('stone', 'iron') else 6.0
    fence(v, t, [(-L/2+st/2+i*st+0*n, 0) for i in range(int(L/st)+1)]); return v, L, 10
def wallv(t, L=48):
    D = int(L/KY); v = Vox(34, D+22, 54, 0); st = 7.0 if t['wall'] not in ('stone', 'iron') else 9.0
    fence(v, t, [(0, -D/2+st/2+i*st) for i in range(int(D/st)+1)]); return v, 10, D
def tower(t):
    v = Vox(74, 64, 128, 0); w = A(t['wd']); P = 58
    if t['wall'] in ('stone', 'iron', 'basalt'):
        v.put(box(v, -17, 18, -15, 16, 0, P), stone(t['st'], 10, 6)); v.put(box(v, -21, 22, -19, 20, P-4, P+1), stone(A(t['st'])*.85, 8, 4))
        for i in range(-20, 21, 8):
            for y in (-18, 17): v.put(box(v, i-2.4, i+2.6, y, y+3, P, P+9), stone(A(t['st'])*1.05, 6, 4))
            for x in (-20, 18): v.put(box(v, x, x+3, i-2.4, i+2.6, P, P+9), stone(A(t['st'])*1.05, 6, 4))
        door(v, t, 0, 16, 19, 5)
    else:
        for x in (-17, 14):
            for y in (-14, 12): v.put(cyl(v, x+1.5, y+1.5, 3, 0, P+12), logc(w))
        for s in (-1, 1): v.line((s*16, 15, 6), (-s*16, 15, 50), w*.7, 1.2); v.line((s*16, -12, 6), (-s*16, -12, 50), w*.6, 1.1)
        v.put(box(v, -21, 22, -18, 19, P-3, P+1), wood(t, 1.15, 4)); 
        for i in range(-19, 21, 5): v.put(box(v, i, i+4, 16.5, 19, P, P+9), wood(t, .95, 4)); v.put(box(v, i, i+4, -18, -16, P, P+9), wood(t, .8, 4))
        for i in range(-16, 17, 5):
            for x in (-21, 19.5): v.put(box(v, x, x+2.4, i, i+4, P, P+9), wood(t, .88, 4))
        for z in range(4, P, 6): v.line((-8, -17, z), (0, -17, z), w*.8, .8)
    # the watch fire in the corner of the platform
    v.put(cyl(v, 13, -8, 1.4, P, P+10), IRON); v.put(cyl(v, 13, -8, 3.8, P+9, P+12), IRON); flame(v, 13, -7, P+12, 1.0, 4)
    return v, 40, 34
def gate(t):
    v = Vox(120, 40, 84, 0); w = A(t['wd'])
    for s in (-1, 1):
        x = s*34
        if t['wall'] in ('stone', 'iron', 'basalt'): v.put(box(v, x-6, x+7, -6, 7, 0, 50), stone(t['st'], 7, 5)); v.put(box(v, x-8, x+9, -8, 9, 48, 52), A(t['st'])*1.1); v.put(cyl(v, x+.5, .5, 4.5, 52, 55), IRON); flame(v, x+.5, 1.5, 55, 1.15, 3+s)
        else: v.put(cyl(v, x, 0, 4.4, 0, 54), logc(w)); v.put(cyl(v, x, 0, 5.2, 50, 53), IRON); torch(v, x, 7, 34, 1.0)
    if t['wall'] == 'bamboo':
        k = (v.X/52.)**2*7; v.put((np.abs(v.X) < 52) & (np.abs(v.Y) < 5) & (v.Z >= 56+k) & (v.Z < 62+k), (150, 40, 36)); v.put((np.abs(v.X) < 50) & (np.abs(v.Y) < 6) & (v.Z >= 62+k) & (v.Z < 64+k), (44, 40, 46)); v.put((np.abs(v.X) < 42) & (np.abs(v.Y) < 3) & (v.Z >= 44) & (v.Z < 48), (140, 38, 34))
    else:
        v.line((-44, 0, 52), (44, 0, 52), w*.85, 3.2); v.line((-40, 0, 45), (40, 0, 45), w*.7, 1.6)
        for x in (-18, 0, 18): v.line((x, 3, 48), (x, 3, 40), (150, 120, 80), .6); skull(v, x, 4, 36, 3.6 if x else 4.6)
    if t['wall'] == 'bone':
        for s in (-1, 1): v.line((s*34, 0, 50), (s*48, 0, 62), (222, 212, 186), 2.2); v.line((s*48, 0, 62), (s*42, 0, 78), (222, 212, 186), 1.4)
    return v, 0, 0
def hall(t):
    v = Vox(190, 100, 150, 0); x, y, H = 66, 30, 36
    v.put(box(v, -x-2, x+2, -y-2, y+2, 0, 6), stone(A(t['st'])*.8, 9, 5)); v.put(box(v, -x, x, -y, y, 4, H), wallsof(t))
    for i in range(-x, x+1, 22): v.put(box(v, i-2, i+2.5, y-1, y+2.4, 0, H), A(t['wd'])*.62)
    v.put(box(v, -x, x, y-1, y+2.4, H-4, H), A(t['wd'])*.62); roof(v, t, -x, x, -y, y, H, 46, 8)
    # the great porch
    gable_f(v, -24, 24, 8, y+15, H, 30, t['rf'], wood(t, 1.05, 4), 6); xm = np.abs(v.X); v.put((v.Y >= 8) & (v.Y < y+21) & (xm <= 30) & (np.abs(v.Z-(H+30*(1-xm/30.))+1.6) < 2.4), roofc(t))
    for s in (-1, 1): v.put(cyl(v, s*22, y+13, 3, 0, H), logc(A(t['wd'])*.9)); torch(v, s*30, y+5, 22, .9); win(v, s*46, y, 12, 4, 9)
    door(v, t, 0, y+1, 26, 9); v.put(box(v, -24, 25, y, y+16, 0, 3), stone(A(t['st'])*.9, 8, 3)); skull(v, 0, y+22, H+20, 5)
    if t['wall'] in ('bone', 'basalt'):
        for s in (-1, 1): v.line((s*6, y+20, H+24), (s*17, y+20, H+30), (222, 212, 186), 1.7); v.line((s*17, y+20, H+30), (s*18, y+20, H+42), (222, 212, 186), 1.1)
    v.put(box(v, 40, 52, -16, -6, H+20, H+58), stone(A(t['st'])*.8, 6, 5)); return v, 134, 66
def tent(t):
    v = Vox(86, 70, 70, 0); w = A(t['wd']); c = A(t['cl'], float)
    for x in (-30, 30):
        for y in (-18, 18): v.line((x, y, 0), (x, y, 30+(4 if y < 0 else 0)), w, 1.6)
    u = np.clip(np.abs(v.X)/32., 0, 1); q = np.clip(np.abs(v.Y)/21., 0, 1); sag = 38-9*u**1.6*1.0-7*q**2+3.0*np.sin(v.X*.32)*q; n = h3(np.floor(v.X/3), 1)
    v.put((np.abs(v.X) < 33) & (np.abs(v.Y) < 21) & (np.abs(v.Z-sag) < 1.3), lambda X, Y, Z: c[None]*(.72+.26*(np.sin(X*.32) > 0)+.16*h3(X, Y, Z))[:, None])
    v.put((np.abs(v.X) < 33) & (v.Y > 19) & (v.Y < 21.5) & (v.Z < sag) & (v.Z > sag-3-5*n), c*.62); v.line((0, 0, 0), (0, 0, 44), w*.9, 1.6)
    v.put(box(v, -24, -10, -8, 4, 0, 12), boards((132, 94, 58), 4)); v.put(cyl(v, 14, -2, 6, 0, 14), boards((116, 76, 48), 3)); v.put(cyl(v, 14, -2, 6.8, 3, 5), IRON); v.put(cyl(v, 14, -2, 6.8, 10, 12), IRON); v.put(((v.X-1)/11.)**2+((v.Y-9)/6.)**2+(v.Z/4.)**2 < 1, c*.5+30)
    return v, 60, 34
def cage(t):
    v = Vox(60, 50, 60, 0); v.put(box(v, -20, 21, -14, 15, 0, 3), wood(t, .9, 4)); v.put(box(v, -21, 22, -15, 16, 40, 43), IRON)
    for x in range(-20, 22, 6): 
        for y in (-14, 14): v.line((x, y, 2), (x, y, 41), (74, 70, 78), .9)
    for y in range(-14, 16, 7):
        for x in (-20, 20): v.line((x, y, 2), (x, y, 41), (66, 62, 70), .9)
    for z in (14, 28): v.line((-20, 14, z), (20, 14, z), (84, 80, 88), .8)
    v.put(box(v, -3, 4, 14, 17, 16, 23), (150, 116, 60)); return v, 42, 30
def cageopen(t):
    v = Vox(80, 60, 60, 0); v.put(box(v, -20, 21, -14, 15, 0, 3), wood(t, .9, 4)); v.put(box(v, -21, 22, -15, 16, 40, 43), IRON)
    for x in range(-20, 22, 6): v.line((x, -14, 2), (x, -14, 41), (74, 70, 78), .9)
    for y in range(-14, 16, 7):
        for x in (-20, 20): v.line((x, y, 2), (x, y, 41), (66, 62, 70), .9)
    for i in range(6): v.line((20+i*2, 14+i*2.6, 2), (20+i*2, 14+i*2.6, 39), (74, 70, 78), .9)
    for z in (3, 20, 38): v.line((20, 14, z), (31, 28, z), (84, 80, 88), .8)
    return v, 42, 30
def pit(t, lit=True):
    v = Vox(80, 80, 40, 0)
    for i in range(13):
        a = i*2*np.pi/13; r = 3.4*0+4.6+1.4*h3(A([i]), A([3]))[0]; x, y = 22*np.cos(a), 24*np.sin(a); v.put(((v.X-x)/r)**2+((v.Y-y)/r)**2+(v.Z/(r*1.15))**2 < 1, rockc(A(t['st'])*(.8+.35*h3(A([i]), A([9]))[0])))
    q = np.hypot(v.X, v.Y); v.put((q < 19) & (v.Z < 2), rockc((40, 32, 30)))
    for a in (.4, 1.5, 2.6): v.line((14*np.cos(a), 14*np.sin(a), 2), (-10*np.cos(a), -10*np.sin(a), 7), (78, 50, 36), 2.1)
    v.put((q < 9) & (v.Z >= 2) & (v.Z < 4), (206, 70, 28), True); flame(v, 0, 4, 4, 2.3, 2); flame(v, -8, 5, 3, 1.4, 5); flame(v, 8, 5, 3, 1.5, 8); return v, 46, 26
def crates(t):
    v = Vox(64, 44, 44, 0)
    for x, y, z, s in ((-22, -8, 0, 16), (-4, -9, 0, 15), (-15, -8, 15, 13)):
        m = box(v, x, x+s, y, y+s, z, z+s-1); v.put(m, boards((138, 98, 62), 4)); e = ((v.X-x < 2) | (x+s-v.X <= 2)).astype(int)+((v.Y-y < 2) | (y+s-v.Y <= 2))+((v.Z-z < 2) | (z+s-1-v.Z <= 2)); v.put(m & (e >= 2), (84, 58, 40))
    v.put(cyl(v, 19, 0, 6.5, 0, 16), boards((116, 76, 48), 3)); v.put(cyl(v, 19, 0, 7.2, 3, 5), IRON); v.put(cyl(v, 19, 0, 7.2, 11, 13), IRON); return v, 48, 20
def rack(t):
    v = Vox(60, 34, 48, 0); w = A(t['wd'])
    for x in (-22, 22): v.line((x, 4, 0), (x, -2, 30), w, 1.7); v.line((x, -7, 0), (x, -2, 30), w*.8, 1.4)
    v.line((-25, -1, 27), (25, -1, 27), w*.9, 1.5); v.line((-25, 3, 9), (25, 3, 9), w*.8, 1.3)
    for i, x in enumerate((-16, -8, 0, 8, 16)):
        v.line((x, 6, 1), (x, 1, 30), (96, 68, 46) if i % 2 else (150, 154, 166), .8); 
        if i % 2: v.put((np.abs(v.X-x-2) < 4) & (np.abs(v.Y-1) < 1.4) & (np.abs(v.Z-31) < 3.6), (156, 160, 172))
        else: v.put(box(v, x-3, x+4, .5, 3, 23, 25), (170, 130, 66)); v.line((x, 1, 25), (x, 0, 31), (90, 62, 44), .9)
    return v, 48, 12
def stakes(t):
    v = Vox(64, 40, 40, 0); w = A((214, 204, 176) if t['wall'] == 'bone' else t['st'] if t['wall'] in ('basalt', 'stone') else t['wd'], float)
    v.line((-24, 0, 11), (24, 0, 11), A(t['wd'])*.8, 1.8)
    for x in range(-20, 22, 10): v.line((x, -9, 0), (x+2, 11, 24), w*(.9+.02*(x % 7)), 1.5); v.line((x+4, 9, 0), (x+2, -9, 21), w*.75, 1.4)
    return v, 48, 12
def pole(t):
    v = Vox(30, 30, 104, 0); v.put(((v.X/9.)**2+(v.Y/9.)**2+(v.Z/6.)**2) < 1, rockc(t['st'])); v.line((0, 0, 2), (0, 0, 94), logc(t['wd']) if False else A(t['wd'])*1.05, 1.7); v.put((v.X**2+v.Y**2+(v.Z-96)**2) <= 7, (196, 160, 84)); v.line((0, 0, 90), (18*0+13, 0, 90), A(t['wd'])*.8, .9); return v, 12, 8
# ---- places of worship and pride
def sp_stocks(t):      # gallows
    v = Vox(90, 60, 100, 0); w = A(t['wd']); v.put(box(v, -30, 31, -16, 17, 12, 16), wood(t, 1.1, 5))
    for x in (-28, 26):
        for y in (-14, 13): v.put(box(v, x, x+3, y, y+3, 0, 12), w*.7)
    v.put(box(v, -24, -19, -3, 2, 16, 80), wood(t, 1, 3)); v.put(box(v, -26, 22, -2, 2, 76, 81), w); v.line((-20, 0, 60), (-4, 0, 77), w*.8, 1.4)
    v.line((8, 0, 76), (8, 0, 62), IRON, .8); v.put((np.hypot(v.X-8, v.Y) < 7.5*np.clip((64-v.Z)/6., 0, 1)) & (np.hypot(v.X-8, v.Y) > 7.5*np.clip((64-v.Z)/6., 0, 1)-1.6) & (v.Z > 57) & (v.Z < 64), IRON)      # an iron cage on a chain, long empty
    for a in np.linspace(0, 2*np.pi, 9)[:-1]: v.line((8+7*np.cos(a), 7*np.sin(a), 34), (8+7*np.cos(a), 7*np.sin(a), 58), (82, 78, 88), .8)
    v.put((np.hypot(v.X-8, v.Y) < 8) & (v.Z >= 32) & (v.Z < 34.5), IRON); v.put((np.abs(np.hypot(v.X-8, v.Y)-7.4) < 1) & (np.abs(v.Z-46) < 1), IRON); skull(v, 8, 2, 38, 3.4)
    for i in range(4): v.put(box(v, 31, 31+4*(i+1), -7, 8, 0, 12-i*3), wood(t, .9, 3))
    return v, 64, 32
def sp_cauldron(t):
    v = Vox(80, 80, 70, 0); q = np.hypot(v.X, v.Y)
    for i in range(12): a = i*np.pi/6; v.put(((v.X-19*np.cos(a))/5.)**2+((v.Y-20*np.sin(a))/5.)**2+(v.Z/5.5)**2 < 1, rockc(t['st']))
    for a in (.3, 1.4, 2.5): v.line((13*np.cos(a), 13*np.sin(a), 1), (-13*np.cos(a), -13*np.sin(a), 5), (78, 50, 38), 1.9)
    for x, s in ((-10, 1.0), (0, 1.2), (10, 1.0)): flame(v, x, 14, 3, s, x)
    R = 15.5*np.sqrt(np.clip(1-((v.Z-20)/14.)**2, 0, 1)); v.put((q < R) & (v.Z > 7) & (v.Z < 31), lambda X, Y, Z: A([50., 46, 58])[None]*(.8+.25*h3(X/3, Y/3, Z/3))[:, None]); v.put((np.abs(q-13.5) < 2.2) & (np.abs(v.Z-31) < 1.6), (84, 78, 92)); v.put((q < 12) & (v.Z >= 29.5) & (v.Z < 32), (190, 92, 236), True)
    r = np.random.default_rng(5)
    for _ in range(7): x, y = r.normal(0, 5, 2); v.put((v.X-x)**2+(v.Y-y)**2+(v.Z-32)**2 < r.uniform(3, 9), (226, 160, 255), True)
    return v, 42, 24
def sp_watertower(t):
    v = Vox(120, 110, 190, 0); w = A(t['wd']); q = np.hypot(v.X, v.Y); an = np.arctan2(v.Y, v.X)
    for sx in (-1, 1):
        for sy in (-1, 1): v.line((sx*32, sy*28, 0), (sx*22, sy*20, 82), logc(w) if False else w*(1.0 if sy > 0 else .75), 3.3)
    for z0, z1 in ((8, 42), (42, 78)):
        for s in (-1, 1): v.line((s*(31-z0*.12), 28-z0*.1, z0), (-s*(31-z1*.12), 28-z1*.1, z1), w*.72, 1.4)
    for z in (42,): v.line((-28, 24, z), (28, 24, z), w*.8, 1.8)
    v.put(box(v, -20, 21, -18, 12, 0, 40), wood(t, .8, 5)); door(v, t, 0, 12, 24, 6); win(v, 0, 13, 28, 3, 6)
    v.put((q < 42) & (v.Z >= 80) & (v.Z < 85), wood(t, 1.05, 5)); 
    for a in np.linspace(0, 2*np.pi, 25)[:-1]: v.line((40*np.cos(a), 40*np.sin(a), 85), (40*np.cos(a), 40*np.sin(a), 96), w*.85, 1.0)
    v.put((np.abs(q-40) < 1.4) & (np.abs(v.Z-96) < 1.2), w*.95); v.put((q < 31) & (v.Z >= 85) & (v.Z < 128), stone(t['st'], 11, 7)); 
    for z in (92, 118): v.put((np.abs(q-31) < 1.2) & (np.abs(v.Z-z) < 1.2), IRON)
    cz = v.Z-126; cn = (q <= 41*np.clip(1-cz/36., 0, 1)) & (q > 41*np.clip(1-cz/36., 0, 1)-6) & (cz >= 0) & (cz < 36); cn &= ~((((v.X+9)/9.)**2+((v.Z-140)/8.)**2 < .8+.5*h3(v.X/2, v.Z/2)) & (v.Y > 0))
    v.put((q < 24) & (v.Z > 126) & (v.Z < 134), (22, 16, 24)); v.put(cn, roofc(t)); v.line((20, 34, 0), (20, 40, 86), w*.9, 1.2); v.line((30, 34, 0), (30, 40, 86), w*.9, 1.2)
    for z in range(5, 86, 6): v.line((20, 34+z*.07, z), (30, 34+z*.07, z), w*.95, .9)
    return v, 72, 60
def sp_totem(t):
    v = Vox(80, 60, 130, 0); b = (222, 212, 186); v.put(((v.X/26.)**2+(v.Y/20.)**2+(v.Z/9.)**2) < 1, rockc(t['st']))
    v.put(cyl(v, 0, 0, 7.5, 0, 92), logc(A(t['wd'])*1.05))
    for z, r in ((22, 8), (48, 9), (76, 10)):
        skull(v, 0, 8, z, r)
        for s in (-1, 1): v.put((v.X-s*r*.42)**2+(v.Z-z)**2+(v.Y-8-r*.9)**2 < 3.2, (255, 120, 40), True)
    for s in (-1, 1): v.line((s*7, 5, 80), (s*22, 5, 88), b, 2.6); v.line((s*22, 5, 88), (s*24, 5, 108), b, 1.6); v.line((s*7, 3, 52), (s*20, 3, 46), t['cl'], 1.4)
    for i in range(9): a = i*.7; skull(v, 19*np.cos(a), 14*np.sin(a), 7, 4)
    return v, 46, 22
def sp_crypt(t):
    v = Vox(120, 90, 110, 0); s = A(t['st']); v.put(box(v, -40, 41, -28, 30, 0, 8), stone(s*.85, 12, 4)); v.put(box(v, -32, 33, -24, 20, 8, 50), stone(s, 12, 7)); v.put(box(v, -35, 36, -26, 23, 48, 53), s*1.12); gable_f(v, -34, 34, -26, 22, 53, 24, t['rf'], stone(s*1.02, 9, 6), 2)
    for x in (-27, -13, 13, 27): v.put(cyl(v, x, 25, 3.4, 8, 50), stone(s*1.18, 20, 9))
    v.put((np.abs(v.X) < 9) & (v.Y > 17) & (v.Y < 22) & (v.Z >= 8) & (v.Z < 38-v.X**2/10.), (12, 12, 20)); v.put((np.abs(v.X) < 7) & (v.Y > 19) & (v.Y < 22.4) & (v.Z >= 8) & (v.Z < 30) & (h3(v.X/2, v.Z/3) > .5), (88, 240, 200), True)
    skull(v, 0, 25, 62, 5.5)
    for x in (-38, 38): v.put(box(v, x-3, x+4, 26, 32, 8, 20), stone(s*1.1, 5, 4)); q = np.hypot(v.X-x, v.Y-29); v.put((q < 3.6*np.clip(1-(v.Z-20)/13., 0, 1)**.7) & (v.Z >= 20) & (v.Z < 33), (74, 220, 180), True); v.put((np.hypot(v.X-x, v.Y-31) < 2*np.clip(1-(v.Z-20)/8., 0, 1)) & (v.Z >= 20), (210, 255, 236), True)
    return v, 82, 56
def sp_icethrone(t):
    v = Vox(110, 80, 110, 0); r = np.random.default_rng(4); v.put(((v.X/46.)**2+(v.Y/30.)**2+(v.Z/9.)**2) < 1, rockc((190, 206, 226)))
    for i in range(17):
        a = np.pi+np.pi*i/16.; x, y = 30*np.cos(a), 13*np.sin(a); h = 34+44*np.sin(np.pi*i/16.)*r.uniform(.8, 1.1); spike(v, x, y, h, 5.2, lambda X, Y, Z: A([120., 178, 226])[None]*(.68+.5*h3(X/4, Z/14)+.002*Z)[:, None], (x*.35, -4))
    v.put(box(v, -11, 12, -8, 9, 4, 18), stone((132, 158, 190), 8, 6)); v.put(box(v, -11, 12, -9, -5, 18, 50), stone((120, 148, 184), 8, 6)); 
    for s in (-1, 1): v.put(box(v, s*11-2, s*11+3, -7, 9, 18, 26), (150, 180, 212))
    v.put((np.abs(v.X)+np.abs(v.Z-44)*.8 < 5) & (v.Y > -6) & (v.Y < -3), (150, 230, 255), True); return v, 70, 34
def sp_torii(t):
    v = Vox(100, 50, 100, 0); red = (160, 42, 38)
    for s in (-1, 1): v.put(cyl(v, s*28, 0, 4.2, 0, 70), logc(red)); v.put(cyl(v, s*28, 0, 6.5, 0, 6), stone(t['st'], 5, 3))
    k = (v.X/46.)**2*8; v.put((np.abs(v.X) < 46) & (np.abs(v.Y) < 5) & (v.Z >= 70+k) & (v.Z < 76+k), red); v.put((np.abs(v.X) < 47) & (np.abs(v.Y) < 6) & (v.Z >= 76+k) & (v.Z < 79+k), (46, 42, 50)); v.put((np.abs(v.X) < 38) & (np.abs(v.Y) < 3) & (v.Z >= 56) & (v.Z < 61), red)
    sag = 54-5*np.cos(v.X/9.)**2; v.put((np.abs(v.X) < 26) & (np.abs(v.Y-4) < 2) & (np.abs(v.Z-(52-6*(1-(v.X/26.)**2))) < 2), (206, 190, 140))
    for x in (-14, 0, 14): v.put((np.abs(v.X-x-((v.Z.astype(int)//4) % 2)*2) < 2) & (np.abs(v.Y-6) < 1) & (v.Z > 30) & (v.Z < 45), (232, 228, 214))
    for s in (-1, 1): v.put((np.hypot(v.X-s*41, v.Y-6) < 4.6) & (v.Z > 26) & (v.Z < 38), (232, 70, 48), True); v.put((np.hypot(v.X-s*41, v.Y-6) < 3) & (np.abs(v.Z-32) < 7.5), IRON); v.line((s*41, 6, 0), (s*41, 6, 25), A(t['wd']), 1.3)
    return v, 0, 0
def sp_lavaaltar(t):
    v = Vox(110, 90, 80, 0); s = A(t['st']); n = noise3(v, 9, 6); q = np.hypot(v.X, v.Y*1.1)
    for i in range(3): v.put((q < 40-i*8) & (v.Z >= i*6) & (v.Z < i*6+6), stone(s*(.9+.1*i), 11, 6))
    v.put((q < 17) & (v.Z >= 17) & (v.Z < 19.5), (255, 130, 40), True); v.put((q < 17) & (n > .55) & (v.Z >= 17) & (v.Z < 20.3), (255, 214, 110), True); v.put((np.abs(q-18) < 2.4) & (v.Z >= 17) & (v.Z < 23), stone(s*1.1, 6, 4))
    g = v.m & (np.abs(n-.5) < .02) & (v.Z < 18) & (v.Y > 0); v.c[g] = (255, 120, 36); v.e[g] = True
    for a in np.linspace(0, 2*np.pi, 8)[:-1]+.2: spike(v, 38*np.cos(a), 34*np.sin(a), 44, 4.4, rockc(s*.9), (-14*np.cos(a), -10*np.sin(a)))
    flame(v, 0, 4, 20, 2.0, 1); return v, 78, 60
def sp_wreckhut(t):     # half a hull, upturned: the captain's house
    v = Vox(130, 90, 90, 0); u = np.clip((v.X+48)/100., 0, 1); hb = 27*np.sqrt(np.clip(1-u**2.4, 0, 1)); hh = 46*np.sqrt(np.clip(1-(v.Y/np.maximum(hb, .1))**2, 0, 1))*(1-.25*u); m = (v.X > -48) & (v.X < 52) & (np.abs(v.Y) < hb) & (v.Z >= 0) & (v.Z < hh)
    m &= ~((h3(np.floor(v.X/9), np.floor(v.Z/4), 5) > .92) & (v.Y > 0)); v.put(m & (v.Z > hh-60), V.planks((112, 84, 62), 4, 26)); v.line((-48, 0, 47), (50, 0, 32), (84, 60, 48), 2); 
    for x in range(-44, 44, 14): k = np.abs(v.X-x) < 1.5; v.put(k & (np.abs(v.Y) < hb+1) & (v.Z < hh+1.4) & (v.Z > hh-3), (78, 56, 46))
    v.put((v.X < -46) & (v.X > -50) & (np.abs(v.Y) < 26) & (v.Z < 46*np.sqrt(np.clip(1-(v.Y/27.)**2, 0, 1))), (28, 20, 24)); v.put((np.abs(v.X+20) < 8) & (v.Y > 14) & (v.Y < 30) & (v.Z < 24), (26, 18, 22)); win(v, 8, 26, 9, 4, 6); torch(v, -32, 27, 22, .9); v.line((20, 0, 34), (20, 0, 84), A(t['wd']), 1.9); return v, 96, 46
def sp_pyre(t):       # the blood obelisk
    v = Vox(90, 80, 130, 0); q = np.hypot(v.X, v.Y); n = noise3(v, 7, 3)
    for i in range(3): v.put((q < 34-i*7) & (v.Z >= i*5) & (v.Z < i*5+5), stone(A(t['st'])*(.85+.1*i), 10, 5))
    w = 10.5-4*np.clip((v.Z-15)/85., 0, 1); tip = np.clip((116-v.Z)/16., 0, 1); m = (np.abs(v.X) < w*tip) & (np.abs(v.Y) < w*tip) & (v.Z >= 15) & (v.Z < 116); v.put(m, rockc((58, 44, 54)))
    f = m & (v.Y > w*tip-1.8); g = f & (((np.abs(v.X) < 1.1) & (v.Z > 26) & (v.Z < 92) & (v.Z % 9 < 6)) | ((np.abs(v.X) < 5) & (np.abs((v.Z % 18)-9-np.abs(v.X)*.7) < 1.1) & (v.Z > 26) & (v.Z < 92))); v.c[g] = (255, 58, 58); v.e[g] = True
    ck = v.m & (np.abs(n-.5) < .015) & (v.Z < 16) & (v.Y > 0); v.c[ck] = (190, 24, 34); v.e[ck] = True
    for a in np.linspace(.25, np.pi-.25, 6): x, y = 27*np.cos(a), 25*np.sin(a); v.put(cyl(v, x, y, 1.7, 5, 13), (226, 214, 190)); v.put(cyl(v, x, y, 1.2, 13, 17), (255, 196, 90), True)
    return v, 60, 34

def render(v, snow):
    s = surf(v)
    if snow: s = snowcap(s)
    W = v.sh[0]+40; H = int(v.sh[1]*.6+v.sh[2]*.98)+34; ox = v.o[0]+20; oy = H-int(v.sh[1]*KY*.5)-14
    c, a, z, em = draw(s, 0.0, W, H, ox, oy); im = finish(c, a, em, z); ys, xs = np.where(im[..., 3] > 0); x0, x1, y0, y1 = xs.min(), xs.max()+1, ys.min(), ys.max()+1
    g = im.copy(); g[~em] = 0; return im[y0:y1, x0:x1], (g[y0:y1, x0:x1] if em.any() else None), ox-x0, oy-y0
def circle2d(col, R=46):
    """the ritual ring, flat on the ground"""
    W, H = R*2+8, int(R*1.15)+8; im = np.zeros((H, W, 4), np.uint8); yy, xx = np.mgrid[0:H, 0:W]; x = xx-W/2+.5; y = (yy-H/2+.5)/.56; q = np.hypot(x, y); an = np.arctan2(y, x)
    m = (np.abs(q-R) < 1.3) | (np.abs(q-R*.78) < 1.1) | ((np.abs(q-R*.89) < 2.6) & (np.sin(an*17+np.sin(an*5)*2) > .45))
    for k in range(5):
        a, b = -np.pi/2+k*4*np.pi/5, -np.pi/2+(k+1)*4*np.pi/5; p, r = A([np.cos(a), np.sin(a)])*R*.78, A([np.cos(b), np.sin(b)])*R*.78; d = r-p; L = np.hypot(*d); t = np.clip(((x-p[0])*d[0]+(y-p[1])*d[1])/L**2, 0, 1); m |= np.hypot(x-p[0]-d[0]*t, y-p[1]-d[1]*t) < 1.15
    im[m] = (*col, 235); return im
def flag2d(c, emb):
    """a hanging banner, 16 x 30"""
    W, H = 16, 31; im = np.zeros((H, W, 4), np.uint8); c = A(c, float); rg = np.random.default_rng(3)
    for y in range(3, H):
        for x in range(1, W-1):
            if y > H-6 and abs(((x-1) % 7)-3) < (y-(H-6)): continue
            k = .82+.2*np.sin(x*.9)+.05*rg.random()-(.25 if x in (1, W-2) else 0); im[y, x] = (*np.clip(c*k, 0, 255).astype(int), 255)
    im[1:3, :] = (70, 50, 38, 255); E = {'dagger': ["...##...", "...##...", "...##...", "...##...", ".######.", "...##...", "...##...", "........"], 'eye': ["........", "..####..", ".#....#.", "#..##..#", "#..##..#", ".#....#.", "..####..", "...##..."], 'jaw': ["#......#", "##....##", ".##..##.", ".######.", ".#.##.#.", ".######.", ".#.##.#.", "........"], 'skull': ["..####..", ".######.", ".#.##.#.", ".######.", "..####..", "..#..#..", "#.####.#", ".#....#."], 'flake': ["...##...", ".#.##.#.", "..####..", "########", "..####..", ".#.##.#.", "...##...", "........"], 'sun': ["..####..", ".######.", "########", "########", "########", ".######.", "..####..", "........"], 'moon': ["..####..", ".###....", "###.....", "##......", "##......", "###.....", ".###....", "..####.."], 'horn': ["#......#", "#......#", "##....##", ".######.", "..####..", "..####..", "...##...", "...##..."], 'cross': ["...##...", "...##...", ".######.", ".######.", "...##...", "..####..", ".#.##.#.", "...##..."], 'drop': ["...##...", "...##...", "..####..", "..####..", ".######.", ".######.", "..####..", "........"], 'kael': ["...##...", "...##...", "...##...", "...##...", "...##...", "...##...", "...##...", "#..##..#", "########", "...##...", "...##...", "..####.."]}[emb]
    for y, r in enumerate(E):
        for x, q in enumerate(r):
            if q == '#': im[(6 if emb == 'kael' else 8)+y, 4+x] = (232, 206, 140, 255) if emb == 'kael' else (24, 16, 20, 255) if c.sum() > 170 else (214, 206, 188, 255)
    o = (im[..., 3] > 0); n = np.zeros_like(o)
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)): n |= np.roll(o, s, ax)
    im[n & ~o] = (20, 13, 18, 235); return im
EMB = {'bandit': 'dagger', 'witch': 'eye', 'orc': 'jaw', 'dead': 'skull', 'frost': 'flake', 'ronin': 'moon', 'demon': 'horn', 'pirate': 'skull', 'zealot': 'drop'}
PIECES = {'wallh': wallh, 'wallv': wallv, 'tower': tower, 'gate': gate, 'hall': hall, 'huta': lambda t: hut(t, 52, 36, 26, 28, 1), 'hutb': lambda t: hut(t, 70, 34, 27, 30, 2), 'tent': tent, 'cage': cage, 'cageopen': cageopen, 'pit': pit, 'crates': crates, 'rack': rack, 'stakes': stakes, 'pole': pole}
def pack(name, items, J):
    items.sort(key=lambda q: -q[1].shape[0]); W = 1024; x = y = rh = 0; pos = []
    for k, im, m in items:
        if x+im.shape[1]+2 > W: x = 0; y += rh+2; rh = 0
        pos.append((k, im, m, x, y)); x += im.shape[1]+2; rh = max(rh, im.shape[0])
    W2 = max(p[3]+p[1].shape[1] for p in pos); at = np.zeros((y+rh, W2, 4), np.uint8); J[name] = {}
    for k, im, m, x, y in pos: at[y:y+im.shape[0], x:x+im.shape[1]] = im; J[name][k] = dict(m, r=[x, y, im.shape[1], im.shape[0]])
    Image.fromarray(at).save(OUT+name+'.png')
if __name__ == '__main__':
    only = sys.argv[1:]; J = json.load(open(OUT+'kit.json')) if only else {}
    for name, t in ST.items():
        if only and name not in only: continue
        items = []; P = dict(PIECES); P['special'] = globals()['sp_'+t['sp']]
        if name == 'witch': P['special2'] = sp_watertower
        for k, f in P.items():
            v, sw, sd = f(t); im, gl, ax, ay = render(v, t['snow'] and k not in ('pit',)); fy = sd/2.*KY if sd else 4
            m = {'ax': int(ax), 'ay': int(round(ay+fy)), 'sw': int(sw), 'sd': int(round(sd*KY))}; items.append((k, im, m))
            if gl is not None: items.append((k+'_glow', gl, m))
        fl = flag2d(t['cl'], EMB[name]); items.append(('flag', fl, {'ax': 8, 'ay': 0, 'sw': 0, 'sd': 0}))
        if name in ('witch', 'demon', 'zealot', 'dead'): items.append(('circle', circle2d({'witch': (196, 130, 220), 'demon': (240, 110, 50), 'zealot': (190, 40, 50), 'dead': (90, 220, 190)}[name]), {'ax': 50, 'ay': 30, 'sw': 0, 'sd': 0}))
        pack(name, items, J); print(name, Image.open(OUT+name+'.png').size, os.path.getsize(OUT+name+'.png')//1024, 'KB')
    J.setdefault('kael', {}); pack('kael', [('flag', flag2d((34, 52, 104), 'kael'), {'ax': 8, 'ay': 0, 'sw': 0, 'sd': 0})], J)
    json.dump(J, open(OUT+'kit.json', 'w'))
