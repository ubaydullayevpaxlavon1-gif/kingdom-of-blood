"""The two race grounds, cut and dressed from the user's own painting.
in: the painting (1672x936).  out: assets/race/{town,snow}_{in,out,plaza}.webp, _occ.webp (things that stand in front of the horses), race.json"""
import sys, os, json
import numpy as np, cv2
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from race_route import dense
import harmonize as Hz
SRC, OUT = sys.argv[1], sys.argv[2]
K = 1.25
os.makedirs(OUT, exist_ok=True)
im = np.array(Image.open(SRC).convert('RGB'))
H, W = im.shape[:2]
# frame lines left by the screenshot
im[:, :8] = im[:, 8:16][:, ::-1]; im[932:] = im[926:930][::-1]
im[:, 1670:] = im[:, 1668:1670]
HC = 862       # the ground ends at the foot of the gate (below it only forest, and the screenshot's notice)
# the screenshot's Windows notice: thin letters, lifted out
x0, y0, x1, y1 = 1262, 862, 1672, 908
reg = im[y0:y1, x0:x1]; g = reg.astype(np.float32)
base = cv2.medianBlur(reg, 11).astype(np.float32)
sat = reg.max(2).astype(int) - reg.min(2)
m = ((g.mean(2) - base.mean(2) > 9) & (sat < 74)).astype(np.uint8)
txt = np.zeros_like(m); txt[4:22, 8:200] = 1; txt[22:46, 8:] = 1
m = cv2.dilate(m & txt, np.ones((3, 3), np.uint8))
im[y0:y1, x0:x1] = cv2.inpaint(reg, m, 4, cv2.INPAINT_TELEA)

q, T = dense(1.0)
N = len(q)
t = np.roll(q[:, :2], -3, 0) - np.roll(q[:, :2], 3, 0); t /= np.hypot(*t.T)[:, None]
n = np.c_[-t[:, 1], t[:, 0]]          # to the outside of the oval on screen (right of the way they run)
# ---- lift the painted hurdles off the racing line: a clean stretch of the same road is laid over them
clean = im.copy()
GR = clean[691:707, 606:716]; GR = np.concatenate([GR, GR[:, ::-1]], 1); GR = np.concatenate([GR, GR[::-1]], 0)
def at(x_): return int(np.argmin((q[:, 0] - x_) ** 2 + (q[:, 1] - 610) ** 2))
S0, S1 = at(772), at(930)
def lift(poly, road_out=0.0, road_in=0.0):
    """road_out / road_in: how far past the lane's edge it is still road; beyond that, grass."""
    before = im.copy(); mk = Image.new('L', (W, H)); ImageDraw.Draw(mk).polygon(poly, fill=255); ys, xs = np.nonzero(np.array(mk))
    for y, x in zip(ys, xs):
        i = np.argmin((q[:, 0] - x) ** 2 + (q[:, 1] - y) ** 2); u = float((np.array([x, y]) - q[i, :2]) @ n[i]); w = q[i, 2]
        jit = 2.2 * np.sin(i * .31) + 1.6 * np.sin(i * .83 + 1)
        if u > w + road_out + jit or u < -w - road_in:
            im[y, x] = GR[y % GR.shape[0], x % GR.shape[1]]; continue
        k = (i % (2 * (S1 - S0))); k = k if k < S1 - S0 else 2 * (S1 - S0) - 1 - k; jj = S0 + k
        r = 19.0; uu = (u + r) % (4 * r); uu = (uu if uu < 2 * r else 4 * r - uu) - r
        p = q[jj, :2] + n[jj] * uu; im[y, x] = clean[int(round(p[1])), int(round(p[0]))]
    # no cut edge: the patch fades into the painting
    a = cv2.GaussianBlur(cv2.erode(np.array(mk), np.ones((9, 9))), (0, 0), 3.2).astype(np.float32)[..., None] / 255
    im[:] = np.clip(im * a + before * (1 - a), 0, 255).astype(np.uint8)
