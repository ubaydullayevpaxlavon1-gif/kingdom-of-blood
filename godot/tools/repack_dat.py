"""Godot's compressed files are cut in 4 KB blocks, which compresses badly. Same format, big blocks, best level.
usage: repack_dat.py in.dat [out.dat]"""
import struct, sys, zstandard as Z
def load(p):
    b = open(p, 'rb').read(); m, mode, bs, tot = struct.unpack('<4sIII', b[:16])
    assert m == b'GCPF' and mode == 2, (m, mode)
    n = tot // bs + 1; cs = struct.unpack('<%dI' % n, b[16:16 + 4 * n]); q = 16 + 4 * n; out = []
    for i, c in enumerate(cs):
        want = bs if i < n - 1 else tot % bs
        if want: out.append(Z.ZstdDecompressor().decompress(b[q:q + c], max_output_size=bs))
        q += c
    r = b''.join(out)[:tot]; assert len(r) == tot; return r
def save(p, raw, bs=1 << 22):
    c = Z.ZstdCompressor(level=19); n = len(raw) // bs + 1
    B = [c.compress(raw[i * bs:(i + 1) * bs]) for i in range(n)]
    open(p, 'wb').write(struct.pack('<4sIII', b'GCPF', 2, bs, len(raw)) + struct.pack('<%dI' % n, *map(len, B)) + b''.join(B) + b'GCPF')
if __name__ == '__main__':
    raw = load(sys.argv[1]); o = sys.argv[2] if len(sys.argv) > 2 else sys.argv[1]; import os; a = os.path.getsize(sys.argv[1])
    save(o, raw); assert load(o) == raw; print(sys.argv[1], len(raw), a, '->', os.path.getsize(o))
