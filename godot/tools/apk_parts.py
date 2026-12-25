"""python3 tools/apk_parts.py <signed.apk> <web dir>: the phone version in pieces of 40 MB under web/apk/ (GitHub takes no single file
over 100 MB, so the game may grow as it likes); web/mobile.html puts them together on the phone. apk.json lists pieces, sizes, sha256."""
import sys,os,json,hashlib,re
A,W=sys.argv[1:3]; N=40*2**20; b=open(A,'rb').read(); h=hashlib.sha256(b).hexdigest(); D=W+'/apk'; os.makedirs(D,exist_ok=True)
for f in os.listdir(D):
    if re.fullmatch(r'[0-9a-f]{10}-\d+\.bin',f): os.remove(D+'/'+f)
P=[]
for i in range(0,len(b),N): n=f'{h[:10]}-{i//N+1}.bin'; open(D+'/'+n,'wb').write(b[i:i+N]); P.append([n,len(b[i:i+N])])
v=re.search(r'version/name="([^"]+)"',open(os.path.dirname(os.path.abspath(__file__))+'/../export_presets.cfg').read()).group(1)
json.dump({'version':v,'size':len(b),'sha256':h,'parts':P},open(D+'/apk.json','w')); print(v,len(b),len(P),'pieces')