lift([(1116, 562), (1160, 554), (1236, 546), (1262, 548), (1262, 604), (1236, 608), (1168, 624), (1116, 624)], 4)
lift([(1424, 418), (1460, 416), (1530, 408), (1554, 410), (1554, 474), (1526, 478), (1450, 490), (1424, 490)], 99, 400)
lift([(1514, 460), (1556, 460), (1556, 500), (1516, 516)], 6)
lift([(424, 206), (470, 206), (470, 224), (524, 218), (556, 218), (556, 252), (556, 284), (424, 290)], 30, 4)

def hsv(a):
    h = cv2.cvtColor(a, cv2.COLOR_RGB2HSV).astype(np.float32); return h[..., 0] * 2, h[..., 1] / 255, h[..., 2] / 255
def ramp(v, stops):
    xs = [s[0] for s in stops]; return np.stack([np.interp(v, xs, [s[1][c] for s in stops]) for c in range(3)], -1)
def snow(a, road=True):
    """The same place in the north: snow on everything that looks up, ice for water, blue cloth, frozen ground."""
    h, s, v = hsv(a); o = a.astype(np.float32)
    keep = np.zeros(h.shape, bool)
    if road:
        lab = cv2.cvtColor(cv2.medianBlur(a, 5), cv2.COLOR_RGB2LAB).astype(np.float32); lab = cv2.GaussianBlur(lab, (0, 0), 2.5)
        ref = np.stack([lab[620, 860], lab[430, 140], lab[240, 580], lab[350, 1600], lab[455, 750], lab[700, 200], lab[735, 1350]])
        dst = np.min([np.hypot((lab[..., 0] - r[0]) * .7, np.hypot(lab[..., 1] - r[1], lab[..., 2] - r[2]) * 1.2) for r in ref], 0)
        core = cv2.morphologyEx((dst < 15).astype(np.uint8), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11)))
        n_, lb, st, _ = cv2.connectedComponentsWithStats(core)
        core = np.isin(lb, [i for i in range(1, n_) if st[i, 4] > 900]).astype(np.uint8)
        core[:205] = 0; core[640:688, 560:1100] = 0; core[704:836, 560:1110] = 0
        band = Image.new('L', (W, H)); bd = ImageDraw.Draw(band)
        for k in range(0, N, 3): bd.ellipse([q[k, 0] - q[k, 2] - 4, q[k, 1] - q[k, 2] - 4, q[k, 0] + q[k, 2] + 4, q[k, 1] + q[k, 2] + 4], fill=1)
        keep = (cv2.dilate(core, np.ones((5, 5))) > 0) | (np.array(band) > 0)
    rd = keep & (h > 13) & (h < 48) & (s > .12) & (s < .74) & (v > .24)
    green = ((h > 46) & (h < 175) & (s > .18)) | ((h > 35) & (h <= 46) & (s > .42) & (v < .62) & (v > .1))
    dark = v < .15
    lift_ = cv2.GaussianBlur(v, (0, 0), 1.0)
    gv = v * .75 + lift_ * .25
    o[green] = ramp(gv, [(0, (14, 22, 34)), (.16, (26, 42, 60)), (.27, (70, 98, 126)), (.36, (152, 178, 206)), (.48, (206, 222, 238)), (.7, (246, 250, 255)), (1, (255, 255, 255))])[green]
    water = (h >= 175) & (h < 230) & (s > .35)
    o[water] = ramp(v, [(0, (30, 54, 84)), (.3, (92, 142, 178)), (.55, (150, 198, 224)), (.8, (214, 238, 248)), (1, (250, 254, 255))])[water]
    o[rd] = ramp(v, [(0, (40, 44, 58)), (.4, (122, 130, 150)), (.55, (164, 174, 194)), (.68, (196, 206, 222)), (.85, (238, 244, 252)), (1, (255, 255, 255))])[rd]
    red = ((h < 13) | (h > 340)) & (s > .56) & ~rd
    c = a.astype(np.float32); o[red] = np.stack([c[..., 0] * .22 + c[..., 2] * .2, c[..., 0] * .42 + c[..., 1] * .3, c[..., 0] * .78 + 14], -1)[red]
    # lit upper faces of posts, beams, roofs and stones carry snow
    cap = (h > 16) & (h < 46) & (s < .60) & (v > .72) & ~rd
    up = np.zeros_like(cap); up[2:] = lift_[2:] - cv2.GaussianBlur(v, (0, 0), 1.0)[:-2] > .15
    glow = cv2.dilate(((h > 20) & (h < 60) & (s > .7) & (v > .9)).astype(np.uint8), np.ones((9, 9))) > 0
    k = (cap & up & ~glow)
    o[k] = ramp(v, [(0, (200, 214, 232)), (.7, (222, 234, 246)), (.9, (252, 254, 255)), (1, (255, 255, 255))])[k]
    st_ = (s < .24) & (v > .36) & ~rd & ~k
    o[st_] = (ramp(v, [(0, (40, 50, 70)), (.4, (128, 146, 172)), (.6, (206, 220, 236)), (1, (255, 255, 255))]) * .8 + o * .2)[st_]
    linen = (h > 20) & (h < 46) & (s > .12) & (s < .50) & (v > .60) & ~rd & ~glow & (cv2.blur((s < .5).astype(np.float32), (7, 7)) > .75)
    o[linen] = ramp(v, [(0, (60, 74, 100)), (.6, (176, 194, 218)), (.8, (224, 234, 246)), (1, (255, 255, 255))])[linen]
    k |= linen
    if road:          # roofs under snow, in drifts
        rf = poly_mask([[(1160, 632), (1345, 632), (1380, 674), (1155, 674)], [(1340, 594), (1522, 594), (1556, 648), (1368, 648)], [(1538, 538), (1628, 536), (1671, 570), (1671, 580), (1504, 582), (1500, 572)],
            [(152, 36), (166, 36), (212, 74), (206, 86), (112, 86), (108, 74)], [(1540, 38), (1552, 38), (1592, 72), (1588, 84), (1498, 84), (1492, 72)], [(62, 420), (76, 420), (124, 460), (118, 474), (20, 474), (16, 462)], [(75, 230), (160, 240), (156, 256), (120, 262)]]) > 0
        nz = cv2.GaussianBlur(np.random.default_rng(3).random(h.shape).astype(np.float32), (0, 0), 5); nz = (nz - nz.mean()) / nz.std()
        rs = rf & (v > .22) & (nz > -.9)
        o[rs] = ramp(v, [(0, (60, 76, 104)), (.3, (150, 172, 202)), (.5, (212, 224, 240)), (.7, (246, 250, 255)), (1, (255, 255, 255))])[rs]; k |= rs
    dk = dark & ~glow; o[dk] = (a[dk].astype(np.float32).mean(1)[:, None] * np.array([.62, .82, 1.25]))
    k |= dk
    cold = ~(green | water | rd | red | k | glow)
    o[cold] *= np.array([.90, .97, 1.12])
    return np.clip(o, 0, 255).astype(np.uint8)
