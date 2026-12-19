"""Kael's house: a big multi-room home in Greenvale (Stardew-style floor plan, dark-fantasy colours).

Writes assets/home/home_bg.png (floors, wall faces, rims, wall decorations - everything that never moves)
and assets/home/home.json:
  size, door (front door, where Kael comes in), solid (collision rects), furn (default furniture:
  [name, x, y] with x,y = bottom-centre), lights (wall sconces), rooms (name + floor rect, for the
  build mode later).
Furniture itself is NOT baked: the game places every piece as its own node, so it can be moved later.
"""
import json
import math
import random
import numpy as np
from PIL import Image, ImageDraw

T = 16
W, H = 60 * T, 40 * T
FACE = 40          # back-wall face height (px)
RIM = 6            # wall thickness seen from above
r = random.Random(7)

# rooms: name, tile rect (x, y, w, h) - y is the top of the back-wall face
ROOMS = {
    "entry":   dict(t=(25, 26, 10, 12), floor="flag", wall="panel"),
    "great":   dict(t=(19, 12, 22, 12), floor="plank", wall="damask_red"),
    "kitchen": dict(t=(3, 12, 14, 12), floor="checker", wall="plaster"),
    "bed":     dict(t=(43, 12, 14, 12), floor="carpet", wall="damask_blue"),
    "library": dict(t=(4, 0, 13, 10), floor="parquet", wall="panel_dark"),
    "armory":  dict(t=(43, 0, 13, 10), floor="slate", wall="stone"),
    "lab":     dict(t=(4, 26, 13, 11), floor="cobble", wall="stone_moss"),
    "shrine":  dict(t=(43, 26, 13, 11), floor="obsidian", wall="stone_dark"),
}
# corridors (px rects of floor) + where they cut through a back wall (door in the wall face)
CORR = [
    # vertical: x0, x1, y0, y1  (y1 = top of the lower room's wall face; the cut goes FACE further)
    ("v", 29 * T, 31 * T, 24 * T, 26 * T),     # great -> entry
    ("v", 9 * T, 11 * T, 10 * T, 12 * T),      # library -> kitchen
    ("v", 49 * T, 51 * T, 10 * T, 12 * T),     # armory -> bed
    ("v", 9 * T, 11 * T, 24 * T, 26 * T),      # kitchen -> lab
    ("v", 49 * T, 51 * T, 24 * T, 26 * T),     # bed -> shrine
    # horizontal: x0, x1, y0, y1
    ("h", 17 * T, 19 * T, 19 * T, 21 * T),     # kitchen -> great
    ("h", 41 * T, 43 * T, 19 * T, 21 * T),     # great -> bed
]
DOOR = (29 * T, 31 * T, 38 * T)                 # front door gap in the entry's front rim


def px(t):
    x, y, w, h = t
    return x * T, y * T, (x + w) * T, (y + h) * T


def col(c, k=1.0, j=0):
    f = k * (1.0 + (r.randint(-j, j) / 100.0 if j else 0))
    return tuple(int(max(0, min(255, v * f))) for v in c)


