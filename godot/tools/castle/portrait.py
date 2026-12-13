import sys
from PIL import Image
n, p = sys.argv[1], sys.argv[2]
im = Image.open(p).convert('RGBA'); bb = im.getbbox(); cx = (bb[0] + bb[2]) // 2
im.crop((cx - 15, bb[1] - 1, cx + 15, bb[1] + 29)).save('assets/portraits/pl_%s.png' % n)