def up(a, k=K):
    a = np.asarray(a); hh, ww = a.shape[:2]; sz = (round(ww * k), round(hh * k))
    if a.shape[2] == 4:
        pm = a.astype(np.float32); pm[..., :3] *= pm[..., 3:] / 255
        b = cv2.resize(pm, sz, interpolation=cv2.INTER_LANCZOS4); al = np.clip(b[..., 3:], 0, 255)
        rgb = np.where(al > 1, b[..., :3] / np.maximum(al, 1) * 255, 0); rgb = np.clip(rgb, 0, 255); al = np.where(al > 127, 255, 0)
        return np.concatenate([rgb, al], 2).astype(np.uint8)
    b = cv2.resize(a, sz, interpolation=cv2.INTER_LANCZOS4).astype(np.float32); b += (b - cv2.GaussianBlur(b, (0, 0), 1.2)) * .7
    return np.clip(b, 0, 255).astype(np.uint8)
def poly_mask(polys, size=(W, H)):
    mk = Image.new('L', size); d = ImageDraw.Draw(mk)
    for p in polys: d.polygon(p, fill=255)
    return np.array(mk)

# ---- what stands between the eye and the horses: [name, polygons, ground line]
OCC = [
 ["ban_w", [[(556, 530), (586, 530), (586, 592), (578, 592), (578, 652), (562, 652), (562, 602), (556, 596)]], 652],
 ["pole_s", [[(717, 581), (734, 581), (734, 588), (751, 594), (751, 616), (732, 612), (732, 662), (717, 662)]], 662],
 ["ban_e", [[(1011, 500), (1043, 500), (1043, 566), (1031, 556), (1031, 652), (1012, 652), (1012, 590), (1010, 582)]], 652],
 ["pole_e", [[(1281, 468), (1320, 480), (1320, 516), (1302, 512), (1302, 594), (1281, 594)]], 596],
 ["stub", [[(316, 560), (334, 560), (334, 606), (316, 606)]], 606],
 ["pole_nw", [[(269, 244), (302, 250), (302, 272), (284, 270), (284, 314), (269, 314)]], 314],
 ["ban_n", [[(816, 178), (882, 178), (882, 190), (875, 190), (875, 258), (848, 244), (824, 258), (824, 190), (816, 190)]], 262],
 ["rail_n", [[(700, 240), (770, 240), (900, 246), (980, 244), (980, 290), (700, 290)], [(664, 238), (676, 222), (692, 222), (706, 246), (702, 280), (664, 280)]], 285],
 ["bridge", [[(944, 268), (1000, 238), (1022, 220), (1056, 212), (1138, 210), (1166, 224), (1200, 246), (1240, 262), (1240, 300), (944, 300)]], 275],
 ["bush_n", [[(1180, 236), (1200, 206), (1214, 208), (1226, 232), (1234, 240), (1246, 226), (1250, 214), (1266, 214), (1282, 238), (1282, 262), (1262, 270), (1262, 292), (1250, 292), (1180, 262)]], 276],
 ["tower_w", [[(62, 368), (78, 368), (120, 380), (116, 410), (78, 408), (78, 420), (124, 460), (124, 474), (112, 480), (112, 500), (20, 500), (20, 440), (62, 418)]], 640],
 ["tent_s", [[(108, 606), (196, 562), (204, 562), (270, 602), (270, 612), (258, 620), (110, 620)]], 676],
 ["pole_ne", [[(1626, 283), (1660, 290), (1660, 322), (1638, 320), (1638, 352), (1626, 352)]], 354],
]
# ---- the gate as it stands in the world: wall and gate in front, two towers, the royal roof behind
def outside(a):
    CW, CH = 660, 400; ox, oy = 500, 500       # canvas pixel = painting - (ox,oy) for the front
    cv = np.zeros((CH, CW, 4), np.uint8)
    def lay(polys, dx, dy, dst=cv):
        mk = poly_mask(polys); ys, xs = np.nonzero(mk); X = xs + dx - ox; Y = ys + dy - oy
        ok = (X >= 0) & (X < CW) & (Y >= 0) & (Y < CH); dst[Y[ok], X[ok], :3] = a[ys[ok], xs[ok]]; dst[Y[ok], X[ok], 3] = 255
    lay([[(600, 205), (600, 41), (614, 41), (614, 6), (680, 6), (680, 41), (694, 41), (738, 62), (752, 14), (780, 10), (780, 0), (918, 0), (918, 10), (948, 14), (962, 62), (1006, 41), (1034, 41), (1034, 4), (1060, 4), (1060, 205)]], 0, 562)
    gate0 = np.zeros_like(cv); lay([[(600, 205), (600, 0), (1060, 0), (1060, 205)]], 0, 562, gate0) if a is im else None
    if a is im: outside.g0 = gate0
    gate0 = outside.g0
    sub = cv[562 - oy:562 - oy + 60]; dkm = (gate0[562 - oy:562 - oy + 60, :, :3].max(2) < 46); dkm = cv2.morphologyEx(dkm.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5))) > 0; gr_ = (gate0[562 - oy:562 - oy + 60, :, 1] > gate0[562 - oy:562 - oy + 60, :, 0]) & (np.arange(CW) > 0); sub[..., 3][dkm | gr_] = 0
    if a is not im: pass
    # the great banner hangs from a beam (the painting's edge had cut it)
    bm = a[712:723, 617:706]; bm = cv2.resize(bm, (150, 11), interpolation=cv2.INTER_NEAREST); cv[562 - 8 - oy:562 + 3 - oy, 774 - ox:924 - ox, :3] = bm; cv[562 - 8 - oy:562 + 3 - oy, 774 - ox:924 - ox, 3] = 255
    front = [(585, 768), (600, 766), (603, 748), (614, 748), (615, 712), (618, 709), (706, 709), (706, 736), (727, 738), (727, 722), (719, 718), (719, 700), (726, 690), (737, 690), (737, 655), (743, 640), (753, 640), (759, 655), (759, 690), (772, 690), (775, 640), (882, 640), (886, 690), (897, 690), (897, 655), (903, 640), (912, 640), (918, 655), (918, 690), (930, 690), (936, 700), (936, 718), (928, 722), (928, 738), (950, 736), (950, 709), (1040, 709), (1040, 748), (1054, 748), (1058, 766), (1075, 768), (1075, 858), (1062, 862), (930, 872), (888, 872), (886, 838), (770, 838), (768, 872), (726, 872), (600, 862), (585, 858)]
    lay([front], 0, 0)
    # no field seen through the gap under the horseshoe: dark timber instead
    gap = poly_mask([[(778, 716), (812, 716), (846, 716), (874, 716), (874, 742), (848, 724), (806, 724), (778, 742)]])
    h, s, v = hsv(a); gm = (gap > 0) & (h > 24) & (v > .22); ys, xs = np.nonzero(gm); cv[ys - oy, xs - ox, :3] = (30, 22, 20)
    tw = [[(108, 76), (112, 64), (152, 38), (158, 6), (164, 6), (208, 12), (208, 30), (168, 30), (168, 38), (208, 64), (212, 78), (204, 86), (204, 98), (210, 100), (210, 122), (204, 126), (204, 236), (116, 236), (116, 126), (110, 122), (110, 100), (118, 98), (118, 86)]]
    lay(tw, 585 - 160, 866 - 236); lay(tw, 1075 - 160, 866 - 236)
    ys, xs = np.nonzero(cv[..., 3]); return cv, (585 - ox, 1075 - ox, 866 - oy)
