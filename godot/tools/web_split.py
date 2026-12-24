"""Cuts the exported web build into parts that arrive in the order they are needed, and writes the page around them.
   python3 tools/web_split.py <export dir with index.*> <site dir>
Every file is named after its contents, so browsers and the CDN may keep it for ever; only index.html is asked for anew.
Everything is stored already compressed (brotli, see vercel.json) - nothing is squeezed on the way."""
import sys, os, re, json, struct, hashlib, shutil, collections
import brotli
from concurrent.futures import ThreadPoolExecutor
SRC, OUT = sys.argv[1:3]

def read(path):
    b = open(path, 'rb').read(); head = b[:24]; base, diroff = struct.unpack('<QQ', b[24:40])
    p = diroff; n, = struct.unpack('<I', b[p:p + 4]); p += 4; E = {}
    for _ in range(n):
        l, = struct.unpack('<I', b[p:p + 4]); p += 4; s = b[p:p + l].rstrip(b'\0').decode(); p += l
        o, z = struct.unpack('<QQ', b[p:p + 16]); p += 16; md = b[p:p + 16]; p += 16; fl, = struct.unpack('<I', b[p:p + 4]); p += 4
        assert hashlib.md5(b[base + o:base + o + z]).digest() == md, s
        E[s] = (b[base + o:base + o + z], md, fl)
    return head, E

def write(head, E):
    base = 112; body = bytearray(); D = bytearray(struct.pack('<I', len(E)))
    for s, (d, md, fl) in E.items():
        while len(body) % 16: body.append(0)
        n = s.encode(); n += b'\0' * (-len(n) % 4)
        D += struct.pack('<I', len(n)) + n + struct.pack('<QQ', len(body), len(d)) + md + struct.pack('<I', fl); body += d
    while len(body) % 16: body.append(0)
    return head + struct.pack('<QQ', base, base + len(body)) + b'\0' * (base - 40) + bytes(body) + bytes(D)

def part(o):
    """o = the source path of a file: which part it travels in"""
    if o in ('assets/art/menu_bg.png', 'assets/art/menu_mask.png', 'assets/art/crest.png', 'assets/texts.json'): return 0
    if re.match(r'assets/audio/sfx/(ui|confirm)(_\d)?\.', o): return 0
    if not o.startswith(('assets/', 'world/')) or o.startswith('assets/fonts/'): return 0
    if o.startswith(('assets/cine/', 'assets/art/')) or o == 'assets/cpic.json': return 1
    if re.match(r'assets/audio/(vo/en_kq\d|music/(hollow|explore)\.|sfx/(thunder|bell)(_\d)?\.)', o): return 1
    if re.match(r'assets/audio/(sfx/(fire_loop|bell_far|crowd_loop|whisper|heartbeat)|music/motif_)', o): return 2
    if o.startswith(('assets/audio/sfx/', 'assets/audio/music/')): return 3
    if o.startswith(('assets/audio/', 'assets/fx/')): return 4
    return 2

head, E = read(f'{SRC}/index.pck'); src = {}
for s, (d, _, _) in E.items():
    if s.endswith('.import'):
        for m in re.findall(rb'path[^=\n]*="res://([^"]+)"', d): src[m.decode()] = s[:-7]
P = [dict() for _ in range(5)]
for s, v in E.items():
    o = src.get(s, s); o = o[:-7] if o.endswith('.import') else o; o = o[:-6] if o.endswith('.remap') else o
    P[part(o)][s] = v
assert sum(map(len, P)) == len(E)

G = f'{OUT}/g'; shutil.rmtree(G, ignore_errors=True); os.makedirs(G)
def put(name, ext, data, q):
    h = hashlib.sha256(data).hexdigest()[:12]; f = f'g/{name}-{h}{ext}'
    c = brotli.compress(data, quality=q, lgwin=24); open(f'{OUT}/{f}', 'wb').write(c); return f, len(data), len(c)
wasm = open(f'{SRC}/index.wasm', 'rb').read(); eh = hashlib.sha256(wasm + open(f'{SRC}/index.js', 'rb').read()).hexdigest()[:12]
ed = f'g/e-{eh}'; os.makedirs(f'{OUT}/{ed}')
for f in ('index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js'): shutil.copy(f'{SRC}/{f}', f'{OUT}/{ed}/{f}')
cache = f'/tmp/{eh}.wasm.br'
if not os.path.exists(cache): open(cache, 'wb').write(brotli.compress(wasm, quality=11, lgwin=24))
shutil.copy(cache, f'{OUT}/{ed}/index.wasm'); wz = os.path.getsize(cache)
with ThreadPoolExecutor(2) as T: R = list(T.map(lambda i: put(f'p{i}', '.pck', write(head, P[i]), 9), range(5)))
for i, (f, a, c) in enumerate(R): print(f'part {i}: {len(P[i]):5d} files {a/1e6:6.2f} MB -> {c/1e6:6.2f} MB on the line')
print(f'engine: {len(wasm)/1e6:.2f} -> {wz/1e6:.2f} MB   first screen {(wz+R[0][2])/1e6:.2f} MB')
page = open(os.path.join(os.path.dirname(__file__), 'web_shell.html')).read()
cfg = {"args": [], "canvasResizePolicy": 2, "emscriptenPoolSize": 8, "ensureCrossOriginIsolationHeaders": True, "executable": f"{ed}/index", "mainPack": R[0][0], "experimentalVK": False,
       "fileSizes": {R[0][0]: R[0][1], f"{ed}/index.wasm": len(wasm)}, "focusCanvas": True, "gdextensionLibs": [], "godotPoolSize": 4}
old = re.search(r'const GODOT_CONFIG = (\{.*?\});\n', open(f'{SRC}/index.html').read()); full = json.loads(old[1]); full.update(cfg)
page = page.replace('$ENGINE', ed).replace('$P0', R[0][0]).replace('$CONFIG', json.dumps(full)).replace('$PARTS', json.dumps([{'u': f, 'n': a} for f, a, c in R[1:]])).replace('$P0', R[0][0])
FILES = ['/', '/manifest.webmanifest', '/poster.jpg', '/index.icon.png', '/index.apple-touch-icon.png', '/icon-512.png'] + [f'/{ed}/{f}' for f in ('index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js', 'index.wasm')] + ['/' + r[0] for r in R]
page = page.replace('$FILES', json.dumps(FILES)).replace('$TOTALMB', str(round((len(wasm) + sum(r[1] for r in R)) / 1e6)))
shutil.copy(os.path.join(os.path.dirname(__file__), 'web_sw.js'), f'{OUT}/sw.js')
json.dump({"name": "Kingdom of Blood", "short_name": "Kingdom of Blood", "start_url": "/", "scope": "/", "id": "/", "display": "fullscreen", "orientation": "landscape", "background_color": "#0a0607", "theme_color": "#0a0607",
           "description": "Dark fantasy pixel RPG", "icons": [{"src": "/icon-192.png", "sizes": "192x192", "type": "image/png"}, {"src": "/icon-512.png", "sizes": "512x512", "type": "image/png", "purpose": "any"}]}, open(f'{OUT}/manifest.webmanifest', 'w'))
open(f'{OUT}/index.html', 'w').write(page)
for f in ('index.pck', 'index.wasm', 'index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js'):
    if os.path.exists(f'{OUT}/{f}'): os.remove(f'{OUT}/{f}')
