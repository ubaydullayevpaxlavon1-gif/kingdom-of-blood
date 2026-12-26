#!/usr/bin/env python3
"""Ships as voxel models, rendered to 32 headings of pixel art (hull layer, sails-set layer, sails-furled layer).
   x forward, y starboard, z up. Lit from the upper left of the screen whatever way the ship points."""
import numpy as np, sys, json
from PIL import Image
OUT = 'assets/sea/'
KY, KZ = 0.84, 0.80
rng = np.random.default_rng(5)

class Vox:
    def __init__(s, L, W, H, z0=-6):
        s.o = np.array([L//2+16, W//2+14, -z0]); s.sh = (L+32, W+28, H-z0)
        s.c = np.zeros(s.sh+(3,), np.uint8); s.m = np.zeros(s.sh, bool); s.e = np.zeros(s.sh, bool)
        g = np.indices(s.sh); s.X = g[0]-s.o[0]; s.Y = g[1]-s.o[1]; s.Z = g[2]-s.o[2]
    def put(s, mask, col, emit=False):
        s.m |= mask
        if callable(col): s.c[mask] = np.clip(col(s.X[mask], s.Y[mask], s.Z[mask]), 0, 255)
        else: s.c[mask] = col
        s.e[mask] = emit
    def cut(s, mask): s.m &= ~mask
    def line(s, a, b, col, r=0.6, emit=False):
        a = np.array(a, float); b = np.array(b, float); n = int(np.abs(b-a).max()*1.6)+2
        t = np.linspace(0, 1, n)[:, None]; p = a+(b-a)*t
        R = int(np.ceil(r))
        off = [(i, j, k) for i in range(-R, R+1) for j in range(-R, R+1) for k in range(-R, R+1) if i*i+j*j+k*k <= r*r+0.3] if r >= 0.9 else [(0, 0, 0)]
        for d in off:
            q = np.round(p+d).astype(int)+s.o
            ok = ((q >= 0) & (q < np.array(s.sh))).all(1); q = q[ok]
            s.m[q[:, 0], q[:, 1], q[:, 2]] = True; s.c[q[:, 0], q[:, 1], q[:, 2]] = col; s.e[q[:, 0], q[:, 1], q[:, 2]] = emit

def h3(a, b, c=0):
    v = np.sin(np.floor(a)*127.1+np.floor(b)*311.7+np.floor(c)*74.7)*43758.5453
    return v-np.floor(v)

def planks(base, step=3, run=22, along='x'):
    base = np.array(base, float)
    def f(X, Y, Z):
        row = np.floor((Z if along == 'z' else Y)/step); seg = np.floor((X+row*9)/run)
        k = 0.84+0.26*h3(row, seg)+0.07*h3(X, Y, Z)
        k = np.where(((Z if along == 'z' else Y) % step) < 1, k*0.72, k)
        k = np.where((X+row*9) % run < 1, k*0.7, k)
        return base[None]*k[:, None]
    return f

def build(L, B, big, royal=False):
    hull = Vox(L, B, 60 if big else 26)
    X, Y, Z = hull.X, hull.Y, hull.Z
    u = X/(L/2.0)
    f = np.clip((u-0.05)/0.95, 0, 1); a = np.clip((-u-0.55)/0.45, 0, 1)
    plan = B/2.0*(1-f**2.3)*(1-0.24*a**1.6)
    D = 15 if big else 7                       # deck above the water
    deck = D+(8 if big else 4)*np.clip(u, 0, 1)**2+(5 if big else 2)*np.clip(-u, 0, 1)**2
    flare = 0.74+0.26*np.clip((Z+5)/(deck+5), 0, 1)**0.7
    rake = 7*np.clip((Z)/20.0, -0.3, 1)*f            # the stem leans out over the water
    f2 = np.clip(((X-rake)/(L/2.0)-0.05)/0.95, 0, 1)
    hb = B/2.0*(1-f2**2.3)*(1-0.24*a**1.6)*flare
    top = deck.copy()
    if big:
        top = np.where(u < -0.50, deck+15, top); top = np.where(u < -0.78, deck+23, top); top = np.where(u > 0.56, deck+7, top)
    inside = (np.abs(Y) <= hb) & (X >= -L/2.0) & (X <= L/2.0+8) & (hb > 0.8)
    wood = (74, 46, 36) if royal else (92, 58, 40) if big else (118, 78, 48)
    GD = (232, 166, 52)
    hull.put(inside & (Z <= top), planks(wood, 3, 26, 'z'))
    # deck planking on every open top
    hull.put(inside & (Z > top-1.2) & (Z <= top) & (np.abs(Y) < hb-1.5), planks((168, 126, 82) if big else (182, 138, 90), 4, 24))
    # bulwarks
    rail = 6 if big else 3
    edge = inside & (np.abs(Y) > hb-2.2) | inside & (X < -L/2.0+2)
    hull.put(edge & (Z > top) & (Z <= top+rail), planks(np.array(wood)*1.12, 3, 26, 'z'))
    hull.put(edge & (Z > top+rail-(2 if royal else 1)) & (Z <= top+rail), GD if royal else (176, 128, 66))
    # painted wales
    side = inside & (np.abs(Y) > hb-1.6)
    red = (122, 26, 30)
    if big:
        hull.put(side & (Z > deck-3) & (Z <= deck-0.5), red); hull.put(side & (Z > deck-0.5) & (Z <= deck+0.6), (206, 158, 74))
        hull.put(side & (Z >= 0) & (Z < 2), (52, 34, 28))
        # gun ports
        for gx in range(-62, 60, 18):
            m = side & (np.abs(X-gx) <= 3) & (Z > deck-10) & (Z <= deck-5); hull.put(m, (24, 16, 18))
            m = side & (np.abs(X-gx) <= 4) & (Z > deck-5) & (Z <= deck-4); hull.put(m, (176, 60, 44))
        # stern gallery: a row of lit windows
        st = (X <= -L/2.0+1.5) & (X >= -L/2.0) & (np.abs(Y) <= hb)
        hull.put(st & (Z > deck+3) & (Z <= deck+11), (70, 40, 32)); hull.put(st & (Z > deck+11) & (Z <= deck+13), (206, 158, 74))
        hull.put(st & (Z > deck+4) & (Z <= deck+10) & (((Y+60) % 8) > 2.5) & (np.abs(Y) < hb-3), (255, 196, 96), True)
        for sgn in (-1, 1):
            m = side & (Y*sgn > 0) & (u < -0.56) & (Z > deck+4) & (Z <= deck+9) & (((X+500) % 9) > 4); hull.put(m, (255, 190, 90), True)
        if royal:       # the King's own ship: gilded wales and stern posts, a taller gallery of lit arches, shields along the rail
            hull.put(side & (Z > deck-3.2) & (Z <= deck-1.4), GD); hull.put(side & (Z > deck-1.4) & (Z <= deck+0.6), (140, 22, 28)); hull.put(side & (Z > 3) & (Z <= 4.4), (176, 112, 40))
            hull.put(side & (u < -0.5) & (Z > deck+11) & (Z <= deck+13), GD)
            hull.put(st & (((Y+60) % 8) <= 1.2) & (Z > deck+2) & (Z <= top+rail), GD); hull.put(st & (Z > deck+2) & (Z <= deck+3.4), GD); hull.put(st & (Z > deck+12.6) & (Z <= deck+14.4), GD)
            for sx in range(-40, 50, 15):
                q = np.where(np.abs(X-sx) <= 5, 1, 0) > 0
                m = q & side & ((X-sx)**2+(Z-deck-3.6)**2 <= 12); hull.put(m, (166, 26, 32)); m = q & side & ((X-sx)**2+(Z-deck-3.6)**2 <= 2.4); hull.put(m, (255, 206, 96))
            m = (np.abs(X-14) <= 26) & (np.abs(Y) <= 4) & (Z > deck-0.6) & (Z <= deck+0.9) & (np.abs(X-14) > 11); hull.put(m, (150, 24, 30)); hull.put(m & (np.abs(Y) > 3), GD)
            for lx in (-46, 0, 46):
                for sg in (-1, 1):
                    ly = sg*(B/2-1); zt = int(D+12); hull.line((lx, ly, zt-3), (lx, ly, zt+1), (90, 60, 36), 0.6); m = (X-lx)**2+(Y-ly)**2+(Z-zt-3)**2 <= 5; hull.put(m, (255, 206, 110), True)
        # cabin fronts (forward faces of the castles) with a door
        for ux, h in ((-0.50, 15), (0.56, 7)):
            xf = int(ux*L/2)
            m = (np.abs(X-xf) <= 1) & (np.abs(Y) < hb-2) & (Z > deck) & (Z <= deck+h); hull.put(m, planks((112, 70, 46), 4, 9, 'x'))
        m = (np.abs(X-int(-0.5*L/2)) <= 2) & (np.abs(Y) <= 4) & (Z > deck) & (Z <= deck+11); hull.put(m, (40, 24, 22))
        # cargo hatch and barrels, ship's boat amidships
        m = (np.abs(X-14) <= 11) & (np.abs(Y) <= 9) & (Z > deck) & (Z <= deck+3); hull.put(m, (76, 48, 34))
        m = (np.abs(X-14) <= 9) & (np.abs(Y) <= 7) & (Z > deck+2) & (Z <= deck+3.4) & ((X % 4 < 1) | (Y % 4 < 1)); hull.put(m, (150, 108, 66))
        for bx, by in ((-24, 17), (-24, 11), (-18, 17), (40, -14), (46, -10)):
            m = ((X-bx)**2+(Y-by)**2 <= 9) & (Z > deck) & (Z <= deck+7); hull.put(m, planks((134, 88, 52), 3, 30, 'z'))
            m = ((X-bx)**2+(Y-by)**2 <= 11) & ((np.abs(Z-deck-2) < 0.8) | (np.abs(Z-deck-5) < 0.8)); hull.put(m & hull.m, (70, 66, 70))
        # stern lanterns
        for ly in (-13, 0, 13):
            zt = int(D+5+23+6)
            hull.line((-L/2+2, ly, zt-3), (-L/2-1, ly, zt+4), (60, 48, 44), 0.6)
            m = (X+L/2+1)**2+(Y-ly)**2+(Z-zt-6)**2 <= 7; hull.put(m, (255, 206, 110), True)
            hull.line((-L/2-1, ly, zt+9), (-L/2-1, ly, zt+10), (60, 48, 44), 0.9)
        # figurehead and bowsprit
        hull.line((L/2-4, 0, 24), (L/2+14, 0, 34), (100, 64, 42), 1.5)
        m = (X-(L/2+7))**2/16+(Y)**2/6+(Z-20)**2/20 <= 1; hull.put(m, (206, 158, 74))
        if royal:       # the golden eagle under the bowsprit: breast, neck, head and hooked beak, wings swept back along the bow
            m = (X-(L/2+6))**2/30+(Y)**2/12+(Z-19)**2/46 <= 1; hull.put(m, (222, 150, 46)); hull.line((L/2+8, 0, 23), (L/2+13, 0, 29), GD, 2.4)
            m = (X-(L/2+14))**2+(Y)**2+(Z-30)**2 <= 11; hull.put(m, (250, 190, 70)); hull.line((L/2+17, 0, 30), (L/2+20, 0, 28), (255, 224, 130), 1.0); hull.line((L/2+20, 0, 28), (L/2+20, 0, 26), (255, 224, 130), .6)
            for sg in (-1, 1):
                hull.line((L/2+15.5, sg*3, 31), (L/2+15.5, sg*3, 31), (40, 20, 16), .6)
                for q in range(5): hull.line((L/2+4, sg*2.5, 23-q*2), (L/2-15+q*2, sg*(9+4-q*.6), 27-q*2.6), (236-q*14, 170-q*14, 58), .9)
    else:
        m = (np.abs(np.abs(X+6)-12) <= 2) & (np.abs(Y) < hb-1) & (Z > deck) & (Z <= deck+2); hull.put(m, (150, 104, 62))
        m = (X-L/2+14)**2+(Y)**2 <= 10; hull.put(m & (Z > deck) & (Z <= deck+4), (150, 128, 92))
        hull.line((-L/2+1, 0, 9), (-L/2-4, 0, -3), (90, 60, 40), 1.0)
        zt = 15; m = (X+L/2-2)**2+(Y)**2+(Z-zt-3)**2 <= 4; hull.line((-L/2+2, 0, 9), (-L/2+2, 0, zt), (60, 48, 44), 0.6); hull.put(m, (255, 206, 110), True)
    return hull

def rig(L, B, big, set_, style):
    r = Vox(L, B+40, 154 if big else 74)
    mast = (106, 70, 46); yard = (84, 54, 38); rope = (52, 40, 36)
    sc = np.array(style['sail'], float); st = np.array(style['stripe'], float)
    def square(xm, z0, z1, w0, w1, belly, emblem=False):
        # a square sail between two yards, bellied forward, yards braced round a little
        br = 0.34
        for yy in np.arange(-w1-2, w1+2.1, 0.5): r.line((xm+2+yy*br, yy, z1+1), (xm+2+yy*br, yy, z1+1), yard, 1.0)
        for yy in np.arange(-w0-2, w0+2.1, 0.5): r.line((xm+2+yy*br, yy, z0-1), (xm+2+yy*br, yy, z0-1), yard, 0.9)
        zz, tt = np.meshgrid(np.arange(z0, z1+0.1, 0.45), np.linspace(-1, 1, int(w0*5)), indexing='ij')
        v = (zz-z0)/(z1-z0); w = w0+(w1-w0)*v; yy = tt*w
        bel = belly*np.sin(np.pi*np.clip(v*0.92+0.04, 0, 1))**0.8*(1-tt**2*0.75)
        xx = xm+4+yy*br+bel
        k = 0.92+0.1*np.sin(tt*9+v*2)-0.10*(np.abs(((tt*3) % 1)-0.5) > 0.47)-0.10*(np.abs(v*3-np.round(v*3)) < 0.035)
        col = np.where((np.abs(np.abs(tt)-0.62) < 0.10)[..., None], st, sc)*k[..., None]
        if style.get('royal'):   # a gold hem all round, ring medallions in the lower corners, and the King's ship on the main course
            GD = np.array((240, 176, 54), float); hem = ((1-np.abs(tt))*w < 2.6) & ((1-np.abs(tt))*w > 1.0) | (v < 0.075) & (v > 0.02); col = np.where((np.abs(np.abs(tt)-0.62) < 0.10)[..., None], sc*k[..., None], col); col = np.where(hem[..., None], GD, col)
            if emblem:
                cr = np.hypot((np.abs(yy)-w+7.5), (zz-z0-7.5)); col = np.where(((cr < 4.4) & (cr > 2.6) | (cr < 1.3))[..., None], GD, col)
                ex = yy*1.0; ez = zz-(z0+7.0)
                hl = (ez > 5) & (ez < 11) & (np.abs(ex) < 8.0+(ez-5)*.95) | (ez >= 11) & (ez < 13) & (np.abs(ex) > 9) & (np.abs(ex) < 14.5)
                sl = lambda cx, z_, h, ww: (ez > z_) & (ez < z_+h) & (np.abs(ex-cx-1.6*np.sin(np.pi*np.clip((ez-z_)/h, 0, 1))) < ww*(1-.32*(ez-z_)/h))
                sails = sl(-8.5, 12.6, 9, 3.6) | sl(0, 12.6, 9, 4.4) | sl(0, 22.6, 6.5, 3.4) | sl(8.8, 12.6, 9, 3.4); mst = (np.abs(ex) < .8) & (ez > 5) & (ez < 33) | (np.abs(np.abs(ex)-8.4) < .7) & (ez > 5) & (ez < 24)
                fl = (ex > 0) & (ex < 6) & (np.abs(ez-31.4-.8*np.sin(ex)) < 1.5); wv = (np.abs(ez-2.2-1.1*np.sin(ex*.8)) < .8) & (np.abs(ex) < 14)
                col = np.where((hl | sails | mst | fl | wv)[..., None], GD, col)
        elif emblem:   # the crowned blood drop
            ex, ez = yy/9.0, (v-0.5)*(z1-z0)/11.0
            drop = (ex**2+(ez+0.25)**2 < 0.34) | ((ez > -0.1) & (ez < 1.0) & (np.abs(ex) < 0.5*(1.0-ez)*0.9))
            ring = (ex**2+(ez-0.05)**2 < 1.25) & (ex**2+(ez-0.05)**2 > 0.98)
            if style['sail'][0] < 64:      # the black sail: skull over crossed bones
                sk = ((ex/0.78)**2+((ez-0.22)/0.72)**2 < 1) | ((np.abs(ex) < 0.42) & (ez > -0.72) & (ez < -0.2))
                sk &= ~(((np.abs(ex)-0.34)**2+((ez-0.20))**2) < 0.055) & ~((np.abs(ex) < 0.09) & (np.abs(ez+0.12) < 0.12)) & ~((np.abs(np.abs(ex)-0.17) < 0.045) & (ez < -0.42))
                bn = ((np.abs(ez+0.80-ex*0.42) < 0.13) | (np.abs(ez+0.80+ex*0.42) < 0.13)) & (np.abs(ex) < 1.35)
                drop, ring = sk, bn & ~(np.abs(ex) < 0.0)
            col = np.where((drop | ring)[..., None], np.array(style['emb'], float), col)
        for dx in (0, 0.7):
            q = np.round(np.stack([xx+dx, yy, zz], -1)).astype(int).reshape(-1, 3)+r.o
            ok = ((q >= 0) & (q < np.array(r.sh))).all(1); q = q[ok]; cc = np.clip(col.reshape(-1, 3)[ok], 0, 255).astype(np.uint8)
            r.m[q[:, 0], q[:, 1], q[:, 2]] = True; r.c[q[:, 0], q[:, 1], q[:, 2]] = cc
    def furled(xm, z, w):
        br = 0.34
        for yy in np.arange(-w-2, w+2.1, 0.5): r.line((xm+2+yy*br, yy, z+1), (xm+2+yy*br, yy, z+1), yard, 1.0)
        for yy in np.arange(-w, w+0.1, 0.5):
            k = 0.95 if int(yy) % 6 else 0.6; rr = 2.1+0.5*np.sin(yy*0.9)
            r.line((xm+3+yy*br, yy, z-2), (xm+3+yy*br, yy, z-2), sc*k, rr)
    def tri(a, b, c, belly):
        a, b, c = [np.array(q, float) for q in (a, b, c)]
        n = 170 if big else 110
        i, j = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, n), indexing='ij'); ok = i+j <= 1; i = i[ok]; j = j[ok]
        p = a+(b-a)*i[:, None]+(c-a)*j[:, None]; p[:, 1] += belly*27*i*j*(1-i-j)
        k = 0.92+0.08*np.sin(j*22); k = np.where(np.abs((j*5) % 1) < 0.05, k*0.86, k)
        q = np.round(p).astype(int)+r.o; g = ((q >= 0) & (q < np.array(r.sh))).all(1); q = q[g]
        r.m[q[:, 0], q[:, 1], q[:, 2]] = True; r.c[q[:, 0], q[:, 1], q[:, 2]] = np.clip(sc*k[g][:, None], 0, 255).astype(np.uint8)
    def flag(x, z, n, col):
        for i in range(n):
            for k in range(6-i*4//n):
                r.line((x-i, 2.2*np.sin(i*0.6), z-k-i*0.12), (x-i, 2.2*np.sin(i*0.6), z-k-i*0.12), col)
    if big:
        for xm, zt in ((56, 104), (6, 126), (-44, 84)):
            r.line((xm, 0, 14), (xm, 0, zt), mast, 1.9); r.line((xm, 0, zt-26), (xm, 0, zt), mast, 1.0)
            m = (r.X-xm)**2+r.Y**2 <= 20; r.put(m & (np.abs(r.Z-(zt-30)) <= 2), (92, 60, 42))
            for sg in (-1, 1):
                for dx in (-9, -3, 3): r.line((xm+dx, sg*(B/2-2-(6 if xm > 40 else 0)), 21), (xm, sg*2, zt-31), rope)
                for zz in range(28, int(zt-40), 7):
                    t = (zz-21)/(zt-52.0); yb = (B/2-2-(6 if xm > 40 else 0))*(1-t)+2*t
                    r.line((xm-9*(1-t), sg*yb, zz), (xm+3*(1-t), sg*yb, zz), rope)
        r.line((L/2+14, 0, 34), (56, 0, 100), rope); r.line((56, 0, 102), (6, 0, 122), rope); r.line((6, 0, 122), (-44, 0, 82), rope);
        if set_:
            square(56, 34, 66, 27, 23, 11); square(56, 72, 92, 20, 15, 7)
            square(6, 32, 74, 33, 28, 14, True); square(6, 80, 106, 25, 18, 9)
            tri((L/2+12, 0, 36), (60, 0, 38), (58, 0, 92), 9)
            square(-44, 40, 62, 17, 13, 5)      # a small square mizzen before the quarterdeck: nothing hangs over the helm
        else:
            furled(56, 66, 23); furled(56, 92, 15); furled(6, 74, 28); furled(6, 106, 18)
            furled(-44, 62, 13)
        flag(6, 147, 26, style['flag']); r.line((6, 0, 124), (6, 0, 147), mast, 0.6); flag(56, 110, 15, style['flag']); r.line((56, 0, 104), (56, 0, 110), mast, 0.6)
    else:
        r.line((6, 0, 7), (6, 0, 64), mast, 1.2); r.line((L/2-2, 0, 11), (6, 0, 60), rope)
        for sg in (-1, 1): r.line((2, sg*(B/2-2), 10), (6, 0, 56), rope)
        if set_:
            tri((3, 0, 15), (-20, 0, 19), (5, 0, 60), 11); r.line((4, 0, 14), (-22, 0, 18), yard, 0.9)
            tri((L/2-3, 0, 12), (12, 0, 14), (8, 0, 54), 9)
        else:
            for t in np.linspace(0, 1, 40): r.line((4-26*t, 0, 15+4*t), (4-26*t, 0, 15+4*t), sc*(0.95 if int(t*40) % 5 else 0.6), 1.7)
        flag(5, 70, 11, style['flag']); r.line((6, 0, 62), (6, 0, 70), mast, 0.6)
    return r

def surf(v):
    m = np.pad(v.m, 1); c = m[1:-1, 1:-1, 1:-1]
    nb = [m[2:, 1:-1, 1:-1], m[:-2, 1:-1, 1:-1], m[1:-1, 2:, 1:-1], m[1:-1, :-2, 1:-1], m[1:-1, 1:-1, 2:], m[1:-1, 1:-1, :-2]]
    al = np.ones_like(c)
    for n in nb: al &= n
    s = c & ~al
    # smooth normals from a blurred occupancy
    f = v.m.astype(np.float32)
    for ax in range(3):
        for _ in range(2): f = (np.roll(f, 1, ax)+2*f+np.roll(f, -1, ax))/4
    g = np.stack([-(np.roll(f, -1, a)-np.roll(f, 1, a)) for a in range(3)], -1)[s]
    g /= np.linalg.norm(g, axis=1, keepdims=True)+1e-6
    p = np.stack([v.X[s], v.Y[s], v.Z[s]], -1).astype(np.float32)
    return p, g, v.c[s].astype(np.float32), v.e[s]

def draw(S, th, FW, FH, ox, oy, zbuf=None):
    p, n, c, e = S; ct, sn = np.cos(th), np.sin(th)
    keep = p[:, 2] >= 0
    p, n, c, e = p[keep], n[keep], c[keep], e[keep]
    col = np.zeros((FH, FW, 3), np.float32); em = np.zeros((FH, FW), bool); z = np.full((FH, FW), -1e9, np.float32) if zbuf is None else zbuf.copy(); a = np.zeros((FH, FW), bool)
    nx = n[:, 0]*ct-n[:, 1]*sn; ny = n[:, 0]*sn+n[:, 1]*ct; nz = n[:, 2]
    lam = np.clip(-0.50*nx-0.05*ny+0.80*nz, 0, 1)+0.24*np.clip(ny, 0, 1)
    sh = 0.42+0.72*lam; sh = np.where(e, 1.0, sh)
    C = c*sh[:, None]*np.where(e[:, None], 1, np.stack([0.94+0.1*sh, 0.95+0.06*sh, 1.10-0.1*sh], -1))
    for dx in (-0.33, 0.33):
        for dy in (-0.33, 0.33):
            for dz in (-0.33, 0.33):
                x = p[:, 0]+dx; y = p[:, 1]+dy; zz = p[:, 2]+dz
                wx = x*ct-y*sn; wy = x*sn+y*ct
                i = np.floor(wx+ox).astype(int); j = np.floor(wy*KY-zz*KZ+oy).astype(int); d = wy*KZ+zz*KY
                ok = (i >= 0) & (i < FW) & (j >= 0) & (j < FH); i, j, d2, C2, e2 = i[ok], j[ok], d[ok], C[ok], e[ok]
                o = np.argsort(d2, kind='stable'); i, j, d2, C2, e2 = i[o], j[o], d2[o], C2[o], e2[o]
                g = d2 > z[j, i]; i, j, d2, C2, e2 = i[g], j[g], d2[g], C2[g], e2[g]
                col[j, i] = C2; z[j, i] = d2; em[j, i] = e2; a[j, i] = True
    return col, a, z, em

def finish(col, a, em, z, outline=True):
    # crease lines where depth jumps, a small stepped palette, dark outline
    k = np.ones(a.shape, np.float32)
    for ax, sg in ((0, 1), (0, -1), (1, 1), (1, -1)):
        q = np.roll(z, sg, ax); qa = np.roll(a, sg, ax)
        k = np.where(a & qa & (q-z > 6) & ~em, np.minimum(k, 0.70), k)
    c = col*k[..., None]
    q = 13.0; c = np.where(em[..., None], c, np.round(c/q)*q)
    im = np.zeros(a.shape+(4,), np.uint8); im[..., :3] = np.clip(c, 0, 255); im[..., 3] = np.where(a, 255, 0)
    if outline:
        n = np.zeros_like(a)
        for ax, sg in ((0, 1), (0, -1), (1, 1), (1, -1)): n |= np.roll(a, sg, ax)
        o = n & ~a; im[o] = (20, 13, 18, 235)
    return im

# ---------------------------------------------------------------- the man at the helm
def cap(v, a, b, ra, rb, col, emit=False):
    a, b = np.array(a, float), np.array(b, float); d = b-a; L2 = (d**2).sum()+1e-6
    t = np.clip(((v.X-a[0])*d[0]+(v.Y-a[1])*d[1]+(v.Z-a[2])*d[2])/L2, 0, 1); q = (v.X-a[0]-d[0]*t)**2+(v.Y-a[1]-d[1]*t)**2+(v.Z-a[2]-d[2]*t)**2; v.put(q <= (ra+(rb-ra)*t)**2, col, emit)
CL, CH, ST, SK_ = (54, 58, 78), (88, 94, 118), (170, 182, 198), (184, 140, 106)
def wheel(v, x, z, ang, R=7.0):
    wd, br = (156, 104, 58), (214, 168, 84)
    v.put((np.abs(v.X-x-4) <= 2) & (np.abs(v.Y) <= 2.5) & (v.Z >= 0) & (v.Z <= z-1), (98, 62, 42)); v.put((np.abs(v.X-x-4) <= 2.6) & (np.abs(v.Y) <= 3.4) & (v.Z >= 0) & (v.Z <= 2), (76, 48, 36)); cap(v, (x, 0, z), (x+4, 0, z), 1.6, 1.6, br)
    for q in np.linspace(0, 2*np.pi, 60): cap(v, (x, R*np.cos(q), z+R*np.sin(q)), (x, R*np.cos(q), z+R*np.sin(q)), 1.0, 1.0, wd)
    for k in range(8): q = ang+k*np.pi/4; cap(v, (x, 0, z), (x, (R+2.6)*np.cos(q), z+(R+2.6)*np.sin(q)), .75, .75, br if k % 2 else wd)
def kael(v, st, ph, big):
    """one figure, feet at the origin, looking along +x; st = -1 port, 0 steady, 1 starboard; ph = the cloak in the wind"""
    lean = st*1.3; stance = 3.2 if big else 3.8
    for s in (-1, 1): cap(v, (-.6+s*.9, s*stance, 1.2), (0, s*2.0+lean*.4, 9.5), 2.0, 2.1, (52, 52, 66)); cap(v, (-.6+s*.9, s*stance, 1), (.6+s*.9, s*stance, 5.4), 2.2, 2.2, (78, 54, 40)); cap(v, (1.8+s*.9, s*stance, 1.0), (1.8+s*.9, s*stance, 1.0), 1.6, 1.6, (62, 44, 34))
    b = lambda z: lean*(z-9)/12.0
    cap(v, (0, b(10), 10), (.4, b(18), 18.4), 3.3, 4.0, (74, 78, 94)); v.put((np.hypot(v.X, v.Y-b(11)) < 4.1) & (np.abs(v.Z-11.4) < 1), (112, 76, 46)); cap(v, (3.7, b(11), 11.4), (3.7, b(11), 11.4), 1.1, 1.1, (222, 176, 84))
    # cloak: hangs from the shoulders and streams aft
    for k in np.linspace(0, 1, 34):
        z = 20.5-16.0*k; w = 5.2+2.4*k; x = -2.8-1.2*k-6.5*k*k+np.sin(ph-k*4.2)*1.5*k; yo = b(20)*(1-k)+np.sin(ph*1.0-k*3.0+1)*1.1*k
        for y in np.linspace(-1, 1, 30): xx = x+2.6*(np.abs(y)**2)*(1-.5*k)+np.sin(y*7+k*2)*.5*k; f = CH if (np.sin(y*8.5+k*1.5) > .55 or k > .95) else CL; cap(v, (xx, yo+y*w, z), (xx, yo+y*w, z), .95, .95, f)
    for s in (-1, 1): cap(v, (-.4, s*5.0+b(19), 19.6), (.4, s*5.8+b(18), 18.2), 2.5, 2.3, ST); cap(v, (.4, s*6.2+b(18), 17.6), (.4, s*6.2+b(18), 17.6), 1.9, 1.7, (112, 122, 140))
    # hands: both on the wheel, or one on the tiller and one on the sheet
    if big: H = [(6.2, s*6.1*np.cos(st*.55)-0*s, 13.5+s*st*3.6) for s in (-1, 1)]
    else: H = [(3.5, -6.0, 11.5), (-4.5+0*st, 6.5+st*2.4, 7.5)]
    for s, h in zip((-1, 1), H): sh = np.array((.4, s*5.8+b(18), 17.6)); h = np.array(h); el = (sh+h)/2+np.array((0, s*1.8, -2.0)); cap(v, sh, el, 1.7, 1.5, (58, 60, 76)); cap(v, el, h, 1.6, 1.4, ST if big else (120, 130, 148)); cap(v, h, h, 1.7, 1.7, (96, 66, 46))
    # hooded head, the face in shade
    c = np.array((1.0, b(24), 24.6)); cap(v, c+(-.6, 0, 0), c+(-.2, 0, .8), 4.0, 3.7, CL); cap(v, c+(-3.2, 0, 1.4), c+(-1.4, 0, 2.6), 1.8, 2.6, CL); v.put((((v.X-c[0]-3.0)/1.7)**2+((v.Y-c[1])/2.5)**2+((v.Z-c[2]+.5)/2.8)**2 < 1), SK_); v.put((((v.X-c[0]-3.0)/1.9)**2+((v.Y-c[1])/2.7)**2+((v.Z-c[2]-1.4)/1.7)**2 < 1), (36, 28, 34))
    a = np.arctan2(v.Z-c[2], v.Y-c[1]); rr = np.hypot(v.Y-c[1], v.Z-c[2]); v.put((np.abs(rr-3.5) < .7) & (np.abs(v.X-c[0]-2.4) < 1.0) & (np.sin(a) > -.55), CH)
    # sword across the back
    cap(v, (-4.6, 5.0+b(20), 23.5), (-5.2, -4.5, 9.0), 1.0, .8, (104, 72, 46)); cap(v, (-4.5, 5.6+b(20), 25.0), (-4.4, 7.0+b(20), 28.2), .8, .7, (60, 44, 38)); cap(v, (-4.5, 3.8+b(20), 25.2), (-4.5, 7.2+b(20), 23.8), .8, .8, (222, 176, 84)); cap(v, (-4.4, 7.3+b(20), 28.8), (-4.4, 7.3+b(20), 28.8), .8, .8, (190, 146, 74))
def helm(name, L, B, big, style, ND=32):
    """name_helm.png: rows = headings; columns = 4 cloak frames x (port, steady, starboard), then the helm with nobody at it.
       Cut by whatever of the ship stands nearer to the eye, so he is truly on board."""
    FW, FH, ox, oy = (292, 300, 146, 196) if big else (128, 136, 64, 92); w, h, fx, fy = 58, 66, 29, 50; x0, y0, z0 = (-73, 0, 32.6) if big else (-29, 0, 8.4)
    Hs = surf(build(L, B, big, bool(style.get('royal')))); R1 = surf(rig(L, B, big, True, style)); cols = []
    def model(st, ph, man=True):
        v = Vox(44, 40, 40, 0)
        if big: wheel(v, 7, 11.5, st*.55+.2)
        else: v.line((-13, 0, 7), (-4.5, 6.5+st*2.4 if man else 0, 7), (150, 100, 58), 1.0); v.line((3.5, -6, 11.5), (7, 0, 11), (60, 48, 40)) if man else None
        if man: kael(v, st, ph, big)
        p, n, c, e = surf(v); p = p+np.array((x0, y0, z0), np.float32); return p, n, c, e
    V_ = [model(st, k*np.pi/2) for st in (-1, 0, 1) for k in range(4)]+[model(0, 0, False)]
    d = Vox(44, 40, 4, 0); d.put((((d.X+1.5)/9.0)**2+((d.Y)/7.5)**2 < 1) & (d.Z == 1), (0, 0, 0)); sp, sn_, sc, se = surf(d); sp = sp+np.array((x0, y0, z0-.4), np.float32)
    sheet = Image.new('RGBA', (w*len(V_), h*ND)); an = []
    for i in range(ND):
        th = 2*np.pi*i/ND; ax = int(round(x0*np.cos(th)-y0*np.sin(th)+ox)); ay = int(round((x0*np.sin(th)+y0*np.cos(th))*KY-z0*KZ+oy)); an.append([ax-fx-ox, ay-fy-oy])
        _, ah, zh, _ = draw(Hs, th, FW, FH, ox, oy); _, ar, zr, _ = draw(R1, th, FW, FH, ox, oy); zr = np.where(ar, zr, -1e9)
        # his shadow falls away from the light, down the deck to the right
        q = sp.copy(); q[:, 0] += 4*np.cos(th)+3*np.sin(th); q[:, 1] += -4*np.sin(th)+3*np.cos(th); _, as_, zs, _ = draw((q, sn_, sc, se), th, FW, FH, ox, oy, zh); as_ &= (zs > zh-2.5) & ah & (zr < zs)
        for j, M in enumerate(V_):
            c, a, z, e = draw(M, th, FW, FH, ox, oy, np.where(zh > -1e8, zh-1.2, zh)); a &= z > zh-1.2; im = finish(c, a, e, np.where(a, z, -1e9)); zz = np.where(a, z, -1e9)
            for ax_, sg in ((0, 1), (0, -1), (1, 1), (1, -1)): zz = np.maximum(zz, np.where(a, -1e9, np.roll(np.where(a, z, -1e9), sg, ax_)))
            im[zr > zz+.5] = 0; bad = (im[..., 3] > 0) & ~a & (zh > zz+4); im[bad] = 0
            if j < 12: g = as_ & (im[..., 3] == 0); im[g] = (8, 4, 14, 96)
            im = np.pad(im, ((h, h), (w, w), (0, 0))); X, Y = ax-fx+w, ay-fy+h; sheet.paste(Image.fromarray(im[Y:Y+h, X:X+w]), (j*w, i*h))
    sheet.save(OUT+name+'_helm.png'); return {'w': w, 'h': h, 'at': an}

def make(name, L, B, big, style, ND=32, only_rig=False):
    FW, FH, ox, oy = (292, 300, 146, 196) if big else (128, 136, 64, 92)
    cols = 8; rows = ND//cols
    H = surf(build(L, B, big, bool(style.get('royal')))); R1 = surf(rig(L, B, big, True, style)); R0 = surf(rig(L, B, big, False, style))
    sheets = {k: Image.new('RGBA', (FW*cols, FH*rows)) for k in ('hull', 'set', 'furl')}
    for i in range(ND):
        th = 2*np.pi*i/ND
        c, a, z, em = draw(H, th, FW, FH, ox, oy)
        sheets['hull'].paste(Image.fromarray(finish(c, a, em, z)), ((i % cols)*FW, (i//cols)*FH))
        for k, R in (('set', R1), ('furl', R0)):
            c2, a2, z2, e2 = draw(R, th, FW, FH, ox, oy, z)
            sheets[k].paste(Image.fromarray(finish(c2, a2, e2, np.where(a2, z2, -1e9), True)), ((i % cols)*FW, (i//cols)*FH))
    for k, im in sheets.items():
        if only_rig and k != 'set': continue
        im.save(OUT+'%s_%s.png' % (name, k))
    return {'fw': FW, 'fh': FH, 'ox': ox, 'oy': oy, 'cols': cols, 'n': ND, 'len': L, 'beam': B}

ROYAL = {'sail': (156, 20, 30), 'stripe': (156, 20, 30), 'emb': (240, 176, 54), 'flag': (206, 26, 36), 'royal': True}
if __name__ == '__main__' and 'royal' in sys.argv:      # the Crimson Crown (the user's own painting): same lines as the carrack, so she sails and fights with the carrack's numbers
    make('royal', 206, 62, True, ROYAL); helm('royal', 206, 62, True, ROYAL)
elif __name__ == '__main__':
    J = {}
    J['carrack'] = make('carrack', 206, 62, True, {'sail': (150, 30, 34), 'stripe': (92, 16, 24), 'emb': (226, 178, 88), 'flag': (190, 36, 40)})
    J['sloop'] = make('sloop', 82, 28, False, {'sail': (222, 208, 176), 'stripe': (160, 60, 48), 'emb': (0, 0, 0), 'flag': (190, 36, 40)})
    make('trader', 206, 62, True, {'sail': (206, 194, 164), 'stripe': (70, 92, 120), 'emb': (70, 92, 120), 'flag': (60, 92, 150)}, only_rig=True)
    J['carrack']['helm'] = helm('carrack', 206, 62, True, {'sail': (150, 30, 34), 'stripe': (92, 16, 24), 'emb': (226, 178, 88), 'flag': (190, 36, 40)})
    J['sloop']['helm'] = helm('sloop', 82, 28, False, {'sail': (222, 208, 176), 'stripe': (160, 60, 48), 'emb': (0, 0, 0), 'flag': (190, 36, 40)})
    # the pirates' black sails
    make('pirate', 206, 62, True, {'sail': (62, 54, 66), 'stripe': (96, 22, 28), 'emb': (222, 216, 200), 'flag': (26, 24, 30)}, only_rig=True)
    make('cutter', 82, 28, False, {'sail': (66, 56, 66), 'stripe': (96, 22, 28), 'emb': (0, 0, 0), 'flag': (26, 24, 30)}, only_rig=True)
    json.dump(J, open(OUT+'ships.json', 'w'))
