"""Furniture kit for Kael's house (and later the build / decorate mode): clean dark-fantasy pixel art,
3/4 top-down like the rest of the game. Every piece is drawn here from simple shapes with one light
direction (top-left), a 1-px dark outline and muted, candle-warm colours.
Writes assets/home/furn/<name>.png and assets/home/furn.json (size, solid footprint, flat, light).
"""
import json
import os
from PIL import Image, ImageDraw

OUT = "assets/home/furn"
os.makedirs(OUT, exist_ok=True)
OL = (14, 9, 9, 255)


def C(*c):
    return tuple(c) + ((255,) if len(c) == 3 else ())


def sh(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


WOOD = C(96, 60, 36)
WOOD_D = C(62, 38, 24)
WOOD_L = C(130, 86, 52)
OAK = C(74, 46, 30)
IRON = C(52, 50, 54)
STONE = C(98, 94, 90)
CRIM = C(122, 22, 30)
GOLD = C(196, 154, 82)
BONE = C(214, 204, 180)
CLOTH = C(196, 186, 160)

META = {}


def new(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def box(d, x, y, w, depth, hgt, top, front, ol=True):
    """A block: top face (depth px) above a front face (hgt px). x, y = top-left of the top face."""
    d.rectangle([x, y, x + w - 1, y + depth - 1], fill=top)
    d.line([x, y, x + w - 1, y], fill=sh(top, 1.25))
    d.rectangle([x, y + depth, x + w - 1, y + depth + hgt - 1], fill=front)
    d.line([x, y + depth, x + w - 1, y + depth], fill=sh(front, 0.7))
    if ol:
        d.rectangle([x - 1, y - 1, x + w, y + depth + hgt], outline=OL)


def save(name, im, solid=None, flat=False, light=None, wall=False):
    im.save(os.path.join(OUT, name + ".png"))
    w, h = im.size
    if solid is None:
        solid = [2, max(0, h - min(14, int(h * 0.45))), w - 4, min(14, int(h * 0.45))]
    META[name] = {"w": w, "h": h, "solid": None if flat else solid, "flat": flat, "light": light, "wall": wall}


def books_row(d, x, y, w, hgt, seed):
    cols = [C(118, 32, 32), C(44, 62, 98), C(58, 84, 44), C(132, 104, 54), C(76, 44, 82), C(150, 130, 100)]
    xx = x
    i = seed
    while xx < x + w - 1:
        bw = 2 if i % 3 else 3
        bh = hgt - (i * 7) % 3
        c = cols[(i * 5 + seed) % len(cols)]
        d.rectangle([xx, y + hgt - bh, min(x + w - 1, xx + bw - 1), y + hgt - 1], fill=c)
        d.point([(xx, y + hgt - bh)], fill=sh(c, 1.35))
        xx += bw
        i += 1


# ------------------------------------------------------------------ pieces
def bed():
    im, d = new(48, 58)
    box(d, 2, 2, 44, 4, 12, WOOD_L, WOOD)              # headboard
    for x in (6, 14, 22, 30, 38):
        d.line([x, 8, x, 16], fill=WOOD_D)
    d.rectangle([4, 16, 43, 52], fill=WOOD_D)           # frame
    d.rectangle([5, 17, 42, 30], fill=CLOTH)            # sheets
    d.rounded_rectangle([7, 18, 22, 26], 2, fill=C(232, 226, 210), outline=sh(CLOTH, 0.7))
    d.rounded_rectangle([25, 18, 40, 26], 2, fill=C(232, 226, 210), outline=sh(CLOTH, 0.7))
    d.rectangle([5, 29, 42, 49], fill=CRIM)              # blanket
    d.line([5, 29, 42, 29], fill=sh(CRIM, 1.4))
    d.rectangle([5, 31, 42, 32], fill=GOLD)
    for y in range(35, 49, 4):
        d.line([6, y, 41, y], fill=sh(CRIM, 0.82))
    d.rectangle([5, 47, 42, 49], fill=sh(CRIM, 0.6))
    box(d, 3, 50, 42, 2, 5, WOOD_L, WOOD)               # footboard
    d.rectangle([3, 1, 44, 56], outline=OL)
    save("bed", im, solid=[3, 22, 42, 34])


def wardrobe():
    im, d = new(30, 46)
    box(d, 1, 1, 28, 4, 40, WOOD_L, WOOD)
    d.line([15, 7, 15, 42], fill=WOOD_D)
    for x0 in (3, 17):
        d.rectangle([x0, 8, x0 + 10, 40], outline=WOOD_D)
        d.rectangle([x0 + 2, 10, x0 + 8, 22], fill=sh(WOOD, 0.9))
        d.rectangle([x0 + 2, 25, x0 + 8, 38], fill=sh(WOOD, 0.9))
    d.point([(13, 24), (17, 24)], fill=GOLD)
    d.rectangle([2, 0, 27, 1], fill=WOOD_D)
    save("wardrobe", im, solid=[1, 30, 28, 16])


def dresser():
    im, d = new(32, 34)
    box(d, 1, 10, 30, 5, 18, WOOD_L, WOOD)
    for y in (17, 23):
        d.line([2, y, 29, y], fill=WOOD_D)
        d.point([(10, y + 3), (21, y + 3)], fill=GOLD)
    d.rectangle([9, 0, 22, 10], fill=sh(GOLD, 0.6), outline=OL)   # mirror
    d.rectangle([11, 2, 20, 9], fill=C(70, 84, 104))
    d.line([12, 3, 14, 3], fill=C(150, 170, 190))
    d.rectangle([3, 6, 4, 10], fill=BONE)                          # candle
    d.point([(3, 5), (4, 4)], fill=C(255, 200, 90))
    d.rectangle([1, 28, 3, 31], fill=WOOD_D); d.rectangle([28, 28, 30, 31], fill=WOOD_D)
    save("dresser", im, solid=[1, 22, 30, 12], light=[4, 6, "candle"])


def nightstand():
    im, d = new(16, 24)
    box(d, 1, 6, 14, 4, 11, WOOD_L, WOOD)
    d.line([2, 14, 13, 14], fill=WOOD_D)
    d.point([(7, 16)], fill=GOLD)
    d.rectangle([6, 1, 7, 6], fill=BONE)
    d.point([(6, 0), (7, 0)], fill=C(255, 200, 90))
    d.rectangle([2, 21, 3, 23], fill=WOOD_D); d.rectangle([12, 21, 13, 23], fill=WOOD_D)
    save("nightstand", im, solid=[1, 14, 14, 10], light=[7, 1, "candle"])


def bookshelf(name="bookshelf", seed=0):
    im, d = new(32, 46)
    box(d, 1, 1, 30, 3, 42, WOOD_L, WOOD_D)
    for i, y in enumerate((6, 16, 26, 36)):
        d.rectangle([3, y, 28, y + 8], fill=C(30, 20, 16))
        books_row(d, 3, y, 26, 8, seed + i * 3)
        d.line([2, y + 9, 29, y + 9], fill=WOOD)
    if seed % 2:
        d.ellipse([20, 27, 25, 32], fill=BONE)          # a skull on one shelf
        d.point([(21, 29), (23, 29)], fill=OL)
    save(name, im, solid=[1, 32, 30, 14])


def desk():
    im, d = new(42, 32)
    box(d, 1, 6, 40, 10, 12, WOOD_L, WOOD)
    d.rectangle([4, 18, 12, 26], fill=WOOD_D); d.rectangle([30, 18, 38, 26], fill=WOOD_D)
    d.rectangle([3, 28, 5, 31], fill=WOOD_D); d.rectangle([36, 28, 38, 31], fill=WOOD_D)
    d.polygon([(8, 8), (20, 7), (21, 14), (9, 15)], fill=C(226, 214, 180))   # open book / papers
    d.line([14, 8, 15, 14], fill=C(150, 130, 100))
    for y in (9, 11, 13):
        d.line([10, y, 13, y], fill=C(120, 100, 80)); d.line([16, y, 19, y], fill=C(120, 100, 80))
    d.rectangle([26, 9, 28, 12], fill=C(20, 20, 30))      # inkwell + quill
    d.line([28, 9, 32, 3], fill=C(230, 230, 220))
    d.rectangle([35, 4, 36, 9], fill=BONE)                # candle
    d.point([(35, 3), (36, 2)], fill=C(255, 200, 90))
    save("desk", im, solid=[1, 14, 40, 18], light=[35, 3, "candle"])


def chair(name="chair", back=True):
    im, d = new(16, 24)
    if back:
        box(d, 2, 0, 12, 2, 10, WOOD_L, WOOD)
        d.line([5, 3, 5, 11], fill=WOOD_D); d.line([10, 3, 10, 11], fill=WOOD_D)
    box(d, 2, 12, 12, 4, 3, CRIM, WOOD)
    d.rectangle([2, 19, 3, 23], fill=WOOD_D); d.rectangle([12, 19, 13, 23], fill=WOOD_D)
    save(name, im, solid=[2, 14, 12, 10])


def dining_table():
    im, d = new(72, 34)
    box(d, 1, 2, 70, 16, 8, WOOD_L, WOOD)
    d.rectangle([2, 4, 69, 16], fill=C(170, 160, 136))   # runner cloth
    d.rectangle([2, 8, 69, 12], fill=CRIM)
    for x in (8, 26, 44, 62):
        d.ellipse([x - 4, 5, x + 4, 11], fill=C(200, 198, 190), outline=C(120, 116, 110))   # plates
    d.ellipse([31, 4, 41, 12], fill=C(150, 100, 50))     # roast
    d.ellipse([33, 5, 39, 9], fill=C(190, 130, 70))
    for x in (18, 52):
        d.rectangle([x, 0, x + 1, 6], fill=BONE)
        d.point([(x, 0)], fill=C(255, 200, 90))
    for x in (3, 66):
        d.rectangle([x, 26, x + 2, 33], fill=WOOD_D)
    save("dining_table", im, solid=[1, 10, 70, 22], light=[35, 0, "candle"])


def table_small():
    im, d = new(32, 28)
    box(d, 1, 4, 30, 10, 6, WOOD_L, WOOD)
    d.ellipse([10, 5, 21, 12], fill=C(170, 160, 136))
    d.rectangle([14, 1, 15, 8], fill=BONE)
    d.point([(14, 0)], fill=C(255, 200, 90))
    d.rectangle([3, 20, 5, 27], fill=WOOD_D); d.rectangle([26, 20, 28, 27], fill=WOOD_D)
    save("table_small", im, solid=[1, 10, 30, 18], light=[14, 0, "candle"])


def sofa():
    im, d = new(50, 30)
    LEATH = C(92, 26, 30)
    box(d, 2, 1, 46, 3, 11, sh(LEATH, 1.2), LEATH)       # back
    box(d, 6, 14, 38, 6, 6, sh(LEATH, 1.15), sh(LEATH, 0.85))   # seat
    d.line([25, 15, 25, 25], fill=sh(LEATH, 0.7))
    box(d, 1, 10, 6, 4, 14, sh(LEATH, 1.25), sh(LEATH, 0.9))     # arms
    box(d, 43, 10, 6, 4, 14, sh(LEATH, 1.25), sh(LEATH, 0.9))
    for x in (12, 20, 30, 38):
        d.point([(x, 7)], fill=GOLD)
    d.rectangle([3, 27, 5, 29], fill=WOOD_D); d.rectangle([44, 27, 46, 29], fill=WOOD_D)
    save("sofa", im, solid=[1, 12, 48, 18])


def armchair():
    im, d = new(24, 28)
    LEATH = C(92, 26, 30)
    box(d, 3, 1, 18, 3, 11, sh(LEATH, 1.2), LEATH)
    box(d, 5, 14, 14, 5, 5, sh(LEATH, 1.15), sh(LEATH, 0.85))
    box(d, 1, 10, 5, 4, 13, sh(LEATH, 1.25), sh(LEATH, 0.9))
    box(d, 18, 10, 5, 4, 13, sh(LEATH, 1.25), sh(LEATH, 0.9))
    save("armchair", im, solid=[1, 12, 22, 16])


def fireplace():
    im, d = new(56, 54)
    box(d, 1, 2, 54, 4, 46, C(120, 114, 108), STONE)
    for y in range(8, 50, 6):
        off = (y // 6) % 2 * 5
        for x in range(2 - off, 54, 10):
            d.rectangle([max(2, x), y, min(53, x + 8), y + 4], outline=sh(STONE, 0.75))
    box(d, 0, 0, 56, 3, 4, C(110, 72, 44), WOOD)            # mantel
    d.rectangle([12, 20, 43, 47], fill=C(16, 10, 10))        # firebox
    d.arc([12, 12, 43, 30], 180, 360, fill=sh(STONE, 0.6), width=2)
    d.rectangle([16, 42, 39, 45], fill=C(60, 34, 22))        # logs
    d.line([18, 41, 36, 44], fill=C(90, 54, 30), width=2)
    for x, hh, c in ((20, 14, (255, 140, 40)), (27, 18, (255, 170, 60)), (33, 12, (255, 120, 30))):
        d.polygon([(x - 4, 42), (x, 42 - hh), (x + 4, 42)], fill=C(*c))
        d.polygon([(x - 2, 42), (x, 42 - hh * 0.6), (x + 2, 42)], fill=C(255, 230, 150))
    d.rectangle([6, 0, 8, 2], fill=GOLD); d.rectangle([47, 0, 49, 2], fill=GOLD)   # candlesticks
    d.ellipse([24, -2, 31, 3], fill=BONE)                    # skull on the mantel
    save("fireplace", im, solid=[1, 30, 54, 24], light=[28, 34, "fire"])


def stove():
    im, d = new(32, 38)
    box(d, 1, 8, 30, 8, 22, C(70, 68, 72), IRON)
    d.rectangle([6, 22, 25, 30], fill=C(20, 14, 12))
    d.rectangle([8, 26, 23, 29], fill=C(255, 120, 40))
    d.line([8, 25, 23, 25], fill=C(255, 200, 100))
    d.rectangle([24, 0, 28, 8], fill=IRON)                   # stovepipe
    d.ellipse([5, 7, 17, 14], fill=C(40, 38, 40))            # pot
    d.ellipse([7, 8, 15, 11], fill=C(140, 110, 60))
    d.ellipse([19, 9, 27, 14], fill=C(30, 28, 30))           # pan
    save("stove", im, solid=[1, 18, 30, 20], light=[16, 27, "fire"])


def counter():
    im, d = new(48, 30)
    box(d, 1, 4, 46, 9, 15, C(150, 140, 126), WOOD)
    for x in (12, 24, 36):
        d.line([x, 14, x, 27], fill=WOOD_D)
        d.point([(x - 2, 20)], fill=GOLD)
    d.rectangle([4, 5, 16, 11], fill=WOOD_L)                 # cutting board
    d.ellipse([7, 6, 11, 9], fill=C(180, 60, 40))            # an onion / apple
    for i, x in enumerate((22, 27, 32)):
        c = [C(70, 110, 60), C(120, 60, 40), C(160, 140, 80)][i]
        d.rectangle([x, 1, x + 3, 9], fill=c); d.rectangle([x, 0, x + 3, 1], fill=C(150, 120, 80))
    d.line([38, 5, 45, 9], fill=C(200, 200, 210))            # knife
    save("counter", im, solid=[1, 10, 46, 20])


def barrel():
    im, d = new(18, 22)
    d.ellipse([1, 1, 16, 7], fill=WOOD_L, outline=OL)
    d.rectangle([1, 4, 16, 18], fill=WOOD)
    d.ellipse([1, 15, 16, 21], fill=WOOD, outline=OL)
    d.line([1, 4, 1, 18], fill=OL); d.line([16, 4, 16, 18], fill=OL)
    for y in (7, 14):
        d.line([1, y, 16, y], fill=IRON)
    d.line([5, 5, 5, 19], fill=WOOD_D); d.line([11, 5, 11, 19], fill=WOOD_D)
    save("barrel", im, solid=[1, 10, 16, 12])


def crate():
    im, d = new(20, 20)
    box(d, 1, 1, 18, 6, 11, WOOD_L, WOOD)
    d.line([2, 8, 18, 18], fill=WOOD_D); d.line([2, 18, 18, 8], fill=WOOD_D)
    save("crate", im, solid=[1, 8, 18, 12])


def sacks():
    im, d = new(26, 18)
    for i, (x, y) in enumerate(((3, 4), (13, 2), (8, 7))):
        d.ellipse([x, y, x + 12, y + 11], fill=C(150, 128, 88), outline=OL)
        d.line([x + 4, y + 1, x + 8, y], fill=C(90, 70, 40))
    save("sacks", im, solid=[1, 8, 24, 10])


def plant(name="plant", tall=False):
    im, d = new(18, 34 if tall else 26)
    h = im.size[1]
    d.polygon([(4, h - 10), (14, h - 10), (12, h - 1), (6, h - 1)], fill=C(110, 58, 36), outline=OL)
    d.line([4, h - 9, 14, h - 9], fill=C(140, 80, 50))
    leaf = C(46, 74, 44)
    tip = h - 10
    for ang, ln in ((-60, 10), (-30, 13), (0, 16 if tall else 13), (30, 13), (60, 10), (-80, 7), (80, 7)):
        import math
        a = math.radians(ang - 90)
        ex, ey = 9 + math.cos(a) * ln, tip + math.sin(a) * ln * (1.4 if tall else 1.0)
        d.line([9, tip, ex, ey], fill=leaf, width=2)
        d.point([(ex, ey)], fill=sh(leaf, 1.4))
    save(name, im, solid=[4, h - 8, 10, 8])


def armor_stand():
    im, d = new(24, 44)
    d.rectangle([11, 30, 12, 40], fill=WOOD_D)
    d.rectangle([5, 40, 18, 42], fill=WOOD, outline=OL)
    d.rectangle([5, 12, 18, 28], fill=C(100, 100, 108), outline=OL)       # cuirass
    d.line([11, 13, 11, 27], fill=C(140, 140, 150))
    d.rectangle([2, 12, 5, 20], fill=C(90, 90, 98), outline=OL)           # pauldrons
    d.rectangle([18, 12, 21, 20], fill=C(90, 90, 98), outline=OL)
    d.rectangle([6, 26, 17, 30], fill=CRIM, outline=OL)                   # tasset cloth
    d.rounded_rectangle([7, 1, 16, 11], 3, fill=C(110, 110, 120), outline=OL)   # helm
    d.rectangle([8, 5, 15, 6], fill=OL)
    d.polygon([(11, 1), (13, -3), (14, 1)], fill=CRIM)
    save("armor_stand", im, solid=[4, 34, 16, 10])


def weapon_rack():
    im, d = new(34, 40)
    box(d, 1, 26, 32, 3, 8, WOOD_L, WOOD)
    d.rectangle([2, 4, 3, 26], fill=WOOD_D); d.rectangle([30, 4, 31, 26], fill=WOOD_D)
    d.rectangle([2, 4, 31, 6], fill=WOOD)
    for x, kind in ((8, "sword"), (14, "spear"), (20, "axe"), (26, "sword")):
        d.line([x, 6, x, 27], fill=C(180, 184, 190))
        if kind == "sword":
            d.line([x - 2, 22, x + 2, 22], fill=GOLD); d.rectangle([x, 23, x, 27], fill=C(90, 60, 40))
        elif kind == "spear":
            d.polygon([(x - 2, 6), (x, 1), (x + 2, 6)], fill=C(200, 204, 210)); d.line([x, 8, x, 27], fill=WOOD)
        else:
            d.line([x, 6, x, 27], fill=WOOD); d.polygon([(x, 6), (x + 4, 4), (x + 4, 11), (x, 10)], fill=C(170, 174, 180))
    save("weapon_rack", im, solid=[1, 26, 32, 14])


def dummy():
    im, d = new(22, 38)
    d.rectangle([10, 14, 11, 34], fill=WOOD_D)
    d.rectangle([4, 34, 17, 36], fill=WOOD, outline=OL)
    d.ellipse([3, 10, 18, 26], fill=C(170, 150, 100), outline=OL)       # straw body
    for y in (14, 18, 22):
        d.line([5, y, 16, y], fill=C(130, 110, 70))
    d.line([0, 15, 21, 15], fill=WOOD_D, width=2)                        # arms
    d.ellipse([6, 1, 15, 10], fill=C(180, 160, 110), outline=OL)
    d.line([8, 4, 13, 7], fill=CRIM); d.line([13, 4, 8, 7], fill=CRIM)
    save("dummy", im, solid=[4, 28, 14, 10])


def altar():
    im, d = new(44, 40)
    box(d, 2, 16, 40, 8, 14, C(84, 78, 88), C(58, 52, 62))
    d.rectangle([4, 17, 39, 22], fill=C(70, 14, 20))
    d.rectangle([4, 25, 39, 26], fill=GOLD)
    d.polygon([(22, 0), (28, 8), (22, 16), (16, 8)], outline=C(170, 40, 50))   # a sigil above it
    d.ellipse([18, 6, 26, 12], outline=C(170, 40, 50))
    d.ellipse([18, 13, 26, 21], fill=BONE)                                     # skull
    d.point([(20, 16), (23, 16)], fill=OL)
    for x in (7, 11, 33, 37):
        d.rectangle([x, 12, x + 1, 18], fill=BONE)
        d.point([(x, 11)], fill=C(255, 200, 90))
    save("altar", im, solid=[2, 22, 40, 18], light=[22, 12, "candle"])


def statue():
    im, d = new(24, 50)
    box(d, 2, 40, 20, 4, 5, C(110, 106, 104), C(80, 76, 76))
    d.polygon([(12, 4), (20, 14), (21, 40), (3, 40), (4, 14)], fill=C(96, 92, 96), outline=OL)   # hooded robe
    d.polygon([(8, 10), (16, 10), (15, 18), (9, 18)], fill=C(30, 26, 30))                          # dark hood
    d.point([(10, 14), (14, 14)], fill=C(200, 40, 40))
    d.line([12, 20, 12, 39], fill=C(76, 72, 78))
    d.line([6, 24, 18, 30], fill=C(120, 116, 120))
    save("statue", im, solid=[2, 40, 20, 10])


def cauldron():
    im, d = new(28, 28)
    d.line([5, 26, 8, 20], fill=IRON, width=2); d.line([22, 26, 19, 20], fill=IRON, width=2)
    d.ellipse([2, 8, 25, 26], fill=C(34, 32, 36), outline=OL)
    d.ellipse([4, 8, 23, 14], fill=C(60, 160, 70))
    d.ellipse([8, 9, 13, 12], fill=C(140, 230, 120))
    d.ellipse([16, 4, 20, 8], fill=C(120, 220, 120, 160))
    d.ellipse([10, 0, 13, 3], fill=C(120, 220, 120, 120))
    save("cauldron", im, solid=[2, 14, 24, 14], light=[14, 10, "green"])


def alchemy_table():
    im, d = new(44, 32)
    box(d, 1, 8, 42, 9, 10, WOOD_L, WOOD)
    d.rectangle([3, 26, 5, 31], fill=WOOD_D); d.rectangle([38, 26, 40, 31], fill=WOOD_D)
    for x, c, hh in ((6, (90, 200, 90), 8), (13, (200, 60, 70), 6), (20, (80, 120, 220), 10), (29, (220, 180, 60), 7)):
        d.rectangle([x, 12 - hh, x + 3, 12], fill=C(*c), outline=OL)
        d.point([(x + 1, 12 - hh + 1)], fill=C(240, 240, 240))
    d.ellipse([34, 9, 41, 14], fill=BONE)
    d.point([(36, 11), (39, 11)], fill=OL)
    d.line([33, 2, 36, 10], fill=C(180, 180, 190))      # retort
    d.ellipse([30, 0, 35, 4], fill=C(140, 200, 220, 200))
    save("alchemy_table", im, solid=[1, 14, 42, 18])


def potion_shelf():
    im, d = new(32, 44)
    box(d, 1, 1, 30, 3, 40, WOOD_L, WOOD_D)
    import random
    r = random.Random(5)
    for y in (7, 18, 29):
        d.rectangle([3, y, 28, y + 9], fill=C(28, 20, 16))
        x = 4
        while x < 26:
            c = r.choice([(90, 200, 90), (200, 60, 70), (80, 120, 220), (220, 180, 60), (160, 90, 200)])
            hh = r.randint(5, 8)
            d.rectangle([x, y + 9 - hh, x + 2, y + 8], fill=C(*c))
            d.point([(x + 1, y + 9 - hh - 1)], fill=C(150, 120, 80))
            x += 4
        d.line([2, y + 10, 29, y + 10], fill=WOOD)
    save("potion_shelf", im, solid=[1, 30, 30, 14])


def globe():
    im, d = new(16, 28)
    d.rectangle([7, 16, 8, 24], fill=WOOD_D)
    d.polygon([(3, 27), (13, 27), (8, 23)], fill=WOOD, outline=OL)
    d.arc([1, 1, 15, 17], 300, 120, fill=GOLD)
    d.ellipse([3, 3, 13, 15], fill=C(60, 90, 120), outline=OL)
    d.polygon([(5, 6), (8, 5), (9, 9), (6, 10)], fill=C(110, 130, 80))
    d.polygon([(9, 11), (12, 10), (11, 13)], fill=C(110, 130, 80))
    save("globe", im, solid=[3, 20, 10, 8])


def candelabra():
    im, d = new(14, 32)
    d.polygon([(3, 31), (11, 31), (7, 27)], fill=IRON, outline=OL)
    d.rectangle([6, 8, 7, 28], fill=IRON)
    d.line([2, 10, 11, 10], fill=IRON)
    for x in (2, 7, 11):
        d.rectangle([x - 1, 4, x, 9], fill=BONE)
        d.point([(x - 1, 3), (x, 2)], fill=C(255, 200, 90))
    save("candelabra", im, solid=[3, 26, 8, 6], light=[7, 3, "candle"])


def chest():
    im, d = new(24, 20)
    box(d, 1, 2, 22, 6, 10, C(110, 70, 40), WOOD)
    d.rectangle([1, 7, 22, 8], fill=IRON)
    d.line([6, 2, 6, 17], fill=IRON); d.line([17, 2, 17, 17], fill=IRON)
    d.rectangle([10, 8, 13, 12], fill=GOLD, outline=OL)
    save("chest", im, solid=[1, 6, 22, 14])


def bench():
    im, d = new(40, 18)
    box(d, 1, 4, 38, 5, 4, WOOD_L, WOOD)
    d.rectangle([4, 13, 6, 17], fill=WOOD_D); d.rectangle([33, 13, 35, 17], fill=WOOD_D)
    save("bench", im, solid=[1, 6, 38, 12])


def coat_rack():
    im, d = new(16, 38)
    d.rectangle([7, 4, 8, 34], fill=WOOD_D)
    d.polygon([(2, 37), (13, 37), (8, 32)], fill=WOOD, outline=OL)
    d.polygon([(3, 6), (12, 6), (14, 26), (1, 26)], fill=C(40, 30, 34), outline=OL)     # a dark cloak
    d.line([7, 8, 7, 25], fill=C(60, 46, 50))
    d.rectangle([5, 3, 10, 6], fill=CRIM, outline=OL)                                     # hat / hood
    save("coat_rack", im, solid=[2, 30, 12, 8])


def tub():
    im, d = new(40, 26)
    d.ellipse([1, 2, 38, 24], fill=WOOD, outline=OL)
    d.ellipse([4, 4, 35, 16], fill=C(60, 100, 120))
    d.ellipse([10, 6, 20, 10], fill=C(140, 180, 200))
    for x in (8, 19, 30):
        d.line([x, 15, x, 23], fill=WOOD_D)
    d.line([3, 17, 36, 17], fill=IRON)
    save("tub", im, solid=[1, 8, 38, 18])


def woodpile():
    im, d = new(26, 16)
    for row, y in enumerate((9, 5, 1)):
        for i in range(3 - row):
            x = 2 + row * 4 + i * 8
            d.ellipse([x, y, x + 7, y + 6], fill=C(110, 72, 40), outline=OL)
            d.ellipse([x + 2, y + 2, x + 5, y + 4], fill=C(170, 130, 80))
    save("woodpile", im, solid=[1, 6, 24, 10])


def banner_stand():
    im, d = new(18, 44)
    d.rectangle([8, 2, 9, 40], fill=WOOD_D)
    d.polygon([(4, 42), (14, 42), (9, 38)], fill=WOOD, outline=OL)
    d.line([2, 4, 16, 4], fill=IRON, width=2)
    d.polygon([(3, 5), (15, 5), (15, 30), (9, 25), (3, 30)], fill=CRIM, outline=OL)
    d.polygon([(9, 10), (12, 15), (9, 20), (6, 15)], fill=GOLD)
    save("banner_stand", im, solid=[3, 36, 12, 8])


# ---- flat pieces (rugs): no collision, drawn under everything
def rug(name, w, h, base, border, pattern="diamond"):
    im, d = new(w, h)
    d.rectangle([0, 0, w - 1, h - 1], fill=sh(base, 0.6))
    d.rectangle([1, 1, w - 2, h - 2], fill=base)
    d.rectangle([3, 3, w - 4, h - 4], outline=border)
    d.rectangle([5, 5, w - 6, h - 6], outline=sh(base, 0.7))
    cx, cy = w // 2, h // 2
    if pattern == "diamond":
        for x in range(12, w - 8, 14):
            d.polygon([(x, cy - 5), (x + 5, cy), (x, cy + 5), (x - 5, cy)], fill=border)
            d.point([(x, cy)], fill=sh(base, 0.6))
    elif pattern == "medallion":
        d.ellipse([cx - 12, cy - 8, cx + 12, cy + 8], outline=border)
        d.ellipse([cx - 6, cy - 4, cx + 6, cy + 4], fill=border)
        for x, y in ((8, 8), (w - 9, 8), (8, h - 9), (w - 9, h - 9)):
            d.polygon([(x, y - 3), (x + 3, y), (x, y + 3), (x - 3, y)], fill=border)
    for x in range(1, w - 1, 3):
        d.line([x, h, x, h], fill=border)
    save(name, im, flat=True)


def rug_round():
    im, d = new(48, 30)
    d.ellipse([0, 0, 47, 29], fill=C(60, 40, 70))
    d.ellipse([3, 2, 44, 27], outline=GOLD)
    d.ellipse([10, 7, 37, 22], outline=C(120, 80, 140))
    d.ellipse([18, 11, 29, 18], fill=GOLD)
    save("rug_round", im, flat=True)


def pelt():
    im, d = new(42, 30)
    col = C(170, 160, 146)
    d.polygon([(21, 0), (31, 3), (41, 8), (34, 15), (41, 28), (21, 24), (1, 28), (8, 15), (1, 8), (11, 3)], fill=col, outline=sh(col, 0.6))
    d.ellipse([12, 7, 30, 21], fill=sh(col, 1.12))
    d.ellipse([17, 2, 25, 8], fill=sh(col, 0.9))
    save("pelt", im, flat=True)


def rune_circle():
    im, d = new(64, 40)
    c = C(150, 30, 40)
    d.ellipse([1, 1, 62, 38], outline=c)
    d.ellipse([7, 5, 56, 34], outline=sh(c, 0.8))
    import math
    for i in range(8):
        a = math.radians(i * 45)
        x, y = 32 + 28 * math.cos(a), 20 + 17 * math.sin(a)
        d.line([x - 1, y - 2, x + 1, y + 2], fill=c)
        d.point([(x + 2, y - 1)], fill=c)
    d.ellipse([26, 16, 38, 24], outline=c)
    save("rune_circle", im, flat=True)


def main():
    bed(); wardrobe(); dresser(); nightstand(); bookshelf("bookshelf", 0); bookshelf("bookshelf2", 1); desk()
    chair("chair"); chair("stool", back=False); dining_table(); table_small(); sofa(); armchair(); fireplace(); stove(); counter()
    barrel(); crate(); sacks(); plant("plant"); plant("plant_tall", True); armor_stand(); weapon_rack(); dummy(); altar(); statue()
    cauldron(); alchemy_table(); potion_shelf(); globe(); candelabra(); chest(); bench(); coat_rack(); tub(); woodpile(); banner_stand()
    rug("rug_crimson", 72, 44, C(110, 24, 30), GOLD, "medallion"); rug("rug_long", 30, 90, C(90, 20, 26), GOLD, "diamond")
    rug("rug_green", 56, 36, C(40, 64, 44), C(170, 140, 80), "diamond"); rug("rug_blue", 60, 38, C(34, 44, 74), C(170, 140, 80), "medallion")
    rug_round(); pelt(); rune_circle()
    json.dump(META, open("assets/home/furn.json", "w"), indent=0)
    # contact sheet
    names = list(META)
    cols = 8
    cw, ch = 80, 66
    sheet = Image.new("RGBA", (cols * cw, ((len(names) + cols - 1) // cols) * ch), (44, 36, 34, 255))
    for i, n in enumerate(names):
        im = Image.open(os.path.join(OUT, n + ".png"))
        sheet.alpha_composite(im, ((i % cols) * cw + (cw - im.width) // 2, (i // cols) * ch + (ch - im.height) // 2))
    sheet = sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST)
    sheet.save("/tmp/kit.png")
    print(len(META), "pieces")


if __name__ == "__main__":
    main()