# ------------------------------------------------------------------ floors
def floor(d, kind, x0, y0, x1, y1):
    if kind == "plank":
        for y in range(y0, y1, 8):
            x = x0 - r.randint(0, 40)
            while x < x1:
                L = r.randint(36, 90)
                c = col((86, 58, 38), 1, 8)
                d.rectangle([max(x0, x), y, min(x1 - 1, x + L - 1), y + 7], fill=c)
                d.line([max(x0, x), y + 7, min(x1 - 1, x + L - 1), y + 7], fill=col(c, 0.55))
                if x > x0:
                    d.line([x, y, x, y + 7], fill=col(c, 0.5))
                d.point([(min(x1 - 1, x + 3), y + 3)], fill=col(c, 0.6))
                x += L
    elif kind == "parquet":
        for y in range(y0, y1, 8):
            for x in range(x0, x1, 16):
                c = col((96, 64, 40), 1, 7)
                if ((x - x0) // 16 + (y - y0) // 8) % 2:
                    d.rectangle([x, y, x + 15, y + 7], fill=c)
                    for k in range(x + 4, x + 16, 4):
                        d.line([k, y, k, y + 7], fill=col(c, 0.7))
                else:
                    d.rectangle([x, y, x + 15, y + 7], fill=col(c, 0.92))
                    d.line([x, y + 3, x + 15, y + 3], fill=col(c, 0.7))
    elif kind in ("flag", "slate", "obsidian", "cobble"):
        base = {"flag": (96, 90, 84), "slate": (66, 70, 78), "obsidian": (44, 36, 50), "cobble": (74, 76, 66)}[kind]
        step = 12 if kind == "cobble" else 16
        for y in range(y0, y1, step):
            off = r.randint(0, step) if kind == "cobble" else ((y - y0) // step % 2) * (step // 2)
            for x in range(x0 - off, x1, step):
                c = col(base, 1, 9)
                xa, xb = max(x0, x + 1), min(x1 - 1, x + step - 1)
                if xb <= xa:
                    continue
                if kind == "cobble":
                    d.rounded_rectangle([xa, y + 1, xb, y + step - 1], 3, fill=c)
                    if r.random() < 0.25:
                        d.point([(xa + 2, y + 3)], fill=(70, 100, 60))
                else:
                    d.rectangle([xa, y + 1, xb, y + step - 1], fill=c)
                    d.line([xa, y + 1, xb, y + 1], fill=col(c, 1.18))
                    if r.random() < 0.12:
                        cx = r.randint(xa, xb)
                        d.line([cx, y + 3, cx + 3, y + 8], fill=col(c, 0.6))
        if kind == "obsidian":
            pass
    elif kind == "checker":
        for y in range(y0, y1, 12):
            for x in range(x0, x1, 12):
                dark = ((x - x0) // 12 + (y - y0) // 12) % 2
                c = col((54, 34, 34) if dark else (150, 136, 112), 1, 4)
                d.rectangle([x, y, x + 11, y + 11], fill=c)
                d.line([x, y, x + 11, y], fill=col(c, 1.15))
    elif kind == "carpet":
        d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=(58, 32, 44))
        for y in range(y0 + 4, y1, 8):
            for x in range(x0 + 4 + ((y - y0) // 8 % 2) * 8, x1, 16):
                d.point([(x, y)], fill=(84, 50, 64))
                d.point([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)], fill=(72, 42, 56))


# ------------------------------------------------------------------ walls
def wall_face(d, im, kind, x0, y0, x1):
    y1 = y0 + FACE
    if kind in ("stone", "stone_moss", "stone_dark"):
        base = {"stone": (88, 84, 82), "stone_moss": (76, 80, 70), "stone_dark": (56, 48, 60)}[kind]
        for y in range(y0, y1, 8):
            off = ((y - y0) // 8) % 2 * 9
            for x in range(x0 - off, x1, 18):
                c = col(base, 1, 8)
                d.rectangle([max(x0, x), y, min(x1 - 1, x + 16), y + 6], fill=c)
                d.line([max(x0, x), y, min(x1 - 1, x + 16), y], fill=col(c, 1.2))
                if kind == "stone_moss" and r.random() < 0.2:
                    d.point([(max(x0, x) + r.randint(0, 10), y + 6)], fill=(70, 110, 60))
            d.line([x0, y + 7, x1 - 1, y + 7], fill=col(base, 0.5))
    else:
        paper = {"damask_red": ((92, 26, 32), (124, 46, 46)), "damask_blue": ((36, 40, 70), (60, 66, 100)),
                 "plaster": ((150, 136, 112), (132, 118, 96)), "panel": ((96, 62, 40), (120, 82, 52)),
                 "panel_dark": ((60, 40, 30), (80, 54, 38))}[kind]
        d.rectangle([x0, y0, x1 - 1, y1 - 1], fill=paper[0])
        if kind.startswith("damask"):
            for y in range(y0 + 4, y0 + 22, 9):
                for x in range(x0 + 4 + ((y - y0) // 9 % 2) * 6, x1 - 2, 12):
                    d.polygon([(x, y - 3), (x + 3, y), (x, y + 3), (x - 3, y)], fill=paper[1])
                    d.point([(x, y)], fill=paper[0])
        elif kind == "plaster":
            for _ in range((x1 - x0) // 6):
                x = r.randint(x0, x1 - 2); y = r.randint(y0, y0 + 24)
                d.point([(x, y)], fill=paper[1])
            for x in range(x0 + 20, x1, 48):    # timber studs
                d.rectangle([x, y0, x + 3, y1 - 1], fill=(70, 46, 30))
        else:
            for x in range(x0 + 2, x1 - 6, 20):
                d.rectangle([x, y0 + 4, x + 16, y0 + 22], outline=paper[1])
        # wainscot below
        d.rectangle([x0, y0 + 25, x1 - 1, y1 - 1], fill=(70, 44, 28))
        for x in range(x0 + 2, x1 - 8, 14):
            d.rectangle([x, y0 + 28, x + 11, y1 - 4], outline=(92, 60, 38))
        d.line([x0, y0 + 25, x1 - 1, y0 + 25], fill=(120, 84, 52))
    d.rectangle([x0, y0, x1 - 1, y0 + 3], fill=(48, 32, 22))     # crown moulding
    d.line([x0, y0 + 4, x1 - 1, y0 + 4], fill=(110, 76, 46))
    d.line([x0, y1 - 1, x1 - 1, y1 - 1], fill=(26, 18, 14))      # skirting shadow


RIMC, RIML = (52, 34, 24), (122, 84, 50)


def rim_rect(d, x0, y0, x1, y1):
    """The wall seen from above around a floor rect: a thick dark timber rim with a lit inner edge."""
    d.rectangle([x0 - RIM, y0 - RIM, x1 + RIM - 1, y1 + RIM - 1], outline=RIMC, width=RIM)
    d.rectangle([x0 - RIM, y0 - RIM, x1 + RIM - 1, y1 + RIM - 1], outline=(18, 12, 10))
    d.rectangle([x0 - 1, y0 - 1, x1, y1], outline=RIML)


# ------------------------------------------------------------------ wall decoration (baked)
def window(d, x, y):
    d.rectangle([x - 1, y + 5, x + 17, y + 24], fill=(52, 34, 24))
    d.rectangle([x + 1, y + 7, x + 15, y + 22], fill=(24, 30, 50))
    d.line([x + 8, y + 7, x + 8, y + 22], fill=(52, 34, 24)); d.line([x + 1, y + 14, x + 15, y + 14], fill=(52, 34, 24))
    d.point([(x + 3, y + 9), (x + 11, y + 17)], fill=(110, 130, 170))
    d.rectangle([x - 2, y + 24, x + 18, y + 25], fill=(110, 76, 46))
    d.ellipse([x + 10, y + 8, x + 14, y + 12], fill=(200, 200, 180))   # the moon in one pane


def painting(d, x, y, kind):
    d.rectangle([x, y + 6, x + 22, y + 22], fill=(150, 112, 52))
    d.rectangle([x + 2, y + 8, x + 20, y + 20], fill=(30, 30, 40))
    if kind == 0:     # castle on a hill
        d.polygon([(x + 2, y + 20), (x + 11, y + 13), (x + 20, y + 20)], fill=(40, 46, 36))
        d.rectangle([x + 9, y + 10, x + 13, y + 15], fill=(70, 66, 70)); d.point([(x + 11, y + 9)], fill=(150, 30, 30))
    elif kind == 1:   # a portrait
        d.ellipse([x + 7, y + 9, x + 15, y + 17], fill=(170, 140, 110)); d.rectangle([x + 6, y + 16, x + 16, y + 20], fill=(90, 20, 26))
    else:             # a red moon over the sea
        d.ellipse([x + 12, y + 9, x + 17, y + 14], fill=(170, 40, 40)); d.rectangle([x + 2, y + 16, x + 20, y + 20], fill=(30, 40, 60))


def tapestry(d, x, y, c):
    d.line([x - 2, y + 4, x + 17, y + 4], fill=(40, 38, 40), width=2)
    d.rectangle([x, y + 5, x + 15, y + 30], fill=c, outline=col(c, 0.55))
    d.rectangle([x + 2, y + 7, x + 13, y + 28], outline=(170, 134, 70))
    cx = x + 8
    d.polygon([(cx, y + 11), (cx + 4, y + 17), (cx, y + 23), (cx - 4, y + 17)], fill=(196, 154, 82))
    for i in range(x, x + 16, 2):
        d.line([i, y + 31, i, y + 33], fill=(170, 134, 70))


def shelf(d, x, y, w=30):
    d.rectangle([x, y + 14, x + w, y + 16], fill=(80, 54, 34))
    xx = x + 2
    while xx < x + w - 4:
        c = r.choice([(70, 110, 60), (120, 50, 40), (60, 70, 110), (150, 130, 80), (200, 196, 180)])
        hh = r.randint(4, 8)
        d.rectangle([xx, y + 14 - hh, xx + 3, y + 13], fill=c)
        xx += 5


def antlers(d, x, y):
    d.ellipse([x + 5, y + 10, x + 13, y + 18], fill=(70, 48, 30))
    for s in (-1, 1):
        bx = x + 9 + s * 3
        d.line([bx, y + 12, bx + s * 7, y + 4], fill=(210, 196, 170))
        d.line([bx + s * 3, y + 8, bx + s * 4, y + 3], fill=(210, 196, 170))
        d.line([bx + s * 5, y + 6, bx + s * 10, y + 7], fill=(210, 196, 170))


def shield(d, x, y, c):
    d.polygon([(x, y + 8), (x + 14, y + 8), (x + 14, y + 18), (x + 7, y + 26), (x, y + 18)], fill=c, outline=(20, 14, 12))
    d.line([x + 7, y + 9, x + 7, y + 24], fill=(196, 154, 82)); d.line([x + 1, y + 14, x + 13, y + 14], fill=(196, 154, 82))


def swords(d, x, y):
    for a, b in (((x, y + 6), (x + 18, y + 28)), ((x + 18, y + 6), (x, y + 28))):
        d.line([a, b], fill=(190, 194, 200))
    d.ellipse([x + 4, y + 12, x + 14, y + 22], fill=(110, 20, 28), outline=(196, 154, 82))


def herbs(d, x, y):
    d.line([x, y + 6, x + 26, y + 6], fill=(90, 70, 40))
    for i in range(4):
        hx = x + 3 + i * 6
        c = r.choice([(70, 96, 50), (96, 90, 50), (110, 60, 40)])
        d.polygon([(hx - 2, y + 9), (hx + 2, y + 9), (hx + 1, y + 17), (hx - 1, y + 17)], fill=c)


def sconce(d, x, y):
    d.rectangle([x, y + 16, x + 3, y + 18], fill=(40, 38, 40))
    d.rectangle([x + 1, y + 11, x + 2, y + 16], fill=(90, 60, 34))
    d.polygon([(x - 1, y + 11), (x + 1, y + 5), (x + 2, y + 5), (x + 4, y + 11)], fill=(255, 150, 50))
    d.rectangle([x + 1, y + 8, x + 2, y + 10], fill=(255, 230, 150))


WALLDEC = {
    "great": [("window", 344), ("tapestry", 384), ("sconce", 412), ("painting", 456, 0), ("sconce", 520), ("tapestry", 560), ("window", 600), ("antlers", 488)],
    "kitchen": [("window", 64), ("herbs", 96), ("shelf", 140), ("herbs", 196), ("window", 236)],
    "bed": [("painting", 700, 1), ("window", 740), ("sconce", 772), ("tapestry", 850), ("window", 880)],
    "library": [("sconce", 74), ("painting", 112, 2), ("sconce", 148), ("window", 238)],
    "armory": [("shield", 700, (110, 20, 28)), ("swords", 730), ("shield", 832, (34, 44, 74)), ("sconce", 760), ("sconce", 806), ("shield", 860, (40, 64, 44))],
    "lab": [("shelf", 70), ("herbs", 110), ("sconce", 104), ("shelf", 176), ("sconce", 236)],
    "shrine": [("tapestry", 716), ("sconce", 748), ("sconce", 822), ("tapestry", 852)],
    "entry": [("sconce", 420), ("painting", 432, 0), ("sconce", 536), ("antlers", 500)],
}

# ------------------------------------------------------------------ the default furniture: [name, bottom-centre x, y]
FURN = [
    # entry hall
    ["rug_long", 480, 590], ["coat_rack", 418, 486], ["bench", 526, 500], ["plant_tall", 414, 600], ["plant_tall", 546, 600],
    ["chest", 530, 560], ["banner_stand", 450, 476],
    # great room
    ["fireplace", 480, 264], ["rug_crimson", 480, 338], ["sofa", 480, 360], ["armchair", 434, 320], ["armchair", 526, 320],
    ["table_small", 480, 314], ["bookshelf", 330, 264], ["bookshelf2", 362, 264], ["plant_tall", 630, 270], ["candelabra", 320, 376],
    ["candelabra", 640, 376], ["globe", 600, 280], ["pelt", 380, 352], ["woodpile", 528, 266],
    # kitchen & dining
    ["stove", 76, 266], ["counter", 126, 260], ["counter", 176, 260], ["barrel", 226, 262], ["barrel", 246, 266],
    ["rug_green", 150, 344], ["dining_table", 150, 340], ["chair", 104, 330], ["chair", 196, 330], ["stool", 128, 352],
    ["stool", 172, 352], ["sacks", 70, 376], ["crate", 248, 376], ["plant", 60, 300],
    # bedroom
    ["bed", 728, 300], ["nightstand", 696, 262], ["nightstand", 762, 262], ["wardrobe", 880, 262], ["dresser", 830, 262],
    ["rug_blue", 760, 350], ["tub", 870, 370], ["armchair", 840, 330], ["plant", 706, 376], ["chest", 760, 374],
    # library
    ["bookshelf", 90, 72], ["bookshelf2", 122, 72], ["bookshelf", 176, 72], ["bookshelf2", 208, 72], ["desk", 150, 120],
    ["chair", 150, 140], ["globe", 236, 100], ["rug_round", 150, 148], ["candelabra", 78, 150], ["armchair", 230, 150],
    # armory
    ["weapon_rack", 708, 74], ["weapon_rack", 878, 74], ["armor_stand", 760, 82], ["armor_stand", 828, 82], ["dummy", 794, 140],
    ["chest", 712, 150], ["banner_stand", 880, 150], ["barrel", 860, 156],
    # alchemy lab
    ["potion_shelf", 90, 488], ["alchemy_table", 160, 482], ["cauldron", 150, 540], ["potion_shelf", 236, 488], ["sacks", 80, 582],
    ["crate", 240, 584], ["plant", 210, 582], ["candelabra", 74, 540],
    # shrine
    ["rune_circle", 784, 546], ["altar", 784, 494], ["statue", 718, 494], ["statue", 852, 494], ["candelabra", 740, 580],
    ["candelabra", 830, 580],
]


def main():
    im = Image.new("RGB", (W, H), (6, 5, 7))
    d = ImageDraw.Draw(im)
    floors = {}
    # rims first (so floors sit inside them), then floors, then wall faces
    for n, R in ROOMS.items():
        x0, y0, x1, y1 = px(R["t"])
        rim_rect(d, x0, y0, x1, y1)
    for c in CORR:
        _, x0, x1, y0, y1 = c
        rim_rect(d, x0, y0, x1, y1)
    for n, R in ROOMS.items():
        x0, y0, x1, y1 = px(R["t"])
        floor(d, R["floor"], x0, y0 + FACE, x1, y1)
        floors[n] = [x0, y0 + FACE, x1 - x0, y1 - y0 - FACE]
    for c in CORR:
        _, x0, x1, y0, y1 = c
        floor(d, "plank", x0, y0, x1, y1 + (FACE if c[0] == "v" else 0))
    for n, R in ROOMS.items():
        x0, y0, x1, y1 = px(R["t"])
        wall_face(d, im, R["wall"], x0, y0, x1)
    # doorways: re-open the corridors through the faces and the rims, with timber frames
    for c in CORR:
        kind, x0, x1, y0, y1 = c
        if kind == "v":
            floor(d, "plank", x0, y0 - RIM, x1, y1 + FACE)
            for xx in (x0 - 3, x1):
                d.rectangle([xx, y1 - RIM, xx + 2, y1 + FACE], fill=(70, 46, 30))
            d.rectangle([x0 - 3, y1 - RIM - 2, x1 + 2, y1 - RIM], fill=(70, 46, 30))
            # shading inside the doorway
            sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            ImageDraw.Draw(sh).rectangle([x0, y1, x1 - 1, y1 + 10], fill=(0, 0, 0, 70))
            im.paste(Image.alpha_composite(im.convert("RGBA"), sh).convert("RGB"))
            d = ImageDraw.Draw(im)
        else:
            floor(d, "plank", x0 - RIM, y0, x1 + RIM, y1)
            for yy in (y0 - 3, y1):
                d.rectangle([x0 - RIM, yy, x1 + RIM, yy + 2], fill=(70, 46, 30))
    # the front door: a gap in the entry's front rim with a threshold and dark night beyond
    dx0, dx1, dy = DOOR
    d.rectangle([dx0, dy - 1, dx1 - 1, dy + RIM + 4], fill=(70, 50, 34))
    d.rectangle([dx0 - 3, dy - 4, dx0 - 1, dy + RIM + 2], fill=(90, 60, 36)); d.rectangle([dx1, dy - 4, dx1 + 2, dy + RIM + 2], fill=(90, 60, 36))
    # wall decoration
    lights = []
    for n, items in WALLDEC.items():
        x0, y0, x1, y1 = px(ROOMS[n]["t"])
        for it in items:
            k, x = it[0], it[1]
            if k == "window": window(d, x, y0)
            elif k == "painting": painting(d, x, y0, it[2])
            elif k == "tapestry": tapestry(d, x, y0, (110, 22, 30) if n != "bed" else (36, 44, 80))
            elif k == "shelf": shelf(d, x, y0)
            elif k == "antlers": antlers(d, x, y0)
            elif k == "shield": shield(d, x, y0, it[2])
            elif k == "swords": swords(d, x, y0)
            elif k == "herbs": herbs(d, x, y0)
            elif k == "sconce":
                sconce(d, x, y0)
                lights.append([x + 2, y0 + 8])
    # ambient occlusion along the walls of every room
    a = np.asarray(im).astype(float)
    shade = np.ones((H, W))
    for n, R in ROOMS.items():
        x0, y0, x1, y1 = px(R["t"])
        fy0 = y0 + FACE
        yy, xx = np.mgrid[fy0:y1, x0:x1]
        dist = np.minimum.reduce([yy - fy0, y1 - 1 - yy, xx - x0, x1 - 1 - xx]).astype(float)
        shade[fy0:y1, x0:x1] = 0.62 + 0.38 * np.clip(dist / 26.0, 0, 1)
    a *= shade[:, :, None]
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).save("assets/home/home_bg.png")

    # collision: everything that is not floor is solid (8-px grid, merged into rectangles)
    G = 8
    gw, gh = W // G, H // G
    walk = np.zeros((gh, gw), bool)

    def open_rect(x0, y0, x1, y1):
        walk[max(0, y0 // G):min(gh, (y1 + G - 1) // G), max(0, x0 // G):min(gw, (x1 + G - 1) // G)] = True

    for n, R in ROOMS.items():
        x0, y0, x1, y1 = px(R["t"])
        open_rect(x0, y0 + FACE - 6, x1, y1)
    for c in CORR:
        kind, x0, x1, y0, y1 = c
        if kind == "v":
            open_rect(x0, y0, x1, y1 + FACE)
        else:
            open_rect(x0 - RIM - 2, y0, x1 + RIM + 2, y1)
    open_rect(DOOR[0], DOOR[2], DOOR[1], DOOR[2] + 16)
    solid = []
    runs = {}
    for gy in range(gh):
        gx = 0
        while gx < gw:
            if not walk[gy, gx]:
                s = gx
                while gx < gw and not walk[gy, gx]:
                    gx += 1
                key = (s, gx)
                if key in runs and runs[key][3] == gy:
                    runs[key][3] = gy + 1
                else:
                    if key in runs:
                        solid.append(runs[key])
                    runs[key] = [s, gy, gx, gy + 1]
            else:
                gx += 1
        for key in list(runs):
            if runs[key][3] != gy + 1:
                solid.append(runs.pop(key))
    solid += list(runs.values())
    solid = [[a0 * G, b0 * G, (a1 - a0) * G, (b1 - b0) * G] for a0, b0, a1, b1 in solid]
    data = {"size": [W, H], "door": [(DOOR[0] + DOOR[1]) // 2, DOOR[2] - 10], "exit_y": DOOR[2] + 6, "solid": solid,
            "furn": FURN, "lights": lights, "rooms": floors}
    json.dump(data, open("assets/home/home.json", "w"))
    small = Image.open("assets/home/home_bg.png")
    small.save("/tmp/home_bg.png")
    print("solid rects", len(solid))


if __name__ == "__main__":
    main()
