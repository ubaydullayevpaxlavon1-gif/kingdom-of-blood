#!/usr/bin/env python3
"""The tavern, cut from the user's own painting (path as first argument): the room, the chess table, the men, the frames.
   -> assets/tavern/*"""
import sys, numpy as np, cv2
from scipy import ndimage as nd
A = cv2.imread(sys.argv[1])[..., :3]; O = 'assets/tavern/'; rng = np.random.default_rng(5)
def save(n, im, q=None):
    cv2.imwrite(O+n, im, [cv2.IMWRITE_WEBP_QUALITY, q] if q else [])
def rowfill(im, x0, y0, x1, y1, pad=6):      # wipe writing: every row takes the tone found just outside it
    for y in range(y0, y1):
        a = im[y, x0-pad:x0].astype(float).mean(0); b = im[y, x1:x1+pad].astype(float).mean(0); k = np.linspace(0, 1, x1-x0)[:, None]
        im[y, x0:x1] = np.clip(a*(1-k)+b*k+rng.normal(0, 1.3, (x1-x0, 1)), 0, 255)
# ---------------------------------------------------------------- the board
B = A.copy(); X = lambda i: 215.3+64.3*i; Y = lambda j: 407.3+62.55*j
cell = lambda i, j, im=A: im[round(Y(j)):round(Y(j))+63, round(X(i)):round(X(i))+65]
P = {'bR': (0, 0), 'bN': (6, 0), 'bB': (2, 0), 'bQ': (3, 0), 'bK': (4, 0), 'bP': (1, 1), 'wR': (7, 7), 'wN': (1, 7), 'wB': (5, 7), 'wQ': (3, 7), 'wK': (4, 7), 'wP': (0, 6)}
sheet = np.zeros((2*72, 6*72, 4), np.uint8)
for j, src in ((0, 2), (1, 3), (6, 4), (7, 5)):
    for i in range(8): B[round(Y(j)):round(Y(j))+63, round(X(i)):round(X(i))+65] = cell(i, src)
for n, (i, j) in P.items():
    y0, x0 = round(Y(j))-3, round(X(i))-1; c = A[y0:y0+66, x0:x0+67].astype(int); lum = c.mean(2)
    dark_sq = (i+j) % 2 == 1
    ref = np.median(c[8:60, 4:9].reshape(-1, 3), 0); d = np.abs(c-ref).sum(2)
    if n[0] == 'b': m = (lum < (24 if dark_sq else 74)) | (dark_sq & (c[..., 0]-c[..., 2] > -4) & (lum > 20))
    else: m = (lum < (24 if dark_sq else 70)) | (lum > (90 if dark_sq else 178))
    m[:4] = 0; m[:, :3] = 0; m[:, -3:] = 0; m[-5:] = 0
    m = nd.binary_closing(np.pad(m, 6), iterations=2)[6:-6, 6:-6]; m[:4] = 0; w5 = m[4:7].sum(1) > 34; m[4:7][w5] = 0; m = nd.binary_fill_holes(m); m = nd.binary_opening(m, iterations=1); lb, k = nd.label(m); sz = np.bincount(lb.ravel()); sz[0] = 0; m = lb == sz.argmax()
    q = ['P', 'N', 'B', 'R', 'Q', 'K'].index(n[1]); r = 0 if n[0] == 'w' else 1; a = cv2.GaussianBlur((m*255).astype(np.uint8), (3, 3), 0); im = np.dstack([c.astype(np.uint8), a]); sheet[r*72+3:r*72+69, q*72+2:q*72+69] = im
