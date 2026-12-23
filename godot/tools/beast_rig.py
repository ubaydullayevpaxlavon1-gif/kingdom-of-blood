"""Skeletons and the renderer's front end: a creature is a function pose(B, c) that lays down bones for channel set c."""
import numpy as np, ctypes, json, os
from PIL import Image
L = ctypes.CDLL('/home/claude/bst/beast.so'); FP = ctypes.POINTER(ctypes.c_float); UP = ctypes.POINTER(ctypes.c_ubyte)
sin, cos, pi = np.sin, np.cos, np.pi
def V(*a): return np.array(a, float)
def mix(a, b, k): return a+(b-a)*k
def sm(x, a=0.0, b=1.0): x = np.clip((x-a)/(b-a), 0, 1); return x*x*(3-2*x)
def bump(x, a, m, b): return sm(x, a, m)*(1-sm(x, m, b))
def rot(ax, a):
    c, s = cos(a), sin(a); return {'x': np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), 'y': np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]]), 'z': np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.]])}[ax]   # y: positive lifts the nose
class B:
    def __init__(s): s.p = []; s.st = [(np.eye(3), np.zeros(3))]
    def push(s, t=(0, 0, 0), y=0, x=0, z=0): R, T = s.st[-1]; s.st.append((R@rot('z', z)@rot('y', y)@rot('x', x), T+R@np.array(t, float))); return s
    def pop(s): s.st.pop()
    def w(s, p): R, T = s.st[-1]; return R@np.array(p, float)+T
    def loc(s, p): R, T = s.st[-1]; return R.T@(np.array(p, float)-T)
    def _add(s, t, a, b, c, ra, rb, m, c1, c2, pat, em, al): s.p.append([t, *a, *b, *c, ra, rb, *m, *c1, *(c2 if c2 is not None else c1), pat, em, al])
    def cone(s, a, b, ra, rb, col, col2=None, pat=0, em=0, al=1): s._add(0, s.w(a), s.w(b), (0, 0, 0), ra, rb, [0]*9, col, col2, pat, em, al)
    def ball(s, a, r, col, col2=None, pat=0, em=0, al=1): s.cone(a, a, r, r, col, col2, pat, em, al)
    def ell(s, c, r, col, col2=None, pat=0, em=0, y=0, z=0, x=0, al=1):
        R = s.st[-1][0]@rot('z', z)@rot('y', y)@rot('x', x); M = np.diag(1/np.array(r, float))@R.T; s._add(1, s.w(c), (0, 0, 0), (0, 0, 0), max(r)+1, 0, M.ravel(), col, col2, pat, em, al)
    def tri(s, a, b, c, col, col2=None, pat=6, em=0, al=1): s._add(2, s.w(a), s.w(b), s.w(c), 0, 0, [0]*9, col, col2, pat, em, al)
    def quad(s, a, b, c, d, col, col2=None, pat=6, em=0, al=1): s.tri(a, b, c, col, col2, pat, em, al); s.tri(a, c, d, col, col2, pat, em, al)
    def path(s, pts, r0, r1, col, col2=None, pat=0, em=0, al=1):
        n = len(pts)-1
        for i in range(n): s.cone(pts[i], pts[i+1], mix(r0, r1, i/n), mix(r0, r1, (i+1)/n), col, col2, pat, em, al)
    def limb(s, hip, foot, l1, l2, bend, r, col, col2=None, pat=0, mid=None):
        """two bones, world space; bend = direction the knee points"""
        d = foot-hip; D = np.linalg.norm(d)+1e-6; D2 = min(D, l1+l2-.1); u = d/D; a = (l1*l1-l2*l2+D2*D2)/(2*D2); h = np.sqrt(max(0, l1*l1-a*a)); n = bend-u*np.dot(bend, u); n /= np.linalg.norm(n)+1e-6; k = hip+u*a+n*h; f = hip+u*D2
        s._add(0, hip, k, (0, 0, 0), r[0], r[1], [0]*9, col, col2, pat, 0, 1); s._add(0, k, f, (0, 0, 0), r[1], r[2], [0]*9, mid or col, col2, pat, 0, 1); return k, f
class C(dict):
    __getattr__ = lambda s, k: s.get(k, 0.0)