def plaza(a):
    y0_, y1_, x0_, x1_ = 838, 934, 716, 944
    p = np.dstack([a[y0_:y1_, x0_:x1_], np.full((y1_ - y0_, x1_ - x0_), 255, np.uint8)]); hh, ww = p.shape[:2]
    p = np.concatenate([p, p[::-1][6:62]], 0); hh = p.shape[0]
    yy, xx = np.mgrid[:hh, :ww]; rng = np.random.default_rng(4); nz = cv2.GaussianBlur(rng.random((hh, ww)).astype(np.float32), (0, 0), 3); nz = (nz - nz.min()) / (nz.max() - nz.min())
    e = np.minimum(np.minimum(xx, ww - 1 - xx) / 30., (hh - 1 - yy) / 40.); p[..., 3] = np.where(e + nz * .9 > .85, 255, 0); return p

TILE = np.array(Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'tiles', 'ground.png')).convert('RGB'))
def tile(m, h, w):
    t = TILE[(m // 8) * 64:(m // 8) * 64 + 64, (m % 8) * 64:(m % 8) * 64 + 64]; return np.tile(t, (h // 64 + 1, w // 64 + 1, 1))[:h, :w]
def court(a, th):
    """the painted course -> the game's own pixels: its ground is the ground of the world outside, the rest is graded and snapped to the world's palette"""
    p = Hz.flat(a, 3); h, w = round(a.shape[0] * K), round(a.shape[1] * K)
    big = cv2.resize(p, (w, h), interpolation=cv2.INTER_CUBIC); big = Hz.thin(big, 34)
    o, f = Hz.grade(big, chroma=.62 if th == "town" else .5, dark=.92); r = Hz.snap(o, f, 4.0)
    # masks at the painting's own size
    hh, s, v = hsv(cv2.medianBlur(im, 3)); L = cv2.cvtColor(cv2.medianBlur(im, 5), cv2.COLOR_RGB2LAB).astype(np.float32); L = cv2.GaussianBlur(L, (0, 0), 2.0)
    ref = np.stack([L[620, 860], L[430, 140], L[240, 580], L[350, 1600], L[455, 750], L[700, 200], L[735, 1350]])
    d = np.min([np.hypot((L[..., 0] - q_[0]) * .6, np.hypot(L[..., 1] - q_[1], L[..., 2] - q_[2]) * 1.2) for q_ in ref], 0)
    core = cv2.morphologyEx((d < 15).astype(np.uint8), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13)))
    n_, lb, st, _ = cv2.connectedComponentsWithStats(core); core = np.isin(lb, [i for i in range(1, n_) if st[i, 4] > 1500]).astype(np.uint8)
    core[:205] = 0; core[640:688, 560:1100] = 0; core[704:836, 560:1110] = 0
    band = Image.new('L', (W, H)); bd = ImageDraw.Draw(band)
    for k in range(0, N, 3): bd.ellipse([q[k, 0] - q[k, 2] + 1, q[k, 1] - q[k, 2] + 1, q[k, 0] + q[k, 2] - 1, q[k, 1] + q[k, 2] - 1], fill=1)
    road = ((cv2.dilate(core, np.ones((3, 3))) > 0) | (np.array(band) > 0)) & (hh > 10) & (hh < 50) & (v > .2)
    # whatever stands on the road stays painted: posts, flags, banners
    dk = cv2.morphologyEx((im.max(2) < 44).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 15), np.uint8)); n_, lb, st, _ = cv2.connectedComponentsWithStats(dk)
    stand = cv2.dilate(np.isin(lb, [i for i in range(1, n_) if st[i, 4] > 90]).astype(np.uint8), np.ones((3, 3), np.uint8))
    for nm_, po, gy_ in OCC: stand |= (poly_mask([np.array(p_, np.int32).reshape(-1, 2).tolist() and [tuple(z_) for z_ in p_] for p_ in po]) > 0).astype(np.uint8)
    road = (road & (stand == 0)).astype(np.uint8); road[530:592, 1488:] = 0; R_ = cv2.resize(road, (w, h), interpolation=cv2.INTER_NEAREST) > 0
    # bridges and planks keep their boards
    vb = cv2.resize(cv2.GaussianBlur(v, (0, 0), 22), (w, h)); vm = float(vb[R_].mean()); ln = cv2.resize(cv2.GaussianBlur(v, (0, 0), 1.2) - cv2.GaussianBlur(v, (0, 0), 7), (w, h))
    t = tile(12 if th == "town" else 14, h, w).astype(np.float32)
    if th == "town": t = t * .9
    shade = np.clip(vb / vm, .72, 1.12)[..., None]; rut = (np.clip(ln * 1.1, -.16, .15))[..., None]
    g = np.clip(t * shade * (1 + rut), 0, 255).astype(np.uint8); g = Hz.snap(Hz.lab(g), None, 1.5); r[R_] = g[R_]
    # open grass between the hedges becomes the world's grass (or its snow)
    gm = (hh > 42) & (hh < 120) & (s > .3); lv = cv2.GaussianBlur((v - cv2.GaussianBlur(v, (0, 0), 3)) ** 2, (0, 0), 4) ** .5
    gm = cv2.morphologyEx((gm & (lv < .075) & (v > .15) & (v < .5)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)); G_ = (cv2.resize(gm, (w, h), interpolation=cv2.INTER_NEAREST) > 0) & ~R_
    gt = np.clip(tile(0 if th == "town" else 2, h, w).astype(np.float32) * np.clip(vb / vm * 1.25, .5, .92)[..., None], 0, 255).astype(np.uint8); gt = Hz.snap(Hz.lab(gt), None, 1.5); r[G_] = gt[G_]
    return Hz.specks(r)