save('pieces.png', sheet)
crown = A[506:532, 828:860].copy()
for r in ((922, 392, 1040, 421), (880, 443, 1020, 499), (1071, 453, 1141, 489), (1071, 541, 1141, 577), (880, 547, 925, 578), (828, 506, 860, 532)): rowfill(B, *r)
for y in range(626, 782): B[y, 824:1134] = np.clip(np.array([14, 13, 15])+rng.normal(0, 1.2, (310, 1)), 0, 255)
for r in ((900, 802, 1060, 836), (930, 853, 1030, 887), (940, 904, 1020, 938)): rowfill(B, *r, 12)
save('table.webp', B[354:1006, 8:1167], 90)
def icon(n, x0, y0, x1, y1, thr=26):
    c = A[y0:y1, x0:x1]; bg = np.median(np.concatenate([c[0], c[-1]]), 0); a = np.clip((np.abs(c.astype(float)-bg).sum(2)-thr)*6, 0, 255); save(n, np.dstack([c, a.astype(np.uint8)]))
icon('i_turn.png', 828, 506, 860, 532); icon('i_crown0.png', 1226, 432, 1256, 457); icon('i_crown2.png', 1226, 513, 1256, 538); icon('i_lv4.png', 1226, 552, 1256, 582); icon('i_lv5.png', 1226, 592, 1256, 622)
icon('i_coin.png', 1228, 716, 1266, 752); icon('i_banner.png', 1228, 764, 1264, 806); icon('i_laurel.png', 1226, 876, 1270, 911); icon('i_glass.png', 1040, 455, 1066, 489)
save('master.webp', A[26:150, 990:1115], 92); save('hood.webp', A[543:599, 817:872], 95)
# ---------------------------------------------------------------- frames, as nine-patches
F = A[12:336, 976:1532].copy(); mid = np.median(F[150:300, 40:110].reshape(-1, 3), 0)
f = np.zeros((96, 96, 3), np.uint8); c = 24
f[:] = mid; f[:c, :c] = F[:c, :c]; f[:c, -c:] = F[:c, -c:]; f[-c:, :c] = F[-c:, :c]; f[-c:, -c:] = F[-c:, -c:]
f[:c, c:-c] = np.median(F[:c, 200:400], 1)[:, None]; f[-c:, c:-c] = np.median(F[-c:, 200:400], 1)[:, None]; f[c:-c, :c] = np.median(F[180:300, :c], 0)[None]; f[c:-c, -c:] = np.median(F[180:300, -c:], 0)[None]
save('frame.png', f)
def nine(n, x0, y0, x1, y1, c=12):
    s = A[y0:y1, x0:x1]; h = y1-y0; o = np.zeros((h, 48, 3), np.uint8); o[:, :c] = s[:, :c]; o[:, -c:] = s[:, -c:]; o[:, c:-c] = np.median(s[:, -90:-c-10], 1)[:, None]; save(n, o)
nine('b_on.png', 1102, 169, 1500, 207); nine('b_off.png', 1102, 209, 1500, 247); nine('b_grey.png', 831, 849, 1128, 890); nine('b_dim.png', 831, 798, 1128, 839)
# ---------------------------------------------------------------- the room, worked at double size
R = cv2.resize(A[0:350, 8:936], (1856, 700), interpolation=cv2.INTER_NEAREST)
R[380:700, 765:918] = R[380:700, 1095:1248][:, ::-1]                               # the seat across the board is Kael's: nobody in it yet
s = R[170:250, 780:876].copy(); w = np.concatenate([s, s[:, ::-1]]*3, 1)
R[170:250, 876:1250] = w[:, :374]
up = R[352:404, 1255:1590].copy(); up = np.concatenate([up, up[:, ::-1]], 1)
R[262:292, 1105:1595] = np.concatenate([R[262:292, 1040:1105]]*8, 1)[:, :490]//2; R[290:342, 1105:1595] = up[:, 100:590]; R[342:352, 1105:1595] = up[:10, 100:590]
cv2.imwrite(O+'scene.webp', cv2.resize(R, (928, 350), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 88])
fl = R[362:480, 1255:1585].copy(); fl2 = R[470:585, 372:535].copy()
def quilt(H, W):
    o = np.zeros((H+140, W+360, 3), np.uint8); y = 0; row = 0
    while y < H:
        x = -int(rng.integers(0, 200))
        while x < W:
            p = fl[:, ::-1] if rng.random() < .5 else fl; a = max(0, -x); o[y:y+118, x+a:x+330] = p[:, a:]; x += 330
        y += 118; row += 1
    return o[:H, :W]
