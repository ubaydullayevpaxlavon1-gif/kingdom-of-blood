"""MISSION II: painted grounds for the talking pictures (640x240 pixel art, shown three times over) and the sphere."""
import numpy as np, cv2
from PIL import Image
O='assets/m2/cine/'; W,H=640,240; yy,xx=np.mgrid[0:H,0:W].astype(np.float32); C=lambda *a: np.array(a,np.float32)
def nz(s,seed,h=H,w=W,sx=1): g=np.random.default_rng(seed).random((int(h//s)+4,int(w//(s*sx))+4)).astype(np.float32); return cv2.resize(g,(int((int(w//(s*sx))+4)*s*sx),int((int(h//s)+4)*s)),interpolation=cv2.INTER_CUBIC)[:h,:w]
def fbm(s,seed,sx=1.): return .5*nz(s,seed,sx=sx)+.28*nz(s/2,seed+1,sx=sx)+.14*nz(s/4,seed+2,sx=sx)+.08*nz(s/8,seed+3,sx=sx)
def ramp(t,cs): t=np.clip(t,0,1)*(len(cs)-1); i=np.minimum(t.astype(int),len(cs)-2); f=(t-i)[...,None]; cs=np.array(cs,np.float32); return cs[i]*(1-f)+cs[i+1]*f
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]],np.float32)/16-.5
def save(o,n,q=9.):
    d=np.tile(B4,(H//4+1,W//4+1))[:H,:W,None]*q*.9; o=np.round((o+d)/q)*q; Image.fromarray(np.clip(o,0,255).astype(np.uint8)).save(O+n+'.png')
def clouds(o,seed,lo,hi,cov,s=46,top=0,bot=150):
    c=fbm(s,seed,2.6); up=np.roll(c,6,0); a=np.clip((c-cov)*7,0,1)*np.clip((bot-yy)/50,0,1)[...]; l=np.clip(.5+(up-c)*-9,0,1); l=np.round(l*4)/4; a=np.round(a*3)/3
    return o*(1-a[...,None])+(np.array(lo)*(1-l[...,None])+np.array(hi)*l[...,None])*a[...,None]
HZ=150
def sea(o,far,near,glint,seed,hz=HZ):
    m=yy>=hz; t=(yy-hz)/(H-hz); o[m]=ramp(t,[far,near])[m]; r=np.random.default_rng(seed)
    for _ in range(620):
        y=int(hz+(H-hz)*r.random()**1.5); k=(y-hz)/(H-hz); w=int(3+26*k*r.random()+3); x=int(r.integers(-10,W)); o[y,max(0,x):x+w]=np.array(glint)*(.35+.4*k)+o[y,max(0,x):x+w]*.4 if r.random()<.55 else o[y,max(0,x):x+w]*.7
    return o
def firs(o,base,col,n,seed,h0,h1,x0=0,x1=W,snow=None):
    r=np.random.default_rng(seed)
    for _ in range(n):
        x=int(r.integers(x0,x1)); h=int(r.integers(h0,h1)); b=base(x) if callable(base) else base; k=r.uniform(.8,1.15)
        for i in range(h):
            y=int(b-i); 
            if not 0<=y<H: continue
            t=i/h; w=int((1-t)*h*.24*(.62+.38*((i%7)/7.<.5)+.25*(1-(i%7)/7.))) if i>h*.12 else 1
            q=o[y,max(0,x-w):x+w+1]; q[:]=np.array(col)*k*(.8+.4*t)
            if snow is not None and i%7==5 and w>1: o[y,max(0,x-w):x+int(w*.4)]=np.array(snow)*k
    return o
# evening, fair wind
o=ramp(yy/HZ,[(44,38,84),(96,58,104),(184,86,92),(240,150,92),(255,206,130)]); sun=np.hypot(xx-470,(yy-138)*1.0); o+=np.exp(-(sun/70)**2)[...,None]*C(70,60,24); o=clouds(o,3,(98,54,96),(255,176,120),.54); o[sun<13]=(255,240,190); o=sea(o,(176,96,96),(30,36,72),(255,196,130),2)
g=(np.abs(xx-470)<6+(yy-HZ)*.5)&(yy>HZ)&(nz(3,9,sx=5)>.52); o[g]=o[g]*.35+C(255,206,140)*.65; save(o,'g_dusk')
# the storm that brings black sails
o=ramp(yy/HZ,[(12,14,26),(24,30,48),(42,52,74),(70,84,104)]); o=clouds(o,17,(14,16,28),(66,76,100),.42,52,bot=170); o=clouds(o,29,(10,11,20),(44,52,74),.5,30,bot=120); o=sea(o,(44,58,76),(10,16,30),(130,160,180),5); save(o,'g_storm')
# grey morning on the forest shore: the wreck on the sand
o=ramp(yy/140,[(88,102,120),(128,140,150),(176,180,176)]); o=clouds(o,41,(110,122,136),(190,196,196),.47,40,bot=130); hz=120; o=sea(o,(120,138,146),(74,98,110),(196,210,210),8,hz)
o=firs(o,lambda x:128+8*np.sin(x*.02),(74,92,96),120,3,20,44); o=firs(o,lambda x:140+5*np.sin(x*.031),(44,62,64),70,4,34,70,300); 
sh=168+10*np.sin(xx*.012+1)+4*np.sin(xx*.05); m=yy>sh; s=ramp((yy-sh)/80,[(150,142,122),(124,112,94),(92,82,72)])*(.85+.3*fbm(12,6,3))[...,None]; o[m]=s[m]; f=np.abs(yy-sh+2+2*np.sin(xx*.11))<1.6; o[f]=(216,226,224); w2=(yy<sh)&(yy>sh-14)&(nz(3,8,sx=4)>.6); o[w2]=(168,186,188)
sv=np.asarray(Image.open(O+'ship_r.png')); hull=sv[196:292,80:330]; M=cv2.getRotationMatrix2D((125,48),17,1.0); M[0,2]+=20; M[1,2]+=40; hr=cv2.warpAffine(hull,M,(300,190),flags=cv2.INTER_NEAREST); brk=(np.arange(300)[None]<232+7*np.sin(np.arange(190)[:,None]*.7)+5*np.sin(np.arange(190)[:,None]*1.9)); a=(hr[...,3]>0)&brk; Y0,X0=84,300; q=o[Y0:Y0+156,X0:X0+300]; a=a[:156]; q[a]=hr[:156][...,:3][a]*.62+C(26,30,36)
o[(yy>sh+24+4*np.sin(xx*.09))&(xx>300)&(xx<600)&(yy<sh+60)&(nz(5,77,sx=3)>.55)]*=.8
r=np.random.default_rng(6)
for _ in range(34):
    x,y=int(r.integers(30,600)),int(r.integers(190,234)); L_=int(r.integers(8,34)); c=C(*[(96,64,44),(120,82,54),(70,48,38)][r.integers(3)])*r.uniform(.7,1.1); an=r.uniform(-.4,.4)
    for i in range(L_): j=int(y+i*an); o[j:j+3,min(W-1,x+i)]=c if i%5 else c*.7; o[min(H-1,j+3),min(W-1,x+i)]*=.6
save(o,'g_shore')
# the old watchtower at nightfall
o=ramp(yy/200,[(16,18,38),(30,36,64),(58,64,92),(92,92,110)]); mo=np.hypot(xx-130,yy-52); o+=np.exp(-(mo/60)**2)[...,None]*C(50,56,70); o=clouds(o,51,(24,28,50),(84,92,122),.5,44,bot=150); o[mo<15]=(226,230,232); o[(np.hypot(xx-125,yy-48)<4)|(np.hypot(xx-135,yy-58)<3)]=(196,202,212)
o=firs(o,190,(26,36,52),150,13,40,86); X=430
for y in range(26,206):
    w=int(34+ (y-60)*.05) if y>60 else 41; 
    if y<40 and False: continue
    for x in range(X-w,X+w):
        t=(x-X+w)/(2*w); b=(x+(y//9%2)*9)%18; k=.42+.8*np.sin(np.pi*(t*.7+.18)); c=C(78,80,98)*k*(.88+.2*((x//18*7+y//9*13)%5)/5); 
        if y<40 and ((x-X+w)//12)%2: continue
        if b<1 or y%9==0: c=c*.6
        o[y,x]=c
for a,b in((X-7,86),(X-7,128)):
    o[b:b+22,a:a+14]=(20,16,22); o[b+2:b+22,a+2:a+12]=(255,186,86); o[b:b+22,a+6:a+8]=(60,36,30); d=np.hypot(xx-X,yy-b-10); o+=np.exp(-(d/26)**2)[...,None]*C(60,34,10)
o[168:206,X-10:X+10]=(28,20,22); o[172:206,X-8:X+8]=(76,48,36); d=np.hypot((xx-X+58),(yy-200)*1.3); o+=np.exp(-(d/52)**2)[...,None]*C(120,64,20)
o=firs(o,232,(14,20,30),60,15,46,90); o[yy>205]=o[yy>205]*.55+C(18,22,28)*.45
save(o,'g_tower')
# the ice under the cellars
o=C(16,24,46)[None,None]+np.zeros((H,W,3),np.float32); d=np.hypot((xx-320)/1.5,yy-120); o+=np.exp(-(d/96)**2)[...,None]*C(60,120,150); r=np.random.default_rng(12)
for k in range(150):
    x=r.integers(0,W); up=r.random()<.5; h=int(r.integers(18,96)*(.4+.9*abs(x-320)/320)); w=r.uniform(4,13)*(h/60.)**.5; lt=np.exp(-((x-320)/210.)**2)
    for i in range(h):
        y=i if up else H-1-i; ww=w*(1-i/h); a=int(max(0,x-ww)); b=int(min(W,x+ww)); 
        if b>a: c=(C(34,64,104)+C(70,120,130)*lt)*(.7+.4*r.random()*.2); o[y,a:b]=c; o[y,a:a+max(1,int(ww*.4))]=c*1.45; o[y,b-1]=c*.5
o*=(.8+.35*fbm(20,61))[...,None]; save(o,'g_ice')
# the King's scholars: books to the ceiling
o=np.zeros((H,W,3),np.float32); o[:]=(38,26,26); r=np.random.default_rng(31)
for sy in range(6,196,38):
    x=0; o[sy+32:sy+38]=(92,58,38); o[sy+32]=(150,98,58); o[sy+37]=(44,28,24)
    while x<W:
        w=int(r.integers(4,10)); h=int(r.integers(20,31)); c=C(*[(110,40,38),(60,74,56),(58,58,92),(136,102,58),(84,54,74),(98,72,52)][r.integers(6)])*r.uniform(.6,1.05)
        if r.random()<.1: x+=int(r.integers(6,18)); continue
        o[sy+32-h:sy+32,x:x+w-1]=c; o[sy+32-h:sy+32,x]=c*1.35; o[sy+32-h+4:sy+32-h+6,x:x+w-1]=(196,156,84); x+=w
for x in range(0,W,128): o[:200,x:x+9]=(84,54,38); o[:200,x]=(140,92,56); o[:200,x+8]=(40,26,22)
wx=320; 
for y in range(8,140):
    hw=54 if y>56 else int(54*np.sqrt(max(0,1-((56-y)/48.)**2))); o[y,wx-hw-6:wx+hw+6]=(118,92,82); o[y,wx-hw:wx+hw]=C(48,62,140)*(1.3-.6*y/140)
    if y%22==0: o[y,wx-hw:wx+hw]=(26,24,50)
o[8:140,wx-1:wx+2]=(26,24,50); o[30:140,wx-28:wx-26]=(26,24,50); o[30:140,wx+26:wx+28]=(26,24,50); o[196:]=ramp((yy-196)/44,[(134,86,50),(78,48,34)])[196:]; o[196]=(190,130,76)
for cx in(70,205,440,566):
    o[160:196,cx-3:cx+3]=(232,216,176); o[150:160,cx-2:cx+2]=(255,220,120); d=np.hypot(xx-cx,yy-154); o+=np.exp(-(d/44)**2)[...,None]*C(110,64,22)
o*=(1.12-.5*np.clip(np.hypot((xx-320)/380,(yy-120)/170),0,1.3))[...,None]; save(o,'g_study')
# ------------------------------------------------------------------ the eight-sided sphere
def sphere(n,awake,ang=.55,tilt=.42):
    y,x=np.mgrid[0:n,0:n].astype(np.float32); x=(x-n/2+.5)/(n*.46); y=-(y-n/2+.5)/(n*.46); ca,sa,ct,st=np.cos(ang),np.sin(ang),np.cos(tilt),np.sin(tilt)
    F=np.array([(a,b,c) for a in(-1,1) for b in(-1,1) for c in(-1,1)],np.float32)/3**.5; Ry=np.array([[ca,0,sa],[0,1,0],[-sa,0,ca]]); Rx=np.array([[1,0,0],[0,ct,-st],[0,st,ct]]); N_=F@(Rx@Ry).T
    best=np.full((n,n),1e9,np.float32); sec=best.copy(); fi=np.zeros((n,n),int); h=.74
    r2=x*x+y*y; zs=np.sqrt(np.clip(1-r2,0,1)); inside=r2<=1
    for i,nn in enumerate(N_):      # depth of every plane along the line of sight; the nearest to the eye bounds the body
        if nn[2]<=.02: continue
        z=(h-nn[0]*x-nn[1]*y)/nn[2]; b=z<best; sec=np.where(b,best,np.minimum(sec,z)); fi=np.where(b,i,fi); best=np.where(b,z,best)
    flat=best<zs; z=np.where(flat,best,zs); o=np.zeros((n,n,4),np.float32); nrm=np.where(flat[...,None],N_[fi],np.dstack([x,y,zs])); l=np.array((-.5,.68,.55)); l/=np.linalg.norm(l); lam=np.clip((nrm*l).sum(2),0,1); sp=np.clip((nrm*(l+(0,0,1))/np.linalg.norm(l+(0,0,1))).sum(2),0,1)**24
    base=np.where(flat[...,None],C(44,50,66),C(196,140,58)); col=base*(.35+1.0*lam)[...,None]+sp[...,None]*C(120,110,90); ed=(np.abs(best-zs)<.035)|((sec-best<.05)&flat); col[ed]=(C(246,196,96)*(.4+.8*lam[...,None]))[ed]
    # writing nobody can read, ring within ring on every face
    P=np.dstack([x,y,z]); g=np.zeros((n,n),bool); rr=np.random.default_rng(5)
    for i,nn in enumerate(N_):
        u=np.cross(nn,(0,1,.01)); u/=np.linalg.norm(u); v=np.cross(nn,u); a=(P*u).sum(2); b=(P*v).sum(2); d=np.hypot(a,b); t=np.arctan2(b,a); m=flat&(fi==i); g|=m&(np.abs(d-.50)<.013); g|=m&(np.abs(d-.17)<.016); k=((t+np.pi)/(2*np.pi)*12).astype(int)%12; pat=rr.integers(0,8,12)[k]; tt=((t+np.pi)/(2*np.pi)*12)%1
        g|=m&(d>.25)&(d<.43)&((pat&1>0)&(np.abs(tt-.3)<.1)|(pat&2>0)&(np.abs(d-.34)<.018)&(tt>.2)&(tt<.8)|(pat&4>0)&(np.abs(tt-.72)<.1)|(np.abs(d-.27)<.015)&(tt>.25)&(tt<.75)&(pat>3)); g|=m&(d<.07)
    col[g]=C(120,250,255) if awake else (C(150,112,60)*(.35+.8*lam[...,None]))[g]
    if awake: gl=cv2.GaussianBlur(g.astype(np.float32),(0,0),n*.02); col+=gl[...,None]*C(40,170,190)
    o[...,:3]=np.round(np.clip(col,0,255)/8)*8; o[...,3]=inside*255; return np.clip(o,0,255).astype(np.uint8)
for n,a in(('sphere',0),('sphere_on',1)): Image.fromarray(sphere(150,a)).save(O+n+'.png')
import sys; sys.path.insert(0,'tools'); import m2_cut as K
sm=cv2.resize(sphere(150,0),(18,18),interpolation=cv2.INTER_AREA); sm[...,3]=(sm[...,3]>120)*255; Image.fromarray(K.ring(sm)).save('assets/m2/props/sphere.png')
v=Image.new('RGB',(1280,960)); 
for i,n in enumerate(('g_dusk','g_storm','g_shore','g_tower','g_ice','g_study')): v.paste(Image.open(O+n+'.png'),(i%2*640,i//2*240))
for i,n in enumerate(('sphere','sphere_on')): s=Image.open(O+n+'.png'); v.paste(s,(20+i*170,740),s)
v.save('/tmp/m2/bg.png')
