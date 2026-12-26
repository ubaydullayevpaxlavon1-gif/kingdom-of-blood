"""MISSION II, things out in the world: the broken Crimson Crown, her mast on the sand, the dead village, the old watchtower."""
import sys, numpy as np, cv2
sys.path.insert(0,'tools'); from PIL import Image; from scipy import ndimage as N
import ship_vox as V
from m2_cut import ring
O='assets/m2/props/'; R=np.random.default_rng(4)
def crop(im):
    a=im[...,3]>0; ys,xs=np.nonzero(a); return im[ys.min():ys.max()+1,xs.min():xs.max()+1]
def wreck(name,lo,hi,roll,th):
    h=V.build(206,62,True,True); X,Y,Z=h.X,h.Y,h.Z; j=6*np.sin(Y*.7)+5*np.sin(Z*.9+Y*.3)+4*np.sin(Y*1.9+Z)
    h.m&=(X>lo+(j if lo>-99 else 0))&(X<hi+(j if hi<99 else 0)); n=np.sin(X*.31+Y*.17)*np.sin(Y*.29-X*.11)*np.sin(Z*.4+X*.2); h.m&=~((n>.42)&(Z>-2))      # planks stove in
    p,nn,c,e=V.surf(h); c=c*.80+np.array((10,12,14)); e=e&False; a=np.radians(roll); ca,sa=np.cos(a),np.sin(a); p2=p.copy(); p2[:,1]=p[:,1]*ca-p[:,2]*sa; p2[:,2]=p[:,1]*sa+p[:,2]*ca+4; n2=nn.copy(); n2[:,1]=nn[:,1]*ca-nn[:,2]*sa; n2[:,2]=nn[:,1]*sa+nn[:,2]*ca
    p2=p2[:, :].astype(np.float32); q=V.draw((p2,n2.astype(np.float32),c.astype(np.float32),e),th,300,300,150,170); Image.fromarray(crop(V.finish(q[0],q[1],q[3],q[2]))).save(O+name+'.png')
wreck('wreck_stern',-200,-8,-20,2.72); wreck('wreck_bow',14,200,24,.42)
# the main course, torn, still laced to its yard, flung on the shore
s=np.asarray(Image.open(O+'../cine/ship_r.png'))[92:226,152:372].copy(); h,w=s.shape[:2]; y,x=np.mgrid[0:h,0:w]; hole=(np.sin(x*.09+y*.05)*np.sin(y*.11-x*.03)>.72)|(y>h-14+9*np.sin(x*.5)); s[hole]=0
M=cv2.getRotationMatrix2D((w/2,h/2),-24,.62); q=cv2.warpAffine(s,M,(w,h),flags=cv2.INTER_NEAREST); hs=(q[...,3]>200); l,n=N.label(hs); hs=l==1+np.argmax([(l==i+1).sum() for i in range(n)]); q[...,3]=hs*255; q[...,:3]=(q[...,:3]*.8).astype(np.uint8); q=crop(q); q=cv2.resize(q,(q.shape[1],int(q.shape[0]*.72)),interpolation=0); Image.fromarray(ring(q)).save(O+'wreck_sail.png')
for k in range(3):
    s=np.zeros((26,56,4),np.uint8)
    for _ in range(4+k):
        a=R.uniform(-.35,.35); L=int(R.integers(20,44)); x0=int(R.integers(2,54-L)); y0=int(R.integers(6,18)); c=np.array([(110,72,48),(84,54,40),(134,92,58)][R.integers(3)])
        for i in range(L): yy=int(np.clip(y0+i*a*.6,1,21)); s[yy:yy+4,x0+i]=(*(c*(1. if (i+k*7)%13 else .6)).astype(int),255); s[yy,x0+i]=(*np.clip(c*1.3,0,255).astype(int),255); s[yy+3,x0+i]=(*(c*.6).astype(int),255)
    Image.fromarray(ring(crop(s))).save(O+'planks%d.png'%k)
