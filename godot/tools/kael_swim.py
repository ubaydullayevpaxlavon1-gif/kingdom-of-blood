"""Bake Kael's swim sheet: assets/hero/kael_swim.png (+ _white).

Rows: 0 south, 1 east (mirror for west), 2 north.  8 frames of a breaststroke cycle,
51 px cells aligned with kael_pl.png (feet row 42, centre column 25).
Upper body comes from the idle cell, the legs from the walk cycle (a flutter kick),
the arms are drawn per frame.  The game shows everything below WL tinted as under water.
"""
import math
from PIL import Image, ImageDraw

C = 51
WL = 22          # waterline row inside the cell
SRC = "assets/hero/kael_pl.png"
OUT = "assets/hero/kael_swim.png"

OL = (10, 10, 14, 255)
S0 = (74, 78, 90, 255)
S1 = (132, 138, 152, 255)
S2 = (198, 204, 214, 255)
GL = (54, 38, 28, 255)
GL2 = (92, 66, 46, 255)

sheet = Image.open(SRC).convert("RGBA")


def cell(col, row):
    return sheet.crop((col * C, row * C, (col + 1) * C, (row + 1) * C))


def stroke(d, pts, w):
    """Thick polyline of pixels."""
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / max(1, n)
            x = round(x0 + (x1 - x0) * t)
            y = round(y0 + (y1 - y0) * t)
            d.rectangle([x - w // 2, y - w // 2, x - w // 2 + w - 1, y - w // 2 + w - 1], fill=d._c)


def arm(im, sh, el, ha):
    """Shoulder -> elbow -> hand, outlined steel with a leather gauntlet."""
    d = ImageDraw.Draw(im)
    d._c = OL
    stroke(d, [sh, el, ha], 4)
    d._c = S0
    stroke(d, [sh, el, ha], 2)
    d._c = S1
    stroke(d, [sh, el], 1)
    d._c = S2
    stroke(d, [sh, ((sh[0] + el[0]) / 2, (sh[1] + el[1]) / 2)], 1)
    hx, hy = round(ha[0]), round(ha[1])
    d.rectangle([hx - 2, hy - 2, hx + 1, hy + 1], fill=OL)
    d.rectangle([hx - 1, hy - 1, hx, hy], fill=GL)
    d.point((hx - 1, hy - 1), fill=GL2)


def body(row, f, bob):
    """Idle upper body over the walk-cycle legs, shifted by the bob."""
    up = cell(11, row)
    lo = cell(f % 8, row)
    im = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    im.paste(lo.crop((0, WL - 2, C, C)), (0, WL - 2 + bob))
    top = up.crop((0, 0, C, WL + 1))
    im.alpha_composite(top, (0, bob))
    return im


# breaststroke key poses: (hand dx, hand dy, elbow dx, elbow dy) relative to the shoulder
# frames: 0 gather, 1-2 glide forward, 3-4 sweep out, 5-6 pull in, 7 gather
BOB = [0, 1, 1, 0, 0, -1, -1, 0]


def south(f):
    im = body(0, f, BOB[f])
    b = BOB[f]
    pose = [(-5, 6, 1, 3), (-5, 9, 0, 5), (-6, 12, -1, 7), (3, 9, 4, 4),
            (8, 5, 6, 2), (5, 1, 6, -1), (0, 2, 4, 0), (-3, 5, 2, 2)][f]
    for s in (-1, 1):
        sh = (25 + s * 7, 18 + b)
        hx, hy, ex, ey = pose
        arm(im, sh, (sh[0] + s * ex, sh[1] + ey), (sh[0] + s * hx, sh[1] + hy))
    return im


def north(f):
    im = body(2, f, BOB[f])
    b = BOB[f]
    # seen from behind: "forward" is up the screen, past the hood
    pose = [(-4, -2, 2, -1), (-5, -8, 1, -5), (-6, -12, 1, -7), (2, -8, 5, -4),
            (7, -3, 7, -2), (5, 2, 6, 1), (1, 1, 4, 1), (-3, -1, 2, 0)][f]
    for s in (-1, 1):
        sh = (27 + s * 8, 18 + b)
        hx, hy, ex, ey = pose
        arm(im, sh, (sh[0] + s * ex, sh[1] + ey), (sh[0] + s * hx, sh[1] + hy))
    return im


def east(f):
    im = body(1, f, BOB[f])
    b = BOB[f]
    sh = (31, 18 + b)
    # near arm: reach forward along the surface, sweep down and back, recover past the chest
    pose = [(4, 4, 3, 1), (9, 5, 5, 2), (13, 5, 7, 2), (10, 9, 6, 5),
            (3, 10, 4, 6), (-2, 7, 1, 4), (-1, 3, 2, 1), (2, 3, 3, 1)][f]
    hx, hy, ex, ey = pose
    arm(im, sh, (sh[0] + ex, sh[1] + ey), (sh[0] + hx, sh[1] + hy))
    return im


def build():
    out = Image.new("RGBA", (C * 8, C * 3), (0, 0, 0, 0))
    for f in range(8):
        out.alpha_composite(south(f), (f * C, 0))
        out.alpha_composite(east(f), (f * C, C))
        out.alpha_composite(north(f), (f * C, 2 * C))
    out.save(OUT)
    wh = out.copy()
    px = wh.load()
    for y in range(wh.height):
        for x in range(wh.width):
            if px[x, y][3]:
                px[x, y] = (255, 255, 255, px[x, y][3])
    wh.save(OUT.replace(".png", "_white.png"))
    big = Image.new("RGBA", out.size, (34, 82, 104, 255))
    big.alpha_composite(out)
    d = ImageDraw.Draw(big)
    for r in range(3):
        d.line([(0, r * C + WL), (big.width, r * C + WL)], fill=(200, 240, 255, 120))
    big.resize((big.width * 4, big.height * 4), Image.NEAREST).save("/tmp/pl/swim_preview.png")


if __name__ == "__main__":
    build()
