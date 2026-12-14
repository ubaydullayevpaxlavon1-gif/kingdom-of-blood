# Higgsfield frames (1280x720, watermark bottom-right) -> assets/cine/<id>.jpg 1024x576, plus dialogue portraits
import sys, os
from PIL import Image
SRC = '/home/claude/grab/out'
DST = 'assets/cine'
for f in sorted(os.listdir(SRC)):
    if not f.endswith('.jpg') or f.startswith('pr_'):
        continue
    im = Image.open(os.path.join(SRC, f)).convert('RGB')
    im = im.crop((0, 0, 1180, 664)).resize((1024, 576), Image.LANCZOS)   # drop the watermark corner
    im.save(os.path.join(DST, f), quality=86, optimize=True)
    print(f, os.path.getsize(os.path.join(DST, f)))
PR = {'pr_king': ('o_king.jpg', (452, 28, 732, 348)), 'pr_kael': ('o_hood.jpg', (440, 40, 800, 451))}
for k, (f, box) in PR.items():
    p = os.path.join(SRC, f)
    if os.path.exists(p):
        Image.open(p).convert('RGB').crop(box).resize((112, 128), Image.LANCZOS).save(os.path.join(DST, k + '.jpg'), quality=90)
        print(k)