# ---- a village nobody came back to
B=np.asarray(Image.open('assets/outpost/pirate.png').convert('RGBA'))[0:126,0:151].copy()
def ruin(n,seed,flip,tint,h1):
    s=B.copy(); r=np.random.default_rng(seed); H,W=s.shape[:2]; y,x=np.mgrid[0:H,0:W]; g=s[...,:3].mean(2,keepdims=True); c=s[...,:3]*.55+g*.45; c=c*np.array(tint); lit=(s[...,0]>220)&(s[...,1]>120)&(s[...,2]<150); c[lit]=(16,14,18)
    for cx,cy,rx,ry in h1:
        d=((x-cx)/rx)**2+((y-cy)/ry)**2+.34*np.sin(x*.55+seed)+.28*np.sin(y*.8+x*.3); m=(d<1)&(s[...,3]>0); c[m]=(17,14,18); rim=N.binary_dilation(m)&~m; c[rim]*=.5
        for bx in range(int(cx-rx),int(cx+rx),9): b=m&(np.abs(x-bx-(y-cy)*.12)<1.3); c[b]=(74,54,42)      # bare rafters
        b=m&(np.abs(y-cy-3)<1.2); c[b]=(88,64,48)
    ms=(np.sin(x*.21+seed)*np.sin(y*.33+x*.07)>.55)&(y<96)&(s[...,3]>0); c[ms]=c[ms]*.55+np.array((52,70,40))*.45
    top=(y<20+6*np.sin(x*.4+seed))&(np.abs(x-(118 if seed%2 else 30))<26); s[top,3]=0
    s[...,:3]=np.clip(c,0,255); s=s[:,::-1] if flip else s; Image.fromarray(ring(crop(s))).save(O+n+'.png')
ruin('ruin_a',3,False,(.80,.82,.92),[(40,48,24,18),(120,60,14,12)]); ruin('ruin_b',6,True,(.86,.80,.84),[(104,44,30,22)]); ruin('ruin_c',9,False,(.72,.80,.88),[(70,40,40,16),(24,70,12,10)])
# ---- the watchtower: his picture of it, one pixel to one
H,W=214,104; o=np.zeros((H,W,4),np.uint8); X=52
for y in range(8,204):
    w=int(35+(y-60)*.05) if y>44 else 44
    for x in range(X-w,X+w):
        if y<20 and ((x-X+w)//11)%2: continue
        t=(x-X+w)/(2*w); b=(x+(y//9%2)*9)%18; k=.40+.86*np.sin(np.pi*(t*.72+.16)); c=np.array((92,92,102))*k*(.86+.24*((x//18*7+y//9*13)%5)/5)
        if b<1 or y%9==0: c=c*.6
        if y%9==1: c=c*1.15
        if 40<=y<46: c=c*(.55 if y>43 else 1.2)
        if np.sin(x*.23+y*.05)*np.sin(y*.12+x*.09)>.62-.25*(y>150): c=c*.5+np.array((44,62,36))*.62
        o[y,x]=(*np.clip(c,0,255).astype(int),255)
for a in(76,122): o[a-2:a+22,X-9:X+9]=(48,44,52,255); o[a:a+21,X-6:X+6]=(16,14,20,255); o[a:a+21,X-1:X+1]=(48,40,42,255)
o[160:204,X-14:X+14]=(120,116,126,255); o[163:204,X-11:X+11]=(20,16,20,255); o[166:204,X-10:X+10]=(74,48,36,255); o[166:204,X-10:X+10:5]=(44,28,24,255); o[180:183,X-10:X+10]=(38,34,40,255)
Image.fromarray(ring(crop(o))).save(O+'tower.png')
v=Image.new('RGB',(1100,560),(120,112,92)); x=y=mh=0
for n in('wreck_stern','wreck_bow','wreck_sail','planks0','planks1','planks2','ruin_a','ruin_b','ruin_c','tower','sphere','throne'):
    s=Image.open(O+n+'.png'); 
    if x+s.width>1100: x=0; y+=mh+6; mh=0
    v.paste(s,(x,y),s); x+=s.width+8; mh=max(mh,s.height)
v.save('/tmp/m2/world.png')
