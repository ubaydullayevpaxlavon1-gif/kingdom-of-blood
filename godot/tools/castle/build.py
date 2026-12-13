# Cut the LPC Castle Mega-Pack demo castle into y-sort layers for Kingdom of Blood.
import numpy as np, json
from PIL import Image
src = np.array(Image.open('tools/castle/castle_raw.png').convert('RGBA'))
H, W = src.shape[:2]
rgb = src[..., :3].astype(int)
def col(h): return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)])
bg = (np.abs(rgb - col('2f8136')).sum(-1) < 4) | (np.abs(rgb - col('307f36')).sum(-1) < 4)
src[bg, 3] = 0
# ground: dirt and grass-tuft colours inside the courtyard and the gate road
GROUND = ['b88751','c39753','ae764b','996b4a','6a4f37','523930','865e40','723e2a','4a2c27','4e322b','7d4d35','926c42','563e30',
          '499231','64a42c','006b46','004337','2f472c','593e34','624234']
gm = np.zeros((H, W), bool)
for h in GROUND: gm |= (np.abs(rgb - col(h)).sum(-1) < 3)
reg = np.zeros((H, W), bool)
reg[455:725, 190:520] = True      # inner courtyard
reg[840:, 180:530] = True         # road out of the gate
ground = gm & reg & ~bg
# open the main gate: the closed doors become a dark passage
gate = np.zeros((H, W), bool); gate[762:838, 334:404] = True
door_px = gate & ((np.abs(rgb - col('6c3536')).sum(-1) < 40) | (rgb.sum(-1) < 200) | (np.abs(rgb - col('664665')).sum(-1) < 40))
yy = np.arange(H)[:, None].repeat(W, 1)
shade = np.clip((yy - 762) / 76.0, 0, 1)
dark = np.stack([14 + 18 * shade, 10 + 12 * shade, 14 + 14 * shade], -1).astype(np.uint8)
src[door_px, :3] = dark[door_px]
def save(mask, name, box):
    out = np.zeros_like(src); out[mask] = src[mask]
    x0, y0, x1, y1 = box
    Image.fromarray(out[y0:y1, x0:x1]).save('assets/env/castle/%s.png' % name)
    return [x0, y0, x1, y1]
import os; os.makedirs('assets/env/castle', exist_ok=True)
walls = ~bg & ~ground
L = {}
m = np.zeros((H, W), bool); m[:540, :] = True
L['rear'] = save(walls & m, 'rear', (0, 0, W, 540))
m = np.zeros((H, W), bool); m[535:, :196] = True
L['ltower'] = save(walls & m, 'ltower', (0, 535, 196, H))
m = np.zeros((H, W), bool); m[535:, 516:] = True
L['rtower'] = save(walls & m, 'rtower', (516, 535, W, H))
m = np.zeros((H, W), bool); m[540:, 196:516] = True
L['front'] = save(walls & m, 'front', (196, 540, 516, H))
L['ground'] = save(ground, 'ground', (0, 0, W, H))
json.dump({'size': [W, H], 'layers': L}, open('assets/env/castle/castle.json', 'w'))
full = src.copy(); Image.fromarray(full).save('/tmp/castle_full.png')
print(L)