def dress(sp, th, ch=None):
    o, f = Hz.grade(Hz.flat(sp[..., :3].copy(), 2), chroma=ch or (.62 if th == "town" else .5), dark=.92); return np.dstack([Hz.specks(Hz.snap(o, f, 3.0)), sp[..., 3]])
J = {"size": [round(W * K), round(HC * K)], "k": K}
q5, T5 = dense(4.0 / K * 1.0)
J["route"] = [[round(float(a) * K, 1), round(float(b) * K, 1), round(float(c) * K, 1)] for a, b, c in q5]
occ_rects = None
for th in ("town", "snow"):
    a = im if th == "town" else snow(im)
    big = court(a, th)[:round(HC * K)]
    Image.fromarray(big).save(f"{OUT}/{th}_in.webp", lossless=True, method=4)
    # occluders packed on one sheet
    x = y = rowh = 0; sheet = np.zeros((900, 700, 4), np.uint8); L = []
    for nm, polys, gy in OCC:
        mk = poly_mask([[(px * K, py * K) for px, py in p] for p in polys], (big.shape[1], big.shape[0])); ys, xs = np.nonzero(mk)
        bx0, bx1, by0, by1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; w, h_ = bx1 - bx0, by1 - by0
        if x + w > sheet.shape[1]: x, y, rowh = 0, y + rowh + 2, 0
        c = np.dstack([big[by0:by1, bx0:bx1], mk[by0:by1, bx0:bx1]])
        sheet[y:y + h_, x:x + w] = c; L.append([int(x), int(y), int(w), int(h_), int(bx0), int(by0), round(gy * K)]); x += w + 2; rowh = max(rowh, h_)
    Image.fromarray(sheet[:y + rowh]).save(f"{OUT}/{th}_occ.webp", lossless=True); J["occ"] = L
    cv, info = outside(a if th == "town" else a)
    cv = dress(cv, th)
    Image.fromarray(cv).save(f"{OUT}/{th}_out.webp", lossless=True); J["out"] = [cv.shape[1], cv.shape[0], info[2]]
    Image.fromarray(dress(plaza(a), th, .3)).save(f"{OUT}/{th}_plaza.webp", lossless=True)
