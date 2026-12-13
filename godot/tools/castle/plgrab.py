# decode a padded PixelLab rotation dump (south/east/north base64) saved by the browser tool, then build folk sprites
import sys, json, base64, os, subprocess
j = json.load(open(sys.argv[1])); t = j[0]['text']
t = json.JSONDecoder().raw_decode(t)[0] if t.startswith('"') else t
name = None; os.makedirs('/tmp/plg', exist_ok=True)
for line in t.split('\n'):
    if line.startswith('NAME '): name = line[5:].strip()
    elif line[:6] in ('south:', 'east:i', 'north:'):
        d, b = line.split(':', 1)
        open('/tmp/plg/%s.png' % d[0], 'wb').write(base64.b64decode(b))
subprocess.run(['python3', 'tools/folk_pl.py', '/tmp/plg', name], check=True)
