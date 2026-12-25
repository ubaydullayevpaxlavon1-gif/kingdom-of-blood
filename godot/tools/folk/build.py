"""python3 tools/folk/build.py : renders the whole cast -> assets/folk/cast/*.dat (zstd, 8-bit indices) + cast.json"""
import os,sys,json,subprocess,numpy as np,time
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'../../assets/folk/cast')
subprocess.check_call(['gcc','-O3','-march=native','-ffast-math','-shared','-fPIC','-o','/tmp/folk3d.so',HERE+'/folk3d.c','-lm'])
sys.path.insert(0,HERE)
from look import *; import cast,moves,zstandard
CELL={'f':(54,54,27,47),'k':(80,70,40,58)}
def kind(k): return 'k' if k.startswith('k_') or k in('general','commander','bandit','rogue','thug','king') else 'f'
def one(k):
    d=(cast.F.get(k) or cast.N[k]); t=kind(k); W,H,cx,ft=CELL[t]; A=(moves.knight if t=='k' else moves.folk)(d)
    order=list(A); n=sum(len(A[a]) for a in order); cols=2048//W; N=n*3; img=np.zeros(((N+cols-1)//cols*H,cols*W),np.uint8); i=0; clip=0
    for vw in(0,1,2):
        for a in order:
            pr=None
            for p in A[a]:
                o,pr=frame(d,p,vw,W,H,cx,ft,pr); r,c=divmod(i,cols); img[r*H:r*H+H,c*W:c*W+W]=o; i+=1
                clip+=int((o[0]>0).sum()+(o[-1]>0).sum()+(o[:,0]>0).sum()+(o[:,-1]>0).sum())
    # frame under frame, so held poses fold away to nothing (scripts/cast.gd lays them out in a grid again)
    st=np.stack([img[i//cols*H:i//cols*H+H,i%cols*W:i%cols*W+W] for i in range(N)]); pr_=zstandard.ZstdCompressionParameters.from_level(22,window_log=23)
    z=zstandard.ZstdCompressor(compression_params=pr_).compress(st.tobytes()); open(f'{OUT}/{k}.dat','wb').write(z)
    return k,t,img.shape,[(a,len(A[a])) for a in order],len(z),clip,{m:(c if isinstance(c,list) else [c]) for m,c in d['pal'].items()},[d.get(x,0) for x in('fem','kid','old')],d.get('tool',''),
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); names=sys.argv[1:] or list(cast.F)+list(cast.N); t0=time.time()
    js=json.load(open(OUT+'/cast.json')) if sys.argv[1:] else {'cell':CELL,'who':{},'anim':{}}
    for n_ in names: js['anim'].pop(kind(n_),None)          # (rebuild a whole kind at a time: they share one table)
    js['who']={k:v for k,v in js['who'].items() if k in cast.F or k in cast.N}
    tot=0
    with Pool(2) as p:
        for k,t,sh,an,z,clip,pal,fl,tool in p.imap_unordered(one,names):
            tab={}; i=0
            for a,c in an: tab[a]=[i,c,moves.FPS[a],0 if a in moves.ONCE else 1]; i+=c
            js['anim'].setdefault(t,{'n':i,'a':tab}); assert js['anim'][t]=={'n':i,'a':tab},k
            js['who'][k]={'t':t,'h':sh[0],'w':sh[1],'pal':{str(a):b for a,b in pal.items()},'tool':tool}; tot+=z
            if clip>40: print('clipped',k,clip)
    json.dump(js,open(OUT+'/cast.json','w'),separators=(',',':'),sort_keys=True); print(len(names),'sheets',tot//1024,'KB',round(time.time()-t0),'s')
