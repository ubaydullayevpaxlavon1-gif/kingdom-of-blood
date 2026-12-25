"""preview: designs side by side / an animation strip"""
import sys,colorsys,numpy as np
from PIL import Image
from rig import *; import dress as DR, moves
def ramp(hexc,m):
    c=np.array([int(hexc[i:i+2],16) for i in(0,2,4)])/255.
    f=[.30,.56,.82,1.08,1.34]
    if m in(MET,STEEL): f=[.26,.50,.80,1.14,1.55]
    if m==GOLD: f=[.30,.56,.86,1.18,1.55]
    if m==SKIN: f=[.40,.68,.88,1.04,1.16]
    out=[]; g=c@np.array([.3,.59,.11]); c=(g+(c-g)*.86)*.94
    for i,k in enumerate(f):
        q=c*k; t=(i-2)/2.; q=q+np.array([.05,.02,-.05])*t*.55 if m!=MET else q; out.append(tuple(int(255*x) for x in np.clip(q,0,1)))
    return out
DEF={SKIN:'d6a27c',HAIR:'4a3222',A:'6a4a32',B:'4a4048',C:'7a2a2a',LEA:'5a3c24',BOOT:'33261c',MET:'8d98a4',GOLD:'c09a4a',WOOD:'8a6640',FUR:'a89478',ACC:'a83030',STEEL:'aab2ba',SHD:'7a2a2a',LIN:'c8bca0',GLOW:'f0ead8'}
def palette(d):
    p=np.zeros((256,4),np.uint8); q=dict(DEF); q.update({k:(x[0] if isinstance(x,(list,tuple)) else x) for k,x in d.get('pal',{}).items()})
    p[1]=(11,9,14,255)
    for m,h in q.items():
        for i,c in enumerate(ramp(h,m)): p[2+m*5+i]=(*c,255)
    for i in range(5): p[77+i]=(240,234,216,150)
    p[90]=(16,12,18,255);p[91]=(150,70,64,255);p[92]=(235,230,220,255);p[93]=(255,190,70,255); return p
def frame(d,p,view,W=48,H=48,cx=24,feet=43,prev=None):
    R=Rig(p,body(d.get('fem',0),d.get('kid',0),d.get('bulk',1.),d.get('old',0),d.get('tall',1.))); DR.dress(R,d,prev); return R.out(view,W,H,cx,feet),(R.hr.copy(),R.wd.copy())
def sheet(ds,poses,out,sc=4,W=48,H=48,views=(0,1,2),bg=(74,88,68)):
    im=Image.new('RGB',(len(ds)*len(poses)*W if len(poses)==1 else len(poses)*W,H*len(views)*(1 if len(poses)==1 else len(ds))),bg)
    for i,d in enumerate(ds):
        pl=palette(d); pv={}
        for j,p in enumerate(poses if not callable(poses) else poses(d)):
            for k,vw in enumerate(views):
                o,pr=frame(d,p,vw,W,H,W//2,H-6,pv.get(k)); pv[k]=pr; a=Image.fromarray(pl[o])
                im.paste(a,((i*W,k*H) if len(poses)==1 else (j*W,(i*len(views)+k)*H)),a)
    im=im.resize((im.width*sc,im.height*sc),0); im.save(out); return im
