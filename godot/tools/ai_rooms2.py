"""House interiors, version 2: houses with ROOMS.

Every interior (assets/interiors/<zone>_<kind>_<n>.png + interiors.json + windows.json) is now split
by inner walls with doorways into several rooms - a cottage has a hearth-room, a bedchamber and a
store-room (or workshop), a manor a study / great hall / bedchamber, a chapel a nave and a vestry -
and is dressed for a dark-fantasy world: tapestries and banners, iron sconces, shelves of jars,
hanging herbs, paintings, cobwebs, candle clusters, stains, bones in the cursed lands.

Room: 480x300. Back wall face 0..40, side walls 18 px, front wall from y=212 with the door gap at
x 226..254. hb = solid boxes as the game reads them (it collides with the lower 65 % of each box),
ly = named items (lights, chest), windows = window spans on the back wall.

Furniture: the AI-painted set in assets/interiors/furn (+ four LPC pieces, CC-BY-SA 3.0 / GPL 3.0,
"[LPC] Misc tile atlas" by ak-blanc after Janna, recoloured darker).
"""
import json
import os
import random
import numpy as np
from PIL import Image, ImageDraw

FURN = "assets/interiors/furn"
OUT = "assets/interiors"
W, H = 480, 300
FLOOR_Y, FRONT_Y = 40, 212
DOOR = (226, 254)
CURSED = ("hollow", "blood", "swamp", "lava", "sunken")

ZONES = {
    "town": dict(stone=(78, 74, 72), mortar=(44, 40, 40), plank=(74, 52, 36), beam=(46, 32, 24), cloth=(120, 24, 28)),
    "forest": dict(stone=(62, 66, 58), mortar=(34, 38, 32), plank=(66, 48, 34), beam=(40, 30, 22), cloth=(40, 82, 44)),
    "snow": dict(stone=(96, 102, 112), mortar=(58, 62, 72), plank=(84, 66, 50), beam=(52, 40, 32), cloth=(40, 60, 110)),
    "high": dict(stone=(84, 82, 80), mortar=(48, 46, 46), plank=(76, 56, 40), beam=(48, 36, 28), cloth=(90, 40, 30)),
    "swamp": dict(stone=(60, 64, 50), mortar=(34, 38, 28), plank=(60, 50, 36), beam=(38, 32, 22), cloth=(60, 70, 30)),
    "hollow": dict(stone=(62, 56, 72), mortar=(36, 32, 44), plank=(58, 44, 46), beam=(36, 28, 32), cloth=(70, 30, 90)),
    "desert": dict(stone=(140, 112, 80), mortar=(96, 74, 52), plank=(100, 74, 48), beam=(70, 50, 34), cloth=(150, 40, 30)),
    "lava": dict(stone=(56, 48, 48), mortar=(30, 24, 24), plank=(58, 40, 32), beam=(36, 24, 20), cloth=(140, 50, 20)),
    "sunken": dict(stone=(62, 80, 82), mortar=(36, 48, 50), plank=(60, 56, 46), beam=(38, 36, 30), cloth=(30, 80, 90)),
    "blood": dict(stone=(76, 56, 56), mortar=(42, 28, 28), plank=(68, 44, 36), beam=(42, 26, 22), cloth=(110, 10, 16)),
    "capital": dict(stone=(92, 90, 88), mortar=(54, 52, 52), plank=(82, 58, 40), beam=(52, 36, 28), cloth=(130, 20, 26)),
}
GOLD = (200, 160, 96)
IRON = (40, 38, 40)


def jit(c, r, k):
    f = 1.0 + r.randint(-k, k) / 100.0
    return tuple(int(max(0, min(255, v * f))) for v in c)


def mul(c, k):
    return tuple(int(max(0, min(255, v * k))) for v in c[:3])


