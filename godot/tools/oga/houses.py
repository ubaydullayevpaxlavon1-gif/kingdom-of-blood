import numpy as np, json, os
from PIL import Image, ImageDraw
R = '/home/claude/oga_raw/'
ht = Image.open(R + 'oga_thatched-roof.png').convert('RGBA')
hc = Image.open(R + 'oga_cottage.png').convert('RGBA')
hs = Image.open(R + 'oga_desert_house_exterior_01_0.png').convert('RGBA')
sw = Image.open(R + 'oga_dead-swamp-v4.png').convert('RGBA')

def trim(im):
    bb = im.getbbox(); return im.crop(bb) if bb else im

ROOF_HIP = {'y': (87, 0, 204, 106), 'b': (87, 224, 204, 330)}
ROOF_GAB = {'y': (311, 17, 428, 126), 'b': (311, 241, 428, 350)}
WALL = {'y': 0, 'w': 128, 's': 256}       # panel row offsets (yellow, white, stone)
PANEL_X = [0, 96, 288]          # 3-tile panels (some are 2 wide)

def door(h=26, w=16, wood=(92, 58, 34)):
    im = Image.new('RGBA', (w + 4, h + 2), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w + 3, h + 1], fill=(40, 26, 16, 255))                      # frame
    d.rectangle([2, 2, w + 1, h + 1], fill=wood + (255,))
    for x in range(2 + 3, w + 1, 4):
        d.line([x, 2, x, h + 1], fill=(int(wood[0] * .7), int(wood[1] * .7), int(wood[2] * .7), 255))
    d.line([2, 2, w + 1, 2], fill=(30, 20, 12, 255))
    d.line([2, h // 2, w + 1, h // 2], fill=(52, 34, 20, 255))                       # iron band
    d.rectangle([w - 2, h // 2 + 2, w - 1, h // 2 + 3], fill=(200, 160, 70, 255))     # ring
    # arched top
    for i in range(3):
        d.point([(2 + i, 2 + (2 - i)), (w + 1 - i, 2 + (2 - i))], fill=(40, 26, 16, 255))
    return im

WIN = hs.crop((392, 162, 408, 190))      # small leaded window (16x28)
WIN2 = hs.crop((422, 162, 442, 187))

def wall_strip(row_y, panels, hgt):
    """concatenate wall panels (each 96 wide) and take the bottom `hgt` rows of the 3-tile panel"""
    parts = [hc.crop((x, row_y + 96 - hgt, x + 96, row_y + 96)) for x in panels]
    W = 96 * len(parts); im = Image.new('RGBA', (W, hgt))
    for i, p in enumerate(parts): im.alpha_composite(p, (96 * i, 0))
    return im

def hip_house(roof='y', wall='y', panel=0, wall_h=74, wins=2, seed=0):
    roofim = ht.crop(ROOF_HIP[roof])
    wl = wall_strip(WALL[wall], [PANEL_X[panel]], wall_h)
    W = 124; ov = 18
    H = roofim.height + wall_h - ov
    im = Image.new('RGBA', (W, H + 2))
    wx = (W - wl.width) // 2
    wy = roofim.height - ov
    im.alpha_composite(wl, (wx, wy))
    dr = door()
    dx = W // 2 - dr.width // 2 + (0 if seed % 2 == 0 else 22)
    im.alpha_composite(dr, (dx, wy + wall_h - dr.height))
    win = []
    for k in range(wins):
        x = wx + 10 + k * (wl.width - 36)
        if abs(x + 8 - (dx + dr.width // 2)) < 20: continue
        im.alpha_composite(WIN, (x, wy + 14)); win.append((x + 8, wy + 28))
    im.alpha_composite(roofim, ((W - roofim.width) // 2, 0))
    smoke = None
    if seed % 3 != 2:
        cx = 84 if seed % 2 == 0 else 30
        chimney(im, cx, 14); smoke = (cx + 5, 6)
    return im, dict(door=dx + dr.width // 2, base=wy + wall_h, wins=win, smoke=smoke)

def chimney(im, x, y):
    d = ImageDraw.Draw(im)
    d.rectangle([x, y, x + 10, y + 20], fill=(74, 66, 62, 255), outline=(28, 24, 24, 255))
    for yy in range(y + 4, y + 20, 5):
        d.line([x + 1, yy, x + 9, yy], fill=(52, 46, 44, 255))
        o = 3 if (yy // 5) % 2 else 6
        d.line([x + o, yy - 4, x + o, yy], fill=(52, 46, 44, 255))
    d.rectangle([x - 1, y - 2, x + 11, y + 1], fill=(44, 38, 36, 255), outline=(24, 20, 20, 255))
    d.rectangle([x + 2, y - 1, x + 8, y], fill=(16, 12, 12, 255))

def gable_house(roof='y', wall='y', panel=1, wall_h=64, seed=0):
    roofim = ht.crop(ROOF_GAB[roof])
    tri = hc.crop((96, WALL[wall] + 96, 192, WALL[wall] + 128))     # gable triangle (96x32)
    wl = wall_strip(WALL[wall], [PANEL_X[panel]], wall_h)
    W = 124
    rw, rh = roofim.size
    # the chevron's inner apex sits ~38px under its top; the triangle fills the V, the wall runs below
    ty = 40
    H = ty + 30 + wall_h
    im = Image.new('RGBA', (W, max(H, rh) + 2))
    wx = (W - 96) // 2
    im.alpha_composite(tri, (wx, ty))
    im.alpha_composite(wl, (wx, ty + 30))
    dr = door()
    dx = W // 2 - dr.width // 2
    im.alpha_composite(dr, (dx, ty + 30 + wall_h - dr.height))
    im.alpha_composite(WIN2, (wx + 38, ty + 6)) if False else None
    win = []
    for x in (wx + 8, wx + 96 - 24):
        im.alpha_composite(WIN, (x, ty + 30 + 12)); win.append((x + 8, ty + 30 + 26))
    im.alpha_composite(roofim, ((W - rw) // 2, 0))
    return im, dict(door=dx + dr.width // 2, base=ty + 30 + wall_h, wins=win)

if __name__ == '__main__':
    outs = [hip_house('y', 'y', 0)[0], hip_house('b', 'w', 2, seed=1)[0], hip_house('b', 's', 0)[0], gable_house('y', 'w', 1)[0], gable_house('b', 's', 2)[0]]
    W = sum(o.width + 8 for o in outs); H = max(o.height for o in outs)
    S = Image.new('RGBA', (W, H), (60, 70, 55, 255)); x = 0
    for o in outs: S.alpha_composite(o, (x, H - o.height)); x += o.width + 8
    S.resize((W * 2, H * 2), Image.NEAREST).save('/tmp/h1.png')

def hjoin(parts):
    W = sum(p.width for p in parts); H = max(p.height for p in parts)
    im = Image.new('RGBA', (W, H)); x = 0
    for p in parts: im.alpha_composite(p, (x, 0)); x += p.width
    return im

def vjoin(parts):
    W = max(p.width for p in parts); H = sum(p.height for p in parts)
    im = Image.new('RGBA', (W, H)); y = 0
    for p in parts: im.alpha_composite(p, ((W - p.width) // 2, y)); y += p.height
    return im

def rs(im, k):
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)

def harden(im):
    a = np.asarray(im).copy()
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    return Image.fromarray(a)

def stone_manor(keep=110, k=0.72, door_kind=21):
    roof = hs.crop((12, 15, 372, 199))
    _a = np.asarray(roof).copy(); _a[:20, 330:] = 0; roof = Image.fromarray(_a)
    roof = hjoin([roof.crop((0, 0, keep, roof.height)), roof.crop((roof.width - keep, 0, roof.width, roof.height))])
    roof = vjoin([roof.crop((0, 0, roof.width, 62)), roof.crop((0, 118, roof.width, roof.height))])
    wall = hs.crop((0, 224, 330, 352))
    wall = hjoin([wall.crop((0, 0, keep - 6, wall.height)), wall.crop((wall.width - keep + 6, 0, wall.width, wall.height))])
    wall = wall.crop((0, 30, wall.width, wall.height))
    dr = hs.crop((261, 434, 345, 512)) if door_kind == 21 else hs.crop((145, 418, 239, 512))
    dr = rs(dr, 0.62 / k)
    wy = roof.height - 22
    im = Image.new('RGBA', (roof.width, wy + wall.height))
    im.alpha_composite(wall, ((roof.width - wall.width) // 2, wy))
    dx = roof.width // 2 - dr.width // 2
    im.alpha_composite(dr, (dx, wy + wall.height - dr.height))
    wins = []
    for wxp in ((roof.width - wall.width) // 2 + 34, (roof.width + wall.width) // 2 - 34 - 20):
        im.alpha_composite(WIN2, (wxp, wy + 30)); wins.append((wxp + 10, wy + 42))
    im.alpha_composite(roof, (0, 0))
    out = harden(rs(im, k))
    return out, dict(door=round((dx + dr.width / 2) * k), base=round((wy + wall.height) * k), wins=[(round(x * k), round(y * k)) for x, y in wins])

def swamp_hut(k=0.62, bamboo=False):
    wall = sw.crop((0, 126, 96, 222)) if bamboo else sw.crop((0, 32, 96, 125))
    wall = hjoin([wall, wall.crop((0, 0, 40, wall.height))])
    roof = sw.crop((22, 229, 170, 364))
    dr = rs(sw.crop((160, 137, 224, 224)), 0.72)
    stl = sw.crop((266, 0, 395, 118))
    W = max(roof.width, wall.width) + 8
    wy = roof.height - 40
    H = wy + wall.height + 18
    im = Image.new('RGBA', (W, H))
    # stilts below the floor
    d = ImageDraw.Draw(im)
    for sx in (10, W // 2 - 3, W - 16):
        d.rectangle([sx, wy + wall.height - 4, sx + 5, H - 1], fill=(58, 44, 30, 255), outline=(30, 22, 14, 255))
    d.rectangle([4, wy + wall.height - 6, W - 5, wy + wall.height + 2], fill=(84, 64, 42, 255), outline=(34, 24, 16, 255))
    im.alpha_composite(wall, ((W - wall.width) // 2, wy))
    dx = W // 2 - dr.width // 2 + 10
    im.alpha_composite(dr, (dx, wy + wall.height - dr.height - 4))
    lat = sw.crop((97, 160, 125, 191))
    im.alpha_composite(lat, ((W - wall.width) // 2 + 12, wy + 24))
    im.alpha_composite(roof, ((W - roof.width) // 2, 0))
    out = harden(rs(im, k))
    return out, dict(door=round((dx + dr.width / 2) * k), base=round(H * k), wins=[(round(((W - wall.width) // 2 + 26) * k), round((wy + 40) * k))])


def grade(im, sat=0.72, mul=(0.84, 0.8, 0.82), lift=0.0, gamma=1.12):
    a = np.asarray(im).astype(np.float32) / 255.0
    rgb = a[..., :3]
    l = (rgb * [0.3, 0.59, 0.11]).sum(-1, keepdims=True)
    rgb = l + (rgb - l) * sat
    rgb = np.clip(rgb * mul, 0, 1) ** gamma + lift
    a[..., :3] = np.clip(rgb, 0, 1)
    return Image.fromarray((a * 255).round().astype(np.uint8))