NF = {'idle': 6, 'move': 8, 'a1': 9, 'a2': 9, 'a3': 9, 'call': 7, 'hurt': 2, 'die': 7, 'act': 8, 'fly': 8}
def chan(an, i, style):
    """generic body language; style = {anim: name of the motion}"""
    n = NF[an]; u = i/n; q = i/max(1, n-1); c = C(an=an, u=u, q=q, br=sin(u*2*pi)*.5+.5, ph=u, t=0.0); k = style.get(an, 'roar' if an == 'call' else an); c['k'] = k
    if an == 'idle': c['bob'] = sin(u*2*pi)*.7; c['tail'] = sin(u*2*pi)*.35; c['look'] = sin(u*2*pi)*.1; c['fl'] = u
    elif an == 'move': c['gait'] = 1.0; c['bob'] = abs(sin(u*2*pi))*1.4; c['tail'] = sin(u*2*pi)*.5; c['fl'] = u; c['pitch'] = sin(u*4*pi)*.03
    elif an == 'hurt': g_ = 1-.45*i; c['pitch'] = .24*g_; c['dx'] = -3.5*g_; c['jaw'] = .7*g_; c['head'] = .55*g_; c['crouch'] = 1.8*g_; c['fl'] = .3+.2*i; c['tail'] = .7*(-1)**i; c['yaw'] = .12*(-1)**i
    elif an == 'fly': c['fly'] = 1; c['fl'] = u; c['bob'] = 0
    elif an == 'act': e = bump(q, 0, .5, 1.0); c['e'] = e; c['peck'] = (e*1.0+.18*sin(i*2.4)*e) if k != 'show' else 0; c['head'] = -1.0*e if k == 'graze' else .3*e; c['jaw'] = .4*abs(sin(i*1.7))*e; c['crouch'] = 1.5*e; c['show'] = e; c['tail'] = .5*sin(i*1.6); c['fl'] = u*2 % 1; c['lift'] = e if k == 'show' else 0; c['glow'] = e; c['wings'] = e if k in ('show', 'flap') else 0
    elif an == 'die': c['die'] = q; c['crouch'] = sm(q, 0, .5)*3; c['roll'] = sm(q, .15, .9)*pi*.5; c['jaw'] = .5; c['limp'] = sm(q, .1, .8); c['fl'] = .3; c['tail'] = .5
    else:
        w = sm(q, 0, .38)*(1-sm(q, .45, .62)); s = sm(q, .42, .62)*(1-sm(q, .72, 1.0)); c['wd'] = w; c['st'] = s; c['fl'] = u*2 % 1
        if k == 'bite': c['dx'] = -4*w+9*s; c['crouch'] = 2.4*w; c['jaw'] = .9*w*.6+1.0*bump(q, .3, .5, .68); c['head'] = .35*w-.35*s; c['pitch'] = .10*w-.08*s
        elif k == 'rear': c['rear'] = sm(q, 0, .42)*(1-sm(q, .50, .66)); c['pitch'] = .75*c['rear']-.16*s; c['crouch'] = 2.5*s; c['dx'] = -3*c['rear']+4*s; c['jaw'] = .6*c['rear']+.4*s; c['head'] = -.3*c['rear']
        elif k == 'roar': c['head'] = .8*w-.15*s; c['pitch'] = .12*w; c['jaw'] = .3*w+1.1*sm(q, .4, .55)*(1-sm(q, .85, 1)); c['dx'] = -3*w+2*s; c['shake'] = s*sin(i*2.6)*.8; c['crouch'] = 1.5*w
        elif k == 'butt': c['head'] = -.9*sm(q, 0, .4)*(1-sm(q, .62, .8)); c['dx'] = -5*w+10*s; c['gait'] = .8; c['ph'] = u*2 % 1; c['crouch'] = 1.5*w
        elif k == 'spin': c['yaw'] = 2*pi*sm(q, .38, .85)-.6*w; c['crouch'] = 2*w+1*s; c['tail'] = -.8*w; c['tup'] = 0.2
        elif k == 'sink': c['sink'] = sm(q, .1, .9)
        elif k == 'jump': c['up'] = 0; c['crouch'] = 4*sm(q, 0, .3)*(1-sm(q, .32, .42))+3*bump(q, .8, .9, 1.01); c['air'] = sm(q, .32, .45)*(1-sm(q, .78, .86)); c['pitch'] = .4*c['air']*(1-q*1.6); c['jaw'] = .8*c['air']
        elif k == 'cast': c['lift'] = sm(q, 0, .45)*(1-sm(q, .8, 1)); c['shake'] = s*sin(i*2.6)*.7; c['head'] = .4*w; c['jaw'] = .7*s; c['glow'] = c['lift']
        elif k == 'cut': c['armA'] = 1.0*w; c['dx'] = -3*w+7*s; c['crouch'] = 1.5*w; c['cut'] = sm(q, .42, .60)*(1-sm(q, .78, 1)); c['jaw'] = .5*s; c['pitch'] = .08*w-.08*s
    return c