# ------------------------------------------------------------------ the shell of the house
def room_base(z, kind, r):
    P = ZONES[z]
    im = Image.new("RGB", (W, H), (8, 8, 10))
    d = ImageDraw.Draw(im)
    if kind == "chapel":
        # flagstones for the house of the gods
        for y in range(FLOOR_Y, FRONT_Y, 14):
            off = r.randint(0, 20)
            x = 18 - off
            while x < 462:
                L = r.randint(18, 30)
                c = jit(mul(P["stone"], 0.82), r, 10)
                if x + L - 2 < 18:
                    x += L
                    continue
                d.rectangle([max(18, x), y, min(461, x + L - 2), y + 12], fill=c)
                d.line([max(18, x), y, min(461, x + L - 2), y], fill=mul(c, 1.15))
                if r.random() < 0.15:
                    cx, cy = x + r.randint(3, L - 4), y + r.randint(3, 9)
                    d.line([cx, cy, cx + r.randint(2, 6), cy + r.randint(-2, 2)], fill=mul(c, 0.6))
                x += L
            d.line([18, y + 13, 461, y + 13], fill=P["mortar"])
    else:
        for y in range(FLOOR_Y, FRONT_Y, 8):
            x = 18 - r.randint(0, 40)
            while x < 462:
                L = r.randint(40, 96)
                c = jit(P["plank"], r, 9)
                if x + L - 1 < 18:
                    x += L
                    continue
                d.rectangle([max(18, x), y, min(461, x + L - 1), y + 7], fill=c)
                d.line([max(18, x), y + 7, min(461, x + L - 1), y + 7], fill=mul(c, 0.55))
                for _ in range(2):
                    gy = y + r.randint(1, 6)
                    gx = x + r.randint(0, L)
                    d.line([max(18, gx), gy, min(461, gx + r.randint(6, 20)), gy], fill=mul(c, 0.82))
                if x > 18:
                    d.line([x, y, x, y + 7], fill=mul(c, 0.5))
                    d.point([(x + 2, y + 2), (x + 2, y + 5)], fill=(30, 26, 24))
                x += L
    # back wall face: stone blocks, a dark beam on top and a skirting board
    for y in range(0, FLOOR_Y, 8):
        off = (y // 8) % 2 * 9
        for x in range(-off, W, 18):
            c = jit(P["stone"], r, 8)
            d.rectangle([x, y, x + 16, y + 6], fill=c)
            d.line([x, y, x + 16, y], fill=mul(c, 1.18))
        d.line([0, y + 7, W, y + 7], fill=P["mortar"])
    d.rectangle([0, 0, W, 5], fill=P["beam"])
    d.line([0, 5, W, 5], fill=(18, 14, 12))
    for x in range(30, W, 90):
        d.rectangle([x, 0, x + 5, FLOOR_Y - 1], fill=P["beam"])
        d.line([x, 0, x, FLOOR_Y], fill=mul(P["beam"], 1.3))
    d.rectangle([18, FLOOR_Y - 4, 461, FLOOR_Y - 1], fill=mul(P["beam"], 0.7))
    top = mul(P["stone"], 0.42)
    d.rectangle([0, 0, 17, H], fill=top)
    d.rectangle([462, 0, W, H], fill=top)
    d.rectangle([0, FRONT_Y, W, 240], fill=top)
    d.line([18, FLOOR_Y, 18, FRONT_Y], fill=(12, 10, 10))
    d.line([461, FLOOR_Y, 461, FRONT_Y], fill=(12, 10, 10))
    d.line([18, FRONT_Y, 461, FRONT_Y], fill=mul(P["stone"], 0.7))
    d.rectangle([DOOR[0], FRONT_Y, DOOR[1], 240], fill=mul(P["plank"], 0.8))
    d.rectangle([DOOR[0] - 3, FRONT_Y - 2, DOOR[0] - 1, 240], fill=P["beam"])
    d.rectangle([DOOR[1] + 1, FRONT_Y - 2, DOOR[1] + 3, 240], fill=P["beam"])
    return im.convert("RGBA")


def windows(im, z, r, spans):
    """Windows on the back wall, only where nothing else hangs."""
    P = ZONES[z]
    d = ImageDraw.Draw(im)
    wins = []
    for x in spans:
        d.rectangle([x - 1, 11, x + 15, 33], fill=P["beam"])
        d.rectangle([x + 1, 13, x + 13, 31], fill=(22, 28, 46))
        d.line([x + 7, 13, x + 7, 31], fill=P["beam"])
        d.line([x + 1, 22, x + 13, 22], fill=P["beam"])
        d.point([(x + 3, 15), (x + 10, 24)], fill=(70, 86, 120))
        d.line([x - 2, 34, x + 16, 34], fill=mul(P["beam"], 1.2))     # sill
        wins.append([x, x + 14])
    return wins


# ------------------------------------------------------------------ inner walls
def wall_v(im, z, x, y0, y1, gaps, hb):
    """An inner wall running back-to-front, seen from above: a stone top 8 px wide."""
    P = ZONES[z]
    d = ImageDraw.Draw(im)
    segs, y = [], y0
    for g0, g1 in sorted(gaps):
        segs.append((y, g0))
        y = g1
    segs.append((y, y1))
    for a, b in segs:
        if b - a < 2:
            continue
        # cast shadow on the floor to the right, then the wall top with a lit edge
        sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        for k in range(6):
            sd.line([x + 8 + k, a + 2, x + 8 + k, b], fill=(0, 0, 0, 70 - k * 11))
        im.alpha_composite(sh)
        d.rectangle([x, a, x + 7, b], fill=mul(P["stone"], 0.5))
        for yy in range(a + 2, b, 6):
            d.line([x + 1, yy, x + 6, yy], fill=mul(P["stone"], 0.42))
        d.line([x, a, x, b], fill=mul(P["stone"], 0.75))
        d.line([x + 7, a, x + 7, b], fill=(14, 12, 12))
        add_wall_hb(hb, x, a, 8, b - a)
    for g0, g1 in gaps:
        # the doorway: timber jambs and a worn threshold
        d.rectangle([x - 1, g0 - 3, x + 8, g0], fill=P["beam"])
        d.rectangle([x - 1, g1, x + 8, g1 + 3], fill=P["beam"])
        d.rectangle([x + 1, g0 + 1, x + 6, g1 - 1], fill=mul(P["plank"], 0.75))


def wall_h(im, z, y, x0, x1, gaps, hb):
    """An inner wall running across the house: its top strip and its stone face toward the viewer."""
    P = ZONES[z]
    d = ImageDraw.Draw(im)
    segs, x = [], x0
    for g0, g1 in sorted(gaps):
        segs.append((x, g0))
        x = g1
    segs.append((x, x1))
    FH = 18
    for a, b in segs:
        if b - a < 2:
            continue
        d.rectangle([a, y - 6, b, y - 1], fill=mul(P["stone"], 0.5))
        d.line([a, y - 6, b, y - 6], fill=mul(P["stone"], 0.75))
        for yy in range(y, y + FH, 6):
            off = ((yy - y) // 6) % 2 * 8
            for xx in range(a - off, b, 16):
                c = jit(P["stone"], random.Random(xx * 31 + yy), 8)
                d.rectangle([max(a, xx), yy, min(b, xx + 14), yy + 4], fill=c)
            d.line([a, yy + 5, b, yy + 5], fill=P["mortar"])
        d.rectangle([a, y + FH - 3, b, y + FH - 1], fill=mul(P["beam"], 0.7))
        sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        for k in range(5):
            sd.line([a, y + FH + k, b, y + FH + k], fill=(0, 0, 0, 60 - k * 12))
        im.alpha_composite(sh)
        add_wall_hb(hb, a, y - 6, b - a, FH + 6)
    for g0, g1 in gaps:
        d.rectangle([g0 - 3, y - 7, g0 - 1, y + FH], fill=P["beam"])
        d.rectangle([g1 + 1, y - 7, g1 + 3, y + FH], fill=P["beam"])
        d.rectangle([g0 - 3, y - 8, g1 + 3, y - 6], fill=P["beam"])


def add_wall_hb(hb, x, y, w, h):
    # the game collides with the lower 65 % of a box: grow it upward so the whole wall is solid
    hh = h / 0.65
    hb.append([int(x), int(round(y + h - hh)), int(w), int(round(hh))])


# ------------------------------------------------------------------ hand-drawn dark-fantasy dressing
def tapestry(d, x, y, col, r, w=18, h=26):
    d.line([x - 2, y, x + w + 1, y], fill=IRON, width=2)
    d.rectangle([x, y + 1, x + w - 1, y + h], fill=col)
    d.rectangle([x, y + 1, x + w - 1, y + h], outline=mul(col, 0.55))
    d.rectangle([x + 2, y + 3, x + w - 3, y + h - 3], outline=mul(GOLD, 0.8))
    cx, cy = x + w // 2, y + h // 2
    d.polygon([(cx, cy - 6), (cx + 4, cy), (cx, cy + 6), (cx - 4, cy)], fill=GOLD)
    d.point([(cx, cy)], fill=mul(col, 0.5))
    for i in range(x, x + w, 2):
        d.line([i, y + h + 1, i, y + h + 3], fill=mul(GOLD, 0.7))


def banner(d, x, y, col):
    d.line([x - 1, y, x + 11, y], fill=IRON, width=2)
    d.polygon([(x, y + 1), (x + 10, y + 1), (x + 10, y + 28), (x + 5, y + 23), (x, y + 28)], fill=col)
    d.line([x + 2, y + 3, x + 2, y + 22], fill=mul(col, 1.3))
    d.polygon([(x + 5, y + 7), (x + 8, y + 11), (x + 5, y + 15), (x + 2, y + 11)], fill=GOLD)


def painting(d, x, y, r):
    d.rectangle([x, y, x + 20, y + 15], fill=(92, 66, 30))
    d.rectangle([x + 2, y + 2, x + 18, y + 13], fill=(30, 30, 44))
    d.rectangle([x + 2, y + 9, x + 18, y + 13], fill=(34, 40, 30))
    d.polygon([(x + 2, y + 10), (x + 8, y + 5), (x + 13, y + 10)], fill=(46, 48, 52))
    d.ellipse([x + 13, y + 3, x + 16, y + 6], fill=(170, 150, 110))
    d.rectangle([x, y, x + 20, y + 15], outline=(150, 112, 52))


def shelf(d, x, y, r, w=30):
    d.rectangle([x, y + 10, x + w, y + 12], fill=(70, 48, 30))
    d.line([x, y + 13, x + w, y + 13], fill=(26, 18, 12))
    d.rectangle([x + 2, y + 13, x + 3, y + 16], fill=IRON)
    d.rectangle([x + w - 3, y + 13, x + w - 2, y + 16], fill=IRON)
    xx = x + 2
    while xx < x + w - 3:
        k = r.random()
        if k < 0.4:     # a jar
            c = r.choice([(70, 110, 60), (110, 50, 40), (60, 70, 110), (140, 120, 70)])
            d.rectangle([xx, y + 4, xx + 4, y + 9], fill=c)
            d.rectangle([xx + 1, y + 3, xx + 3, y + 3], fill=(170, 150, 110))
            xx += 6
        elif k < 0.75:  # books
            for _ in range(r.randint(2, 4)):
                c = r.choice([(110, 30, 30), (40, 60, 90), (60, 80, 40), (120, 96, 50), (70, 40, 70)])
                hh = r.randint(5, 8)
                d.rectangle([xx, y + 10 - hh, xx + 1, y + 9], fill=c)
                xx += 2
            xx += 1
        else:           # a candle stub / skull
            d.rectangle([xx, y + 6, xx + 1, y + 9], fill=(220, 210, 190))
            xx += 4


def herbs(d, x, y, r):
    d.line([x, y, x + 24, y], fill=(90, 70, 40))
    for i in range(4):
        hx = x + 3 + i * 6
        c = r.choice([(70, 96, 50), (96, 90, 50), (110, 60, 40), (80, 110, 70)])
        d.line([hx, y, hx, y + 3], fill=(90, 70, 40))
        d.polygon([(hx - 2, y + 3), (hx + 2, y + 3), (hx + 1, y + 10), (hx - 1, y + 10)], fill=c)


def sconce(d, im, x, y):
    d.rectangle([x, y + 6, x + 3, y + 8], fill=IRON)
    d.rectangle([x + 1, y + 2, x + 2, y + 6], fill=(80, 56, 32))
    d.polygon([(x - 1, y + 2), (x + 1, y - 4), (x + 2, y - 4), (x + 4, y + 2)], fill=(255, 150, 50))
    d.rectangle([x + 1, y - 1, x + 2, y + 1], fill=(255, 230, 150))
    glow(im, x + 2, y, 14, (255, 150, 60), 60)


def antlers(d, x, y):
    d.ellipse([x + 4, y + 6, x + 12, y + 14], fill=(70, 48, 30))
    for s in (-1, 1):
        bx = x + 8 + s * 3
        d.line([bx, y + 8, bx + s * 6, y + 1], fill=(200, 186, 160))
        d.line([bx + s * 3, y + 4, bx + s * 4, y], fill=(200, 186, 160))
        d.line([bx + s * 5, y + 2, bx + s * 9, y + 3], fill=(200, 186, 160))


def crossed_swords(d, x, y):
    d.ellipse([x + 2, y + 4, x + 18, y + 20], fill=(90, 30, 30), outline=(140, 112, 60))
    for a, b in (((x, y), (x + 20, y + 22)), ((x + 20, y), (x, y + 22))):
        d.line([a, b], fill=(190, 194, 200), width=1)
    d.line([x + 3, y + 18, x + 7, y + 22], fill=(110, 80, 40), width=2)
    d.line([x + 17, y + 18, x + 13, y + 22], fill=(110, 80, 40), width=2)


def skull_niche(d, x, y):
    d.rectangle([x, y, x + 14, y + 12], fill=(20, 16, 18))
    d.ellipse([x + 3, y + 2, x + 11, y + 9], fill=(210, 200, 176))
    d.rectangle([x + 5, y + 8, x + 9, y + 11], fill=(196, 186, 160))
    d.point([(x + 5, y + 5), (x + 9, y + 5)], fill=(20, 16, 18))


def cobweb(im, x, y, sx, sy, s=14):
    """A cobweb in a corner; sx/sy = +1/-1: which way it spreads."""
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    c = (220, 220, 210, 90)
    for k in range(5):
        a = k * (np.pi / 2) / 4
        d.line([x, y, x + sx * s * np.cos(a), y + sy * s * np.sin(a)], fill=c)
    for rr in (5, 9, 13):
        pts = [(x + sx * rr * np.cos(k * (np.pi / 2) / 4), y + sy * rr * np.sin(k * (np.pi / 2) / 4)) for k in range(5)]
        d.line(pts, fill=(220, 220, 210, 70))
    im.alpha_composite(lay)


def glow(im, x, y, rad, col, al):
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for k in range(4, 0, -1):
        rr = rad * k / 4
        d.ellipse([x - rr, y - rr * 0.7, x + rr, y + rr * 0.7], fill=col + (int(al / 4),))
    im.alpha_composite(lay)


def stain(im, x, y, w, h, col=(10, 6, 4), al=70):
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    d.ellipse([x, y, x + w, y + h], fill=col + (al,))
    d.ellipse([x + w * 0.2, y + h * 0.2, x + w * 0.7, y + h * 0.8], fill=col + (al // 2,))
    im.alpha_composite(lay)


def candles(d, im, x, y, r):
    for i, (ox, hh) in enumerate([(0, 6), (4, 4), (-3, 3)]):
        d.rectangle([x + ox, y - hh, x + ox + 1, y], fill=(226, 214, 190))
        d.point([(x + ox, y - hh - 1), (x + ox + 1, y - hh - 2)], fill=(255, 200, 90))
    d.line([x - 4, y + 1, x + 6, y + 1], fill=(200, 190, 170))
    glow(im, x + 1, y - 4, 12, (255, 170, 80), 70)


def bones(d, x, y):
    d.line([x, y, x + 8, y + 2], fill=(200, 190, 168), width=2)
    d.ellipse([x - 2, y - 1, x + 1, y + 2], fill=(210, 200, 176))
    d.ellipse([x + 10, y - 3, x + 16, y + 3], fill=(210, 200, 176))
    d.point([(x + 12, y), (x + 14, y)], fill=(30, 24, 20))


def sacks(d, x, y):
    for i in range(3):
        sx = x + i * 8 - 8
        sy = y - (4 if i == 1 else 0)
        d.ellipse([sx - 5, sy - 12, sx + 5, sy], fill=(150, 128, 88), outline=(70, 56, 36))
        d.line([sx - 2, sy - 12, sx + 2, sy - 13], fill=(90, 70, 40))


def books_pile(d, x, y):
    for i, c in enumerate([(110, 30, 30), (40, 60, 90), (120, 96, 50)]):
        d.rectangle([x + i % 2, y - i * 3 - 3, x + 10 + i % 2, y - i * 3 - 1], fill=c, outline=mul(c, 0.5))


def rug_pattern(im, x, y, w, h, col, r):
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    d.rectangle([x, y, x + w, y + h], fill=col + (235,))
    d.rectangle([x + 2, y + 2, x + w - 2, y + h - 2], outline=mul(GOLD, 0.7) + (220,))
    d.rectangle([x + 4, y + 4, x + w - 4, y + h - 4], outline=mul(col, 0.6) + (230,))
    for cx in range(x + 12, x + w - 8, 14):
        cy = y + h // 2
        d.polygon([(cx, cy - 4), (cx + 4, cy), (cx, cy + 4), (cx - 4, cy)], fill=mul(GOLD, 0.65) + (220,))
    for i in range(x, x + w + 1, 3):
        d.line([i, y - 2, i, y], fill=mul(col, 1.3) + (200,))
        d.line([i, y + h, i, y + h + 2], fill=mul(col, 1.3) + (200,))
    im.alpha_composite(lay)


def counter(d, im, x, y, w, hb):
    """A long bar / shop counter seen from above: a thick top with a lit edge and a planked front."""
    d.rectangle([x, y, x + w, y + 8], fill=(96, 64, 38))
    d.line([x, y, x + w, y], fill=(140, 100, 60))
    d.rectangle([x, y + 9, x + w, y + 20], fill=(64, 42, 26))
    for xx in range(x + 6, x + w, 12):
        d.line([xx, y + 9, xx, y + 20], fill=(44, 28, 18))
    d.line([x, y + 20, x + w, y + 20], fill=(20, 14, 10))
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rectangle([x, y + 21, x + w, y + 25], fill=(0, 0, 0, 70))
    im.alpha_composite(sh)
    hb.append([x, y - 2, w, 24])


def mugs(d, x, y, n, r):
    for i in range(n):
        mx = x + i * r.randint(9, 16)
        d.rectangle([mx, y - 5, mx + 3, y], fill=(150, 120, 80))
        d.rectangle([mx, y - 5, mx + 3, y - 4], fill=(230, 220, 190))
        d.line([mx + 4, y - 4, mx + 4, y - 2], fill=(150, 120, 80))


def bottles(d, x, y, r, w=34):
    d.rectangle([x, y + 10, x + w, y + 12], fill=(70, 48, 30))
    d.rectangle([x, y + 22, x + w, y + 24], fill=(70, 48, 30))
    for row in (0, 12):
        xx = x + 2
        while xx < x + w - 2:
            c = r.choice([(60, 100, 50), (110, 40, 30), (40, 50, 90), (130, 110, 60), (80, 60, 40)])
            d.rectangle([xx, y + 3 + row, xx + 2, y + 9 + row], fill=c)
            d.point([(xx + 1, y + 2 + row)], fill=(170, 150, 110))
            xx += 4


def pelt(im, x, y, w, h, col):
    lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    d.polygon([(x + w * 0.5, y), (x + w * 0.8, y + h * 0.1), (x + w, y + h * 0.3), (x + w * 0.85, y + h * 0.6), (x + w, y + h),
               (x + w * 0.5, y + h * 0.85), (x, y + h), (x + w * 0.15, y + h * 0.6), (x, y + h * 0.3), (x + w * 0.2, y + h * 0.1)], fill=col + (240,))
    d.ellipse([x + w * 0.3, y + h * 0.25, x + w * 0.7, y + h * 0.7], fill=mul(col, 1.2) + (200,))
    im.alpha_composite(lay)


def grindstone(d, x, y):
    d.rectangle([x - 8, y - 4, x + 8, y], fill=(60, 42, 26))
    d.ellipse([x - 7, y - 18, x + 7, y - 4], fill=(110, 108, 104), outline=(50, 48, 46))
    d.ellipse([x - 2, y - 13, x + 2, y - 9], fill=(60, 58, 56))


# ------------------------------------------------------------------ layouts
def plan(kind, n, z, r):
    """Inner walls + what stands where. Positions are (sprite, centre x, bottom y)."""
    cursed = z in CURSED
    P = ZONES[z]
    if kind == "cottage":
        workshop = n == 2
        walls = [("v", 300, 40, FRONT_Y, [(150, 194)]), ("h", 124, 308, 462, [(372, 404)])]
        furn = [("fireplace", 92, 66), ("rug", 170, 166), ("table", 170, 152), ("chair", 124, 160, "f"), ("chair", 216, 160),
                ("cauldron" if cursed else "barrels", 44, 116), ("candelabra", 32, 204), ("candelabra", 286, 104),
                ("chest", 64, 206), ("potions", 236, 66),
                # bedchamber (back right)
                ("bed", 352, 110), ("wardrobe", 438, 66), ("lpc_nightstand", 398, 88), ("candelabra", 326, 76),
                # store-room / workshop (front right)
                ]
        if workshop:
            furn += [("anvil", 360, 204), ("weaponrack", 434, 164), ("crates", 432, 208)]
        else:
            furn += [("barrels", 344, 188), ("crates", 436, 208), ("lpc_drawers", 432, 166)]
        wall_dec = [("tapestry", 146, 6), ("shelf", 182, 14), ("sconce", 128, 16), ("sconce", 268, 16),
                    ("herbs", 40, 34 - 24), ("painting", 386, 12), ("sconce", 336, 16)]
        floor_dec = [("candles", 274, 204), ("books", 180, 120), ("cobweb", 19, 41, 1, 1), ("cobweb", 460, 41, -1, 1),
                     ("cobweb", 309, 143, 1, 1), ("stain", 100, 170, 26, 10)]
        if not workshop:
            floor_dec.append(("sacks", 392, 206))
        win = [196, 270] if n != 1 else [196]
    elif kind == "manor":
        walls = [("v", 150, 40, FRONT_Y, [(158, 200)]), ("v", 330, 40, FRONT_Y, [(158, 200)])]
        furn = [  # study
            ("bookshelf", 40, 66), ("lpc_bookcase", 90, 66), ("bookshelf", 134, 66), ("table", 84, 146), ("chair", 84, 168),
            ("potions", 38, 150), ("candelabra", 136, 120),
            # great hall
            ("fireplace", 240, 66), ("table", 240, 146), ("chair", 196, 150, "f"), ("chair", 286, 150), ("candelabra", 170, 92),
            ("candelabra", 312, 92), ("weaponrack", 312, 206), ("lpc_drawers", 178, 206),
            # bedchamber
            ("bed", 380, 110), ("wardrobe", 444, 66), ("lpc_dresser", 440, 160), ("chest", 372, 206), ("candelabra", 450, 206)]
        wall_dec = [("tapestry", 194, 6), ("tapestry", 270, 6), ("sconce", 184, 16), ("sconce", 294, 16), ("painting", 64, 12),
                    ("antlers", 218, 2) if not cursed else ("skull", 232, 4), ("painting", 394, 12), ("sconce", 360, 16)]
        floor_dec = [("rugp", 172, 120, 136, 30), ("books", 108, 170), ("candles", 46, 204), ("cobweb", 19, 41, 1, 1),
                     ("cobweb", 460, 41, -1, 1), ("cobweb", 159, 41, 1, 1)]
        win = [104, 412]
    elif kind == "tavern":
        walls = [("v", 336, 40, FRONT_Y, [(150, 196)])]
        furn = [("fireplace", 56, 66), ("barrels", 236, 66), ("barrels", 290, 66),
                ("table", 96, 140), ("chair", 52, 146, "f"), ("chair", 140, 146),
                ("table", 96, 200), ("chair", 52, 206, "f"), ("chair", 140, 206),
                ("table", 196, 176), ("chair", 172, 184, "f"), ("chair", 222, 184),
                ("candelabra", 318, 206), ("candelabra", 30, 112),
                # kitchen / cellar
                ("cauldron", 372, 104), ("crates", 436, 100), ("table", 400, 170), ("barrels", 440, 206)]
        wall_dec = [("bottles", 182, 4), ("shelf", 140, 14), ("sconce", 120, 16), ("sconce", 322, 16), ("antlers", 92, 2),
                    ("herbs", 360, 10), ("herbs", 400, 10), ("sconce", 440, 16)]
        floor_dec = [("counter", 182, 92, 140), ("mugs", 196, 92, 5), ("stain", 160, 120, 30, 10), ("stain", 60, 160, 24, 9),
                     ("cobweb", 19, 41, 1, 1), ("cobweb", 460, 41, -1, 1), ("sacks", 380, 206)]
        win = [20 + 140]
    elif kind == "smithy":
        walls = [("v", 320, 40, FRONT_Y, [(150, 196)])]
        furn = [("fireplace", 84, 66), ("anvil", 150, 150), ("weaponrack", 200, 66), ("weaponrack", 250, 66), ("barrels", 46, 140),
                ("crates", 290, 206), ("chest", 60, 206),
                ("bed", 372, 110), ("wardrobe", 440, 66), ("table", 404, 190), ("chair", 360, 196, "f")]
        wall_dec = [("swords", 282, 6), ("sconce", 132, 16), ("sconce", 300, 16), ("painting", 396, 12), ("sconce", 344, 16)]
        floor_dec = [("grind", 214, 150), ("stain", 120, 150, 40, 14, (20, 14, 10), 90), ("stain", 70, 74, 50, 14, (30, 20, 12), 70),
                     ("cobweb", 19, 41, 1, 1), ("cobweb", 460, 41, -1, 1)]
        win = [440 - 100]
    elif kind == "shop":
        walls = [("v", 330, 40, FRONT_Y, [(150, 196)])]
        furn = [("potions", 40, 66), ("lpc_bookcase", 86, 66), ("potions", 132, 66), ("lpc_drawers", 180, 66), ("wardrobe", 300, 66),
                ("barrels", 50, 206), ("crates", 300, 206), ("candelabra", 236, 66),
                ("crates", 360, 110), ("crates", 410, 110), ("barrels", 440, 170), ("chest", 380, 206)]
        wall_dec = [("sconce", 66, 16), ("sconce", 268, 16), ("herbs", 354, 10), ("shelf", 420, 14)]
        floor_dec = [("counter", 40, 104, 250), ("books", 120, 104), ("mugs", 220, 104, 2), ("rugp", 150, 150, 70, 30), ("sacks", 438, 206),
                     ("cobweb", 19, 41, 1, 1), ("cobweb", 460, 41, -1, 1)]
        win = [190 + 30]
    elif kind == "lodge":
        walls = [("v", 310, 40, FRONT_Y, [(150, 196)])]
        furn = [("fireplace", 160, 66), ("table", 160, 160), ("chair", 116, 166, "f"), ("chair", 204, 166), ("weaponrack", 40, 66),
                ("barrels", 280, 100), ("chest", 50, 206), ("candelabra", 290, 206),
                ("bed", 360, 110), ("wardrobe", 440, 66), ("crates", 436, 206)]
        wall_dec = [("antlers", 100, 2), ("antlers", 216, 2), ("antlers", 260, 4), ("herbs", 60, 34 - 24), ("sconce", 130, 16),
                    ("sconce", 194, 16), ("painting", 390, 12)]
        floor_dec = [("pelt", 120, 110, 80, 40, (110, 90, 70)), ("pelt", 340, 150, 60, 36, (200, 196, 186)), ("bones", 260, 190),
                     ("cobweb", 19, 41, 1, 1), ("cobweb", 460, 41, -1, 1)]
        win = [440 - 80]
    else:  # chapel
        walls = [("v", 372, 40, FRONT_Y, [(150, 194)])]
        furn = [("altar", 196, 76), ("candelabra", 154, 78), ("candelabra", 238, 78), ("bookshelf", 40, 66),
                ("chair", 128, 128), ("chair", 160, 128), ("chair", 232, 128), ("chair", 264, 128),
                ("chair", 128, 170), ("chair", 160, 170), ("chair", 232, 170), ("chair", 264, 170),
                ("candelabra", 32, 206), ("candelabra", 352, 206),
                # vestry
                ("bookshelf", 420, 66), ("chest", 424, 128), ("potions", 432, 206), ("candelabra", 392, 206)]
        wall_dec = [("banner", 120, 6), ("banner", 262, 6), ("sconce", 98, 16), ("sconce", 294, 16), ("shelf", 388, 14),
                    ("skull", 330, 12) if cursed else ("painting", 324, 12)]
        floor_dec = [("rugp", 180, 90, 32, 120), ("candles", 196, 96), ("candles", 104, 112), ("candles", 288, 112),
                     ("cobweb", 19, 41, 1, 1), ("cobweb", 460, 41, -1, 1), ("cobweb", 381, 41, 1, 1)]
        win = [62, 320]
    if cursed:
        floor_dec += [("bones", 70 + r.randint(0, 60), 190), ("stain", 260 + r.randint(0, 60), 120, 30, 12, (70, 6, 8), 80),
                      ("bones", 300 + r.randint(0, 100), 196)]
    return walls, furn, wall_dec, floor_dec, win


LYNAME = {"fireplace": "fireplace", "candelabra": "candelab", "chest": "chest2", "cauldron": "hearth", "anvil": "anvil"}


def build(z, kind, n, sprites):
    r = random.Random(hash((z, kind, n, "v2")) & 0xffffffff)
    im = room_base(z, kind, r)
    hb, ly = [], []
    walls, furn, wall_dec, floor_dec, win = plan(kind, n, z, r)
    P = ZONES[z]
    d = ImageDraw.Draw(im)
    wins = windows(im, z, r, win)
    # things on the back wall
    for it in wall_dec:
        k = it[0]
        if k == "tapestry":
            tapestry(d, it[1], it[2], P["cloth"], r)
        elif k == "banner":
            banner(d, it[1], it[2], P["cloth"])
        elif k == "painting":
            painting(d, it[1], it[2], r)
        elif k == "shelf":
            shelf(d, it[1], it[2], r)
        elif k == "herbs":
            herbs(d, it[1], it[2], r)
        elif k == "sconce":
            sconce(d, im, it[1], it[2])
            ly.append(["torch", it[1] - 3, it[2] - 4, 6])
        elif k == "antlers":
            antlers(d, it[1], it[2])
        elif k == "skull":
            skull_niche(d, it[1], it[2])
        elif k == "bottles":
            bottles(d, it[1], it[2], r)
        elif k == "swords":
            crossed_swords(d, it[1], it[2])
    # rugs and floor marks under everything
    for it in floor_dec:
        if it[0] == "rugp":
            rug_pattern(im, it[1], it[2], it[3], it[4], mul(P["cloth"], 0.8), r)
        elif it[0] == "stain":
            stain(im, *it[1:])
        elif it[0] == "pelt":
            pelt(im, *it[1:])
    # the inner walls
    for w in walls:
        if w[0] == "v":
            wall_v(im, z, w[1], w[2], w[3], w[4], hb)
        else:
            wall_h(im, z, w[1], w[2], w[3], w[4], hb)
    d = ImageDraw.Draw(im)
    for it in floor_dec:
        if it[0] == "counter":
            counter(d, im, it[1], it[2], it[3], hb)
            ly.append(["counter", it[1], it[2], it[3]])
    # furniture, back to front
    items = []
    for it in furn:
        nm, cx, by = it[0], it[1], it[2]
        if nm not in sprites:
            continue
        sp = sprites[nm]
        if len(it) > 3 and it[3] == "f":
            sp = sp.transpose(Image.FLIP_LEFT_RIGHT)
        x = int(cx - sp.width / 2)
        y = int(by - sp.height)
        items.append((by if nm != "rug" else -1, nm, x, y, sp))
    for _, nm, x, y, sp in sorted(items, key=lambda t: t[0]):
        if nm != "rug":
            sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            sd = ImageDraw.Draw(sh)
            cx, by = x + sp.width / 2, y + sp.height
            for k, al in ((1.0, 50), (0.8, 50), (0.6, 50)):
                rw, rh = sp.width * 0.55 * k, 5 * k + 2
                sd.ellipse([cx - rw, by - rh - 1, cx + rw, by + rh - 2], fill=(6, 4, 4, al))
            im.alpha_composite(sh)
        im.alpha_composite(sp, (x, y))
        if nm != "rug":
            hb.append([x, y, sp.width, sp.height])
        ly.append([LYNAME.get(nm, nm), x, y, sp.width])
    d = ImageDraw.Draw(im)
    # small floor things on top
    for it in floor_dec:
        k = it[0]
        if k == "candles":
            candles(d, im, it[1], it[2], r)
            ly.append(["cand", it[1] - 4, it[2] - 10, 10])
        elif k == "books":
            books_pile(d, it[1], it[2])
        elif k == "mugs":
            mugs(d, it[1], it[2], it[3], r)
        elif k == "bones":
            bones(d, it[1], it[2])
        elif k == "sacks":
            sacks(d, it[1], it[2])
            hb.append([it[1] - 14, it[2] - 14, 28, 14])
        elif k == "cobweb":
            cobweb(im, it[1], it[2], it[3], it[4])
        elif k == "grind":
            grindstone(d, it[1], it[2])
            hb.append([it[1] - 8, it[2] - 18, 16, 18])
    # ambient occlusion + a dark-fantasy vignette: the room sinks into gloom away from the light
    a = np.asarray(im.convert("RGB")).astype(float)
    yy, xx = np.mgrid[0:H, 0:W]
    fl = (yy >= FLOOR_Y) & (yy < FRONT_Y) & (xx >= 18) & (xx < 462)
    dist = np.minimum.reduce([yy - FLOOR_Y, FRONT_Y - yy, xx - 18, 462 - xx]).astype(float)
    ao = 0.6 + 0.4 * np.clip(dist / 30.0, 0, 1)
    a[fl] *= ao[fl][:, None]
    a *= 0.94
    out = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    if n == 1:
        # the mirror-image house
        out = out.transpose(Image.FLIP_LEFT_RIGHT)
        hb = [[W - b[0] - b[2], b[1], b[2], b[3]] for b in hb]
        ly = [[l[0], W - l[1] - (sprites[l[0]].width if l[0] in sprites else (sprites["chest"].width if l[0] == "chest2" else 6)), l[2]] for l in ly]
        wins = [[W - w[1], W - w[0]] for w in wins]
    return out, hb, ly, wins


def main():
    sprites = {os.path.splitext(f)[0]: Image.open(os.path.join(FURN, f)).convert("RGBA") for f in os.listdir(FURN) if f.endswith(".png")}
    sprites["chest2"] = sprites["chest"]
    old = json.load(open(os.path.join(OUT, "interiors.json")))
    data, winsd = {}, {}
    for key in old:
        z, kind, n = key.split("_")
        if kind in ("tavern", "smithy", "shop", "lodge"):
            continue
        im, hb, ly, wins = build(z, kind, int(n), sprites)
        im.save(os.path.join(OUT, key + ".png"))
        data[key] = {"hb": hb, "ly": ly}
        winsd[key] = wins
    for z in ZONES:
        for kind in ("tavern", "smithy", "shop", "lodge"):
            key = "%s_%s_0" % (z, kind)
            im, hb, ly, wins = build(z, kind, 0, sprites)
            im.save(os.path.join(OUT, key + ".png"))
            data[key] = {"hb": hb, "ly": ly}
            winsd[key] = wins
    json.dump(data, open(os.path.join(OUT, "interiors.json"), "w"))
    json.dump(winsd, open(os.path.join(OUT, "windows.json"), "w"))
    print(len(data), "rooms")


if __name__ == "__main__":
    main()
