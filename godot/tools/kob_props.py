"""Kingdom of Blood biome props (art-direction document): hand-coded pixel sprites.

  python3 tools/kob_props.py            -> assets/env/kob/<name>.png (+ <name>_glow.png emissive layer)
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(__file__))
from kob_px import Spr, C, K, MIX

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'env', 'kob')
os.makedirs(OUT, exist_ok=True)
P = {}


def prop(fn):
    P[fn.__name__] = fn
    return fn


# palette (from the document)
WOOD = C('5A3A28'); CANDLE = C('E8B04A'); COLD = C('2B3A55'); RED = C('B3121F')
EMER = C('0F3B2E'); MOSS = C('4F7A3A'); SUNL = C('C9E8A0'); ROOT = C('C1121F')
SAND = C('E0A458'); ORNG = C('C2662D'); SKY = C('F4E3C1'); RSAND = C('8E0F1A')
SNOW = C('DDEBF5'); ICE = C('7FA7C9'); NIGHT = C('1C2B45'); CRYS = C('D7263D')
STONE = C('6a6e7a'); IRON = C('3a3c44')


def lantern(s, x, y, big=False):
    """A crimson paper lantern centred at x, top at y (glowing)."""
    w = 3 if not big else 4
    hh = 6 if not big else 8
    s.rect(x - 1, y, x + 1, y, K(IRON, 0.8))
    s.ell(x - w, y + 1, x + w, y + 1 + hh, C('7a0c14'))
    s.ell(x - w + 1, y + 1, x + w - 1, y + hh, RED, glow=True)
    s.rect(x - w + 2, y + 2, x - w + 2, y + hh - 1, C('ff6a48'), glow=True)
    s.px(x, y + 1 + hh // 2, C('ffd27a'), glow=True)
    for yy in range(y + 3, y + hh, 2):
        s.d.line([(x - w + 1, yy), (x + w - 1, yy)], fill=C('8a1018'))
    s.rect(x - 2, y + 1, x + 2, y + 1, C('2a1a14'))
    s.rect(x - 2, y + hh + 1, x + 2, y + hh + 1, C('2a1a14'))
    s.px(x, y + hh + 2, C('c09040'))


# ============================================================ CRIMSON HOLLOW (town)
@prop
def belltower(s=None):
    s = Spr(52, 122, 11)
    # spire
    roof = lambda x, y: abs(x - 25.5) <= (y - 2) * 0.82 and 3 <= y <= 30
    s.shingles(roof, 0, 3, 51, 30, C('7a1c1e'), rowh=3, light_x=25)
    s.rect(25, 0, 26, 4, IRON); s.rect(23, 1, 28, 1, IRON)
    s.rect(2, 30, 49, 32, K(STONE, 0.9)); s.rect(2, 30, 30, 30, K(STONE, 1.2))
    # belfry: stone frame with a pointed arch opening and the bell
    s.bricks(5, 33, 46, 56, STONE, 7, 3, shade_from=31)
    s.poly([(14, 56), (14, 42), (25, 35), (37, 42), (37, 56)], C('120f16'))
    s.rect(24, 37, 27, 39, K(WOOD, 0.8))
    s.ell(19, 40, 32, 53, C('8a6428')); s.ell(20, 40, 29, 51, C('b08a3a')); s.rect(21, 42, 22, 49, C('d8b860'))
    s.rect(18, 51, 33, 53, C('6a4a1e')); s.px(25, 54, C('3a2a10')); s.px(25, 55, C('3a2a10'))
    s.rect(13, 56, 38, 57, K(STONE, 1.15))
    # shaft
    s.bricks(7, 58, 44, 119, STONE, 7, 3, shade_from=31)
    s.rect(5, 58, 7, 119, K(STONE, 1.08)); s.rect(44, 58, 46, 119, K(STONE, 0.6))
    s.rect(5, 88, 46, 89, K(STONE, 1.1)); s.rect(5, 90, 46, 90, K(STONE, 0.6))
    # lancet window with candlelight
    s.poly([(22, 80), (22, 70), (25, 66), (28, 70), (28, 80)], C('1a1418'))
    s.poly([(23, 79), (23, 71), (25, 68), (27, 71), (27, 79)], CANDLE, glow=True)
    s.rect(25, 68, 25, 79, C('3a2a20')); s.rect(23, 74, 27, 74, C('3a2a20'))
    # door
    s.poly([(18, 120), (18, 106), (25, 99), (33, 106), (33, 120)], C('15121a'))
    s.planks(20, 106, 31, 120, C('4a2e1e'), 3)
    s.poly([(20, 106), (25, 101), (31, 106)], C('3a2418'))
    s.px(29, 113, C('c0a050'))
    s.rect(4, 119, 47, 121, K(STONE, 0.7))
    # moss creeping up the base
    for i in range(30):
        x = s.r.randint(6, 45); y = s.r.randint(108, 120)
        s.px(x, y, s.r.choice([C('3e5a30'), C('4f7a3a'), C('2e4426')]))
    return s


@prop
def lanternline(s=None):
    s = Spr(72, 48, 12)
    for x in (4, 66):
        s.rect(x, 5, x + 2, 47, WOOD); s.rect(x, 5, x, 47, K(WOOD, 1.3)); s.rect(x + 2, 5, x + 2, 47, K(WOOD, 0.6))
        s.rect(x - 1, 4, x + 3, 5, K(WOOD, 0.8))
    pts = [(6 + i, 7 + int(9 * math.sin(math.pi * i / 61.0))) for i in range(62)]
    s.line(pts, C('2a1e18'))
    for k, fx in enumerate((0.18, 0.4, 0.62, 0.84)):
        i = int(fx * 61)
        x, y = pts[i]
        s.rect(x, y, x, y + 2, C('2a1e18'))
        lantern(s, x, y + 3, big=(k % 2 == 0))
    return s


@prop
def redlantern(s=None):
    s = Spr(18, 46, 13)
    s.rect(3, 4, 5, 45, WOOD); s.rect(3, 4, 3, 45, K(WOOD, 1.3)); s.rect(5, 4, 5, 45, K(WOOD, 0.6))
    s.rect(3, 4, 14, 5, K(WOOD, 0.9)); s.rect(12, 6, 12, 8, C('2a1e18'))
    lantern(s, 12, 9, big=True)
    s.rect(1, 43, 7, 45, K(WOOD, 0.7))
    return s


@prop
def bannerpole(s=None):
    s = Spr(20, 64, 14)
    s.rect(2, 3, 3, 63, IRON); s.rect(2, 3, 2, 63, K(IRON, 1.5))
    s.ell(1, 0, 4, 3, C('a08040'))
    s.rect(2, 6, 17, 6, K(IRON, 1.2))
    for y in range(7, 50):
        tail = y > 42
        for x in range(4, 18):
            if tail and abs(x - 10.5) < (y - 42) * 1.0:
                continue
            fold = (x - 4) % 5
            k = 1.12 if fold == 0 else (0.95 if fold < 3 else 0.72)
            s.px(x, y, K(C('9a1018'), k))
    # black crest: a crowned sword
    s.rect(10, 16, 11, 36, C('140c10')); s.rect(7, 20, 14, 21, C('140c10'))
    s.poly([(8, 14), (9, 11), (10.5, 13), (12, 11), (13, 14)], C('140c10'))
    s.rect(4, 7, 17, 8, C('c09040'))
    s.rect(0, 61, 5, 63, K(STONE, 0.7))
    return s


@prop
def forge(s=None):
    s = Spr(48, 40, 15)
    s.rect(14, 0, 21, 12, K(C('5a4a44'), 0.9)); s.bricks(14, 0, 21, 12, C('6a4a40'), 4, 2)
    s.rect(13, 0, 22, 1, C('2a2222'))
    s.bricks(1, 10, 30, 38, C('7a4a38'), 6, 3, shade_from=22)
    s.rect(0, 9, 31, 11, C('4a3a34'))
    s.poly([(7, 36), (7, 26), (15, 19), (24, 26), (24, 36)], C('1a0e0a'))
    s.poly([(9, 36), (9, 28), (15, 23), (22, 28), (22, 36)], C('c2461a'), glow=True)
    s.poly([(10, 36), (10, 31), (15, 26), (21, 31), (21, 36)], C('ff8a2a'), glow=True)
    for i in range(10):
        s.px(s.r.randint(11, 20), s.r.randint(31, 35), C('ffd27a'), glow=True)
    s.rect(8, 36, 23, 38, C('2a1a14'))
    # anvil on a stump
    s.rect(35, 31, 43, 38, K(WOOD, 0.9)); s.planks(35, 31, 43, 38, K(WOOD, 0.9), 3)
    s.poly([(32, 25), (46, 25), (44, 27), (41, 27), (41, 30), (37, 30), (37, 27), (34, 27)], C('2e3036'))
    s.rect(32, 25, 46, 25, C('6a6e78')); s.rect(33, 26, 36, 26, C('4a4e58'))
    s.line([(44, 22), (47, 18)], C('4a2e1e'), 1); s.rect(42, 21, 45, 23, C('3a3c44'))
    return s


@prop
def herbrack(s=None):
    s = Spr(38, 36, 16)
    for x0 in (2, 33):
        s.line([(x0, 35), (x0 + (2 if x0 < 10 else -2), 4)], WOOD, 2)
    s.rect(2, 4, 35, 5, K(WOOD, 1.1)); s.rect(2, 6, 35, 6, K(WOOD, 0.6))
    cols = [C('5a6a34'), C('6e5a7a'), C('8a3a28'), C('7a7040'), C('4a5a2a'), C('7a2420')]
    for i, x in enumerate(range(6, 33, 4)):
        c = cols[i % len(cols)]
        L = s.r.randint(9, 15)
        s.rect(x, 7, x + 1, 8, C('c0a070'))
        for y in range(9, 9 + L):
            ww = 1 + (y - 9) // 4
            for xx in range(x - ww // 2, x + 2 + ww // 2):
                k = 1.15 if xx <= x else 0.8
                if s.r.random() < 0.85:
                    s.px(xx, y, K(c, k * s.r.uniform(0.85, 1.1)))
    s.rect(0, 34, 37, 35, K(WOOD, 0.6))
    return s


# ============================================================ BLOODROOT WILDS (forest)
@prop
def bloodroots(s=None):
    s = Spr(110, 40, 21)
    s.no_outline = True
    segs = []

    def grow(x, y, a, L, w):
        for i in range(L):
            nx = x + math.cos(a) * 1.5
            ny = y + math.sin(a) * 0.55
            segs.append((x, y, nx, ny, w))
            x, y = nx, ny
            a += s.r.uniform(-0.3, 0.3)
            if s.r.random() < 0.07:
                grow(x, y, a + s.r.choice([-0.9, 0.9]), int(L * 0.45), max(0, w - 1))
            if not (2 < x < 107 and 2 < y < 37):
                return
    for k in range(6):
        grow(55, 20, k * math.tau / 6 + s.r.uniform(-0.35, 0.35), s.r.randint(22, 34), 2)
    for x0, y0, x1, y1, w in segs:
        s.line([(x0, y0 + 1), (x1, y1 + 1)], C('140806', 150), 1)
    for x0, y0, x1, y1, w in segs:
        s.line([(x0, y0), (x1, y1)], C('3a1612') if w < 2 else C('4a1a14'), 1 + (w >= 2))
    for x0, y0, x1, y1, w in segs:
        if w >= 1:
            s.line([(x0, y0), (x1, y1)], C('9a0e1a') if w == 1 else ROOT, 1, glow=True)
    s.ell(51, 17, 59, 23, C('2a0e0c')); s.ell(53, 18, 57, 21, C('e0303a'), glow=True)
    return s


@prop
def shrine(s=None):
    s = Spr(42, 48, 22)
    st = C('6e6a62')
    s.rect(2, 41, 39, 47, K(st, 0.8)); s.rect(2, 41, 39, 41, K(st, 1.1))
    s.rect(6, 36, 35, 40, K(st, 0.95)); s.rect(6, 36, 35, 36, K(st, 1.15))
    s.rect(8, 16, 12, 35, st); s.rect(8, 16, 8, 35, K(st, 1.2))
    s.rect(29, 16, 33, 35, K(st, 0.7))
    s.rect(12, 18, 29, 35, C('16121a'))
    s.ell(16, 22, 25, 31, C('5a0c12')); s.ell(17, 23, 24, 30, ROOT, glow=True); s.ell(18, 24, 21, 27, C('ff7a7a'), glow=True)
    s.poly([(3, 16), (21, 5), (38, 16)], K(st, 0.9))
    s.poly([(3, 16), (21, 5), (21, 16)], K(st, 1.15))
    s.rect(2, 16, 39, 17, K(st, 0.65))
    # moss on top, vines hanging
    for x in range(4, 38):
        y = 5 + abs(x - 21) * 11 // 18
        for k in range(s.r.randint(1, 3)):
            s.px(x, y + k, s.r.choice([MOSS, K(MOSS, 1.2), K(MOSS, 0.8)]))
    for vx in (5, 10, 31, 36, 14):
        L = s.r.randint(6, 20)
        for y in range(16, 16 + L):
            s.px(vx + (1 if (y // 3) % 2 else 0), y, s.r.choice([MOSS, K(MOSS, 0.7)]))
            if s.r.random() < 0.2:
                s.px(vx + 2, y, C('6a9a48'))
    for i in range(25):
        s.px(s.r.randint(3, 38), s.r.randint(38, 46), s.r.choice([MOSS, K(MOSS, 0.7)]))
    return s


@prop
def glowmush(s=None):
    s = Spr(22, 16, 23)
    for (x, y, r) in [(6, 7, 4), (14, 5, 5), (18, 10, 3), (10, 11, 3)]:
        s.rect(x - 1, y, x, 15, C('c8c0b0')); s.rect(x, y, x, 15, C('8a8478'))
        s.ell(x - r, y - r // 2 - 1, x + r, y + r // 2, C('1e6a68'))
        s.ell(x - r + 1, y - r // 2 - 1, x + r - 1, y + r // 2 - 1, C('5fe3d0'), glow=True)
        s.px(x - r // 2, y - r // 2, C('d8fff4'), glow=True)
    return s


@prop
def bloodtree(s=None):
    s = Spr(110, 124, 24)
    bark = C('4a1a1a')
    s.foliage(55, 34, 48, 30, C('6a121a'), n=170, dark=C('2a060c'), lit=C('b3242c'))
    # trunk: two gnarled halves split around the heart
    s.poly([(36, 123), (40, 96), (42, 70), (38, 50), (48, 56), (50, 80), (48, 100), (52, 123)], bark)
    s.poly([(58, 123), (62, 100), (60, 80), (62, 56), (72, 50), (68, 70), (70, 96), (76, 123)], K(bark, 0.7))
    s.poly([(36, 123), (40, 96), (42, 70), (38, 50), (41, 52), (44, 72), (42, 98), (39, 123)], K(bark, 1.35))
    for y in range(52, 123, 4):
        s.px(44 + s.r.randint(-2, 2), y, K(bark, 0.6)); s.px(66 + s.r.randint(-2, 2), y + 2, K(bark, 0.5))
    # the hollow and the beating heart
    s.poly([(48, 112), (49, 86), (50, 64), (55, 58), (60, 64), (61, 86), (62, 112)], C('140608'))
    hx, hy = 55, 84
    s.ell(hx - 7, hy - 7, hx, hy, C('8a0e18'), glow=True); s.ell(hx, hy - 7, hx + 7, hy, C('8a0e18'), glow=True)
    s.poly([(hx - 7, hy - 3), (hx + 7, hy - 3), (hx, hy + 9)], C('8a0e18'), glow=True)
    s.ell(hx - 6, hy - 6, hx - 1, hy - 1, CRYS, glow=True); s.ell(hx + 1, hy - 6, hx + 6, hy - 1, CRYS, glow=True)
    s.poly([(hx - 5, hy - 2), (hx + 5, hy - 2), (hx, hy + 6)], CRYS, glow=True)
    s.px(hx - 4, hy - 5, C('ff9aa0'), glow=True); s.px(hx - 3, hy - 5, C('ff9aa0'), glow=True)
    for a, b in [((hx, hy - 7), (hx - 2, 66)), ((hx, hy + 8), (hx + 1, 110)), ((hx - 6, hy - 4), (50, 70)), ((hx + 6, hy - 4), (60, 72))]:
        s.line([a, b], C('b0101c'), 1, glow=True)
    # roots spreading, glowing veins
    for (x1, y1) in [(10, 121), (22, 117), (92, 120), (104, 122), (30, 123), (84, 123)]:
        x0 = 44 if x1 < 55 else 66
        s.line([(x0, 115), ((x0 + x1) / 2, 117), (x1, y1)], K(bark, 0.8), 3)
        s.line([(x0, 115), ((x0 + x1) / 2, 116), (x1, y1 - 1)], ROOT, 1, glow=True)
    return s


@prop
def mosspillar(s=None):
    s = Spr(22, 46, 25)
    st = C('7a766c')
    s.rect(2, 40, 19, 45, K(st, 0.8)); s.rect(2, 40, 19, 40, K(st, 1.1))
    s.poly([(4, 40), (4, 12), (7, 8), (9, 11), (12, 6), (15, 10), (17, 9), (17, 40)], st)
    for x in range(5, 17, 3):
        s.line([(x, 12), (x, 39)], K(st, 0.8 if x > 10 else 1.15))
    s.rect(14, 10, 17, 40, K(st, 0.7))
    for i in range(40):
        x = s.r.randint(4, 17); y = s.r.randint(8, 44)
        if y > 30 or s.r.random() < 0.4:
            s.px(x, y, s.r.choice([MOSS, K(MOSS, 1.2), K(MOSS, 0.8)]))
    s.line([(6, 9), (5, 20), (8, 28), (6, 36)], K(MOSS, 0.9))
    return s


@prop
def treehouse(s=None):
    s = Spr(92, 130, 26)
    bark = C('3e2c20')
    s.foliage(46, 26, 42, 24, C('1e4a34'), n=150, dark=C('0a2218'), lit=C('3f7a4a'))
    s.poly([(36, 129), (39, 90), (40, 40), (52, 40), (53, 90), (58, 129)], bark)
    s.poly([(36, 129), (39, 90), (40, 40), (43, 40), (42, 90), (40, 129)], K(bark, 1.35))
    s.poly([(50, 40), (52, 40), (53, 90), (58, 129), (54, 129), (51, 90)], K(bark, 0.65))
    for (x1, y1) in [(22, 128), (30, 125), (66, 127), (74, 129)]:
        s.line([(46, 122), (x1, y1)], K(bark, 0.85), 3)
    # platform with railing
    s.poly([(14, 64), (78, 64), (82, 69), (10, 69)], C('6a4830'))
    s.planks(10, 66, 82, 70, C('5a3c28'), 3)
    s.rect(10, 70, 82, 71, C('2a1a12'))
    for x in range(12, 82, 7):
        s.rect(x, 58, x, 64, K(WOOD, 0.9))
    s.rect(12, 58, 80, 58, K(WOOD, 1.1))
    for (x0, x1) in [(20, 34), (58, 74)]:
        s.line([(x0, 71), (x0 + 3, 80)], K(WOOD, 0.8), 1); s.line([(x1, 71), (x1 - 3, 80)], K(WOOD, 0.8), 1)
    # hut
    s.planks(26, 44, 64, 63, C('6a4a32'), 3, shade_from=52)
    s.poly([(22, 45), (45, 32), (68, 45)], C('3a2a24'))
    s.shingles(lambda x, y: y >= 33 + abs(x - 45) * 12 // 23 and y <= 46, 22, 32, 68, 46, C('5a2a22'), 2, light_x=45)
    s.rect(34, 50, 41, 57, C('1e140e')); s.rect(35, 51, 40, 56, CANDLE, glow=True); s.rect(37, 51, 38, 56, C('3a2a20')); s.rect(35, 53, 40, 53, C('3a2a20'))
    s.rect(50, 49, 57, 63, C('1e140e')); s.rect(51, 50, 56, 63, K(WOOD, 0.75))
    for lx in (14, 30, 62, 79):
        s.rect(lx, 71, lx, 73, C('2a1e18'))
        lantern(s, lx, 74)
    # rope ladder
    for y in range(71, 126, 1):
        s.px(66, y, C('8a7050')); s.px(71, y, C('7a6040'))
        if y % 4 == 0:
            s.rect(66, y, 71, y, C('9a7a50'))
    return s


@prop
def deadblack(s=None):
    s = Spr(48, 70, 27)
    b = C('1a1618')

    def br(x, y, a, L, w):
        for i in range(L):
            nx, ny = x + math.cos(a) * 1.4, y + math.sin(a) * 1.4
            s.line([(x, y), (nx, ny)], b, w)
            x, y = nx, ny
            a += s.r.uniform(-0.25, 0.25)
        if w > 1:
            br(x, y, a - 0.6, int(L * 0.7), w - 1)
            br(x, y, a + 0.5, int(L * 0.6), w - 1)
        else:
            for k in range(s.r.randint(3, 9)):
                s.px(x, y + k, s.r.choice([C('5a6a50'), C('46523e'), C('6e7a5e')]))
    s.poly([(18, 69), (21, 40), (24, 40), (30, 69)], b)
    s.line([(21, 69), (22, 44)], C('3a3236'))
    br(22, 42, -1.57, 10, 3)
    br(22, 50, -2.4, 8, 2)
    br(24, 47, -0.6, 9, 2)
    return s


@prop
def redleaves(s=None):
    s = Spr(36, 14, 28)
    for i in range(70):
        x = 18 + s.r.gauss(0, 7); y = 7 + s.r.gauss(0, 2.4)
        c = s.r.choice([C('8a1018'), C('b3121f'), C('6a0c12'), C('c83a2a'), C('5a2a1a')])
        s.px(x, y, c)
        if s.r.random() < 0.4:
            s.px(x + 1, y, K(c, 0.8))
    return s


# ============================================================ SCARLET DUNES (desert)
@prop
def kinghead(s=None):
    s = Spr(100, 82, 31)
    stn, sh, lt = C('b88a58'), C('7a5434'), C('d8b07a')
    # crown (cracked, tilted)
    s.poly([(28, 22), (30, 6), (37, 15), (44, 2), (51, 14), (58, 3), (64, 15), (70, 6), (72, 22)], C('8a6a2a'))
    s.poly([(28, 22), (30, 6), (37, 15), (44, 2), (46, 22)], C('b08a3a'))
    s.rect(28, 18, 72, 22, C('6a4a1e')); s.rect(28, 18, 50, 18, C('c8a050'))
    for cx in (37, 50, 63):
        s.ell(cx - 2, 18, cx + 2, 21, C('7a1018')); s.px(cx - 1, 19, C('c03040'))
    s.line([(58, 4), (55, 12), (57, 20)], C('3a2a10'))
    # face
    s.poly([(26, 23), (74, 23), (78, 40), (76, 60), (68, 72), (32, 72), (24, 60), (22, 40)], stn)
    s.poly([(26, 23), (50, 23), (50, 72), (32, 72), (24, 60), (22, 40)], lt)
    s.poly([(58, 23), (74, 23), (78, 40), (76, 60), (68, 72), (60, 72)], sh)
    # brows, closed eyes, nose, mouth, beard lines
    s.rect(31, 34, 45, 35, sh); s.rect(55, 34, 69, 35, K(sh, 0.7))
    s.line([(33, 40), (36, 42), (43, 42), (45, 40)], K(sh, 0.8)); s.line([(55, 40), (57, 42), (64, 42), (67, 40)], K(sh, 0.6))
    s.poly([(48, 36), (52, 36), (55, 54), (45, 54)], stn); s.poly([(50, 36), (52, 36), (55, 54), (50, 54)], sh)
    s.rect(44, 54, 56, 55, K(sh, 0.8))
    s.rect(41, 60, 59, 61, K(sh, 0.6)); s.line([(41, 61), (44, 63)], K(sh, 0.6)); s.line([(59, 61), (56, 63)], K(sh, 0.6))
    for x in range(30, 72, 4):
        s.line([(x, 64), (x + 1, 72)], K(sh, 0.85) if x < 50 else K(sh, 0.6))
    s.line([(64, 24), (60, 36), (66, 48), (63, 58)], C('4a3220'))
    s.line([(34, 50), (30, 58)], C('5a3c24'))
    # sand burying the lower face and spilling around
    for x in range(0, 100):
        top = 66 + int(5 * math.sin(x * 0.07 + 1)) + (0 if 18 < x < 82 else 6 + abs(x - 50) // 10)
        for y in range(max(top, 0), 82):
            k = 1.08 if y == top else (1.0 if (y - top) < 3 else 0.9)
            if x > 70:
                k *= 0.85
            s.px(x, y, K(SAND, k))
        if x % 7 == 0:
            s.px(x, top + 3, K(SAND, 0.8))
    return s


def runes(s, x, y0, y1, step=5):
    for y in range(y0, y1, step):
        g = s.r.randint(0, 3)
        c = ROOT
        if g == 0:
            s.rect(x, y, x, y + 3, c, glow=True); s.rect(x - 1, y + 1, x + 1, y + 1, c, glow=True)
        elif g == 1:
            s.line([(x - 1, y), (x + 1, y + 3)], c, glow=True); s.px(x + 1, y, c, glow=True)
        elif g == 2:
            s.rect(x - 1, y, x + 1, y, c, glow=True); s.rect(x, y, x, y + 3, c, glow=True); s.px(x - 1, y + 3, c, glow=True)
        else:
            s.px(x - 1, y, c, glow=True); s.px(x + 1, y + 1, c, glow=True); s.px(x, y + 2, c, glow=True); s.px(x - 1, y + 3, c, glow=True)


@prop
def obelisk(s=None):
    s = Spr(22, 72, 32)
    st = C('3e302c')
    s.poly([(5, 66), (7, 10), (11, 3), (15, 10), (17, 66)], st)
    s.poly([(5, 66), (7, 10), (11, 3), (11, 66)], K(st, 1.4))
    s.poly([(11, 3), (15, 10), (14, 10)], K(st, 0.7))
    s.line([(11, 4), (11, 10)], K(st, 1.7))
    runes(s, 9, 14, 60)
    s.rect(2, 64, 20, 71, K(SAND, 0.9)); s.rect(2, 64, 20, 64, K(SAND, 1.05))
    for x in range(1, 21):
        s.px(x, 63 - (1 if 5 < x < 16 else 0), K(SAND, 1.05))
    return s


@prop
def obelisk_broken(s=None):
    s = Spr(30, 42, 33)
    st = C('3e302c')
    s.poly([(4, 36), (5, 12), (8, 8), (10, 11), (13, 6), (15, 10), (16, 36)], st)
    s.poly([(4, 36), (5, 12), (8, 8), (10, 11), (10, 36)], K(st, 1.4))
    runes(s, 8, 14, 32, 6)
    s.poly([(17, 37), (20, 30), (27, 31), (28, 37)], K(st, 0.9)); s.poly([(17, 37), (20, 30), (22, 30), (21, 37)], K(st, 1.3))
    s.px(24, 33, ROOT, glow=True); s.px(24, 34, ROOT, glow=True)
    s.rect(0, 36, 29, 41, K(SAND, 0.9)); s.rect(0, 36, 29, 36, K(SAND, 1.05))
    return s


@prop
def caravantent(s=None):
    s = Spr(52, 38, 34)
    a, b = C('7a141c'), C('c8a070')
    for y in range(6, 34):
        half = 4 + (y - 6) * 21 // 28
        for x in range(26 - half, 26 + half + 1):
            stripe = ((x - 26) * 28 // max(1, (y - 2))) // 3
            c = a if stripe % 2 == 0 else b
            k = 1.12 if x < 26 else 0.78
            s.px(x, y, K(c, k))
    s.poly([(22, 33), (26, 18), (30, 33)], C('1a0e0a'))
    s.line([(26, 18), (24, 33)], C('3a1c14'))
    s.rect(25, 1, 26, 8, WOOD); s.px(25, 0, C('c8a070'))
    s.line([(6, 33), (1, 37)], C('8a7a60')); s.line([(46, 33), (51, 37)], C('8a7a60'))
    s.line([(22, 8), (6, 33)], K(a, 0.7)); s.line([(30, 8), (46, 33)], K(b, 0.6))
    s.rect(4, 33, 48, 34, K(SAND, 0.75))
    return s


@prop
def camel(s=None):
    s = Spr(40, 34, 35)
    fur, sh = C('b8884e'), C('7a5432')
    for (x, dx) in [(10, 0), (13, 1), (25, 0), (28, 1)]:
        c = sh if dx else K(fur, 0.95)
        s.rect(x, 20, x + 1, 31, c); s.rect(x - 1, 31, x + 1, 32, K(c, 0.7))
    s.ell(7, 11, 31, 23, fur)
    s.ell(12, 5, 24, 16, fur)
    s.ell(8, 14, 31, 23, K(fur, 0.82))
    s.ell(12, 5, 21, 12, K(fur, 1.15))
    # red blanket and saddle bags
    s.poly([(12, 9), (24, 9), (26, 19), (10, 19)], C('8a141c'))
    s.rect(10, 18, 26, 19, C('c8a050'))
    s.rect(12, 9, 24, 10, C('a81c24'))
    s.rect(9, 15, 13, 21, C('6a4a2a')); s.rect(23, 15, 27, 21, K(C('6a4a2a'), 0.75))
    # neck and head
    s.poly([(29, 15), (33, 7), (35, 4), (37, 6), (34, 12), (32, 18)], fur)
    s.poly([(33, 7), (35, 4), (36, 4), (34, 9)], K(fur, 1.15))
    s.ell(33, 2, 39, 7, fur); s.rect(37, 5, 39, 7, K(fur, 0.85))
    s.px(35, 3, C('1a1210')); s.px(34, 1, sh); s.px(39, 6, C('3a2418'))
    s.ell(5, 12, 8, 18, sh)
    return s


@prop
def oasis(s=None):
    s = Spr(96, 46, 36)
    s.ell(2, 4, 93, 43, K(SAND, 0.78))
    s.ell(6, 6, 89, 40, C('6e7a56'))
    s.ell(9, 8, 86, 38, C('1e7a7e'))
    s.ell(14, 10, 82, 36, C('2aa0a0'))
    s.ell(22, 13, 70, 31, C('3ab8b4'))
    for i in range(12):
        x = s.r.randint(24, 70); y = s.r.randint(15, 30)
        s.rect(x, y, x + s.r.randint(2, 5), y, C('8ae0d8'))
    for i in range(40):
        a = s.r.uniform(0, math.tau)
        x = 48 + math.cos(a) * 42; y = 24 + math.sin(a) * 17
        for k in range(s.r.randint(2, 5)):
            s.px(x + (k % 2), y - k, s.r.choice([C('5a7a3a'), C('7a9a48'), C('4a6a30')]))
    s.flat(14, 10, 82, 36)
    return s


@prop
def ribcage(s=None):
    s = Spr(50, 28, 37)
    bone, sh = C('e8dcc4'), C('a89a80')
    s.line([(6, 22), (40, 20)], sh, 2); s.line([(6, 21), (40, 19)], bone, 1)
    for i, x in enumerate(range(10, 38, 5)):
        hgt = 15 - abs(i - 2) * 2
        s.line([(x, 21), (x - 3, 21 - hgt), (x + 2, 21 - hgt - 2)], sh, 2)
        s.line([(x, 20), (x - 3, 20 - hgt), (x + 1, 20 - hgt - 2)], bone, 1)
    s.ell(38, 14, 48, 23, bone); s.ell(42, 16, 48, 23, sh); s.ell(40, 17, 43, 20, C('2a1e18'))
    s.poly([(46, 21), (49, 25), (44, 24)], bone)
    s.line([(40, 15), (34, 8), (31, 9)], bone, 1)
    for x in range(0, 50):
        y = 24 + int(1.5 * math.sin(x * 0.4))
        for yy in range(y, 28):
            s.px(x, yy, K(SAND, 1.0 if yy == y else 0.88))
    return s


@prop
def domehouse(s=None):
    s = Spr(58, 62, 38)
    wl, ws = C('e6dac0'), C('a8987c')
    s.ell(12, 6, 46, 36, wl)
    s.ell(30, 8, 46, 36, ws)
    s.ell(14, 8, 30, 28, C('f4ecd8'))
    s.rect(28, 2, 29, 7, C('c8a050')); s.ell(27, 0, 30, 3, C('d8b860'))
    s.rect(6, 26, 52, 60, wl); s.rect(33, 26, 52, 60, ws)
    s.rect(6, 26, 52, 27, C('c8b898')); s.rect(6, 28, 52, 28, K(ws, 0.8))
    for wx in (11, 41):
        s.poly([(wx, 42), (wx, 36), (wx + 2, 34), (wx + 4, 36), (wx + 4, 42)], C('2a1e18'))
        s.rect(wx + 1, 37, wx + 3, 41, CANDLE, glow=True)
    s.poly([(23, 60), (23, 46), (29, 41), (35, 46), (35, 60)], C('1e1410'))
    s.rect(25, 48, 33, 60, C('6a3a24'))
    s.poly([(17, 44), (41, 44), (44, 50), (14, 50)], C('8a101a'))
    s.poly([(17, 44), (29, 44), (29, 50), (14, 50)], C('b81c28'))
    for x in range(14, 45, 3):
        s.px(x, 51, C('c8a050'))
    s.rect(15, 50, 15, 60, WOOD); s.rect(43, 50, 43, 60, K(WOOD, 0.7))
    s.rect(4, 59, 54, 61, K(SAND, 0.8))
    return s


@prop
def silkstall(s=None):
    s = Spr(58, 48, 39)
    s.rect(6, 14, 7, 46, WOOD); s.rect(50, 14, 51, 46, K(WOOD, 0.7))
    s.rect(4, 32, 53, 37, C('7a5434')); s.rect(4, 32, 53, 32, C('9a7048'))
    s.planks(4, 37, 53, 46, C('5a3c26'), 4, shade_from=40)
    # pots and rugs on the counter
    for (x, c) in [(10, C('a0583a')), (17, C('8a4a30')), (37, C('b06a44'))]:
        s.ell(x, 25, x + 6, 32, c); s.ell(x + 1, 25, x + 3, 29, K(c, 1.3)); s.rect(x + 2, 23, x + 4, 25, K(c, 0.8))
    for (x, c) in [(24, C('7a141c')), (30, C('2a4a6a')), (44, C('8a6a2a'))]:
        s.rect(x, 27, x + 5, 32, c); s.rect(x, 27, x + 5, 27, K(c, 1.3)); s.rect(x + 2, 28, x + 2, 32, C('c8a050'))
    # draped silk canopy
    for x in range(1, 57):
        sag = int(4 * math.sin(math.pi * ((x - 1) % 14) / 14.0))
        top = 6 + (abs(x - 28) // 9)
        for y in range(top, 13 + sag):
            k = 1.15 if x < 28 else 0.8
            if y == 12 + sag:
                k *= 0.7
            s.px(x, y, K(C('a0141e'), k))
        s.px(x, 13 + sag, C('c8a050'))
    s.rect(26, 2, 30, 6, C('a0141e')); s.rect(27, 0, 29, 2, C('c8a050'))
    return s


@prop
def redsand(s=None):
    s = Spr(140, 64, 40)
    s.no_outline = True
    for y in range(64):
        for x in range(140):
            dx, dy = (x - 70) / 68.0, (y - 32) / 30.0
            d = dx * dx + dy * dy + math.sin(x * 0.13 + y * 0.21) * 0.16 + math.sin(x * 0.05 - y * 0.27) * 0.14
            if d < 1.0:
                a = 1.0 - d
                lvl = 0 if a < 0.25 else (1 if a < 0.55 else 2)
                if lvl == 0 and (x + y) % 2:
                    continue
                c = [C('b0563a', 70), C('a0402c', 100), C('8e2a20', 125)][lvl]
                if (y + int(math.sin(x * 0.18) * 3)) % 7 == 0:
                    c = K(c, 0.82)
                s.px(x, y, c)
    s.flat(0, 0, 139, 63)
    return s


# ============================================================ FROSTFANG REACH (snow)
@prop
def icefall(s=None):
    s = Spr(76, 86, 51)
    rk = C('323c52')
    s.poly([(0, 80), (4, 30), (14, 12), (24, 18), (30, 6), (46, 4), (54, 16), (64, 10), (74, 28), (76, 80)], rk)
    s.poly([(0, 80), (4, 30), (14, 12), (24, 18), (26, 80)], K(rk, 1.25))
    s.poly([(56, 80), (64, 10), (74, 28), (76, 80)], K(rk, 0.7))
    for i in range(30):
        x = s.r.randint(3, 72); y = s.r.randint(14, 78)
        s.line([(x, y), (x + s.r.randint(-3, 3), y + s.r.randint(2, 6))], K(rk, s.r.choice([0.7, 1.3])))
    # the frozen cascade
    for x in range(24, 54):
        top = 8 + abs(x - 38) // 4
        for y in range(top, 76):
            st = (x * 7 + (y // 9) * 3) % 5
            c = [C('bcd8ee'), C('9ec2e0'), ICE, C('d8ecf8'), C('8ab0d0')][st]
            if x > 46:
                c = K(c, 0.82)
            s.px(x, y, c)
    for x in range(26, 52, 3):
        L = s.r.randint(6, 20)
        s.line([(x, 70), (x, 70 - L)], C('f2faff'))
    for x in range(24, 54, 2):
        s.line([(x, 76), (x + (1 if x % 4 else -1), 79 + s.r.randint(0, 2))], C('d8ecf8'))
    s.ell(12, 76, 66, 85, C('8ab0d0')); s.ell(16, 77, 60, 83, C('bcd8ee')); s.rect(24, 79, 40, 79, C('f2faff'))
    s.flat(24, 6, 54, 85)
    s.snowcap(None, 0, 75, 2)
    return s


def crystals(s, cx, base, spec, glow=True):
    for (dx, hgt, w, lean) in spec:
        x0 = cx + dx
        tip = (x0 + lean, base - hgt)
        s.poly([(x0 - w, base), tip, (x0 + w, base)], C('7a1020'), glow=False)
        s.poly([(x0 - w + 1, base), tip, (x0, base)], CRYS, glow=glow)
        s.poly([(x0, base), tip, (x0 + w - 1, base)], C('a8182c'), glow=glow)
        s.line([(x0 - w + 2, base - 2), (tip[0] - 1, tip[1] + 3)], C('ff8a96'), glow=glow)


@prop
def bloodcrystal(s=None):
    s = Spr(54, 64, 52)
    # clear ice block (drawn translucent)
    s.poly([(4, 58), (6, 14), (16, 4), (40, 2), (50, 12), (50, 58)], C('a8d0ec', 150))
    s.poly([(4, 58), (6, 14), (16, 4), (20, 4), (12, 16), (10, 58)], C('d8ecfa', 190))
    s.poly([(42, 58), (44, 12), (50, 12), (50, 58)], C('7aa4c8', 170))
    crystals(s, 27, 56, [(-10, 26, 4, -3), (-3, 44, 5, -1), (5, 36, 4, 2), (12, 22, 3, 3), (0, 18, 3, 0)])
    s.line([(16, 4), (40, 2), (50, 12)], C('eef8ff')); s.line([(6, 14), (16, 4)], C('eef8ff'))
    s.line([(14, 30), (20, 40), (17, 50)], C('eef8ff', 200))
    s.ell(0, 54, 53, 63, SNOW); s.ell(28, 56, 53, 63, C('b8cce0'))
    return s


@prop
def crystal_small(s=None):
    s = Spr(24, 22, 53)
    crystals(s, 12, 17, [(-5, 10, 3, -2), (0, 16, 3, 0), (5, 11, 3, 2)])
    s.ell(0, 15, 23, 21, SNOW); s.ell(12, 16, 23, 21, C('b8cce0'))
    return s


@prop
def buriedsword(s=None):
    s = Spr(18, 42, 54)
    s.rect(8, 2, 9, 4, C('6a4a20')); s.ell(7, 0, 10, 3, C('8a6a30'))
    s.rect(8, 4, 9, 11, C('3a2418')); s.rect(8, 5, 9, 5, C('5a3a20')); s.rect(8, 8, 9, 8, C('5a3a20'))
    s.rect(3, 11, 14, 13, C('5a5048')); s.rect(3, 11, 14, 11, C('8a8278')); s.px(2, 12, C('5a5048')); s.px(15, 12, C('5a5048'))
    s.rect(7, 14, 10, 36, C('6a6660')); s.rect(7, 14, 7, 36, C('9a968e')); s.rect(10, 14, 10, 36, C('4a4640'))
    for i in range(8):
        s.px(s.r.randint(7, 10), s.r.randint(15, 34), C('8a4a28'))
    s.rect(7, 14, 10, 15, C('e8f2fa'))
    s.ell(0, 32, 17, 41, SNOW); s.ell(9, 34, 17, 41, C('b8cce0'))
    return s


@prop
def battlefield(s=None):
    s = Spr(42, 24, 55)
    s.ell(0, 12, 41, 23, SNOW); s.ell(20, 14, 41, 23, C('b8cce0'))
    s.line([(2, 6), (34, 18)], C('4a3020'), 1); s.poly([(0, 4), (5, 5), (3, 8)], C('8a8a90'))
    s.ell(4, 9, 18, 21, C('7a141c')); s.ell(4, 9, 11, 21, C('9a1c24')); s.ell(9, 13, 13, 17, C('6a6e78'))
    s.poly([(14, 9), (18, 12), (18, 18), (15, 21)], (0, 0, 0, 0))
    s.ell(26, 10, 36, 18, C('5a5e68')); s.ell(26, 10, 31, 15, C('8a8e98')); s.rect(27, 14, 35, 15, C('2a2c34'))
    s.ell(5, 17, 40, 23, SNOW)
    return s


@prop
def shieldrack(s=None):
    s = Spr(40, 34, 56)
    for x in (3, 36):
        s.rect(x, 6, x + 1, 33, WOOD)
    s.rect(2, 8, 38, 9, K(WOOD, 1.1)); s.rect(2, 26, 38, 27, K(WOOD, 0.9))
    for i, x in enumerate((10, 20, 30)):
        s.ell(x - 6, 9, x + 5, 25, C('3a2418'))
        s.ell(x - 5, 10, x + 4, 24, C('8a101a'))
        s.ell(x - 5, 10, x - 1, 20, C('a81c24'))
        if i == 1:
            s.line([(x, 10), (x, 24)], C('d8c8a0')); s.line([(x - 5, 17), (x + 4, 17)], C('d8c8a0'))
        s.ell(x - 2, 15, x + 1, 19, C('6a6e78')); s.px(x - 1, 16, C('aab0b8'))
    s.snowcap(None, 1, 39, 2)
    s.ell(0, 30, 39, 33, SNOW)
    return s


@prop
def frozenbeast(s=None):
    s = Spr(66, 54, 57)
    s.poly([(3, 50), (5, 10), (14, 3), (54, 2), (63, 12), (62, 50)], C('a8d0ec', 165))
    # the beast inside: hunched, horned, one red eye
    bk = C('1c1a26', 230)
    s.ell(14, 18, 50, 46, bk)
    s.ell(36, 12, 54, 30, bk)
    s.line([(40, 14), (34, 4), (30, 6)], C('2a2632', 230), 2)
    s.line([(50, 14), (58, 6), (60, 10)], C('2a2632', 230), 2)
    s.rect(18, 40, 22, 48, bk); s.rect(40, 40, 44, 48, bk)
    s.ell(46, 19, 49, 21, CRYS, glow=True)
    s.poly([(3, 50), (5, 10), (14, 3), (18, 3), (10, 14), (9, 50)], C('d8ecfa', 150))
    s.line([(14, 3), (54, 2), (63, 12)], C('eef8ff')); s.line([(5, 10), (14, 3)], C('eef8ff'))
    s.line([(24, 8), (30, 20), (26, 32), (32, 44)], C('eef8ff', 190))
    s.ell(0, 46, 65, 53, SNOW); s.ell(32, 48, 65, 53, C('b8cce0'))
    return s


@prop
def icethrone(s=None):
    s = Spr(46, 62, 58)
    bi = C('18202e')
    s.poly([(6, 52), (8, 18), (14, 10), (23, 4), (32, 10), (38, 18), (40, 52)], bi)
    crystals(s, 23, 22, [(-12, 14, 3, -3), (-6, 20, 3, -1), (0, 22, 3, 0), (6, 19, 3, 1), (12, 14, 3, 3)])
    s.poly([(6, 52), (8, 18), (14, 10), (16, 12), (12, 20), (11, 52)], C('3a4a66'))
    s.rect(12, 30, 34, 44, K(bi, 1.3)); s.rect(12, 30, 34, 31, C('6a86a8'))
    s.rect(4, 38, 10, 54, K(bi, 1.2)); s.rect(36, 38, 42, 54, K(bi, 0.9)); s.rect(4, 38, 10, 38, C('6a86a8'))
    s.rect(10, 44, 36, 54, bi); s.rect(10, 44, 36, 45, C('4a5e7e'))
    s.rect(3, 54, 43, 61, C('2a3448')); s.rect(3, 54, 43, 54, C('6a86a8'))
    s.ell(19, 34, 27, 40, CRYS, glow=True); s.px(21, 35, C('ff9aa0'), glow=True)
    return s


@prop
def frozenbanner(s=None):
    s = Spr(20, 60, 59)
    s.rect(2, 2, 3, 59, IRON); s.rect(2, 4, 17, 4, IRON)
    for y in range(5, 44):
        for x in range(4, 17):
            if y > 34 and (x * 3 + y) % 5 < 2:
                continue
            k = 1.1 if (x - 4) % 4 == 0 else (0.95 if (x - 4) % 4 < 3 else 0.75)
            s.px(x, y, K(C('6a1018'), k))
    for x in range(4, 17):
        s.px(x, 5, C('e8f2fa')); s.px(x, 6, C('c8dcec'))
    for x in range(5, 17, 3):
        s.line([(x, 44 - (x % 4)), (x, 48 - (x % 3))], C('d8ecfa'))
    s.ell(0, 55, 8, 59, SNOW)
    return s


# ============================================================ ideas document: places
@prop
def frozensoldier(s=None):
    s = Spr(24, 44, 61)
    ice, ice2, frost = C('8ab0d0'), C('5a7ea4'), C('e8f4fc')
    # a soldier frozen mid-stride: helm, shield up, spear raised, all under a skin of ice
    s.rect(9, 30, 11, 41, ice2); s.rect(13, 30, 15, 41, ice2)
    s.poly([(7, 31), (8, 16), (16, 16), (17, 31)], ice)
    s.poly([(7, 31), (8, 16), (12, 16), (12, 31)], C('a8cce8'))
    s.ell(8, 6, 16, 16, ice); s.ell(8, 6, 12, 14, C('b8d8f0'))
    s.rect(8, 10, 16, 11, C('2a3a52'))
    s.ell(2, 15, 11, 30, C('6a1820')); s.ell(2, 15, 7, 30, C('8a2028')); s.ell(5, 20, 8, 25, frost)
    s.line([(18, 40), (20, 2)], C('4a5a6a'), 1); s.poly([(19, 3), (21, 0), (22, 4)], frost)
    for i in range(14):
        s.px(s.r.randint(6, 18), s.r.randint(6, 38), frost)
    s.ell(0, 38, 23, 43, SNOW); s.ell(12, 39, 23, 43, C('b8cce0'))
    return s


@prop
def bloodriver(s=None):
    s = Spr(128, 48, 62)
    s.no_outline = True
    for y in range(48):
        for x in range(128):
            cy = 24 + 4 * math.sin(x * 0.05)
            taper = min(1.0, min(x, 127 - x) / 28.0)        # ends thin out so segments overlap seamlessly
            half = 16.0 * (0.35 + 0.65 * taper)
            d = abs(y - cy) / half + 0.08 * math.sin(x * 0.3 + y)
            if d < 1.0:
                edge = d > 0.78
                if edge and (x + y) % 2 == 0 and taper < 1.0:
                    continue
                if d > 0.84:
                    c = C('241814', 200)
                elif d > 0.7:
                    c = C('3e080c', 230)
                else:
                    k = 0.8 + 0.2 * math.sin(x * 0.21 + y * 0.6)
                    c = K(C('6e0a12'), k)
                    if (x * 3 + y * 7) % 31 == 0:
                        c = C('b81a28')
                if taper < 0.5 and (x * 7 + y * 3) % 3 == 0:
                    continue
                s.px(x, y, c, glow=(d < 0.5 and (x + y * 2) % 23 == 0))
    s.flat(0, 0, 127, 47)
    return s


@prop
def riveraltar(s=None):
    s = Spr(44, 46, 63)
    st = C('22202a')
    s.rect(4, 32, 39, 45, K(st, 0.9)); s.rect(4, 32, 39, 33, K(st, 1.4))
    s.rect(8, 20, 35, 32, st); s.rect(8, 20, 35, 21, K(st, 1.5)); s.rect(8, 20, 10, 32, K(st, 1.3))
    s.ell(12, 14, 31, 24, C('140c10')); s.ell(14, 15, 29, 22, C('a8101c'), glow=True); s.ell(16, 16, 22, 19, C('e04050'), glow=True)
    for cx in (6, 37):
        s.rect(cx - 1, 22, cx + 1, 31, C('d8d0c0')); s.rect(cx - 1, 19, cx + 1, 21, C('ffb050'), glow=True)
    for i in range(6):
        s.line([(10 + i * 4, 33), (10 + i * 4, 33 + s.r.randint(2, 8))], C('8a0e16'), 1)
    return s


@prop
def lectern(s=None):
    s = Spr(18, 26, 64)
    s.rect(7, 12, 10, 25, WOOD); s.rect(4, 23, 13, 25, K(WOOD, 0.8))
    s.poly([(1, 13), (16, 9), (17, 12), (2, 16)], C('3a2418'))
    s.poly([(2, 12), (9, 10), (9, 13), (3, 14)], C('d8c8a0')); s.poly([(9, 10), (15, 8), (16, 11), (9, 13)], C('c8b890'))
    s.line([(3, 13), (8, 11)], C('6a5a4a')); s.line([(10, 11), (14, 10)], C('6a5a4a'))
    s.rect(9, 9, 9, 14, C('8a1a1e'))
    return s


if __name__ == '__main__':
    only = sys.argv[1:]
    for n, fn in P.items():
        if only and n not in only:
            continue
        s = fn()
        s.finish(outline=0 if getattr(s, 'no_outline', False) else 0.32)
        s.save(os.path.join(OUT, n))
        print(n, s.out.size)