def raster(pr, th, w, h, ox, oy):
    a = np.array(pr, np.float32); z = np.zeros((h, w), np.float32); col = np.zeros((h, w, 3), np.float32); em = np.zeros((h, w), np.uint8); al = np.zeros((h, w), np.uint8); tr = np.zeros((h, w), np.float32)
    f = lambda x: x.ctypes.data_as(FP); g = lambda x: x.ctypes.data_as(UP)
    L.render(f(a), len(pr), ctypes.c_float(th), w, h, ctypes.c_float(ox), ctypes.c_float(oy), f(z), f(col), g(em), g(al), f(tr)); A = al > 0
    k = np.ones((h, w), np.float32)
    for ax, sg in ((0, 1), (0, -1), (1, 1), (1, -1)): q = np.roll(z, sg, ax); k = np.where(A & np.roll(A, sg, ax) & (q-z > 4) & (em == 0), .68, k)
    c = col*k[..., None]; c = np.where((em > 0)[..., None], c, np.round(c/12)*12); im = np.zeros((h, w, 4), np.uint8); im[..., :3] = np.clip(c, 0, 255); im[..., 3] = np.where(A, np.clip(tr, 0, 1)*255, 0)
    n = np.zeros_like(A)
    for ax, sg in ((0, 1), (0, -1), (1, 1), (1, -1)): n |= np.roll(A, sg, ax)
    o = n & ~A; im[o] = (20, 13, 18, 235 if tr.min() > .9 else 150); g_ = im.copy(); g_[em == 0] = 0; return im, g_
DIR = [0, pi/4, pi/2, -pi/4, -pi/2]
OUT = 'assets/beasts/'
def shrink(im):
    """snap colours to steps so the lossless file stays small"""
    a = np.array(im); a[..., :3] = np.clip((a[..., :3].astype(int)+4)//9*9, 0, 255); q = np.array(Image.fromarray(a[..., :3].astype(np.uint8)).quantize(44, dither=0).convert("RGB")); a = np.dstack([q, a[..., 3]]).astype(np.uint8); a[a[..., 3] == 0] = 0; return Image.fromarray(a)
def bake(name, fn, style, anims, air=0, size=(220, 200), air2=False):
    W, H = size; ox, oy = W//2, int(H*.68); fr = []; gl = []; idx = {}; n = 0
    for an in anims:
        idx[an] = [n, NF[an]]; n += NF[an]
    for d in DIR:
        for an in anims:
            for i in range(NF[an]):
                c = chan(an, i, style); b = B(); b.push((c.dx, c.shake, 0), z=c.yaw); fn(b, c); b.pop()
                if not (air or (air2 and an == 'fly')) or c.die > .3:                                         # nothing sinks into the ground
                    lo = min(min(p[3]-p[10], p[6]-p[11] if p[0] < .5 else p[3]-p[10] if p[0] < .5 else 99) if p[0] < .5 else (p[3]-min(p[10]-1, 99)*.6 if p[0] < 1.5 else min(p[3], p[6], p[9])) for p in b.p)
                    if c.die > .3 or lo < 0:
                        for p in b.p: p[3] -= lo; p[6] -= lo; p[9] -= lo
                if c.sink:
                    cut = c.sink*size[1]*.35
                    for p in b.p: p[3] -= cut; p[6] -= cut; p[9] -= cut
                    pr = [p for p in b.p if max(p[3]+p[10], p[6]+p[11] if p[0] != 1 else -99, p[9] if p[0] > 1.5 else -99) > 0]
                else: pr = b.p
                im, g = raster(pr if pr else [[0]*30], d, W, H, ox, oy)
                if c.sink: im[oy+3:] = 0; g[oy+3:] = 0
                fr.append(im); gl.append(g)
    al = np.max([f[..., 3] for f in fr], 0); ys, xs = np.where(al > 0); x0 = min(xs.min(), W-1-xs.max()); x1 = W-x0; y0, y1 = ys.min(), ys.max()+1; fw, fh = int(x1-x0), int(y1-y0)
    cols = min(len(fr), 4000//fw); rows = -(-len(fr)//cols); os.makedirs(OUT, exist_ok=True)
    def sh(f, p): s = Image.new('RGBA', (cols*fw, rows*fh)); [s.paste(Image.fromarray(q[y0:y1, x0:x1]), ((k % cols)*fw, k//cols*fh)) for k, q in enumerate(f)]; s = shrink(s); s.save(OUT+p); return s
    s = sh(fr, name+'.png'); G = any(g[..., 3].any() for g in gl)
    if G: sh(gl, name+'_g.png')
    idle = fr[0][..., 3]; hy = np.where(idle.any(1))[0]
    return {'fw': fw, 'fh': fh, 'ox': int(ox-x0), 'oy': int(oy-y0), 'cols': cols, 'n': n, 'an': idx, 'g': int(G), 'top': int(oy-hy.min()), 'rad': round(float(np.where(idle.any(0))[0].ptp() if hasattr(np.ndarray, 'ptp') else np.ptp(np.where(idle.any(0))[0]))/2, 1)}