for y_, c_ in ((676, (40, 90, 150)), (680, (40, 90, 150)), (692, (12, 10, 20)), (696, (12, 10, 20))): R[y_:y_+4, 712:765] = c_; R[y_:y_+4, 1250:1416] = c_
H2 = 1210; Q = np.zeros((H2, 1856, 3), np.uint8); Q[:700] = R; Q[700:] = quilt(H2-700, 1856)
def paste(x, y, im, m=None):
    h, w = im.shape[:2]; reg = Q[y:y+h, x:x+w]; m = np.ones((h, w), bool) if m is None else m; reg[m[:reg.shape[0], :reg.shape[1]]] = im[:reg.shape[0], :reg.shape[1]][m[:reg.shape[0], :reg.shape[1]]]
def cut(x0, y0, x1, y1, polys):
    m = np.zeros((y1-y0, x1-x0), np.uint8); cv2.fillPoly(m, [np.array(p)-[x0, y0] for p in polys], 1); return R[y0:y1, x0:x1].copy(), m.astype(bool)
# the rug runs on toward the door
rug = R[600:692, 1255:1405].copy()
# the card player's table (the reader's, with other papers on it), turned round and set by the door side
im, m = cut(0, 410, 372, 700, [[(8, 690), (8, 560), (30, 425), (110, 420), (125, 485), (365, 480), (365, 690)]])
v = im.copy(); hsv = cv2.cvtColor(v, cv2.COLOR_BGR2HSV); bl = (hsv[..., 0] > 95) & (hsv[..., 0] < 130) & (hsv[..., 1] > 22); hsv[..., 0][bl] = 172; hsv[..., 1][bl] = np.minimum(255, hsv[..., 1][bl].astype(int)+80); v = cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR)
def card(im, x, y, red, back=False, w=26, h=34, sk=5):
    p = np.array([(x+sk, y), (x+w+sk, y), (x+w, y+h), (x, y+h)]); cv2.fillPoly(im, [p], (38, 34, 128) if back else (176, 214, 232)); cv2.polylines(im, [p], True, (14, 12, 18), 3)
    if back: cv2.line(im, (x+10, y+6), (x+w-6, y+h-6), (90, 150, 200), 3)
    else: cv2.rectangle(im, (x+10, y+11), (x+w-7, y+h-11), (40, 30, 170) if red else (26, 22, 24), -1)
v[86:152, 128:186] = v[86:152, 190:215].repeat(3, 1)[:, :58]; v[92:152, 218:308] = v[92:152, 192:216].repeat(4, 1)[:, :90]
for q in ((136, 104, 1, 0), (170, 112, 0, 0), (212, 98, 1, 0), (246, 108, 0, 0), (290, 100, 0, 1), (296, 104, 0, 1)): card(v, *q)
v = v[:, ::-1]; m = m[:, ::-1]; paste(1430, 842, v, m)
# two more who only came to drink
im, m = cut(1590, 340, 1856, 640, [[(1592, 640), (1592, 440), (1650, 345), (1730, 350), (1740, 420), (1856, 420), (1856, 640)]]); paste(0, 830, im[:, ::-1], m[:, ::-1])
im, m = cut(200, 285, 446, 484, [[(205, 484), (205, 340), (300, 330), (320, 290), (446, 290), (446, 465), (310, 465), (300, 484)]]); paste(1640, 690, im, m)
# the way out
yy, xx = np.mgrid[0:H2, 0:1856]; dv = (np.abs(xx-928) < 120) & (yy > 1130); Q[dv] = Q[dv]//3
for i in range(4): Q[1150+i*16:1158+i*16, 830:1026] = np.array([34, 52, 86])*(1-i*.15)
g = np.clip((1210-yy)/110.0, 0, 1)*np.clip(np.minimum(xx, 1855-xx)/90.0+.25, 0, 1); Q = (Q*(0.45+0.55*g)[..., None]).astype(np.uint8)
S = .165; out = cv2.resize(Q, None, fx=S, fy=S, interpolation=cv2.INTER_AREA); bl = cv2.GaussianBlur(out, (0, 0), 1.0); out = cv2.addWeighted(out, 1.55, bl, -.55, 0); print('room', out.shape)
save('room.webp', out, 95); cv2.imwrite('/tmp/hx/room_big.png', cv2.resize(out, None, fx=4, fy=4, interpolation=0))
# ---------------------------------------------------------------- the card table: the same table with a cloth where the board lay
T = B[354:1006, 8:1167].copy()
for i in range(8):
    x = round(X(i))-8; rowfill(T, x+20, 548, x+46, 590, 5); y = round(Y(i))-354
    for yy_ in range(y+12, y+52): T[yy_, 172:196] = np.linspace(T[yy_, 167:172].mean(0), T[yy_, 197:201].mean(0), 24)
