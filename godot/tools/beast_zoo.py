#!/usr/bin/env python3
"""Everything that walks, creeps and flies on the six isles. python3 tools/beast_zoo.py [name...] -> assets/beasts/*.png + beasts.json"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from beast_rig import *
Z = V(0, 0, 1); X = V(1, 0, 0); Y = V(0, 1, 0)

# ================================================================ rigs
def quad(b, c, L, H, R, R2, lw, col, col2, pat=1, leg=None, foot=None, W=None, stride=None, neck=(8, .7, 5, 4), head=None, tail=None, back=None, hoof=None, belly=0, legpat=0, knee=-1, long=1.0):
    """four legs, a barrel, a neck; head/tail/back are drawn in their own frames"""
    leg = leg if leg is not None else tuple(np.array(col)*.8); W = W or R*.72; stride = stride or H*.42; h = H+c.bob-c.crouch-c.limp*H*.5
    b.push((0, 0, h), y=c.pitch-(.0), x=c.roll); 
    if c.rear: b.push((-L*.1, 0, L*.22*c.rear))
    F = V(L/2, 0, 0); K = V(-L/2, 0, 0); hips = {}
    b.cone(F, K, R, R2, col, col2, pat); b.ell((0, 0, -R*.12), (L*.52, R*.94, R*(.92+belly)), col, col2, pat); b.ell(F+V(-1, 0, R*.10), (R*1.08, R*.98, R*1.12), col, col2, pat); b.ell(K+V(1, 0, 0), (R2*1.12, R2*1.0, R2*1.10), col, col2, pat)
    for f_, x0 in ((1, L/2-R*.15), (0, -L/2+R2*.1)):
        for sd in (-1, 1):
            hip = b.w((x0, sd*W, -R*.15)); p = (c.ph+(.5 if (sd > 0) == (f_ > 0) else 0)) % 1; g = c.gait; sw = cos(p*2*pi)*stride*g; up = max(0, sin(p*2*pi))*H*.30*g
            foot_w = V(hip[0]+sw+(1.5 if f_ else -1.0)*H*.08, hip[1]+sd*1.0, up); fl = b.w((x0+(H*.34 if f_ else -H*.2), sd*W*1.05, -H*.62)); k = max(c.rear if f_ else 0, c.limp, c.air); foot_w = mix(foot_w, fl, k)
            bend = V(-1 if f_ else 1, 0, .1)*(-knee if knee else 1); kn, ft = b.limb(hip, foot_w, H*.52*long, H*.56*long, bend, (lw*1.5, lw, lw*.8), col if legpat else leg, col2, pat if legpat else 0, mid=leg)
            b.st.append((b.st[0][0], b.st[0][1])); b.st[-1] = (np.eye(3), np.zeros(3))
            if hoof: b.ell(ft+V(lw*.4, 0, lw*.1), (lw*1.35, lw*1.1, lw*.95), hoof)
            b.pop()
    if back: back(b, c)
    if tail: b.push(K+V(-R2*.7, 0, R2*.45), z=c.tail*.6, y=c.tup); tail(b, c); b.pop()
    nl, na, r0, r1 = neck; N0 = F+V(R*.45, 0, R*.35); N1 = N0+V(cos(na+c.head*.5), 0, sin(na+c.head*.5))*nl; b.cone(N0+V(-R*.2, 0, 0), N1, r0, r1, col, col2, pat)
    if head: b.push(N1, y=c.head*.7-c.pitch*.7, z=c.look); head(b, c); b.pop()
    if c.rear: b.pop()
    b.pop()
def eyes(b, x, y, z, r, col, em=1):
    for s in (-1, 1): b.ball((x, s*y, z), r, col, em=em)
def horn(b, p, dirs, r, col, col2=None, pat=3, em=0):
    q = V(*p); pts = [q]
    for d in dirs: q = q+V(*d); pts.append(q)
    b.path(pts, r, .5, col, col2, pat, em)
def jaw(b, c, L, W, H, col, teeth=(236, 228, 206), tongue=(200, 70, 80), dz=0.):
    b.push((0, 0, dz), y=-c.jaw*.75); b.cone((0, 0, 0), (L, 0, 0), W, W*.7, col); 
    if c.jaw > .2:
        b.cone((L*.1, 0, W*.6), (L*.8, 0, W*.5), W*.55, W*.35, tongue)
        for s in (-1, 1): b.cone((L*.85, s*W*.55, W*.5), (L*.9, s*W*.55, W*.5+H), .8, .5, teeth)
    b.pop()
def feather_wing(b, root, sd, spread, flap, L, col, tip, n=6, sweep=.25, em=0, chord=.42, bone=1.3, fold=0.):
    """a feathered wing: arm, then a fan of primaries. spread 0 folded .. 1 open; flap = lift angle"""
    root = V(*root); e = root+V(-L*.10*(1-spread)+L*.10*spread, sd*L*.36*(.25+.75*spread), L*.36*sin(flap)*spread+L*.05); h = e+V(-L*.30*(1-spread)-L*.02, sd*L*.36*(.08+.92*spread), L*.36*sin(flap*1.5)*spread-L*.10*(1-spread))
    b.cone(root, e, bone*1.6, bone*1.2, col); b.cone(e, h, bone*1.2, bone*.8, col); prev = root+V(-L*chord*.7, sd*.5, -L*.04); pr_r = root
    for i in range(n+1):
        k = i/n; r = mix(root, e, min(1, k*2)) if k < .5 else mix(e, h, k*2-1); an = k*k*1.15*spread; l = L*chord*(1+.55*k*spread); t = r+V(-cos(an)*l-sweep*l*.2, sd*sin(an)*l*spread, (sin(flap)*.35*sin(an)*l-.14*l)*(spread)-.12*l*(1-spread))
        if i: b.quad(pr_r, r, t, prev, col, tip, 6, em); b.cone(mix(r, t, .2), t, .9, .55, np.array(tip)*(.80 if i % 2 else 1.0), tip, 6, em)
        prev, pr_r = t, r
def bat_wing(b, root, sd, spread, flap, L, col, mem, em=0, bone=1.2, al=1):
    root = V(*root); e = root+V(L*.10, sd*L*.34*(.3+.7*spread), L*(.10+.34*sin(flap))*spread+L*.12); h = e+V(-L*.10-(1-spread)*L*.3, sd*L*.30*(.2+.8*spread), L*.42*sin(flap*1.3)*spread-L*.2*(1-spread)); b.cone(root, e, bone*1.4, bone, col); b.cone(e, h, bone, bone*.8, col); b.cone(e, e+V(2.5, sd, 2.5), .8, .5, (230, 220, 200))
    tips = [root+V(-L*.40, sd*2, -L*.06)]
    for k in (.2, .55, 1.0): a = k*1.35*spread; l = L*(.52+.14*k); tips.append(mix(e, h, k)+V(-cos(a)*l, sd*sin(a)*l*spread, (-.20+.5*sin(flap)*k*spread)*l*.5))
    o = [root, mix(root, e, .8), mix(e, h, .5), h]
    for i in range(3): m_ = mix(tips[i], tips[i+1], .5)+V(L*.09, 0, L*.02); b.tri(o[i], o[i+1], tips[i+1], mem, None, 0, em, al); b.tri(o[i], tips[i+1], m_, mem, None, 0, em, al); b.tri(o[i], m_, tips[i], mem, None, 0, em, al); b.cone(o[i+1], tips[i+1], bone*.7, .5, col)
def bird(b, c, S, col, col2, wing, tip, legc, beak, beaklen=.42, neck=.5, tail=.6, crest=None, fly=0, z=0, leglen=.6, em=0, eye=(20, 16, 14), curve=.12, tailc=None, wl=2.3, headr=.42, belly=None, tailup=.1, npat=0, bodyx=1.0, fan=5, eyem=0):
    """S = body half length. c.fold 1 = standing, wings folded"""
    fl = c.fly if 'fly' in c else fly; flap = sin(c.fl*2*pi)*.95+.18 if fl else 0; h = (z+S*.35*(-sin(c.fl*2*pi)) if fl else S*leglen+S*.6)-c.crouch-c.limp*(S*leglen+S*.3 if not fl else z)+c.bob*.5; sp = 1.0 if fl else c.wings
    if not fl and c.wings: flap = .5+.5*sin(c.fl*4*pi)
    b.push((0, 0, max(h, S*.5)), y=(.10 if fl else .42)+c.pitch, x=c.roll); b.ell((0, 0, 0), (S*bodyx, S*.62, S*.62), col, belly if belly is not None else col2, 0); b.ell((S*.30, 0, S*.02), (S*.62, S*.60, S*.62), col, belly if belly is not None else col2, 0)
    if not fl or c.limp:
        for s in (-1, 1): g = sin((c.ph+(.5 if s > 0 else 0))*2*pi)*c.gait; q = b.w((-S*.05, s*S*.3, -S*.35)); f = V(q[0]+S*.12+g*S*.4, q[1], max(0, cos((c.ph+(.5 if s > 0 else 0))*2*pi))*S*.2*c.gait) if not c.limp else q+V(-S*.5, 0, -S*.4); kn, ft = b.limb(q, f, S*leglen*.62, S*leglen*.62, V(-1, 0, 0), (S*.13, S*.08, S*.07), legc); b.st.append((np.eye(3), np.zeros(3))); [b.cone(ft, ft+V(S*.26, S*o, 0), S*.07, .5, legc) for o in (-.12, 0, .12)]; b.pop()
    else:
        for s in (-1, 1): b.cone((-S*.4, s*S*.22, -S*.4), (-S*(.9+leglen*.5), s*S*.18, -S*.42), S*.10, S*.07, legc)
    tc = tailc if tailc is not None else tip
    for i in range(fan): a = (i/(fan-1)-.5)*(.9 if fl or c.wings else .45); r = V(-S*.8, 0, S*.05); t = r+V(-cos(a)*S*tail, sin(a)*S*tail, S*tail*tailup); b.quad(r+V(0, -S*.12, 0), r+V(0, S*.12, 0), t+V(0, S*.11, 0), t+V(0, -S*.11, 0), wing, tc, 6, em); b.cone(r, t, S*.10, S*.07, wing, tc, 6, em)
    for s in (-1, 1): feather_wing(b, (S*.42, s*S*.42, S*.28), s, sp, flap, S*(wl if sp > .5 else 1.9), wing, tip, em=em, bone=S*.11)
    n = V(S*.72, 0, S*.18); nd = V(cos(1.05 if not fl else .3), 0, sin(1.05 if not fl else .3)); hd = n+nd*S*neck+V(c.peck*S*.5, 0, -c.peck*S*(neck+.75)); b.path([n+V(-S*.2, 0, 0), mix(n, hd, .5)+V(S*curve, 0, 0), hd], S*.40, S*headr*.75, col, col2, npat)
    b.push(hd, y=-(.42 if not fl else 0)*.9+c.head*.7-c.pitch*.6-c.peck*.9, z=c.look); b.ball((0, 0, S*.08), S*headr, col, None, 0); r = S*headr
    b.cone((r*.75, 0, S*.05), (r*.75+S*beaklen, 0, -S*.10*(1+beaklen)), S*.15, .5, beak); b.push((r*.7, 0, -S*.05), y=-c.jaw*.8); b.cone((0, 0, 0), (S*beaklen*.8, 0, -S*.05), S*.10, .5, np.array(beak)*.8); b.pop()
    eyes(b, r*.45, r*.78, S*.16, max(.7, S*.085), eye, eyem)
    if crest: crest(b, c, S, r)
    b.pop(); b.pop()
def biped(b, c, H, col, col2, pat=1, R=9, leg=5, arm=5, armL=1.0, head=None, hunch=.5, hands=None, back=None, W=1.0, legc=None):
    """a big two-legged thing. H = hip height; armA raises both arms, cut brings them down"""
    h = H+c.bob-c.crouch-c.limp*H*.55; b.push((0, 0, h), y=-hunch*.5+c.pitch, x=c.roll); T = R*2.1; b.ell((0, 0, 0), (R*.85, R*.95*W, R*.8), col, col2, pat); b.ell((R*.35, 0, T*.55), (R*1.05, R*1.2*W, T*.62), col, col2, pat); sh = V(R*.45, 0, T*.95)
    for s in (-1, 1):
        g = (c.ph+(.5 if s > 0 else 0)) % 1; hip = b.w((0, s*R*.55*W, -R*.2)); f = V(hip[0]+cos(g*2*pi)*H*.42*c.gait+1, hip[1]+s, max(0, sin(g*2*pi))*H*.25*c.gait); f = mix(f, b.w((-H*.2, s*R*.7, -H*.7)), max(c.limp, c.air)); kn, ft = b.limb(hip, f, H*.54, H*.56, V(1, 0, 0), (leg*1.35, leg, leg*.8), legc or col, col2, pat); b.st.append((np.eye(3), np.zeros(3))); b.ell(ft+V(leg*.6, 0, leg*.3), (leg*1.6, leg*1.05, leg*.8), np.array(legc or col)*.8); b.pop()
        S_ = V(sh[0], s*R*1.25*W, sh[2]); sw = -cos(g*2*pi)*.5*c.gait; a = -1.25+sw+c.armA*(2.6 if not c.oneArm or s > 0 else .4)+c.lift*2.2-c.cut*.25; ln = H*.62*armL; el = S_+V(cos(a)*ln, s*R*.35, sin(a)*ln); a2 = a+.55+c.armA*.5; ha = el+V(cos(a2)*ln, -s*R*.25*(1+c.cut), sin(a2)*ln); b.ball(S_, arm*1.45, col, col2, pat); b.cone(S_, el, arm*1.25, arm, col, col2, pat); b.cone(el, ha, arm, arm*1.15, col, col2, pat)
        if hands: b.push(ha); hands(b, c, s, a2); b.pop()
    if back: back(b, c)
    b.push(sh+V(R*.5, 0, R*.35), y=hunch*.45-c.pitch*.7+c.head*.7, z=c.look); head(b, c); b.pop(); b.pop()
def crawler(b, c, n, W, H, r, col, foot, spread=1.0, L=20, reach=1.0, col2=None, lift=.35, base=None, skip=0):
    """n pairs of jointed legs round a low body at height H"""
    for i in range(n):
        x = (i-(n-1)/2.0)*L/max(1, n-1) if n > 1 else 0; an = -(i-(n-1)/2.0)/max(1, n)*1.5*spread
        for s in (-1, 1):
            p = (c.ph+i*.5+(.5 if s > 0 else 0)) % 1; hip = b.w((x, s*W*.55, 0)); f = V(b.w((x+sin(-an)*W*1.35*reach+cos(p*2*pi)*4*c.gait, s*W*(1.0+.75*cos(an))*reach, 0))[:2].tolist()[0], b.w((x, s*W*(1.0+.75*cos(an))*reach, 0))[1], max(0, sin(p*2*pi))*H*lift*c.gait)
            if c.limp: f = mix(f, b.w((x*.6, s*W*.7, -H*.4)), c.limp)
            kn, ft = b.limb(hip, f, W*.82*reach, W*1.02*reach, V(0, s*.25, 1), (r*1.2, r, .7), col, col2, 3 if col2 is not None else 0, mid=foot)

# ================================================================ HRIMFELL
def rimehorn(b, c):
    W1 = (226, 232, 240); ice = (120, 214, 255)
    def head(b, c):
        b.ell((3, 0, 0), (7, 4.6, 5), (120, 118, 132), (150, 148, 160)); b.cone((6, 0, -1), (12, 0, -3.2), 3.6, 2.8, (92, 88, 102)); jaw(b, c, 7, 2, 1, (80, 76, 90), dz=-3); eyes(b, 6.4, 3.8, 1.5, 1.1, ice)
        for s in (-1, 1): horn(b, (1, s*3.6, 3.4), [(-4, s*4, 4), (-4, s*4, -1), (0, s*3, -5.5), (5, s*1.5, -4.5), (5, s*.5, 1)], 3.3, (130, 190, 226), (206, 240, 255), 3); b.cone((-1, s*4, 0), (-4, s*8, -1.5), 1.5, .7, W1)
        for i in range(5): b.cone((1-i, 0, -3), (0-i*1.2, 0, -10+i), 1.6, .6, W1)
    def back(b, c):
        for i in range(9): x = 10-i*2.6; [b.cone((x, s*7.6, -1), (x-1.5, s*8.2, -9-sin(i*2.1)*2), 2.2, .7, W1, (184, 196, 214), 6) for s in (-1, 1)]
        for i in range(4): b.cone((8-i*5, 0, 8), (5-i*5, 0, 14-i), 1.8, .5, (150, 216, 246), (232, 250, 255), 6)
    quad(b, c, 22, 19, 10, 8.6, 2.5, W1, (178, 190, 210), 1, leg=(110, 108, 124), hoof=(52, 48, 62), neck=(9, .75, 7.4, 5.5), head=head, back=back, tail=lambda b, c: b.cone((0, 0, 0), (-5, 0, -4), 2.4, 1, W1))
def stalker(b, c):
    ice = (104, 176, 220); hi = (206, 240, 255); dk = (58, 96, 140); w = c.wd; q = c.cut
    b.push((0, 0, 15+c.bob-c.crouch-c.limp*10), y=.12+c.pitch, x=c.roll); crawler(b, c, 2, 9, 15, 1.4, dk, ice, L=12, reach=1.25); b.cone((0, 0, 0), (-15, 0, 3), 4.6, 2.2, ice, hi, 3); b.cone((-15, 0, 3), (-23, 0, 9+sin(c.fl*2*pi)*2), 2.4, .6, dk, hi, 6)
    for i in range(5): b.cone((-2-i*3.4, 0, 3), (-5-i*3.4, 0, 9-i*.5), 1.5, .5, (150, 220, 255), hi, 6, em=1 if i % 2 else 0)
    b.cone((2, 0, 1), (9, 0, 13), 4, 3, ice, hi, 6); b.push((10, 0, 15), y=c.head*.6-c.pitch, z=c.look); b.cone((-2, 0, 1), (6, 0, -2), 3.4, 1.4, dk, ice, 6); eyes(b, 2.5, 3, 1.6, 1.4, (190, 250, 255)); [b.cone((-2, s*2, 2), (-9, s*5, 8), 1, .5, hi) for s in (-1, 1)]; b.pop()
    for s in (-1, 1): sh = V(8, s*4, 10); a = .9+w*1.0-q*1.6; el = sh+V(cos(a)*9, s*(5-3*q), sin(a)*9); tip = el+V(13*cos(-.9+w*.9+q*.9), -s*2*q, 13*sin(-.9+w*.9+q*.4)); b.cone(sh, el, 1.8, 1.5, dk); b.cone(el, tip, 2.2, .5, (170, 226, 250), (255, 255, 255), 6); b.tri(el, tip, el+V(1, 0, -4.5), hi, ice, 6)
    b.pop()
def frostowl(b, c):
    W1 = (232, 238, 246); G = (150, 168, 196)
    c['wings'] = 1
    def crest(b, c, S, r):
        for s in (-1, 1): b.cone((0, s*r*.7, r*.6), (-3, s*r*1.4, r*2.0), 1.4, .5, G, W1, 6); b.ell((r*.62, s*r*.42, r*.2), (1.5, 2.6, 2.6), (214, 222, 236)); b.ball((r*.95, s*r*.42, r*.25), 1.5, (120, 220, 255), em=1)
    bird(b, c, 10, W1, W1, G, W1, (90, 90, 110), (60, 60, 78), beaklen=.22, neck=.15, tail=.9, crest=crest, fly=1, z=22, leglen=.5, belly=(196, 208, 226), wl=2.6, headr=.62, npat=4, eye=(120, 220, 255))
    if c.wd or c.st: b.push((0, 0, 13)); [b.cone((3, s*4, 0), (7+4*c.st, s*4, -6), 1.5, 1, (90, 90, 110)) for s in (-1, 1)]; b.pop()
def yeti(b, c):
    fur = (206, 220, 236); sk = (92, 116, 156)
    def head(b, c):
        b.ell((2, 0, 3), (9, 9, 8.5), fur, None, 1); b.ell((7, 0, 1), (5, 6, 5.5), sk, (70, 90, 128)); eyes(b, 11, 2.7, 3.4, 1.4, (130, 230, 255)); b.push((8, 0, -2), y=-c.jaw*.6); b.ell((1, 0, -1.5), (4.5, 5, 2.6), sk); [b.cone((4.4, s*3, 0), (5.2, s*3.4, 4.2), 1.2, .5, (240, 236, 220)) for s in (-1, 1)]; b.pop()
        if c.jaw > .3: b.ell((8, 0, -1.6), (3.6, 4, 2.4), (60, 20, 40))
        for s in (-1, 1): horn(b, (1, s*7, 7), [(-1, s*5, 2), (3, s*4, 5), (5, s*0, 5)], 2.8, (120, 170, 210), (210, 240, 255))
    def hands(b, c, s, a):
        b.ell((0, 0, 0), (6.4, 6, 6), sk, (70, 90, 128)); [b.cone((3, k*3, -2), (8*cos(a)+2, k*3.4, -7+8*max(0, sin(a))), 1.7, .5, (226, 240, 250)) for k in (-1, 0, 1)]
    def back(b, c):
        for i in range(5): b.cone((-7+i, (i-2)*4.4, 17+abs(i-2)*-2), (-13+i, (i-2)*6, 26-abs(i-2)*3), 2.6, .5, (130, 200, 236), (236, 250, 255), 6)
        for i in range(10): a = i*.63; b.cone((-2+8*cos(a), 13*sin(a), 6), (-3+9*cos(a), 14*sin(a), -3), 3.6, 1.2, fur, (160, 180, 206), 6)
    biped(b, c, 22, fur, (164, 184, 210), 1, R=13, leg=6.4, arm=6, armL=1.15, head=head, hunch=.7, hands=hands, back=back)

# ================================================================ SKARN
def magmacrab(b, c):
    sh = (86, 54, 54); lav = (255, 140, 40); q = c.cut; b.push((0, 0, 11+c.bob*.7-c.crouch-c.limp*6), x=c.roll, y=c.pitch*.6); crawler(b, c, 3, 12, 11, 2.0, (120, 44, 34), (74, 34, 34), L=14, reach=1.1)
    b.ell((0, 0, 0), (13, 15, 6), (140, 50, 36), (90, 36, 30)); b.ell((-2, 0, 5), (13, 14, 9.5), sh, (120, 74, 60), 5); g = c.glow
    for i, (x, y, r) in enumerate(((-2, 0, 4.4), (-8, 6, 3), (-8, -6, 3), (4, 7, 2.6), (4, -7, 2.6))): b.cone((x, y, 9), (x*1.1, y*1.1, 14+(3 if i == 0 else 0)), r+1.2, r*.8, (70, 44, 46), None, 5); b.ball((x*1.1, y*1.1, 14.6+(3 if i == 0 else 0)+g*1.5), r*.7+g, lav, (255, 220, 110), 4, em=1)
    for s in (-1, 1):
        b.cone((12, s*3, 3), (15, s*4, 9), 1, .8, (120, 44, 34)); b.ball((15.4, s*4, 10), 1.5, (255, 220, 90), em=1); a = .2+c.wd*1.0-q*.5; big = 1.35 if s > 0 else 1.0; e = V(13, s*15, 2); h = e+V(9*cos(a)+5*q, -s*4, 9*sin(a)); b.cone((8, s*11, 0), e, 2.6, 2.6, (120, 44, 34)); b.cone(e, h, 2.8, 3.4, (140, 50, 36)); o = .35+.5*c.wd+.3*c.lift-.35*q; b.ell(h+V(2, 0, 0), (5*big, 3.6*big, 4.6*big), (168, 62, 40), (100, 40, 34), 5)
        for k in (1, -.55): b.cone(h+V(4*big, 0, k*1.5), h+V(4*big+8*big*cos(o*k), 0, k*2+8*big*sin(o*k)), 2.6*big, .7, (168, 62, 40), (255, 190, 90), 6)
    b.pop()
def cinderhound(b, c):
    f = (58, 44, 48); em = (255, 120, 30)
    def one(b, c, off, s):
        b.push((0, s*4.6, 0), z=s*.35); b.cone((-7, -s*3.5, -4), (0, 0, 0), 4, 3.4, f, em, 1); b.ell((2, 0, .6), (5, 3.8, 4), f, (40, 30, 34), 1); b.cone((5, 0, 0), (11, 0, -1), 2.8, 1.9, (72, 54, 56)); cc = C(jaw=max(c.jaw, .15+.25*abs(sin(c.u*pi*2+off)))); jaw(b, cc, 9, 1.8, 2, (52, 38, 42), dz=-2.6); eyes(b, 4.8, 2.6, 2.2, 1.0, (255, 230, 90)); [b.cone((-1, k*2.6, 3), (-4, k*4, 8), 1.6, .5, f) for k in (-1, 1)]
        if c.jaw > .5: b.ball((9, 0, -2.6), 1.6, em, em=1)
        b.pop()
    def head(b, c): one(b, c, 0, 1); one(b, c, 2, -1)
    def back(b, c):
        for i in range(7): x = 9-i*3.2; h = 5+2.5*sin(i*1.7+c.u*6.28); b.cone((x, 0, 5.5), (x-4, sin(i+c.u*6)*1.2, 7+h), 2.4, .6, (255, 90, 20), (255, 226, 110), 6, em=1)
    def tail(b, c): b.path([V(0, 0, 0), V(-6, sin(c.fl*6.28)*2, 3), V(-12, sin(c.fl*6.28+1)*4, 8)], 1.8, 1, f); b.ball((-12, sin(c.fl*6.28+1)*4, 8), 2.6, em, (255, 226, 110), 4, em=1); b.cone((-12, sin(c.fl*6.28+1)*4, 8), (-15, sin(c.fl*6.28+1)*5, 13), 2.2, .5, em, (255, 226, 110), 6, em=1)
    quad(b, c, 20, 15, 6.8, 5.4, 1.9, f, (255, 110, 30), 8, leg=(46, 34, 38), hoof=(255, 130, 40), neck=(6, .6, 5, 3.8), head=head, tail=tail, back=back, stride=8)
def sootwing(b, c):
    f = (54, 42, 50); fl = c.fl; z = 24-c.limp*22+3*sin(-fl*6.28); b.push((0, 0, z-c.crouch), y=.5+c.pitch+.5*c.wd-.6*c.st, x=c.roll); b.ell((0, 0, 0), (8, 5.6, 5.6), f, (98, 66, 62), 1); b.ell((5, 0, 2), (5, 5, 5), (120, 80, 66), None, 1); flap = sin(fl*6.28)*.95+.2
    for s in (-1, 1): bat_wing(b, (4, s*4, 3), s, 1-.4*c.limp, flap, 26, f, (150, 54, 34)); b.cone((-6, s*2.4, -2), (-11, s*3, -5), 1.3, .8, f)
    b.push((9, 0, 4), y=-.5-c.pitch+c.head*.6); b.ell((1, 0, 0), (5, 4.8, 4.6), f, None, 1); b.cone((4, 0, -.5), (7, 0, -1.4), 2.4, 1.6, (120, 84, 78)); jaw(b, c, 5, 1.5, 1.6, (80, 50, 54), dz=-2.6); eyes(b, 4.4, 2.6, 1.6, 1.2, (255, 170, 40)); [(b.cone((-1, s*3, 3), (-3, s*6.4, 11), 2.4, .6, f), b.cone((0, s*3.2, 3.6), (-2, s*6, 9), 1.4, .5, (176, 90, 80))) for s in (-1, 1)]; b.pop(); b.pop()
def kilnwyrm(b, c):
    hide = (62, 46, 54); lav = (255, 130, 36)
    def head(b, c):
        b.ell((6, 0, 1), (12, 10, 7.4), hide, (110, 74, 66), 5); b.cone((10, 0, 0), (20, 0, -1.5), 7, 5, hide, (110, 74, 66), 5); b.push((4, 0, -3.4), y=-c.jaw*.6); b.cone((0, 0, 0), (17, 0, 0), 6, 4.2, (92, 60, 60)); 
        for k in range(4):
            for s in (-1, 1): b.cone((6+k*3.6, s*(5-k*.4), 2), (6+k*3.6, s*(5-k*.4), 5.4), 1, .5, (250, 232, 200))
        b.pop()
        if c.jaw > .25: b.ell((10, 0, -2.8), (8, 4.4, 2.2+c.jaw), lav, (255, 226, 120), 4, em=1)
        eyes(b, 9, 7.6, 5, 1.9, (255, 230, 110))
        for s in (-1, 1): [b.cone((-1-k*3, s*(7+k*.5), 2+k*1.6), (-8-k*4, s*(12+k*2), 6+k*4), 2.2, .5, (200, 84, 40), (255, 210, 110), 6, em=1) for k in range(3)]
    def back(b, c):
        for i in range(8): x = 18-i*5.4; b.cone((x, 0, 9-abs(i-3)*.4), (x-3, 0, 17-abs(i-3)*1.1), 3, .6, (120, 60, 44), lav, 6)
        for i in range(12): a = i*1.7; b.ball((17-i*3.2, 11.0*(1 if i % 2 else -1)*(.86+.1*sin(a)), 3*sin(a)), 2.0+.6*sin(c.u*6.28+a), lav, (255, 220, 110), 4, em=1)
    def tail(b, c): t = c.tail; b.path([V(0, 0, 0), V(-11, t*7, -4), V(-22, t*16, -7), V(-33, t*27, -8), V(-42, t*37, -6)], 8, 2, hide, (110, 74, 66), 5); b.ball((-42, t*37, -6), 4, lav, (255, 220, 110), 4, em=1)
    quad(b, c, 36, 14, 12, 10.5, 4.2, hide, (116, 78, 68), 5, leg=(80, 54, 56), hoof=(44, 32, 38), W=12, stride=9, neck=(9, .35, 10, 8), head=head, tail=tail, back=back, legpat=0, knee=1, long=1.15)

# ================================================================ VERDANCE
def mantis(b, c):
    g = (94, 168, 66); dk = (52, 104, 54); pk = (240, 130, 170); w = c.wd; q = c.cut; b.push((0, 0, 14+c.bob-c.crouch-c.limp*9), x=c.roll, y=c.pitch); crawler(b, c, 2, 9, 14, 1.2, dk, g, L=10, reach=1.3); b.cone((0, 0, 0), (-18, 0, 4), 4.8, 2.6, g, dk, 3); sp = c.st*.9+c.air+c.lift*.8
    for s in (-1, 1): b.quad((-1, s*2, 5), (-3, s*(5+14*sp), 7+8*sp), (-20, s*(4+16*sp), 6+5*sp), (-19, s*1, 6), (128, 196, 84), pk, 6); b.quad((-1, s*1, 4), (-2, s*(4+9*sp), 5+4*sp), (-15, s*(3+11*sp), 5+2*sp), (-15, s*.5, 5), (190, 226, 150), pk, 6)
    b.cone((2, 0, 1), (11, 0, 16), 3.4, 2.4, g, dk, 3); b.push((12, 0, 19), y=c.head*.6-c.pitch, z=c.look+sin(c.u*6.28)*.1); b.cone((-1, 0, 1), (4, 0, -3), 3.2, 1.2, g); [(b.ball((1.6, s*3.4, 2.2), 2.1, pk, (120, 40, 90), 4, em=1), b.path([V(1, s*1.4, 3), V(4, s*4, 9), V(0, s*7, 13)], .8, .5, dk)) for s in (-1, 1)]; b.pop()
    for s in (-1, 1): sh = V(10, s*3, 13); a = 1.0+w*.9-q*1.7; el = sh+V(cos(a)*11, s*(4-3*q), sin(a)*11); a2 = -1.7+w*.9+q*1.5; tip = el+V(14*cos(a2), -s*2*q, 14*sin(a2)); b.cone(sh, el, 2.0, 2.6, g, dk, 3); b.cone(el, tip, 2.0, .6, (130, 200, 80), pk, 6); [b.cone(mix(el, tip, k), mix(el, tip, k)+V(-2.4*sin(a2)*-1, 0, 2.4*cos(a2)*-1), .9, .5, (250, 230, 220)) for k in (.3, .5, .7, .9)]
    b.pop()
def mawblossom(b, c):
    gr = (72, 138, 62); pet = (220, 62, 104); t = c.u*6.28; o = c.jaw+.2; b.push((0, 0, 4-c.limp*2), x=c.roll*.8)
    for i in range(6): a = i*1.047+.3+sin(t+i)*.12; r1 = V(cos(a)*9, sin(a)*9, 3+2*max(0, sin(t+i*2))*c.gait); r2 = V(cos(a+.3)*18, sin(a+.3)*17, -3+5*max(0, sin(t+i*2))*c.gait); b.path([V(0, 0, 4), r1, r2], 3, 1, (96, 110, 58), gr, 6); b.quad(r1*.6, r1+V(0, 0, 4), r2*1.05+V(0, 0, 5), r1+V(4*sin(a), -4*cos(a), 1), (60, 140, 58), (128, 200, 88), 6)
    lean = 6+c.dx*.4; b.path([V(0, 0, 3), V(-3+sin(t)*1.0, 0, 12), V(lean*.3, 0, 20), V(lean, 0, 25+c.bob-c.crouch*2)], 3.6, 3.0, gr, (150, 180, 80), 3); b.push((lean, 0, 27+c.bob-c.crouch*2), y=.15+c.head*.6+c.pitch, z=c.look)
    for i in range(9): a = i*.698; d = V(-.35, cos(a), sin(a)); b.quad(d*4, d*7+V(-2, -sin(a)*4, cos(a)*4), d*15+V(-4, 0, 0), d*7+V(-2, sin(a)*4, -cos(a)*4), pet, (255, 190, 120), 6)
    b.push((0, 0, 0), y=o*.45); b.ell((6, 0, 2.6), (9, 8, 4.6), (190, 50, 84), (120, 30, 60), 4); [b.cone((13.4*cos(k)-1, 8*sin(k), 1), (14.6*cos(k), 8*sin(k), -4.4), 1.1, .5, (250, 240, 214)) for k in np.linspace(-1.1, 1.1, 7)]; b.pop(); b.push((0, 0, 0), y=-o*.55); b.ell((6, 0, -2.4), (9, 8, 4.2), (190, 50, 84), (110, 160, 70), 0); b.ell((6, 0, .4), (7.4, 6.4, 1.8), (120, 24, 54)); [b.cone((13.4*cos(k)-1, 7.6*sin(k), 0), (14.4*cos(k), 7.6*sin(k), 4.8), 1.1, .5, (250, 240, 214)) for k in np.linspace(-1.0, 1.0, 6)]; b.ball((6, 0, 1), 2.4+2*c.glow, (170, 255, 80), em=1); b.pop(); b.pop()
    for s in (-1, 1): st = c.st if c.k != 'cast' else 0; b.path([V(0, s*3, 10), V(6, s*(12-5*st), 18+5*c.wd), V(14+20*st, s*(13-10*st), 12+8*c.wd-3*st), V(17+34*st, s*(9-8*st), 17-7*st)], 2, 1.2, gr, pet, 6)
    b.pop()
def gulper(b, c):
    g = (74, 150, 96); bl = (226, 214, 140); a = c.air; h = 9+c.bob*.6-c.crouch*1.2-c.limp*3; b.push((0, 0, h), y=.28+c.pitch+c.head*.2, x=c.roll); pf = c.lift+c.wd*.5
    b.ell((0, 0, 1), (16, 13, 10), g, bl, 4); b.ell((7, 0, 4), (11, 13.4, 8), g, bl, 4); b.ell((9, 0, -2), (8+pf*2, 11+pf*3, 5+pf*4), bl, (240, 236, 180), 0)
    b.push((4, 0, 0), y=-c.jaw*.42); b.ell((7, 0, -1), (9, 12, 3.4), bl, (200, 190, 120)); b.pop()
    if c.jaw > .25: b.ell((9, 0, .5), (8, 11, 1+c.jaw*3.4), (120, 34, 56))
    for i in range(7): b.ball((4-i*3, 7*sin(i*2.3), 10-abs(i-2)*.7), 2.0, (240, 150, 60), (255, 220, 110), 4, em=1 if c.glow > .4 else 0)
    for s in (-1, 1):
        b.ell((9, s*7.4, 10), (4.4, 4.2, 4.4), g); b.ball((11.8, s*8.6, 11), 2.8, (255, 210, 60), em=1); b.cone((14.2, s*9.4, 10), (14.2, s*9.4, 12.4), .9, .9, (20, 16, 20)); sp = c.gait*max(0, sin(c.ph*6.28))
        hip = b.w((-9, s*11, -1)); f = V(hip[0]-2-14*a-5*sp, hip[1]+s*4, 0 if a < .1 else hip[2]-9); kn, ft = b.limb(hip, f, 12, 13, V(1, s*.6, .8), (5.4, 3.6, 2), g, bl, 4); b.st.append((np.eye(3), np.zeros(3))); [b.cone(ft, ft+V(6, s*(k*4+1), 0), 1.5, .8, (240, 150, 60)) for k in (-1, 0, 1)]; b.pop()
        hip = b.w((9, s*10, -3)); f = V(hip[0]+3+8*a+3*sp, hip[1]+s*3, 0 if a < .1 else hip[2]-4); kn, ft = b.limb(hip, f, 7, 7, V(-1, s, 0), (3.4, 2.4, 1.7), g, bl, 4); b.st.append((np.eye(3), np.zeros(3))); [b.cone(ft, ft+V(4, s*(k*3+1), 0), 1.2, .7, (240, 150, 60)) for k in (-1, 0, 1)]; b.pop()
    b.pop()
def coil(b, c):
    g = (40, 146, 96); go = (236, 214, 90); t = c.u*6.28*(1 if c.an in ('idle', 'move') else 0); w, s = c.wd, c.st; lim = c.limp; up = (30+c.bob*1.5+6*w+4*c.lift-10*s)*(1-lim*.86); fx = 10-9*w+26*s; pts = []
    for i in range(16): k = i/15.0; pts.append(V(-8-46*k, sin(k*9-t)*(12-3*k)*(1 if c.gait else .9), 5.0-2.4*k))
    if c.k == 'spin': pts = [V(20*cos(k*5.6+2.4), 20*sin(k*5.6+2.4), 5-1.5*k) for k in np.linspace(0, 1, 16)]
    neck = [V(-8, pts[0][1], 5), V(-2, pts[0][1]*.6, 8+up*.12), V(-4+fx*.2, sin(t)*2*(1-s), 8+up*.45), V(-1+fx*.5, sin(t)*1.5, 7+up*.8), V(3+fx*.85, 0, 6+up)]
    b.push((0, 0, 0)); b.path(neck, 7.4, 6.2, g, go, 2); b.path(pts, 7.4, 1.4, g, go, 2)
    for i in range(1, 15, 2): b.ell(pts[i]+V(0, 0, 4.6*(1-i/20.0)+1.2), (3.4*(1-i/22.0), 2.4, 1.8), go, (250, 240, 150))
    for i in range(1, 5): b.cone(neck[i]+V(-6, 0, 1), neck[i]+V(-11, 0, 4), 2, .5, (240, 90, 80), (255, 200, 90), 6)
    H_ = neck[-1]; b.push(H_, y=c.head*.8+.05-.1*s, z=c.look*2)
    for sd in (-1, 1): hood = .5+.5*max(w, c.lift); b.quad((-4, sd*2, 5), (-6, sd*(8+9*hood), 2), (-7, sd*(6+8*hood), -11), (-5, sd*2, -14), g, (240, 90, 80), 6); b.ball((-6.4, sd*(6+4*hood), -3), 2.2, go, em=1)
    b.ell((4, 0, 1.4), (9.6, 7, 5), g, go, 2); jaw(b, c, 12, 4, 0, (60, 130, 90), dz=-2.4); 
    if c.jaw > .2: b.ell((7, 0, -2), (6, 4, 1.4+c.jaw*1.6), (150, 40, 60)); [b.cone((10.6, sd*3, -1), (11.4, sd*3, -7), 1.2, .5, (250, 246, 226)) for sd in (-1, 1)]
    else: b.path([V(13, 0, -1.6), V(18, 0, -2.4), V(21, 1.6*sin(t*2), -1.6)], .8, .6, (220, 50, 70))
    eyes(b, 7.4, 5.6, 3.6, 1.7, (255, 90, 60)); [b.cone((-1+k*2, 0, 5.4), (-4+k*2, 0, 12+k*2), 2, .5, (240, 90, 80), (255, 210, 100), 6) for k in range(3)]; b.pop(); b.pop()

# ================================================================ AVALORN
def griffin(b, c):
    f = (206, 150, 70); wh = (248, 238, 214); a = c.air; fl = c.lift; sp = max(a, fl, .9*c.wings); flap = sin(c.fl*2*6.28)*.8+.5
    def head(b, c):
        b.ell((2, 0, 1), (6, 5, 5.4), wh, None, 1); b.cone((6, 0, .6), (11, 0, -1.6), 2.9, .8, (246, 180, 50)); b.cone((11, 0, -1.4), (11.4, 0, -4.6), 1.2, .5, (226, 150, 40)); jaw(b, c, 6, 1.6, 0, (214, 140, 40), dz=-2.4); eyes(b, 5, 4, 2, 1.1, (255, 150, 30))
        for s in (-1, 1): b.cone((-1, s*3.4, 5), (-4, s*5, 11), 1.9, .5, wh, f, 6)
        for i in range(8): an = i*.785; b.cone((-3, 4.6*cos(an), 4.6*sin(an)), (-9, 6.4*cos(an), 6.4*sin(an)-2), 2.2, .6, wh, (226, 200, 150), 6)
    def back(b, c):
        for s in (-1, 1): feather_wing(b, (6, s*6, 7), s, .12+.88*sp, flap, 34*(.75+.25*sp), (222, 166, 78), wh, n=7, bone=1.7)
    def tail(b, c): b.path([V(0, 0, 0), V(-8, c.tail*5, -3), V(-15, c.tail*10, 2)], 1.6, 1.2, f); b.ball((-16, c.tail*10, 3), 3, (150, 90, 40), None, 1)
    b.push((0, 0, 9*a+5*fl)); quad(b, c, 23, 18, 8.4, 7.2, 2.6, f, (240, 206, 140), 1, leg=(210, 156, 76), hoof=(236, 190, 90), neck=(9, .95, 7, 5), head=head, tail=tail, back=back); b.pop()
def sunhart(b, c):
    f = (190, 120, 64); g = (255, 214, 110); wh = (250, 236, 206)
    def head(b, c):
        b.ell((2, 0, 0), (6, 3.6, 4), f, None, 1); b.cone((5, 0, -.6), (11, 0, -2.6), 2.6, 1.9, (212, 150, 92)); b.ball((12, 0, -2.4), 1.2, (50, 34, 34)); jaw(b, c, 7, 1.4, 0, (170, 104, 60), dz=-3); eyes(b, 4.6, 3, 1.4, 1.1, (255, 250, 200))
        for s in (-1, 1):
            b.cone((-1, s*3, 2.4), (-4, s*8, 4), 1.7, .6, f); p = [V(0, s*2, 4), V(-4, s*6, 11), V(-3, s*11, 18), V(3, s*13, 25)]; b.path(p, 1.9, 1.0, (232, 186, 96), g, 6, em=1)
            for k, q in ((1, (7, 1, 6)), (2, (8, 0, 5)), (2, (-6, 5, 6)), (3, (5, -4, 6)), (3, (-4, 3, 6))): b.cone(p[k], p[k]+V(q[0], s*q[1], q[2]), 1.3, .5, g, (255, 250, 214), 6, em=1)
        b.ball((3, 0, 6), 1.6+c.glow*2, (255, 250, 200), em=1)
    def back(b, c): [b.ell((6-i*4.2, s*4.6, 3.6), (1.5, 1.1, 1.2), wh) for i in range(5) for s in (-1, 1)]; [b.cone((13-i*1.4, 0, -4+i*.4), (12-i*1.4, 0, -11+i), 2.4, .7, wh) for i in range(4)]
    quad(b, c, 23, 25, 7.2, 6.4, 1.7, f, wh, 1, leg=(150, 92, 54), hoof=(255, 214, 110), stride=9, neck=(14, 1.05, 5.4, 3.4), head=head, back=back, tail=lambda b, c: b.cone((0, 0, 0), (-5, 0, 2), 2.4, 1, wh))
def scarab(b, c):
    g = (226, 170, 40); hi = (255, 236, 140); dk = (92, 60, 40); w = max(c.lift, c.air); roll_ = c.k == 'spin' and c.st+c.wd > .3
    if roll_: b.push((0, 0, 14)); b.push((0, 0, 0), y=-c.yaw*2); b.ell((0, 0, 0), (13, 12, 13), g, hi, 3); [b.cone((12*cos(k), 0, 12*sin(k)), (15*cos(k), 0, 15*sin(k)), 2, .6, dk) for k in np.linspace(0, 6.28, 9)[:-1]]; b.pop(); b.pop(); return
    b.push((0, 0, 9+c.bob*.6-c.crouch-c.limp*3+8*c.air), y=c.pitch, x=c.roll); crawler(b, c, 3, 9, 9, 1.6, dk, (140, 92, 44), L=13, reach=1.15); b.ell((0, 0, 0), (13, 10, 6), dk, (60, 40, 34))
    for s in (-1, 1): b.push((7, s*1, 6), z=-s*.75*w, x=-s*.5*w); b.ell((-9, s*4.4, -2), (12.4, 6.6, 7.6), g, hi, 3); b.pop()
    if w > .2: [b.quad((4, s*2, 6), (0, s*24*w, 12+4*sin(c.fl*12)), (-14, s*24*w, 9+4*sin(c.fl*12)), (-10, s*2, 5), (236, 214, 150), (255, 250, 220), 6, al=.75) for s in (-1, 1)]
    b.ell((9, 0, 1.6), (6.4, 8.4, 6), g, hi, 0); b.push((14, 0, 1), y=c.head*.7); b.ell((0, 0, 0), (4.4, 5, 3.4), dk); horn(b, (2, 0, 1), [(5, 0, 2), (5, 0, 5), (1, 0, 6)], 2.4, (246, 196, 70), hi, 6); [b.cone((2, s*3, -1), (8, s*3-s*3*c.st, -2), 1.3, .5, dk) for s in (-1, 1)]; eyes(b, 1.6, 4, 1.4, 1.2, (90, 240, 255)); b.pop(); b.pop()
def chimera(b, c):
    f = (196, 132, 66); mane = (150, 66, 40); 
    def head(b, c):
        for i in range(14): an = i*.449; r = 10.5+1.5*(i % 2); b.cone((-2, 5.5*cos(an), 5.5*sin(an)), (-6, r*cos(an), r*sin(an)-1), 3.6, 1.2, mane, (232, 150, 60), 6)
        b.ell((3, 0, 1), (8, 7.4, 7), f, None, 1); b.ell((9, 0, -1.4), (5, 4.6, 3.8), (230, 186, 130)); b.ball((13.4, 0, .6), 1.6, (60, 34, 38)); b.push((5, 0, -4), y=-c.jaw*.65); b.cone((0, 0, 0), (7, 0, 0), 4, 3, (214, 160, 104)); [b.cone((6.4, s*2.4, 2), (6.8, s*2.6, 5.4), 1.1, .5, (250, 244, 224)) for s in (-1, 1)]; b.pop()
        if c.jaw > .3: b.ell((8, 0, -4), (4.6, 3.6, 1.6+c.jaw*1.4), (255, 140, 40), (255, 230, 130), 4, em=1); [b.cone((12, s*2.4, -3), (12.6, s*2.4, -6.6), 1.1, .5, (250, 244, 224)) for s in (-1, 1)]
        eyes(b, 9, 4.4, 3.8, 1.4, (255, 220, 90)); [b.ball((-1, s*7, 7.4), 2.6, f) for s in (-1, 1)]
    def back(b, c):
        lk = sin(c.u*6.28); b.path([V(-2, 0, 9), V(1, 5, 17), V(6, 7+lk, 21)], 4.4, 3.2, (214, 206, 196), None, 1); b.push((8, 7+lk, 23), z=.35, y=.1+c.glow*.4); b.ell((1, 0, 0), (5.6, 3.4, 3.8), (224, 216, 204), None, 1); b.cone((4, 0, -.6), (8.4, 0, -2), 2.3, 1.7, (190, 176, 168)); eyes(b, 3, 2.8, 1.4, 1.1, (120, 255, 200)); b.cone((4, 0, -3), (3, 0, -8), 1.4, .5, (240, 236, 226)); [horn(b, (-1, s*2, 3), [(-3, s*1.5, 5), (-6, s*2, 3), (-6, s*2, -1)], 2.0, (110, 88, 76), (190, 164, 130)) for s in (-1, 1)]; b.pop()
        for s in (-1, 1): bat_wing(b, (2, s*9, 9), s, .35+.65*max(c.lift, c.rear, c.air), .6+.5*sin(c.fl*12), 34, (130, 70, 56), (178, 72, 52), bone=1.8)
    def tail(b, c): t = sin(c.u*6.28)*.6; st = c.st if c.k == 'cast' else 0; p = [V(0, 0, 0), V(-10, t*4, 3), V(-15, t*8, 12), V(-10+8*st, t*7, 21+3*st), V(-3+18*st, t*5, 24+2*st)]; b.path(p, 4, 2.8, (92, 140, 70), (214, 200, 100), 2); b.push(p[-1]); b.ell((3, 0, 0), (5.4, 3.6, 2.8), (92, 140, 70), None, 2); eyes(b, 4.4, 2.6, 1.6, 1.0, (255, 80, 50)); jaw(b, C(jaw=.2+st), 5.6, 1.6, 1.4, (120, 160, 90), dz=-1.4); b.pop()
    quad(b, c, 30, 22, 12, 10, 4.0, f, (232, 190, 130), 1, leg=(176, 116, 58), hoof=(120, 72, 44), neck=(8, .8, 10, 8), head=head, back=back, tail=tail)

# ================================================================ THE CORAL THRONE
def boxer(b, c):
    cols = [(40, 170, 160), (240, 120, 50), (90, 80, 190), (60, 200, 120)]; w, s = c.wd, c.st; b.push((0, 0, 9+c.bob*.7-c.crouch-c.limp*4), y=.05+c.pitch, x=c.roll); crawler(b, c, 4, 7, 9, 1.2, (236, 130, 60), (240, 190, 90), L=18, reach=1.05)
    for i in range(8): x = 4-i*4.2; b.ell((x, 0, 1.6-.12*i*i*.3), (3.6, 6.8-.35*i, 5.4-.25*i), cols[i % 4], (250, 220, 130), 0)
    for k in range(5): a = (k-2)*.42; b.quad((-29, 0, 0), (-32, (k-2)*3-1, 1), (-40*cos(a*.3), 13*sin(a)*1.2, 5), (-32, (k-2)*3+1, 1), cols[(k+1) % 4], (255, 120, 170), 6)
    b.path([V(5, 0, 2), V(10, 0, 8+3*w), V(14, 0, 12+3*w)], 5.4, 4, (50, 160, 150), (240, 150, 70), 3); b.push((15, 0, 14+3*w), y=c.head*.5)
    for sd in (-1, 1): b.cone((1, sd*2, 1), (4, sd*4, 6), 1.1, 1, (240, 130, 60)); b.ell((4.4, sd*4.4, 7.4), (2.6, 2.8, 2.6), (150, 230, 255), (255, 120, 190), 3, em=1); b.path([V(2, sd*1.6, 3), V(10, sd*5, 11), V(4, sd*9, 18)], .8, .5, (255, 110, 90)); b.quad((3, sd*1.5, 0), (9, sd*3, 3), (11, sd*8, 1), (4, sd*6, -1), (255, 160, 80), (255, 90, 120), 6)
    b.pop()
    for sd in (-1, 1): on = s if (c.k != 'cut' or sd > 0 or c.q > .6) else 0; p0 = V(10, sd*4.6, 6); el = p0+V(4-4*w+7*on, sd*4*(1-on), -2+3*w); fist = el+V(2+15*on-4*w, -sd*2*on, 3+4*w-3*on); b.cone(p0, el, 2, 2, (60, 180, 150)); b.cone(el, fist, 1.9, 1.6, (240, 150, 60)); b.ell(fist+V(2, 0, 0), (4.2, 3.6, 3.6), (240, 60, 70), (255, 180, 90), 4, em=1 if on > .4 else 0)
    b.pop()
def medusa(b, c):
    be = (150, 130, 240); gl = (190, 240, 255); pu = sin(c.u*6.28); z = 27+pu*2-c.limp*22+5*c.wd-6*c.st; r = 12-1.4*pu+2.4*c.st; b.push((0, 0, z), x=c.roll*.5, y=.12*c.gait+c.pitch*.5)
    for i in range(10): a = i*.628; p = [V(cos(a)*r*.72, sin(a)*r*.72, -2)]; [p.append(p[-1]+V(cos(a)*(1.0+2.6*c.st*k*.6)-1.6*c.gait, sin(a)*(1.0+2.6*c.st*k*.6)+sin(c.u*6.28-k*1.1+i)*1.4, -4.4*(1-.4*c.st))) for k in range(1, 6)]; b.path(p, 1.3, .6, (206, 160, 250) if i % 2 else (120, 200, 250), gl, 6, em=1 if (i % 2 or c.glow > .4) else 0, al=.9)
    for i in range(4): a = i*1.57+.6; b.path([V(cos(a)*3, sin(a)*3, -2), V(cos(a)*4+pu, sin(a)*4, -9), V(cos(a+.5)*4, sin(a+.5)*4+pu, -17)], 2.6, 1, (250, 170, 220), (255, 230, 250), 4, al=.9)
    b.ell((0, 0, 0), (r, r, 9+pu), be, (110, 90, 200), 0, al=.82); b.ell((0, 0, -1.6), (r*1.04, r*1.04, 2.6), (210, 190, 255), None, 3, al=.9); [b.ball((cos(i*1.05)*r*.62, sin(i*1.05)*r*.62, 5.4), 1.9, (255, 170, 220), em=1) for i in range(6)]; b.ball((0, 0, 9), 2.4+1.5*c.glow, gl, em=1)
    for s in (-1, 1): b.ball((r*.86, s*3.8, 1.6), 1.8, (30, 20, 60)); b.ball((r*.93, s*3.5, 2.4), .8, (255, 255, 255), em=1)
    b.pop()
def wreckback(b, c):
    red = (214, 82, 56); wd = (130, 88, 54); hide = c.sinkin if c.sinkin else (c.lift if c.k == 'cast' else 0); b.push((0, 0, 9+c.bob*.7-c.crouch-c.limp*3), x=c.roll*.7, y=c.pitch*.7); 
    if c.k != 'spin' or c.q < .2 or c.q > .92:
        crawler(b, c, 2, 11, 9, 2.0, red, (246, 170, 100), L=10, reach=1.1); b.ell((9, 0, 0), (7, 6.4, 5), red, (246, 170, 100), 4)
        for s in (-1, 1): b.cone((13, s*2.4, 3), (17, s*3.4, 10), 1.0, .9, red); b.ball((17.2, s*3.4, 11), 1.7, (30, 24, 30)); b.ball((18, s*3.2, 11.8), .7, (255, 255, 255), em=1); bg = 1.4 if s > 0 else .95; a = .1+c.wd-c.st*.4; h = V(18+6*c.st, s*(11-4*c.st), 2+8*a); b.cone((10, s*6, 0), (13, s*12, 1), 2.4, 2.4, red); b.cone((13, s*12, 1), h, 2.6, 3, red); b.ell(h+V(3, 0, 0), (5.4*bg, 4*bg, 4.4*bg), red, (246, 170, 100), 4); [b.cone(h+V(5*bg, 0, k), h+V(12*bg, 0, k*(2+4*(1-c.st))), 2.4*bg, .7, red, (255, 226, 190), 6) for k in (1, -.8)]
    b.push((-5, 0, 7), y=.18-.1*c.wd)     # the stern of a small ship for a shell
    b.ell((0, 0, 0), (15, 11.4, 10), wd, (96, 62, 42), 3); [b.path([V(-11, s*7, -4), V(0, s*11.6, -2), V(11, s*7.6, -1)], 1.5, 1.5, (176, 122, 70)) for s in (-1, 1)]
    for x in (-8, 0, 8): b.path([V(x, -10, 1), V(x, -6, 8.4), V(x, 6, 8.4), V(x, 10, 1)], 1.2, 1.2, (92, 60, 42))
    b.cone((-4, 0, 9), (-7, 0, 27), 1.3, 1.0, (110, 74, 48)); b.quad((-5, 0, 25), (-6, 9+2*sin(c.u*6.28), 23), (-5, 10+2*sin(c.u*6.28), 14), (-4, 0, 13), (52, 40, 48), (150, 40, 44), 6); b.cone((4, 0, 9), (15+2*c.st, 0, 12+3*c.lift), 3.4, 2.7, (66, 66, 78), (110, 110, 124), 3); b.ball((16+2*c.st, 0, 12.4+3*c.lift), 1.9+3*(c.st if c.k == 'cast' else 0), (20, 18, 24) if not (c.st > .3 and c.k == 'cast') else (255, 200, 90), em=1 if (c.st > .3 and c.k == 'cast') else 0); [b.ball((-9+i*5, s*10.4, -4+i), 1.6, (240, 130, 150), (255, 220, 200), 4) for i in range(3) for s in (-1, 1)]; b.pop(); b.pop()
def angler(b, c):
    sk = (50, 62, 92); be = (120, 130, 150); lure = (170, 255, 230); j = max(c.jaw, .18); h = 24+c.bob*1.3-c.crouch*1.5-c.limp*12; b.push((0, 0, h), y=c.pitch*.8, x=c.roll)
    for s in (-1, 1):
        g = (c.ph+(.5 if s > 0 else 0)) % 1; hip = b.w((-4, s*11, -8)); f = V(hip[0]+cos(g*6.28)*10*c.gait+3, hip[1]+s*3, max(0, sin(g*6.28))*7*c.gait); f = mix(f, b.w((-10, s*12, -16)), c.limp); kn, ft = b.limb(hip, f, 13, 14, V(1, s*.3, 0), (6, 4.2, 3.4), sk, be, 4); b.st.append((np.eye(3), np.zeros(3))); [b.cone(ft, ft+V(8, s*k*5, 0), 2, .8, be) for k in (-1, 0, 1)]; b.quad(ft, ft+V(8, -5, .5), ft+V(9, 0, .5), ft+V(8, 5, .5), (90, 110, 150)); b.pop()
        fl = .3*sin(c.u*6.28)+c.lift; b.quad((-2, s*15, 0), (4, s*24, 6+9*fl), (-10, s*27, 2+9*fl), (-14, s*14, -4), (70, 90, 140), (120, 210, 220), 6)
    b.ell((-3, 0, 1), (21, 17, 16), sk, be, 4); b.push((2, 0, 3), y=.1+j*.32); b.ell((8, 0, 3), (15, 16, 10), sk, None, 4)
    for k in np.linspace(-1.15, 1.15, 9): b.cone((8+14.5*cos(k), 15*sin(k), -2), (8+15.5*cos(k), 15*sin(k), -9+2*abs(k)), 1.5, .5, (240, 244, 226))
    b.pop(); b.push((0, 0, -3), y=-j*.52); b.ell((9, 0, -4), (16, 16.6, 6.4), sk, be, 4); [b.cone((9+15*cos(k), 15.4*sin(k), -1), (9+15.6*cos(k), 15.4*sin(k), 8-2*abs(k)), 1.6, .5, (240, 244, 226)) for k in np.linspace(-1.1, 1.1, 8)]; b.ell((9, 0, -.6), (13, 13, 2.2), (150, 50, 84)); b.pop(); b.ell((6, 0, 0), (12, 13, 3+7*j), (60, 14, 40))
    for s in (-1, 1): b.ell((14, s*9.4, 14), (3.6, 3.4, 3.6), be); b.ball((16.4, s*10.2, 15), 2.4, (250, 250, 170), em=1); b.ball((18.4, s*10.6, 15.2), .9, (16, 16, 26))
    sw = sin(c.u*6.28)*2; lw = 8*c.wd; b.path([V(2, 0, 15), V(6, 0, 28+lw), V(16, sw, 35+lw), V(26+6*c.st, sw*1.5, 30-2*c.st+lw)], 1.7, 1.0, (90, 100, 130)); b.ball((26+6*c.st, sw*1.5, 27-2*c.st+lw), 4.0+3*c.glow, lure, (255, 255, 255), 4, em=1); [b.cone((-6-i*4, 0, 15-i), (-10-i*4, 0, 23-i*2), 2, .5, (70, 90, 140), (120, 210, 220), 6) for i in range(4)]; t = c.tail; b.path([V(-20, 0, 0), V(-28, t*6, 2)], 8, 4, sk, be, 4); b.quad((-28, t*6, 2), (-40, t*12, 13), (-37, t*11, 2), (-28, t*6, 0), (70, 90, 140), (120, 210, 220), 6); b.quad((-28, t*6, 2), (-37, t*11, 2), (-39, t*12, -8), (-28, t*6, 0), (70, 90, 140), (120, 210, 220), 6); b.pop()

# ================================================================ GRAVEWATER
def carrion(b, c):
    bk = (44, 38, 52); bo = (222, 212, 188)
    c['wings'] = max(c.lift, c.st*.7, .0)
    def crest(b, c, S, r): b.ell((r*.2, 0, r*.2), (r*1.25, r*1.05, r*1.1), bo, (180, 168, 150)); [b.ball((r*.8, s*r*.62, r*.36), 1.7, (30, 12, 22)) for s in (-1, 1)]; [b.ball((r*1.0, s*r*.66, r*.36), .9, (255, 60, 60), em=1) for s in (-1, 1)]; [b.cone((-r*.6, (i-2)*1.4, r*.6), (-r*2.2, (i-2)*3, r*1.6), 1.3, .5, bk, (120, 30, 50), 6) for i in range(5)]
    c['peck'] = 1.1*c.st if c.k in ('bite', 'cut') else (-.25*c.lift)
    bird(b, c, 9.6, bk, (70, 60, 80), bk, (96, 84, 112), bo, bo, beaklen=1.15, neck=1.35, tail=.8, crest=crest, leglen=2.5, belly=(84, 74, 96), wl=2.6, headr=.40, eye=(255, 60, 60), curve=.55)
def bonepede(b, c):
    bo = (214, 204, 178); dk = (120, 104, 96); t = c.u*6.28 if c.an in ('idle', 'move') else 0; n = 11; w, s = c.wd, c.st; pts = []
    for i in range(n): k = i/(n-1.0); pts.append(V(14-38*k+(8*s if i < 4 else 0), sin(k*7-t)*(5+3*k), 6+max(0, 3-i)*(2+5.5*w-1.5*s)*(1-c.limp)+c.bob*.4))
    if c.k == 'spin': pts = [V(16*cos(k*5.4), 16*sin(k*5.4), 6) for k in np.linspace(0, 1, n)]
    b.push((0, 0, -c.limp*2), x=c.roll*.6)
    for i, p in enumerate(pts):
        b.ell(p, (3.6, 4.4-.15*i, 3.4), bo, dk, 5); b.cone(p+V(0, 0, 2), p+V(-3, 0, 7-.3*i), 1.5, .5, bo)
        if 0 < i < n-1:
            for sd in (-1, 1): g = max(0, sin(t*1-i*1.3+(3.14 if sd > 0 else 0)))*3; b.path([p+V(0, sd*3, 0), p+V(1, sd*8, 3+g*.5), p+V(1+1.5*cos(t-i*1.3), sd*12.5, -p[2]+1+g)], 1.4, .6, bo, dk, 6)
    b.push(pts[0]+V(4, 0, 2), y=c.head*.6+.2*w, z=c.look); b.ell((2, 0, 1), (6.4, 5.4, 5.4), bo, dk, 0); b.cone((6, 0, -1), (9, 0, -2), 3, 2.2, bo); [b.ball((6, sd*2.8, 1.6), 1.9, (24, 10, 20)) for sd in (-1, 1)]; eyes(b, 7.2, 2.8, 1.6, 1.0, (255, 70, 60)); o = .5+.9*w-.5*s
    for sd in (-1, 1): b.path([V(6, sd*3, -2), V(11, sd*(3+6*o), -2), V(17, sd*(1+3*o), -2)], 1.8, .5, dk, (240, 220, 190), 6)
    b.pop(); q = pts[-1]; b.path([q, q+V(-6, 0, 4), q+V(-8, 0, 11+4*c.lift), q+V(-3+10*(s if c.k == 'cast' else 0), 0, 16+3*c.lift)], 2.4, 1.2, bo, dk, 3); b.ball(q+V(-2+10*(s if c.k == 'cast' else 0), 0, 17+3*c.lift), 2.0+c.glow, (190, 90, 255), em=1); b.pop()
def shroudmoth(b, c):
    f = (120, 104, 130); wg = (92, 78, 112); fl = c.fl; z = 24-c.limp*22+2.5*sin(-fl*6.28); b.push((0, 0, z), y=.45+c.pitch+.3*c.wd-.4*c.st, x=c.roll); flap = sin(fl*6.28)*.9+.25
    for s in (-1, 1):
        y1 = s*(22*cos(flap*.8)); z1 = 22*sin(flap*.8); A = V(4, s*3, 3); b.quad(A, (12, y1*.85, z1*.95+3), (-2, y1*1.1, z1*1.1+2), (-7, s*4, 1), wg, (206, 176, 150), 6); b.quad((-5, s*3, 2), (-3, y1*.92, z1*.9), (-18, y1*.72, z1*.6), (-11, s*3, 0), (74, 60, 92), (180, 140, 120), 6)
        e = V(2, y1*.62, z1*.68+3.4); b.ell(e, (4, 4, 1.2), (236, 224, 196), None, 0, x=s*flap*.8); [b.ell(e+V(1.2, k*1.7, .8+k*s*sin(flap)*1.2), (1.2, 1.2, .9), (20, 8, 20), None, 0, x=s*flap*.8) for k in (-1, 1)]; b.ell((-8, y1*.55, z1*.5+1.4), (2.4, 2.4, .9), (220, 60, 80), None, 0, em=1, x=s*flap*.8)
    b.ell((-5, 0, 0), (9, 4.4, 4.4), f, (70, 54, 84), 3); b.ell((4, 0, 1), (5.4, 5.6, 5.4), (196, 184, 190), None, 1); b.ell((9.6, 0, 1), (3.8, 3.8, 3.8), f, None, 1); eyes(b, 11.4, 2.6, 2, 1.5, (255, 80, 70)); [(b.path([V(10, s*1.6, 4), V(14, s*5, 9), V(13, s*10, 13)], 1.0, .6, (214, 196, 170)), [b.cone(mix(V(11, s*2, 5), V(13, s*10, 13), k), mix(V(11, s*2, 5), V(13, s*10, 13), k)+V(3.4, s*1, -1), .8, .5, (214, 196, 170)) for k in (.25, .5, .75)]) for s in (-1, 1)]; [b.cone((3+k*3, s*3, -3), (5+k*3, s*5, -9), .9, .5, (60, 46, 70)) for k in range(2) for s in (-1, 1)]; b.pop()
def gravebeast(b, c):
    sk = (98, 104, 100); st = (128, 126, 138); gl = (120, 255, 170)
    def tomb(b, p, h, w, cr=0, y=0., x=0.):
        b.push(p, y=y, x=x); [b.ell((0, k*w*.3, h*.45), (2.2, w*.42, h*.55), st, (90, 104, 84), 5) for k in (-1, 0, 1)]; b.ell((0, 0, h*.8), (2.2, w*.7, w*.7), st, (90, 104, 84), 5)
        if cr: b.cone((-2.2, 0, h*.5), (-2.2, 0, h*1.05), .9, .9, gl, em=1); b.cone((-2.2, -3, h*.82), (-2.2, 3, h*.82), .9, .9, gl, em=1); b.cone((2.2, 0, h*.5), (2.2, 0, h*1.05), .9, .9, gl, em=1); b.cone((2.2, -3, h*.82), (2.2, 3, h*.82), .9, .9, gl, em=1)
        b.pop()
    def head(b, c):
        b.ell((3, 0, 1), (8, 7, 6.6), (210, 202, 178), (160, 150, 134), 5); b.cone((7, 0, -1), (15, 0, -3), 4.8, 3.4, (210, 202, 178)); b.push((3, 0, -5), y=-c.jaw*.6); b.cone((0, 0, 0), (12, 0, 0), 3.8, 2.6, (184, 174, 150)); [b.cone((5+k*3, s*2.8, 2), (5+k*3, s*2.8, 5), 1, .5, (240, 234, 210)) for k in range(3) for s in (-1, 1)]; b.pop(); [b.ball((8, s*4.6, 3), 2.8, (24, 14, 26)) for s in (-1, 1)]; eyes(b, 9.6, 4.8, 3, 1.5, gl)
        for s in (-1, 1): horn(b, (0, s*6, 4), [(-2, s*7, 2), (4, s*6, 3), (8, s*1, 2)], 3.0, (90, 78, 80), (200, 190, 166))
    def back(b, c):
        b.ell((0, 0, 7), (22, 11, 6), (74, 66, 58), (96, 118, 72), 7); tomb(b, (9, 0, 9), 15, 8, 1, y=.1); tomb(b, (-2, 7, 9), 12, 6.6, 0, x=-.25, y=-.15); tomb(b, (-3, -7, 9), 13, 6.6, 0, x=.25); tomb(b, (-14, 1, 8), 14, 7, 1, y=-.3); [b.cone((4-i*6, s*11, 1), (3-i*6, s*12, -8), 2.4, .8, (84, 104, 72), (60, 76, 56), 6) for i in range(4) for s in (-1, 1)]; [b.cone((3+4*k, 4*k, 11), (3+4*k, 4*k, 15), 1.3, 1.1, (238, 228, 200)) for k in (-1, 1)]; [b.ball((3+4*k, 4*k, 17), 1.4, (255, 190, 90), em=1) for k in (-1, 1)]
    quad(b, c, 34, 25, 13, 11, 5.4, sk, (134, 136, 124), 5, leg=(84, 88, 86), hoof=(56, 52, 58), W=11, stride=9, neck=(10, .15, 10, 7.4), head=head, back=back, tail=lambda b, c: b.path([V(0, 0, 0), V(-8, c.tail*4, -4), V(-13, c.tail*8, -11)], 3, 1, (84, 88, 86), None, 3))

# ================================================================ the gentle ones
def foxfire(b, c):
    w = (236, 240, 248); g = (150, 166, 196); au = [(90, 255, 190), (110, 210, 255), (190, 130, 255)]
    def head(b, c): b.ell((1, 0, .6), (4, 3.6, 3.4), w, None, 1); b.cone((3, 0, 0), (7.4, 0, -1.2), 2, .8, w); b.ball((7.6, 0, -1.1), .9, (40, 34, 50)); eyes(b, 3.4, 2.2, 1.4, .8, (40, 60, 90), 0); [b.cone((-.6, s*2.3, 2.4), (-1.6, s*3, 7), 1.6, .5, w, g, 6) for s in (-1, 1)]
    def tail(b, c): t = c.tail+.4*c.show; [b.path([V(0, 0, 0), V(-5, t*2+k*.8, 2+k*1.2+3*c.show), V(-11, t*5+k*2.4+sin(c.u*6.28+k)*1.2, 6+k*2.4+6*c.show), V(-16, t*7+k*4, 5+k*3+9*c.show)], 2.6, .9, au[k+1], (255, 255, 255), 6, em=1) for k in (-1, 0, 1)]
    quad(b, c, 12, 9, 4, 3.6, 1.2, w, g, 1, leg=(200, 208, 224), hoof=(90, 100, 130), neck=(4, .8, 3, 2.6), head=head, tail=tail, stride=5)
def mammoth(b, c):
    f = (140, 92, 62); hi = (190, 138, 96)
    def head(b, c):
        b.ell((1, 0, 2), (5.4, 5.4, 6), f, hi, 1); b.ell((-1, 0, 7), (3.4, 3.4, 2.6), hi, None, 1); u = c.show; b.path([V(5, 0, 1), V(8, 0, -3+5*u), V(8.4+4*u, 0, -8+14*u), V(11+3*u, 0, -9.6+20*u)], 2.4, 1.1, f, hi, 3); eyes(b, 4.6, 3.8, 2.6, .8, (30, 20, 24), 0)
        for s in (-1, 1): b.ell((-1, s*6, 1), (1.6, 3.4+.6*sin(c.u*6.28), 4.4), f, None, 1); b.path([V(4, s*2.6, -2), V(8, s*3.4, -4.4), V(11, s*2.4, -2)], 1.3, .5, (246, 240, 220))
        if u > .5: [b.ball((14+k*2, k-1, 12+k*2-k*k), 1.0, (200, 236, 255), em=1) for k in range(4)]
    def back(b, c): [b.cone((6-i*2.4, s*5.4, -2), (5.6-i*2.4, s*6.2, -8.6), 2.2, .8, f, hi, 6) for i in range(6) for s in (-1, 1)]
    quad(b, c, 13, 12, 7, 6.4, 2.6, f, hi, 1, leg=(116, 76, 54), hoof=(84, 58, 48), neck=(4, .7, 5.4, 5), head=head, back=back, tail=lambda b, c: b.cone((0, 0, 0), (-3, 0, -4), .8, .7, f), stride=5)
def emberling(b, c):
    f = (206, 74, 40); hi = (255, 190, 80); t = c.u*6.28; sh = max(c.show, .1)
    b.push((0, 0, 4+c.bob*.4), y=.1+c.head*.2, x=c.roll); [b.path([b.loc(b.w((x, s*2, 0))), V(x+1, s*6, 1.6), V(x+1+2.4*cos(c.ph*6.28+(3.14 if (s > 0) == (x > 0) else 0))*c.gait, s*7, -3.6)], 1.2, .8, f, hi, 6) for x in (4, -4) for s in (-1, 1)]; b.cone((6, 0, 0), (-6, 0, -.6), 3.2, 2.6, f, hi, 3); b.path([V(-6, 0, -.6), V(-12, 3*sin(t), -1), V(-17, 5*sin(t+1), 0)], 2.2, .8, f, hi, 3); b.cone((-17, 5*sin(t+1), 0), (-19, 5*sin(t+1), 5+sin(t*2)), 2.0, .5, (255, 140, 40), (255, 240, 150), 6, em=1)
    for s in (-1, 1): b.quad((5, s*1.4, 3), (3, s*(3+7*sh), 5+4*sh), (2, s*(4+8*sh), 0), (5, s*2, -2), (255, 150, 50), (255, 236, 130), 6, em=1)
    b.push((7, 0, 1), y=.15*c.show); b.ell((2, 0, 0), (4, 3, 2.4), f, hi, 0); eyes(b, 2.8, 2.2, 1.6, .9, (255, 250, 170)); b.pop(); b.pop()
def ashtortoise(b, c):
    sh = (84, 70, 74); hide = c.show*0; b.push((0, 0, 6+c.bob*.4), x=c.roll); [b.path([V(x, s*6, -1), V(x+1.6*cos(c.ph*6.28+(3.14 if (s > 0) == (x > 0) else 0))*c.gait, s*8.4, -5.6)], 2.4, 2.2, (126, 104, 92), (90, 74, 70), 6) for x in (6, -6) for s in (-1, 1)]; b.ell((0, 0, 0), (11, 9.4, 3.4), (150, 124, 100)); b.ell((-.5, 0, 2), (11, 9.4, 7), sh, (120, 96, 88), 2); b.cone((-1, 0, 7), (-1, 0, 13), 5.4, 3.2, (70, 56, 62), (104, 78, 72), 5); b.ball((-1, 0, 13.4), 2.4, (255, 130, 40), (255, 230, 120), 4, em=1)
    [b.cone((-1+3*cos(a), 3*sin(a), 12.4), (-1+6*cos(a), 6*sin(a), 7.6), 1.0, .6, (255, 120, 40), em=1) for a in (.4, 2.5, 4.6)]; k = c.u*6.28; [b.ball((-1+sin(k+i)*1.6, 0, 16+i*4+c.show*3), 1.6+i*.7, (150, 140, 146), al=.6-.12*i) for i in range(2+int(3*c.show))]
    b.push((10, 0, 0), y=c.head*.5); b.cone((-1, 0, 0), (4, 0, 2), 2.4, 2.4, (150, 124, 100)); b.ell((6, 0, 2.6), (3.4, 2.8, 2.6), (150, 124, 100)); eyes(b, 7.6, 2.2, 3.6, .7, (30, 22, 24), 0); b.pop(); b.pop()
def capybara(b, c):
    f = (150, 100, 62); hi = (186, 136, 90)
    def head(b, c): b.ell((2, 0, 0), (5.6, 4, 4.2), f, hi, 1); b.ell((5.6, 0, -.6), (2.8, 3.4, 3.2), (120, 78, 52)); eyes(b, 3, 3.4, 2, .8, (30, 20, 20), 0); [b.ball((-1.6, s*2.8, 3.8), 1.2, f) for s in (-1, 1)]; [b.ell((1+1.6*cos(a), 1.6*sin(a), 4.8), (1.4, 1.4, .8), (255, 130, 170)) for a in np.arange(5)*1.257]; b.ball((1, 0, 5.4), 1, (255, 226, 110))
    def back(b, c): b.ell((-2, 0, 8.2+.3*c.bob), (2.8, 2, 2), (255, 220, 90)); b.ball((1, 0, 10), 1.5, (255, 220, 90)); b.cone((2.2, 0, 10), (3.8, 0, 9.8), .7, .5, (240, 130, 50)); b.cone((-4, 0, 8.4), (-6, 0, 9.6), .9, .5, (230, 180, 60))
    quad(b, c, 14, 8, 6, 6, 1.7, f, hi, 1, leg=(116, 76, 50), hoof=(80, 54, 42), neck=(3, .4, 5, 4.4), head=head, back=back, stride=4)
def leaffawn(b, c):
    f = (150, 112, 62); g = (110, 180, 76)
    def head(b, c):
        b.ell((1, 0, 0), (4, 2.6, 2.8), f, None, 1); b.cone((3, 0, -.4), (7, 0, -1.6), 1.8, 1.2, (176, 138, 88)); b.ball((7.6, 0, -1.4), .8, (40, 28, 28)); eyes(b, 3, 2.2, 1, .8, (30, 22, 26), 0)
        for s in (-1, 1): b.cone((-1, s*2, 1.6), (-3, s*6, 3), 1.4, .5, g, (190, 230, 120), 6); p = [V(0, s*1.4, 3), V(-1, s*3.6, 8), V(1, s*5.6, 13)]; b.path(p, .9, .7, (110, 80, 52)); [b.ell(q, (2, 1.6, 1.6), g, (190, 230, 120), 7) for q in (p[1]+V(2, s, 1), p[2], p[2]+V(-2, s*1.4, -1), p[1]+V(-2, 0, 2))]; b.ball(p[2]+V(1, 0, 1.6), 1.2, (255, 170, 200))
    def back(b, c): [b.ell((5-i*3, s*2.6, 3), (1.6, 1.4, 1), g, None, 7) for i in range(4) for s in (-1, 1)]; [b.ball((4-i*3, s*3.8, .4), .8, (250, 236, 200)) for i in range(4) for s in (-1, 1)]
    quad(b, c, 12, 14, 4.2, 3.8, 1.0, f, (226, 200, 150), 1, leg=(118, 84, 54), hoof=(60, 44, 40), neck=(8, 1.0, 3, 2.1), head=head, back=back, tail=lambda b, c: b.cone((0, 0, 0), (-3, 0, 2), 1.4, .6, g), stride=5)
def cloudsheep(b, c):
    w = (252, 246, 232); g = (244, 214, 140)
    def head(b, c): b.ell((2, 0, -.6), (4, 2.8, 3.2), (96, 78, 88)); eyes(b, 4, 2.2, .6, .8, (250, 250, 240)); [b.cone((0, s*2.4, .6), (-1, s*6, -.6), 1.4, .7, (96, 78, 88)) for s in (-1, 1)]; [b.ball((-1.4+k*1.8, 0, 3.4), 2.4, w, g, 7) for k in range(2)]; [horn(b, (0, s*2.4, 2.6), [(-3, s*2, .4), (0, s*2, -3)], 1.4, (255, 206, 96), None, 3) for s in (-1, 1)]
    def back(b, c): [b.ball((6.6*cos(a)*(1-.1*k), 5.4*sin(a), 1+4*k*.9+.5*sin(c.u*6.28+a*3)), 4.0-.4*k, w, g if k == 0 else (255, 252, 246), 0) for k in (0, 1) for a in np.arange(7)*.9+k*.4]; b.ball((-1, 0, 6.8), 4, w, None)
    b.push((0, 0, 5*c.show)); quad(b, c, 9, 9, 5.4, 5.2, 1.3, w, g, 0, leg=(96, 78, 88), hoof=(60, 48, 60), neck=(4, .6, 4, 3), head=head, back=back, stride=4); b.pop()
def wolpert(b, c):
    f = (176, 134, 96); w = (244, 236, 220); hop = max(0, sin(c.ph*6.28))*c.gait+c.show; b.push((0, 0, 5+hop*4), y=.12*hop+c.pitch, x=c.roll); b.ell((-2, 0, 0), (5.4, 4, 4.4), f, w, 1); b.ell((3, 0, .6), (3.6, 3.2, 3.4), f, w, 1); b.ball((-7, 0, 1), 2, w)
    for s in (-1, 1): b.path([V(-4, s*3, -1), V(-1-3*hop, s*4, -3.6), V(3-6*hop, s*4, -4.8+hop)], 2.4, 1.1, f, w, 6); b.path([V(4, s*2, -1), V(5+2*hop, s*2, -4.8)], 1.2, .9, f, w, 6); feather_wing(b, (1, s*2.6, 3), s, max(.15, hop), .3+.8*sin(c.fl*12.5), 15, w, (206, 180, 150), n=4, bone=.9)
    b.push((6, 0, 3.4), y=c.head*.4); b.ell((0, 0, 0), (3.6, 3, 3), f, w, 1); b.ball((3.4, 0, -.4), .8, (230, 120, 130)); eyes(b, 1.8, 2.5, .8, .9, (40, 24, 30), 0)
    for s in (-1, 1): b.cone((-1, s*1.4, 2.4), (-5+hop*-2, s*2.6, 9), 1.4, .8, f, (226, 170, 160), 6); p = [V(.6, s*1.2, 2.6), V(1, s*2.6, 6), V(2.4, s*3, 9)]; b.path(p, .8, .5, (236, 200, 120)); b.cone(p[1], p[1]+V(2.4, s*.6, 1.4), .7, .5, (236, 200, 120))
    b.pop(); b.pop()
def cococrab(b, c):
    r = (90, 110, 190); hi = (150, 190, 240); u = c.show; b.push((0, 0, 5+c.bob*.5), x=c.roll); crawler(b, c, 3, 6, 5, 1.0, r, hi, L=8, reach=1.05); b.ell((0, 0, 0), (6.4, 6, 3.4), r, hi, 4); b.ball((-3, 0, 5+4*u), 5.2, (124, 82, 50), (160, 112, 70), 1); [b.ball((1.6, k*1.6, 6+4*u+(1 if k else -1)), .8, (50, 32, 26)) for k in (-1, 0, 1)]
    for s in (-1, 1): b.cone((5, s*1.4, 2), (7, s*1.8, 5.6), .6, .6, r); b.ball((7.2, s*1.8, 6), .9, (20, 20, 30)); h = V(9, s*(6-3*u), 1+6*u); b.cone((4, s*5, 0), h, 1.4, 1.6, r); [b.cone(h, h+V(4.4, 0, k), 1.5, .5, r, hi, 6) for k in (1.6, -1)]
    b.pop()
def sealpup(b, c):
    w = (214, 222, 232); g = (150, 166, 186); t = c.u*6.28; u = c.show; k = sin(c.ph*6.28)*c.gait; b.push((0, 0, 5+max(0, k)*1.4), x=c.roll); b.path([V(-10, 0, -2.6), V(-4, 0, -.4), V(3, 0, .4+u*2), V(7, 0, 3+u*5)], 2.2, 5, w, (246, 248, 250), 4); [b.quad((-10, 0, -2.6), (-15, s*4, -2+2*u*sin(t*2)), (-17, s*2, -2+2*u*sin(t*2)), (-11, s*.6, -2.6), g, w, 6) for s in (-1, 1)]; [b.quad((2, s*4, -1), (4, s*(9+k), -4.4+u*5), (0, s*(9+k), -4.6+u*5), (-1, s*4, -2), g, w, 6) for s in (-1, 1)]
    b.push((8, 0, 6+u*6), y=u*.4); b.ell((1, 0, 0), (4.6, 4.2, 4), w); b.ell((4.6, 0, -1), (1.8, 2.2, 1.6), (246, 248, 250)); b.ball((6, 0, -.2), .9, (30, 26, 34)); eyes(b, 3.8, 2.4, 1.2, 1.1, (20, 18, 26), 0); b.pop()
    if u > .2: b.ball((13, 0, 15+u*6+2*sin(t)), 3.6, (240, 70, 80), (250, 240, 220), 3)
    b.pop()
def lampsnail(b, c):
    sl = (120, 130, 150); g = (255, 210, 110); st = 1+.12*sin(c.u*6.28)*c.gait; e = 1-.7*c.show*0; b.push((0, 0, 0), x=c.roll*.6); b.path([V(-10*st, 0, 1.4), V(-3, 0, 2.2), V(5*st, 0, 2.6), V(8*st, 0, 5)], 1.6, 2.6, sl, (170, 180, 196), 4); b.ball((9*st, 0, 6), 2.6, sl, (170, 180, 196), 4); [(b.path([V(9.6*st, s*1.2, 7.6), V(12*st, s*2.6, 12+sin(c.u*6.28+s))], .7, .6, sl), b.ball((12*st, s*2.6, 12.4+sin(c.u*6.28+s)), 1.1, g, em=1)) for s in (-1, 1)]
    q = [V(-3+(6.4-k*4.6)*cos(k*8.6+.6), 0, 9+(6.4-k*4.6)*sin(k*8.6+.6)) for k in np.linspace(0, 1, 18)]; b.ell((-3, 0, 9), (6.6, 4, 6.6), (86, 70, 90), (120, 100, 116), 5); [b.path([p+V(0, s*2.4, 0) for p in q], 1.7, .9, (126, 104, 122)) for s in (-1, 1)]; [b.ell((-3, s*3.4, 9), (2.8+.8*c.glow, 1.6, 2.8+.8*c.glow), g, (255, 250, 210), 4, em=1) for s in (-1, 1)]; b.cone((-3, 0, 15), (-3, 0, 19), .8, .8, (60, 50, 60)); b.ball((-3, 0, 20), 1.6+.4*c.glow, g, em=1); b.pop()
def ghostcat(b, c):
    w = (170, 220, 255); a = .72; t = c.u*6.28
    def head(b, c): b.ell((1, 0, 0), (3.6, 3.4, 3.2), w, None, 0, al=a); [b.cone((0, s*2, 2.2), (-.4, s*2.8, 5.6), 1.4, .5, w, al=a) for s in (-1, 1)]; eyes(b, 3.4, 1.7, .6, .9, (255, 255, 200)); b.ball((4.4, 0, -.6), .5, (255, 170, 200))
    b.push((0, 0, 1.6+sin(t)*.8+4*c.show)); quad(b, c, 11, 8, 3.2, 2.8, 1.0, w, (120, 170, 230), 0, leg=(120, 170, 230), neck=(3.4, .9, 2.4, 2.2), head=head, tail=lambda b, c: b.path([V(0, 0, 0), V(-4, c.tail*2, 4), V(-6, c.tail*4, 9), V(-4, c.tail*6, 12)], 1.2, .8, w, (230, 250, 255), 6, em=1, al=a), stride=4); b.pop()
    for p in b.p: p[29] = min(p[29], a) if not p[28] else p[29]

BK = (30, 26, 34)
def ptarmigan(b, c): bird(b, c, 5, (240, 244, 250), (220, 228, 240), (226, 232, 244), (250, 252, 255), (210, 200, 190), (60, 54, 60), beaklen=.3, neck=.3, tail=.7, z=24, leglen=.5, tailc=(60, 60, 76), headr=.5)
def emberraven(b, c): bird(b, c, 6, (44, 34, 40), (70, 44, 44), (52, 36, 42), (255, 110, 30), (60, 50, 54), (90, 70, 66), beaklen=.6, neck=.4, tail=.9, z=30, tailc=(255, 130, 40), eye=(255, 220, 90), eyem=1, em=0)
def macaw(b, c): bird(b, c, 5.6, (226, 48, 44), (240, 90, 50), (40, 90, 210), (250, 206, 60), (90, 80, 84), (40, 36, 44), beaklen=.42, neck=.35, tail=2.0, z=28, tailc=(40, 110, 220), belly=(240, 100, 50), headr=.52)
def toucan(b, c): bird(b, c, 5.6, BK, (250, 240, 200), BK, (60, 56, 80), (80, 130, 190), (255, 150, 40), beaklen=1.15, neck=.3, tail=.8, z=26, belly=(250, 230, 120), headr=.48, eye=(90, 190, 255))
def peacock(b, c):
    bl = (30, 90, 180); 
    def crest(b, c, S, r): [(b.cone((0, 0, r*.8), (-1.4+k*1.4, (k-1)*.6, r*2.0), .5, .5, (240, 200, 90)), b.ball((-1.4+k*1.4, (k-1)*.6, r*2.1), .8, (120, 240, 200))) for k in range(3)]
    bird(b, c, 6.4, bl, (40, 130, 200), (176, 130, 70), (110, 80, 50), (150, 130, 110), (220, 200, 170), beaklen=.4, neck=1.2, tail=.4, z=22, leglen=.9, crest=crest, headr=.36, curve=.3, belly=(30, 110, 160))
    if c.limp: return
    sh = c.show*(0 if c.fly else 1); z = 11 if not c.fly else 22
    for i in range(13): a = (i-6)*.235; f_ = V(-4-2*sh, a*13*sh+(i-6)*.35, z+19*cos(a)*sh); f0 = V(-26, (i-6)*.8, z-6); t = mix(f0, f_, sh); r = V(-4, 0, z-1); b.cone(r, t, 1.0, 1.4, (70, 130, 60), (236, 196, 80), 6); b.ell(t, (1.6, 2.2, 2.6), (236, 196, 80)); b.ball(t+V(.9, 0, .2), 1.5, (40, 200, 190), em=1 if sh > .7 else 0); b.ball(t+V(1.8, 0, .2), .8, (40, 40, 150))
def goldfinch(b, c): bird(b, c, 3.6, (255, 210, 60), (255, 236, 140), (60, 46, 44), (250, 220, 90), (150, 100, 80), (240, 150, 90), beaklen=.4, neck=.2, tail=.9, z=20, headr=.55, leglen=.5)
def flamingo(b, c): bird(b, c, 6, (250, 130, 150), (255, 176, 180), (240, 96, 124), (60, 40, 56), (240, 130, 140), (250, 220, 200), beaklen=.6, neck=1.7, tail=.5, z=30, leglen=2.7, headr=.36, curve=.7, belly=(255, 176, 180))
def cockatoo(b, c):
    def crest(b, c, S, r): [b.cone((-r*.2, 0, r*.7), (-r*(1.0+k*.5)+c.show*1.5, 0, r*(2.1+.3*k)), .9, .5, (255, 210, 90), (255, 250, 210), 6) for k in range(4)]
    bird(b, c, 5.2, (252, 236, 236), (255, 206, 206), (252, 226, 230), (255, 190, 200), (110, 100, 110), (90, 84, 94), beaklen=.32, neck=.4, tail=1.0, z=26, crest=crest, headr=.5)
def gravecrow(b, c): bird(b, c, 5.6, (34, 30, 42), (60, 54, 74), (38, 34, 48), (74, 68, 96), (40, 36, 44), (70, 66, 76), beaklen=.6, neck=.35, tail=.9, z=28, eye=(255, 80, 80), eyem=1)
def soulowl(b, c):
    def crest(b, c, S, r): [(b.ell((r*.6, s*r*.42, r*.2), (1.2, 2.2, 2.2), (220, 214, 236)), b.ball((r*.95, s*r*.42, r*.24), 1.2, (150, 255, 210), em=1), b.cone((0, s*r*.6, r*.6), (-1, s*r*1.2, r*1.7), 1, .5, (110, 100, 140))) for s in (-1, 1)]
    bird(b, c, 5.4, (128, 118, 156), (190, 180, 210), (100, 92, 130), (170, 230, 220), (120, 100, 90), (70, 60, 60), beaklen=.2, neck=.12, tail=.7, z=26, crest=crest, headr=.64, npat=4, eye=(150, 255, 210), eyem=1)

def scaled(fn, k):
    def f(b, c):
        n = len(b.p); o = b.st[-1][1].copy(); fn(b, c)
        for p in b.p[n:]:
            for j in (1, 2, 3, 4, 5, 6, 7, 8, 9): p[j] *= k
            p[10] *= k; p[11] *= k
            for j in range(12, 21): p[j] /= k
    return f
TAME = {n: (globals()[n], dict(act=m), 'act') for n, m in dict(foxfire='show', mammoth='show', emberling='show', ashtortoise='show', capybara='graze', leaffawn='graze', cloudsheep='show', wolpert='show', cococrab='show', sealpup='show', lampsnail='show', ghostcat='show').items()}
BIRD = {n: (globals()[n], dict(act=m), 'act fly') for n, m in dict(ptarmigan='peck', emberraven='flap', macaw='flap', toucan='peck', peacock='show', goldfinch='peck', flamingo='peck', cockatoo='flap', gravecrow='peck', soulowl='flap').items()}
FOE = {   # name: (fn, {anim: motion}, anims, airborne)
 'rimehorn': (rimehorn, dict(a1='butt', a2='rear', call='roar'), 'a1 a2'), 'stalker': (stalker, dict(a1='cut', a2='cast'), 'a1 a2'), 'frostowl': (frostowl, dict(a1='cut', a2='cast'), 'a1 a2', 1), 'yeti': (yeti, dict(a1='cut', a2='cast', a3='roar'), 'a1 a2 a3'),
 'magmacrab': (magmacrab, dict(a1='cut', a2='cast'), 'a1 a2'), 'cinderhound': (cinderhound, dict(a1='bite', a2='roar'), 'a1 a2'), 'sootwing': (sootwing, dict(a1='bite', a2='roar'), 'a1 a2', 1), 'kilnwyrm': (kilnwyrm, dict(a1='roar', a2='spin', a3='bite'), 'a1 a2 a3'),
 'mantis': (mantis, dict(a1='cut', a2='jump'), 'a1 a2'), 'mawblossom': (mawblossom, dict(a1='bite', a2='cast'), 'a1 a2'), 'gulper': (gulper, dict(a1='jump', a2='roar'), 'a1 a2'), 'coil': (coil, dict(a1='bite', a2='cast', a3='spin'), 'a1 a2 a3'),
 'griffin': (griffin, dict(a1='jump', a2='cast'), 'a1 a2'), 'sunhart': (sunhart, dict(a1='butt', a2='cast'), 'a1 a2'), 'scarab': (scarab, dict(a1='spin', a2='cast'), 'a1 a2'), 'chimera': (chimera, dict(a1='roar', a2='cast', a3='jump'), 'a1 a2 a3'),
 'boxer': (boxer, dict(a1='cut', a2='rear'), 'a1 a2'), 'medusa': (medusa, dict(a1='cast', a2='cut'), 'a1 a2', 1), 'wreckback': (wreckback, dict(a1='cast', a2='spin'), 'a1 a2'), 'angler': (angler, dict(a1='bite', a2='cast', a3='roar'), 'a1 a2 a3'),
 'carrion': (carrion, dict(a1='bite', a2='cast'), 'a1 a2'), 'bonepede': (bonepede, dict(a1='bite', a2='cast'), 'a1 a2'), 'shroudmoth': (scaled(shroudmoth, 1.35), dict(a1='bite', a2='cast'), 'a1 a2', 1), 'gravebeast': (gravebeast, dict(a1='butt', a2='rear', a3='roar'), 'a1 a2 a3')}
def view(names, out='/tmp/zoo.png'):
    CW, CH = (150, 130) if names[0] in FOE else (100, 84)
    """contact sheet: some directions and moments of each"""
    sh = [('idle', 0, 0), ('move', 2, 1), ('idle', 1, 2), ('move', 4, 3), ('idle', 0, 4), ('a1', 2, 0), ('a1', 4, 1), ('a2', 2, 0), ('a2', 4, 1), ('die', 4, 0)]; rows = []
    for nm in names:
        fn, st, an = {**FOE, **TAME, **BIRD}[nm][:3]; r = []
        if nm in BIRD: sh = [('idle', 0, 0), ('move', 2, 1), ('idle', 1, 2), ('act', 4, 0), ('act', 4, 1), ('act', 4, 2), ('fly', 2, 0), ('fly', 6, 1), ('fly', 1, 3), ('fly', 0, 4)]
        if nm in TAME: sh = [('idle', 0, 0), ('move', 2, 1), ('idle', 1, 2), ('move', 4, 3), ('idle', 0, 4), ('move', 0, 0), ('move', 4, 0), ('act', 4, 0), ('act', 4, 1), ('act', 4, 2)]
        for a, i, d in sh:
            c = chan(a, i, st); b = B(); b.push((c.dx, 0, 0), z=c.yaw); fn(b, c); b.pop(); im, g = raster(b.p, DIR[d], CW, CH, CW//2, int(CH*.73)); r.append(im)
        rows.append(np.hstack(r))
    a = np.vstack(rows); bg = np.zeros(a.shape, np.uint8); bg[...] = (92, 118, 96, 255); bg = Image.fromarray(bg); bg.alpha_composite(Image.fromarray(a)); bg.save(out)
if __name__ == '__main__':
    if sys.argv[1:2] == ['view']: view(sys.argv[2:]); sys.exit()
    P = OUT+'beasts.json'; J = json.load(open(P)) if os.path.exists(P) else {}
    A = {**FOE, **TAME, **BIRD}
    for nm in sys.argv[1:] or list(A):
        f = A[nm]; foe = nm in FOE; J[nm] = bake(nm, f[0], f[1], ('idle move '+f[2]+(' call hurt die' if foe else '')).split(), f[3] if len(f) > 3 else 0, air2=nm in BIRD); print(nm, J[nm]['fw'], J[nm]['fh'], J[nm]['n'], os.path.getsize(OUT+nm+'.png')//1024, 'KB', flush=True)
    json.dump(J, open(P, 'w'), separators=(',', ':'))
