"""Bake the interactive tall-grass tufts: assets/env/tufts.png.
Rows: 0 town (fresh green), 1 forest (deep teal), 2 highlands (dry ochre), 3 swamp (olive).
6 variants per row, 16x20 cells, root at the bottom centre (8, 19).
Each tuft is a fan of single-pixel blades: back blades dark, front blades lit, tips pale,
a dark base so the clump sits in its own shade."""
import math
import random
from PIL import Image

CW, CH = 16, 20
PAL = [
    [(22, 40, 26), (38, 66, 36), (58, 94, 46), (86, 124, 58), (128, 158, 82)],
    [(14, 30, 28), (24, 50, 42), (38, 72, 54), (58, 98, 70), (92, 132, 92)],
    [(46, 38, 22), (78, 66, 36), (112, 96, 52), (146, 128, 72), (186, 168, 108)],
    [(26, 32, 18), (44, 54, 28), (64, 78, 36), (90, 104, 50), (128, 140, 74)],
]


def tuft(pal, seed):
    r = random.Random(seed)
    im = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    px = im.load()
    n = r.randint(8, 12)
    blades = []
    for i in range(n):
        x0 = 8 + r.uniform(-4.5, 4.5)
        h = r.uniform(9, 17) * (1.0 - abs(x0 - 8) / 14)
        lean = (x0 - 8) * r.uniform(0.25, 0.6) + r.uniform(-1.5, 1.5)
        depth = r.random()          # 0 back .. 1 front
        blades.append((depth, x0, h, lean))
    blades.sort()
    for depth, x0, h, lean in blades:
        steps = int(h * 2) + 1
        for s in range(steps + 1):
            f = s / steps
            x = x0 + lean * f * f
            y = 19 - h * f
            xi, yi = int(round(x)), int(round(y))
            if not (0 <= xi < CW and 0 <= yi < CH):
                continue
            # shade: base dark, brighter up the blade and towards the front
            k = 0.15 + 0.55 * f + 0.45 * depth
            if f > 0.85:
                k += 0.35
            c = pal[max(0, min(4, int(k * 3.2)))]
            px[xi, yi] = c + (255,)
    # dark root band
    for x in range(3, 13):
        for y in (18, 19):
            if px[x, y][3]:
                px[x, y] = pal[0] + (255,)
    # outline: dark pixel left/right of every blade pixel where empty (keeps it readable on grass)
    out = im.copy()
    po = out.load()
    for y in range(CH):
        for x in range(CW):
            if px[x, y][3] == 0:
                for dx in (-1, 1):
                    xx = x + dx
                    if 0 <= xx < CW and px[xx, y][3] and y > 6 and r.random() < 0.35:
                        po[x, y] = (10, 16, 12, 160)
                        break
    return out


def main():
    sheet = Image.new("RGBA", (CW * 6, CH * 4), (0, 0, 0, 0))
    for row, pal in enumerate(PAL):
        for v in range(6):
            sheet.alpha_composite(tuft(pal, row * 101 + v * 7 + 3), (v * CW, row * CH))
    sheet.save("assets/env/tufts.png")
    big = Image.new("RGBA", sheet.size, (60, 90, 50, 255))
    big.alpha_composite(sheet)
    big.resize((sheet.width * 6, sheet.height * 6), Image.NEAREST).save("/tmp/tufts_preview.png")


if __name__ == "__main__":
    main()