for y_ in (99, 185): rowfill(T, 1026, y_, 1062, y_+38)
x0, y0, x1, y1 = 207, 53, 724, 554; h, w = y1-y0, x1-x0; n = cv2.resize(rng.random((h//3+1, w//3+1)).astype(np.float32), (w, h), interpolation=0); n2 = cv2.GaussianBlur(rng.random((h, w)).astype(np.float32), (0, 0), 22); n2 = (n2-n2.min())/np.ptp(n2)
yy, xx = np.mgrid[0:h, 0:w]; ed = np.minimum(np.minimum(xx, w-1-xx), np.minimum(yy, h-1-yy)); k = (.72+.16*n+.34*n2)*np.clip(.55+ed/90.0, 0, 1)
cl = np.array([40, 52, 34.])[None, None]*k[..., None]; ring = (np.abs(ed-14) < 1.6) | (np.abs(ed-20) < .8); cl[ring] = np.array([52, 96, 134])*.8
T[y0:y1, x0:x1] = np.clip(cl, 0, 255); save('cloth.webp', T, 90)
# ---------------------------------------------------------------- cards, 52 x 74 fat pixels
from PIL import Image, ImageDraw
INK, RED, PAR, PA2 = (34, 26, 28), (150, 30, 32), (226, 206, 166), (204, 180, 138)
PIP = {'h': ".##.##.|#######|#######|.#####.|..###..|...#...", 'd': "...#...|..###..|.#####.|#######|.#####.|..###..|...#...", 's': "...#...|..###..|.#####.|#######|##.#.##|...#...|..###..", 'c': "..###..|..###..|##.#.##|#######|##.#.##|...#...|..###.."}
def pip(d, x, y, s, c, k=1):
    for j, r_ in enumerate(PIP[s].split('|')):
        for i, q in enumerate(r_):
            if q == '#': d.rectangle((x+i*k, y+j*k, x+i*k+k-1, y+j*k+k-1), fill=c)
def base():
    im = Image.new('RGBA', (52, 74), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rounded_rectangle((0, 0, 51, 73), 4, fill=(20, 14, 14)); d.rounded_rectangle((1, 1, 50, 72), 3, fill=PAR); a = np.array(im); r = np.random.default_rng(3).random((74, 52)); m = (a[..., 0] > 100); a[m & (r > .93)] = PA2+(255,); e = np.zeros((74, 52), bool); e[70:73] = 1; e[:, 48:51] = 1; a[m & e] = PA2+(255,); return Image.fromarray(a)
CL = {'h': ((156, 34, 36), (206, 160, 70)), 'd': ((176, 104, 40), (120, 34, 40)), 's': ((44, 58, 96), (170, 170, 180)), 'c': ((48, 84, 58), (200, 170, 90))}
SK, SK2, OL, GO, GO2 = (222, 172, 130), (186, 130, 96), (30, 20, 22), (232, 186, 82), (176, 124, 44)
def court(d, r, s):          # a half figure, 34 x 40, set at 9,17
    A_, B_ = CL[s]; A2 = tuple(int(q*.68) for q in A_); o = (9, 17); R_ = lambda a, b, c, e, f: d.rectangle((o[0]+a, o[1]+b, o[0]+c, o[1]+e), fill=f)
    hair = {'J': (112, 70, 38), 'Q': (170, 96, 44), 'K': (150, 146, 140)}[r]
    R_(3, 27, 30, 39, OL); R_(5, 24, 28, 39, OL); R_(4, 28, 29, 39, A_); R_(6, 25, 27, 30, A_); R_(4, 34, 29, 39, A2); R_(14, 25, 19, 39, B_); R_(14, 33, 19, 39, tuple(int(q*.75) for q in B_))
    for i in range(4): R_(15, 27+i*3, 18, 27+i*3, OL)
    if r == 'K': R_(3, 24, 30, 27, (232, 226, 214)); [R_(5+i*5, 25, 5+i*5, 26, OL) for i in range(5)]
    R_(9, 7, 24, 24, OL); R_(10, 8, 23, 23, SK); R_(20, 9, 23, 22, SK2); R_(12, 14, 14, 15, OL); R_(19, 14, 21, 15, OL); R_(12, 12, 14, 12, hair); R_(19, 12, 21, 12, hair); R_(16, 15, 17, 18, SK2); R_(14, 20, 19, 20, (150, 62, 56))
    if r == 'K': R_(10, 19, 23, 26, hair); R_(12, 24, 21, 29, hair); R_(14, 21, 19, 21, (120, 60, 56)); R_(8, 9, 10, 22, hair); R_(23, 9, 25, 22, hair); R_(8, 2, 25, 8, OL); R_(9, 4, 24, 8, GO); R_(9, 7, 24, 8, GO2); [R_(q, 0, q+2, 4, GO) for q in (9, 16, 22)]; R_(16, 5, 18, 6, RED)
    if r == 'Q': R_(7, 6, 10, 27, OL); R_(23, 6, 26, 27, OL); R_(7, 8, 9, 27, hair); R_(24, 8, 26, 27, hair); R_(9, 5, 24, 9, hair); R_(8, 3, 25, 6, OL); R_(9, 4, 24, 6, GO); [R_(q, 1, q, 4, GO) for q in (10, 14, 17, 20, 23)]; R_(16, 27, 17, 28, GO); R_(11, 26, 22, 26, GO)
    if r == 'J': R_(7, 4, 26, 9, OL); R_(8, 4, 25, 8, A2); R_(8, 7, 25, 8, B_); R_(8, 9, 10, 18, hair); R_(23, 9, 25, 18, hair); R_(24, 0, 26, 6, OL); R_(25, -3, 27, 5, (232, 226, 214)); R_(28, 20, 29, 39, OL); R_(30, 12, 30, 39, (150, 150, 160)); R_(28, 26, 32, 27, GO2)
W, H = 52, 74; S_ = Image.new('RGBA', (W*9, H*5), (0, 0, 0, 0))
font = {'6': "###|#..|###|#.#|###", '7': "###|..#|.#.|.#.|.#.", '8': "###|#.#|###|#.#|###", '9': "###|#.#|###|..#|###", '10': "#.###|#.#.#|#.#.#|#.#.#|#.###", 'J': "..#|..#|..#|#.#|###", 'Q': "###.|#.#.|#.#.|###.|..##", 'K': "#.#|#.#|##.|#.#|#.#", 'A': ".#.|#.#|###|#.#|#.#"}
LAY = {'6': [(0, 0), (2, 0), (0, 2), (2, 2), (0, 4), (2, 4)], '7': [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2), (0, 4), (2, 4)], '8': [(0, 0), (2, 0), (1, 1), (0, 2), (2, 2), (1, 3), (0, 4), (2, 4)], '9': [(0, 0), (2, 0), (0, 1.33), (2, 1.33), (1, 2), (0, 2.67), (2, 2.67), (0, 4), (2, 4)], '10': [(0, 0), (2, 0), (1, .7), (0, 1.33), (2, 1.33), (0, 2.67), (2, 2.67), (1, 3.3), (0, 4), (2, 4)]}
for si, s in enumerate('hdsc'):
    c = RED if s in 'hd' else INK
    for ri, r in enumerate(font):
        im = base(); d = ImageDraw.Draw(im)
        if r in LAY:
            for a, b in LAY[r]: pip(d, int(14+a*8.5), int(13+b*10.5), s, c)
        elif r == 'A': pip(d, 16, 27, s, c, 3); d.rectangle((12, 20, 40, 20), fill=GO2); d.rectangle((12, 54, 40, 54), fill=GO2)
        else: d.rectangle((8, 14, 43, 58), fill=OL); d.rectangle((9, 15, 42, 57), fill=(196, 172, 128)); court(d, r, s); pip(d, 33, 47, s, c) if False else None
        lab = Image.new('RGBA', (12, 20), (0, 0, 0, 0)); ld = ImageDraw.Draw(lab)
        for j, q in enumerate(font[r].split('|')):
            for i, z in enumerate(q):
                if z == '#': k = 1 if r == '10' else 2; ld.rectangle((i*k, j*2, i*k+k-1, j*2+1), fill=c)
        if r in 'JQKA': pip(ld, 0, 12, s, c)
        else: pip(ld, 0, 12, s, c)
        im.alpha_composite(lab, (3, 3)); im.alpha_composite(lab.rotate(180), (37, 51)); S_.paste(im, (ri*W, si*H))
bk = Image.new('RGBA', (52, 74), (0, 0, 0, 0)); d = ImageDraw.Draw(bk); d.rounded_rectangle((0, 0, 51, 73), 4, fill=(20, 14, 14)); d.rounded_rectangle((1, 1, 50, 72), 3, fill=(92, 26, 30)); d.rectangle((4, 4, 47, 69), outline=GO2); d.rectangle((6, 6, 45, 67), fill=(64, 18, 24))
for y in range(7, 67):
    for x in range(7, 45):
        if (x+y) % 8 == 0 or (x-y) % 8 == 0: bk.putpixel((x, y), (112, 40, 40, 255))
d.ellipse((14, 25, 37, 48), fill=(20, 14, 14)); d.ellipse((15, 26, 36, 47), fill=(140, 96, 40)); d.ellipse((17, 28, 34, 45), fill=(52, 14, 20)); pip(d, 22, 33, 's', GO); S_.paste(bk, (0, H*4))
for i, s in enumerate('hdsc'): d = ImageDraw.Draw(S_); pip(d, W+4+i*30, H*4+8, s, RED if s in 'hd' else (214, 200, 176), 3)
S_.save(O+'cards.png')
# ---------------------------------------------------------------- sets of men to be won: the two armies re-dyed
g = sheet[..., :3].astype(float).mean(2)/255
def dye(n, wl, wh, bl_, bh):
    o = sheet.copy(); 
    for r, lo, hi, a, b in ((0, 24/255, 215/255, wl, wh), (1, 8/255, 92/255, bl_, bh)):
        t = np.clip((g[r*72:r*72+72]-lo)/(hi-lo), 0, 1)[..., None]; c = np.array(a, float)*(1-t)+np.array(b, float)*t; k = t[..., 0] < .07; c[k] = (12, 10, 12); o[r*72:r*72+72, :, :3] = np.clip(c, 0, 255)[..., ::-1]
    save('pieces_%s.png' % n, o)
dye('blood', (92, 84, 84), (250, 242, 232), (60, 6, 10), (226, 44, 40)); dye('frost', (50, 86, 130), (226, 246, 255), (14, 24, 52), (84, 128, 190)); dye('gold', (110, 62, 14), (255, 224, 118), (26, 22, 40), (150, 140, 176)); dye('jade', (120, 100, 70), (246, 234, 200), (8, 44, 34), (74, 178, 124))
# ---------------------------------------------------------------- three more faces: the same sitter, other hair, other coat, other way round
M = A[26:150, 990:1115].copy(); hsv = cv2.cvtColor(M, cv2.COLOR_BGR2HSV).astype(int); H_, S__, V_ = hsv[..., 0], hsv[..., 1], hsv[..., 2]
yy, xx = np.mgrid[0:124, 0:125]; ins = (yy > 5) & (xx > 5) & (yy < 118) & (xx < 119); bg = (S__ < 150) & (V_ > 62) & (V_ < 108) & ((xx < 28) | (xx > 98) | (yy < 12)); hair = ins & ~bg & (V_ < 118) & (yy < 98) & (S__ > 60); coat = ins & ~bg & (yy > 82) & ~hair | (ins & (yy > 98))
def face(n, hh, hs, hv, ch, cs, cv, flip=True):
    o = hsv.copy(); o[..., 0][hair] = hh; o[..., 1][hair] = np.clip(S__[hair]*hs, 0, 255); o[..., 2][hair] = np.clip(V_[hair]*hv, 0, 255); o[..., 0][coat] = ch; o[..., 1][coat] = np.clip(S__[coat]*cs+40, 0, 255); o[..., 2][coat] = np.clip(V_[coat]*cv, 0, 255)
    p = cv2.cvtColor(o.astype(np.uint8), cv2.COLOR_HSV2BGR); save(n, p[:, ::-1] if flip else p, 92)
face('sharp.webp', 7, 1.35, 1.35, 176, 1.3, 1.15); face('keeper.webp', 14, .22, 1.75, 12, .9, 1.25); face('guest.webp', 18, 1.1, 1.8, 108, 1.2, 1.2, False)
import wave
def wav(n, v, r=22050): f = wave.open('assets/audio/sfx/'+n+'.wav', 'wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(r); f.writeframes((np.clip(v, -1, 1)*30000).astype('<i2').tobytes()); f.close()
r = 22050
def knock(f0, l, br, seed): q = np.random.default_rng(seed); t = np.arange(int(r*l))/r; nz = np.cumsum(q.normal(0, 1, len(t))); nz = nz-nd.uniform_filter1d(nz, 60); nz /= np.abs(nz).max(); return .55*np.sin(2*np.pi*f0*t)*np.exp(-t*48)+.35*np.sin(2*np.pi*f0*2.71*t)*np.exp(-t*80)+.18*np.sin(2*np.pi*f0*5.3*t)*np.exp(-t*140)+br*nz*np.exp(-t*170)
for i in range(3): wav('chess_put_%d' % (i+1), knock(230+i*24, .16, .5, i))
for i in range(2): a = knock(170+i*20, .30, .6, 9+i); b = knock(330, .22, .5, 20+i); a[int(.075*r):int(.075*r)+len(b)] += b[:len(a)-int(.075*r)]*.7; wav('chess_take_%d' % (i+1), a*.8)
def flick(l, seed, lo): q = np.random.default_rng(seed); t = np.arange(int(r*l))/r; nz = q.normal(0, 1, len(t)); nz = nz-nd.uniform_filter1d(nz, lo); return nz*.22*np.sin(np.pi*np.clip(t/l, 0, 1))**1.5*(1+.6*np.sin(2*np.pi*70*t))
for i in range(3): c_ = flick(.11, 40+i, 5+i*2); k_ = knock(300, .07, .3, 50+i)*.35; n_ = len(k_)//2; c_[-n_:] += k_[:n_]; wav('card_%d' % (i+1), c_)
v = np.zeros(int(r*.9))
for i in range(15): c_ = flick(.05, 70+i, 6)*.8; p = int(r*(.03+i*.052)); v[p:p+len(c_)] += c_[:len(v)-p]
wav('card_shuffle', v)
