"""The browser build for itch.io: the same pages as web/, but opened out (itch.io packs the files itself and cannot
know ours are Brotli), without the "save on this device" offer, as one zip.   python3 tools/itch_build.py <web> <zip>"""
import sys, os, re, zipfile, brotli
W, Z = sys.argv[1:3]
h = open(f'{W}/index.html').read()
h = h.replace('<link rel="manifest" href="manifest.webmanifest">\n', '')
a = "  if (!('serviceWorker' in navigator) || !window.caches || !window.isSecureContext) return;"
assert a in h; h = h.replace(a, '  return;                    // itch.io serves the game from a place of its own')
h = h.replace('"ensureCrossOriginIsolationHeaders": true', '"ensureCrossOriginIsolationHeaders": false')
with zipfile.ZipFile(Z, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    z.writestr('index.html', h); n = 1; t = 0
    for f in ('poster.jpg', 'index.icon.png', 'index.apple-touch-icon.png'): z.write(f'{W}/{f}', f); n += 1
    for d, _, F in os.walk(f'{W}/g'):
        for f in F:
            p = os.path.join(d, f); b = open(p, 'rb').read()
            if f.endswith(('.pck', '.wasm')): b = brotli.decompress(b)
            assert len(b) < 200e6; z.writestr(os.path.relpath(p, W), b); n += 1; t += len(b)
print(n, 'files', round(t / 1e6), 'MB ->', round(os.path.getsize(Z) / 1e6), 'MB')