s = lambda x, y: [round(x * K), round(y * K)]
J["seats"] = []
rng = np.random.default_rng(7)
for (xa, ya), (xb, yb) in [((302, 172), (468, 157)), ((302, 160), (464, 146)), ((306, 147), (460, 134)), ((540, 154), (664, 154)), ((540, 142), (664, 142)), ((544, 130), (660, 130)),
                           ((1036, 154), (1146, 154)), ((1036, 142), (1146, 142)), ((1040, 130), (1142, 130)), ((1216, 158), (1388, 175)), ((1218, 147), (1388, 163)), ((1226, 135), (1384, 151))]:
    c = int((xb - xa) / 8.4)
    for i in range(c + 1):
        if rng.random() < .88: J["seats"].append(s(xa + (xb - xa) * i / c + rng.uniform(-1, 1), ya + (yb - ya) * i / c) + [int(rng.integers(0, 6))])
J["fires"] = [s(*p) for p in [(502, 122), (724, 146), (973, 146), (1187, 122), (80, 143), (1616, 143), (748, 668), (907, 668), (748, 811), (907, 811), (1047, 500), (1141, 495), (1115, 283), (1280, 693), (1461, 668)]]
json.dump(J, open(f"{OUT}/race.json", "w"), separators=(",", ":"))
print("lap", T * K, "pts", len(q5), "seats", len(J["seats"]))
