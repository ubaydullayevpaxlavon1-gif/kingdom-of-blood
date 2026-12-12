"""Compose the house interiors (assets/interiors/<zone>_<kind>_<n>.png + interiors.json + windows.json)
from the AI-painted furniture in assets/interiors/furn/*.png.

Room: 480x300. Back wall face 0..40 (stone, timber beam, windows), side walls 18 px, front wall from
y=212 with the door gap at x 226..254, dark plank floor in between. Furniture is laid out per house
kind (cottage / manor / chapel) and nudged by a seeded shuffle so every room differs.
The json keeps the layout the game already reads: hb = solid boxes, ly = named items (lights, chest).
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

ZONES = {
    "town": dict(stone=(78, 74, 72), mortar=(44, 40, 40), plank=(74, 52, 36), beam=(46, 32, 24)),
    "forest": dict(stone=(62, 66, 58), mortar=(34, 38, 32), plank=(66, 48, 34), beam=(40, 30, 22)),
    "snow": dict(stone=(96, 102, 112), mortar=(58, 62, 72), plank=(84, 66, 50), beam=(52, 40, 32)),
    "high": dict(stone=(84, 82, 80), mortar=(48, 46, 46), plank=(76, 56, 40), beam=(48, 36, 28)),
    "swamp": dict(stone=(60, 64, 50), mortar=(34, 38, 28), plank=(60, 50, 36), beam=(38, 32, 22)),
    "hollow": dict(stone=(62, 56, 72), mortar=(36, 32, 44), plank=(58, 44, 46), beam=(36, 28, 32)),
    "desert": dict(stone=(140, 112, 80), mortar=(96, 74, 52), plank=(100, 74, 48), beam=(70, 50, 34)),
    "lava": dict(stone=(56, 48, 48), mortar=(30, 24, 24), plank=(58, 40, 32), beam=(36, 24, 20)),
    "sunken": dict(stone=(62, 80, 82), mortar=(36, 48, 50), plank=(60, 56, 46), beam=(38, 36, 30)),
    "blood": dict(stone=(76, 56, 56), mortar=(42, 28, 28), plank=(68, 44, 36), beam=(42, 26, 22)),
    "capital": dict(stone=(92, 90, 88), mortar=(54, 52, 52), plank=(82, 58, 40), beam=(52, 36, 28)),
}


def jit(c, r, k):
    f = 1.0 + r.randint(-k, k) / 100.0
    return tuple(int(max(0, min(255, v * f))) for v in c)


def room_base(z, r):
    P = ZONES[z]
    im = Image.new("RGB", (W, H), (8, 8, 10))
    d = ImageDraw.Draw(im)
    # plank floor: horizontal boards 8 px tall, staggered joints, nail dots, grain streaks
    for y in range(FLOOR_Y, FRONT_Y, 8):
        x = 18 - r.randint(0, 40)
        while x < 462:
            L = r.randint(40, 96)
            c = jit(P["plank"], r, 9)
            if x + L - 1 < 18:
                x += L
                continue
            d.rectangle([max(18, x), y, min(461, x + L - 1), y + 7], fill=c)
            d.line([max(18, x), y + 7, min(461, x + L - 1), y + 7], fill=tuple(int(v * 0.55) for v in c))
            for _ in range(2):
                gy = y + r.randint(1, 6)
                gx = x + r.randint(0, L)
                d.line([max(18, gx), gy, min(461, gx + r.randint(6, 20)), gy], fill=tuple(int(v * 0.82) for v in c))
            if x > 18:
                d.line([x, y, x, y + 7], fill=tuple(int(v * 0.5) for v in c))
                d.point([(x + 2, y + 2), (x + 2, y + 5)], fill=(30, 26, 24))
            x += L
    # back wall face: stone blocks, a dark beam on top and a skirting board
    for y in range(0, FLOOR_Y, 8):
        off = (y // 8) % 2 * 9
        for x in range(-off, W, 18):
            c = jit(P["stone"], r, 8)
            d.rectangle([x, y, x + 16, y + 6], fill=c)
            d.line([x, y, x + 16, y], fill=tuple(min(255, int(v * 1.18)) for v in c))
        d.line([0, y + 7, W, y + 7], fill=P["mortar"])
    d.rectangle([0, 0, W, 5], fill=P["beam"])
    d.line([0, 5, W, 5], fill=(18, 14, 12))
    for x in range(30, W, 90):   # timber posts
        d.rectangle([x, 0, x + 5, FLOOR_Y - 1], fill=P["beam"])
        d.line([x, 0, x, FLOOR_Y], fill=tuple(min(255, int(v * 1.3)) for v in P["beam"]))
    d.rectangle([18, FLOOR_Y - 4, 461, FLOOR_Y - 1], fill=tuple(int(v * 0.7) for v in P["beam"]))
    # side walls and front wall seen from above
    top = tuple(int(v * 0.42) for v in P["stone"])
    d.rectangle([0, 0, 17, H], fill=top)
    d.rectangle([462, 0, W, H], fill=top)
    d.rectangle([0, FRONT_Y, W, 240], fill=top)
    d.line([18, FLOOR_Y, 18, FRONT_Y], fill=(12, 10, 10))
    d.line([461, FLOOR_Y, 461, FRONT_Y], fill=(12, 10, 10))
    d.line([18, FRONT_Y, 461, FRONT_Y], fill=tuple(int(v * 0.7) for v in P["stone"]))
    # the doorway: threshold and a dark opening onto the night
    d.rectangle([DOOR[0], FRONT_Y, DOOR[1], 240], fill=tuple(int(v * 0.8) for v in P["plank"]))
    d.rectangle([DOOR[0] - 3, FRONT_Y - 2, DOOR[0] - 1, 240], fill=P["beam"])
    d.rectangle([DOOR[1] + 1, FRONT_Y - 2, DOOR[1] + 3, 240], fill=P["beam"])
    # windows in the back wall
    wins = []
    xs = r.sample([70, 130, 300, 360, 410], r.randint(1, 3))
    for x in sorted(xs):
        d.rectangle([x - 1, 11, x + 15, 33], fill=P["beam"])
        d.rectangle([x + 1, 13, x + 13, 31], fill=(26, 34, 52))
        d.line([x + 7, 13, x + 7, 31], fill=P["beam"])
        d.line([x + 1, 22, x + 13, 22], fill=P["beam"])
        d.point([(x + 3, 15), (x + 10, 24)], fill=(70, 86, 120))
        wins.append([x, x + 14])
    a = np.asarray(im).astype(float)
    # ambient occlusion: the floor darkens towards the walls
    yy, xx = np.mgrid[0:H, 0:W]
    fl = (yy >= FLOOR_Y) & (yy < FRONT_Y) & (xx >= 18) & (xx < 462)
    dist = np.minimum.reduce([yy - FLOOR_Y, FRONT_Y - yy, xx - 18, 462 - xx]).astype(float)
    ao = 0.62 + 0.38 * np.clip(dist / 28.0, 0, 1)
    a[fl] *= ao[fl][:, None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8)).convert("RGBA"), wins


LAYOUT = {
    # (sprite, centre x, bottom y, optional group)
    "cottage": [("rug", 200, 160, 0), ("fireplace", 120, 66, 0), ("bed", 60, 118, 0), ("table", 200, 150, 0),
                ("chest", 56, 158, 1), ("barrels", 430, 100, 1), ("candelabra", 32, 196, 1), ("candelabra", 448, 150, 1),
                ("crates", 420, 206, 1), ("wardrobe", 380, 66, 1), ("bookshelf", 320, 66, 1), ("chair", 300, 160, 1),
                ("potions", 330, 206, 2), ("cauldron", 360, 160, 2), ("weaponrack", 260, 66, 3), ("anvil", 370, 160, 3)],
    "manor": [("rug", 240, 166, 0), ("fireplace", 240, 66, 0), ("bookshelf", 130, 66, 0), ("bookshelf", 174, 66, 0),
              ("wardrobe", 330, 66, 0), ("bed", 64, 120, 0), ("table", 240, 156, 0), ("chest", 60, 160, 0),
              ("weaponrack", 420, 66, 1), ("candelabra", 32, 200, 0), ("candelabra", 448, 200, 0), ("candelabra", 200, 78, 1),
              ("potions", 410, 140, 1), ("barrels", 430, 206, 1), ("chair", 330, 160, 1), ("crates", 370, 206, 1)],
    "chapel": [("rug", 240, 190, 0), ("altar", 240, 74, 0), ("candelabra", 196, 76, 0), ("candelabra", 284, 76, 0),
               ("bookshelf", 60, 66, 0), ("bookshelf", 420, 66, 0), ("chair", 176, 126, 0), ("chair", 208, 126, 0),
               ("chair", 272, 126, 0), ("chair", 304, 126, 0), ("chair", 176, 168, 0), ("chair", 304, 168, 0),
               ("candelabra", 32, 200, 0), ("candelabra", 448, 200, 0), ("chest", 420, 130, 1), ("potions", 64, 140, 1)],
}
LYNAME = {"fireplace": "fireplace", "candelabra": "candelab", "chest": "chest2", "cauldron": "hearth", "anvil": "anvil"}


def build(z, kind, n, sprites):
    r = random.Random(hash((z, kind, n)) & 0xffffffff)
    im, wins = room_base(z, r)
    hb, ly = [], []
    items = []
    for nm, cx, by, opt in LAYOUT[kind]:
        if opt == 1 and r.random() < 0.3:
            continue
        if opt == 2 and z not in ("swamp", "hollow", "blood") and r.random() < 0.85:
            continue    # witch things only now and then outside the cursed lands
        if opt == 3 and r.random() < 0.6:
            continue
        sp = sprites[nm]
        if n and nm not in ("rug", "fireplace", "altar"):
            cx += r.randint(-10, 10)
        flip = nm in ("chair", "bed", "barrels", "crates", "anvil") and r.random() < 0.5
        x = int(cx - sp.width / 2)
        y = int(by - sp.height)
        items.append((by if nm != "rug" else -1, nm, x, y, sp.transpose(Image.FLIP_LEFT_RIGHT) if flip else sp))
    for _, nm, x, y, sp in sorted(items, key=lambda t: t[0]):
        if nm != "rug":
            # soft contact shadow under the piece so it stands on the boards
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
        ly.append([LYNAME.get(nm, nm), x, y])
    return im.convert("RGB"), hb, ly, wins


def main():
    sprites = {os.path.splitext(f)[0]: Image.open(os.path.join(FURN, f)).convert("RGBA") for f in os.listdir(FURN) if f.endswith(".png")}
    old = json.load(open(os.path.join(OUT, "interiors.json")))
    data, winsd = {}, {}
    for key in old:
        z, kind, n = key.split("_")
        im, hb, ly, wins = build(z, kind, int(n), sprites)
        im.save(os.path.join(OUT, key + ".png"))
        data[key] = {"hb": hb, "ly": ly}
        winsd[key] = wins
    json.dump(data, open(os.path.join(OUT, "interiors.json"), "w"))
    json.dump(winsd, open(os.path.join(OUT, "windows.json"), "w"))
    print(len(data), "rooms")


if __name__ == "__main__":
    main()
