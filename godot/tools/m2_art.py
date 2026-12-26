"""MISSION II art: props from the user's sheets, the abandoned outpost outside and inside (3 floors), the great hall of Stormhold.
python3 tools/m2_art.py <outpost.png> <ship.png>   ->  assets/m2/"""
import sys, json, numpy as np, cv2
from PIL import Image
from scipy import ndimage as N
sys.path.insert(0,'tools'); import m2_cut as C
A=np.asarray(Image.open(sys.argv[1]).convert('RGB')); B=np.asarray(Image.open(sys.argv[2]).convert('RGB'))
OUT='assets/m2/'; PR={}
def put(n,p,cols=24,flip=False):
    x,y,r,s=p; o=C.ring(C.clean(r,s,cols)); o=o[:,::-1] if flip else o; Image.fromarray(o).save(OUT+'props/%s.png'%n); PR[n]=[o.shape[1],o.shape[0]]
I=C.pieces(A,(846,392,1266,612)); O=C.pieces(A,(12,656,498,838)); F=C.pieces(A,(405,640,498,745),minpx=600); J=C.pieces(B,(826,350,1155,602)); M=C.pieces(B,(1180,430,1512,574)); S=C.pieces(B,(12,815,548,982))
for k,n in {3:'table_l',4:'table_s',0:'bed_a',1:'bed_b',2:'shelf_a',5:'shelf_b',10:'stool',6:'chair',7:'rack',8:'crates',9:'cabinet',11:'desk',12:'night',13:'bench',16:'bottles',14:'candles',15:'weapons',21:'rag_a',22:'rag_b',17:'rag_c',26:'rag_d',27:'rag_e',18:'sack_a',19:'sack_b',20:'coffer_s',25:'stove',28:'barrel',24:'stand',23:'barrels',29:'rub_a',30:'rub_b'}.items(): put(n,I[k])
for k,n in {2:'shed',3:'gate',4:'lamp',5:'cairn',6:'flag',7:'crates_s',8:'fence',9:'rock',10:'barrel_s',11:'rub_s'}.items(): put(n,O[k])
f=max(F,key=lambda p:p[3].shape[0]*(p[3].shape[1]<80)); put('fir',f)
for k,n in {3:'bunk',4:'bed_r',2:'books',10:'candel',13:'royal_table',17:'chest_s',25:'chest_l',24:'rope',22:'boxes',16:'globe',19:'cask',14:'hammock'}.items(): put(n,J[k])
for k,n in {3:'cannon',14:'hatch',15:'hatch_o',11:'ladder'}.items(): put(n,M[k])
x,y,r,q=J[17]; ys=26; put('chest_s',(x,y,r[:ys],q[:ys])); put('banner',S[0]); put('eagle',S[9])
# tree and bush stand apart
x,y,r,s=O[0]; l,n=N.label(s[:, :]); 
t=np.zeros_like(s); t[:, :68]=s[:, :68]; t[-22:,46:]=0; t[-14:,:14]=0; l,n=N.label(t,np.ones((3,3))); t=l==1+np.argmax([(l==i+1).sum() for i in range(n)]); put('tree',(x,y,r,t)); b=s&~t; ys,xs=np.nonzero(b); put('bush',(x,y,r[ys.min():ys.max()+1,xs.min():xs.max()+1],b[ys.min():ys.max()+1,xs.min():xs.max()+1]))
# the front of the outpost: filled between its posts so no ground shows through the wall
P=max(C.pieces(A,(12,86,462,346),join=3),key=lambda p:p[3].sum()); put('front',P,40)
# a chest that has been opened: the lid thrown back, dark inside, a glint of gold
for nm in('chest_l','chest_s'):
    o=np.asarray(Image.open(OUT+'props/%s.png'%nm)).copy(); h,w=o.shape[:2]; k=int(h*.42); q=np.zeros((h+6,w,4),np.uint8); lid=cv2.resize(o[:k],(w,int(k*.62)),interpolation=0); q[6-0:6+lid.shape[0]]=lid; q[6+k:]=o[k:]
    y0=6+lid.shape[0]; q[y0:6+k,2:w-2]=(20,12,12,255); q[y0,2:w-2]=(52,32,24,255)
    g=np.random.default_rng(4)
    for x in range(4,w-4):
        for y in range(6+k-int(3+2*np.sin(x*.5)),6+k): q[y,x]=[(214,160,52,255),(250,206,96,255),(150,98,34,255)][g.integers(3)]
    Image.fromarray(q).save(OUT+'props/%s_o.png'%nm); PR[nm+'_o']=[w,h+6]
# ------------------------------------------------------------------ ground and walls
R=np.random.default_rng(7)
def noise(h,w,s,seed=0):
    g=np.random.default_rng(seed).random((h//s+3,w//s+3)).astype(np.float32); return cv2.resize(g,None,fx=s,fy=s,interpolation=cv2.INTER_CUBIC)[:h,:w]
def stones(h,w,rowh,wmin,wmax,base,var,joint,hi,lo,seed):
    """courses of stone: every block its own tone, a lit upper edge, a dark lower one"""
    r=np.random.default_rng(seed); o=np.zeros((h,w,3),np.float32); y=0
    while y<h:
        rh=int(r.integers(rowh[0],rowh[1]+1)); x=-int(r.integers(0,wmin))
        while x<w:
            bw=int(r.integers(wmin,wmax+1)); x0,x1=max(0,x),min(w,x+bw)
            if x1>x0:
                t=np.array(base)*(1+r.normal(0,var))+r.normal(0,2.2,3); q=o[y:y+rh,x0:x1]; q[:]=t; q+=r.normal(0,2.4,q.shape[:2])[...,None]
                if hi: q[1:2]*=1+hi; q[:,1-min(1,x0-x):2-min(1,x0-x)]*=1+hi*.5
                q[-2:-1]*=1-lo; q[:, -2:-1]*=1-lo*.6; q[0]=joint; q[:,-1]=joint
                if r.random()<.22:      # a crack
                    cx,cy=int(r.integers(0,x1-x0)),2
                    for _ in range(int(r.integers(4,rh+4))):
                        if 0<=cx<x1-x0 and cy<len(q): q[cy,cx]*=.62
                        cx+=int(r.integers(-1,2)); cy+=int(r.integers(0,2))
            x+=bw
        y+=rh
    return o
def level(name,tw,th,floors,wood,pal,seed,debris=1.0,snow=0.0):
    """floors: carved rects in tiles; wood: rects of partition walls. Returns picture and solid grid."""
    W,H=tw*16,th*16; fl=np.zeros((H,W),bool)
    for x0,y0,x1,y1 in floors: fl[y0*16:y1*16,x0*16:x1*16]=1
    wd=np.zeros((H,W),bool)
    for x0,y0,x1,y1 in wood: wd[y0*16:y1*16,x0*16:x1*16]=1
    wall=~fl
    F=stones(H,W,(13,17),16,34,pal['floor'],.075,np.array(pal['floor'])*.50,.13,.16,seed)
    F*=(.86+.26*noise(H,W,37,seed))[...,None]
    FC=stones(H,W,(9,11),12,26,pal['face'],.09,np.array(pal['face'])*.42,.16,.2,seed+1)
    CP=stones(H,W,(12,15),18,34,pal['cap'],.06,np.array(pal['cap'])*.36,.22,.2,seed+2)
    WC=stones(H,W,(8,8),60,90,(150,98,56),.06,(48,28,20),.25,.3,seed+3); WF=np.transpose(stones(W,H,(9,11),70,120,(84,56,42),.1,(30,18,16),.12,.2,seed+4),(1,0,2))
    o=np.zeros((H,W,3),np.float32); o[fl]=F[fl]
    # how far down to the next floor pixel (walls whose foot we see)
    d=np.full((H,W),999,np.int32); run=np.full(W,999)
    for y in range(H-1,-1,-1): run=np.where(fl[y],0,run+1); d[y]=run
    FH=42; near=N.distance_transform_edt(wall); near2=near<26
    dw=N.distance_transform_edt(~fl)
    face=wall&(d<=FH); cap=wall&~face&((dw<=22)|(np.roll(face,-1,0))|N.binary_dilation(face,np.ones((29,3)))&(d<FH+14))
    WH=30; face_w=wd&(d<=WH); cap_w=wd&~face_w
    o[face]=FC[face]*(.72+.42*np.clip(1-d[face]/FH,0,1))[...,None]*np.array((.96,.98,1.08)); o[cap]=CP[cap]; o[face_w]=WF[face_w]; o[cap_w]=WC[cap_w]
    # skirting course, the lip under the cap, contact shadows
    o[wall&(d<=6)&~wd]*=.82; o[wall&(d==7)&~wd]*=1.25; o[face&(d>FH-3)]*=.45; o[face_w&(d>WH-3)]*=.5
    e=cap|cap_w
    for ax,sg,k in((0,1,1.22),(1,1,1.12)): m=e&~np.roll(e,sg,ax); o[m]*=k
    for ax,sg in((0,-1),(1,-1)): m=e&~np.roll(e,sg,ax); o[m]*=.42
    # walls throw shade on the floor below and beside them
    sh=np.zeros((H,W),np.float32)
    for i in range(1,17): sh=np.maximum(sh,np.roll(face|face_w,i,0)*(1-i/17.))
    for i in range(1,9): sh=np.maximum(sh,np.roll(wall,i,1)*(1-i/9.)*.8); sh=np.maximum(sh,np.roll(wall,-i,1)*(1-i/9.)*.5)
    o[fl]*=(1-.52*sh[fl])[...,None]
    # dirt, straw, scraps of paper, drifts of snow blown in
    r=np.random.default_rng(seed+9); ys,xs=np.nonzero(fl&(N.distance_transform_edt(fl)>8))
    dk=noise(H,W,23,seed+5)*noise(H,W,9,seed+6); o[fl&(dk>.42)]*=np.array((.86,.80,.74))
    for i in r.choice(len(ys),int(len(ys)/2300*debris)):
        y,x=ys[i],xs[i]; c=[(150,112,74),(176,166,150),(120,84,56),(98,92,104)][r.integers(4)]
        for _ in range(int(r.integers(5,16))):
            q=y+int(r.normal(0,1.8)); p=x+int(r.normal(0,3.2))
            if fl[q,p]: o[q,p]=np.array(c)*r.uniform(.7,1.15); o[q+1,p]=o[q+1,p]*.6 if fl[min(q+1,H-1),p] else o[q+1,p]
    if snow:
        n=noise(H,W,29,seed+7)*.7+noise(H,W,7,seed+8)*.3; edge=np.clip(1-N.distance_transform_edt(fl)/46,0,1); m=fl&(n*.75+edge*.45>1-snow); o[m]=np.array((128,142,176))*(.78+.3*noise(H,W,5,seed+3)[m])[...,None]; rim=m&~np.roll(m,1,0); o[rim]=(168,182,212); low=~m&np.roll(m,1,0)&fl; o[low]*=.6
        ic=cap&(noise(H,W,13,seed+11)>.5)&~wd; o[ic]=np.array((146,160,194))*(.86+.2*noise(H,W,4,seed+12)[ic])[...,None]
    o[~(fl|face|cap|face_w|cap_w)]=(9,8,13)
    q=9.; o=np.round(o/q)*q
    im=np.clip(o,0,255).astype(np.uint8); g=~fl
    grid=(g.reshape(th,16,tw,16).mean((1,3))>.5).astype(np.uint8); return im,grid,fl
def paste(im,n,x,y,flip=False,dark=1.0):   # foot-centre
    s=np.asarray(Image.open(OUT+'props/%s.png'%n)); s=s[:,::-1] if flip else s; h,w=s.shape[:2]; x0,y0=int(x-w/2),int(y-h); q=im[y0:y0+h,x0:x0+w]; m=s[...,3]>0; q[m]=(s[...,:3][m]*dark).astype(np.uint8)
def crop_paste(im,box,x,y,thr=26):          # a fitting straight out of the user's floor plan (windows, hearth, webs)
    a=A[box[1]:box[3],box[0]:box[2]]; h,w=a.shape[:2]; m=a.max(2)>thr; m=N.binary_fill_holes(m) if thr>30 else np.ones_like(m); o=C.clean(a,m,26); q=im[y:y+h,x:x+w]; q[m]=o[...,:3][m]
D={'props':PR,'lv':{}}
G={'floor':(88,80,86),'face':(92,87,98),'cap':(150,154,184)}
def save(k,im,grid,solid,props,extra):
    Image.fromarray(im).save(OUT+'%s.png'%k); D['lv'][k]={'w':im.shape[1],'h':im.shape[0],'grid':[''.join('#' if v else '.' for v in r) for r in grid],'solid':solid,'props':props}; D['lv'][k].update(extra)
WIN=(88,435,117,472); HEARTH=(189,398,241,489); BLOCK=(136,439,171,470); WEB=(53,421,82,447)
# ---- ground floor
im,g,fl=level('f1',48,27,[(3,6,32,22),(35,6,45,22),(32,13,35,16),(17,22,20,27),(27,3,31,6)],[(32,3,35,13),(32,16,35,23)],G,11,1.3,.16)
crop_paste(im,HEARTH,214,28); 
for x in(80,150,330,390): crop_paste(im,WIN,x,60)
crop_paste(im,WIN,600,60); crop_paste(im,BLOCK,112,62,40); crop_paste(im,WEB,52,56,58); crop_paste(im,WEB,564,56,58)
for i in range(5): im[48+i*9:48+i*9+7,434:494]=(np.array((126,84,52))*(.62+.1*i)).astype(np.uint8); im[48+i*9+7:48+i*9+9,434:494]=(30,20,18)
im[46:96,430:434]=(150,98,56); im[46:96,494:498]=(150,98,56)
P=[['table_l',150,200],['bench',150,222],['table_l',340,186],['bench',338,208],['table_s',250,290],['chair',290,284],['stool',214,300],['shelf_b',98,106],['barrel',64,130],['barrel',66,330],['crates',470,340],['stand',400,300],['rag_c',300,88],['rag_c',196,88],['rub_a',420,330],['table_l',130,312],['stool',80,318],
   ['shelf_a',590,106],['cabinet',692,106],['barrels',690,190],['sack_a',578,170],['sack_b',604,180],['crates',588,330],['barrel',700,250],['barrel',700,276],['bottles',640,108]]
save('f1',im,g,[],P,{'door':[296,420],'up':[464,104],'hatch':[640,262],'hearth':[240,122]})
# ---- upper floor
im,g,fl=level('f2',48,31,[(4,6,20,12),(28,6,44,12),(4,15,44,18),(22,4,26,27),(4,21,20,27),(28,21,44,27),(10,12,12,15),(36,12,38,15),(10,18,12,21),(36,18,38,21)],[(4,12,10,14),(12,12,22,14),(26,12,36,14),(38,12,44,14),(4,18,10,20),(12,18,22,20),(26,18,36,20),(38,18,44,20),(20,3,22,14),(26,3,28,14),(20,18,22,28),(26,18,28,28)],G,23,1.2,.2)
for x,y in((90,60),(250,60),(480,60),(640,60)): crop_paste(im,WIN,x,y)
for x,y in((66,56),(452,300),(450,56),(66,300)): crop_paste(im,WEB,x,y,58)
for i in range(6): im[404+i*8-4:404+i*8+2,354:414]=(np.array((120,80,50))*(1-.1*i)).astype(np.uint8); im[404+i*8+2:404+i*8+4,354:414]=(26,18,16)
P=[['bed_a',110,140],['night',160,128],['desk',250,132],['chair',250,152],['rag_a',200,90],['bed_b',490,140],['shelf_a',560,108],['table_s',640,146],['stool',600,160],['cabinet',670,108],
   ['bed_b',110,380],['bed_a',220,366],['crates',290,424],['stool',170,400],['weapons',270,350],['bunk',480,392],['night',530,366],['desk',620,366],['barrels',678,420],['rag_e',560,340],['rub_a',560,424],['rub_b',300,150],['candles',250,96]]
save('f2',im,g,[],P,{'down':[384,412]})
# ---- the cellars
K={'floor':(70,72,88),'face':(76,80,98),'cap':(112,120,152)}
im,g,fl=level('f3',64,34,[(3,6,13,15),(13,9,28,12),(28,6,39,17),(39,10,51,13),(51,5,61,17),(32,17,35,21),(25,21,43,31)],[],K,37,.8,.30)
for x,y in((52,54),(456,54),(824,38)): crop_paste(im,WEB,x,y,58)
r=np.random.default_rng(5)
P=[['barrel',62,120],['crates',90,232],['barrels',180,130],['rub_a',470,262],['rub_b',600,120],['sack_a',840,120],['sack_b',870,262],['barrels',950,258],['crates',950,110],['rag_c',890,76],['weapons',835,250]]
save('f3',im,g,[],P,{'up':[104,112],'spikes':[[240,152],[272,184],[304,152],[336,152],[336,184],[368,184],[400,152],[432,184],[272,152],[304,184]],'slits':[[472,94],[536,94],[600,94]],'levers':[[462,130],[544,130],[606,130]],'gate':[640,184],'blades':[[688,184],[736,184],[784,184]],'coffers':[[852,150],[896,140],[940,150]],'relic':[896,196],'crack':[536,284],'sphere':[544,408],'cave':[544,470]})
# ------------------------------------------------------------------ the great hall of Stormhold, dressed for the evening of music
def hall():
    W,H=704,592; o=np.zeros((H,W,3),np.float32); o[:]=(9,7,12); r=np.random.default_rng(3); X0,X1,Y0,Y1=32,672,128,544
    yy,xx=np.mgrid[0:H,0:W]
    # polished tiles, wine and rose, laid on the slant of the light
    ck=((xx//16+yy//16)%2)[...,None]; tl=np.where(ck,np.array((104,50,50)),np.array((72,34,42))).astype(np.float32)
    tl*=(.9+.2*noise(H,W,16,1))[...,None]; e=((xx%16==0)|(yy%16==0)); tl[e]*=.66; tl[((xx%16==1)|(yy%16==1))&~e]*=1.16
    tl*=(.62+.55*np.exp(-(((xx-352)/250.)**2+((yy-330)/190.)**2)))[...,None]; m=(xx>=X0)&(xx<X1)&(yy>=Y0)&(yy<Y1); o[m]=tl[m]
    # the wall: dark panelled stone between pillars, a gilded dado and cornice
    w=stones(H,W,(14,18),26,44,(74,58,74),.05,(30,22,34),.12,.16,5); k=(yy>=16)&(yy<Y0)&(xx>=X0)&(xx<X1); o[k]=w[k]*(.62+.5*((yy[k]-16)/112.))[...,None]
    def rect(x0,y0,x1,y1,c): o[y0:y1,x0:x1]=c
    gd=(214,150,58); gl=(255,214,120); dk=(110,66,30)
    for y,h in((16,5),(104,4)): rect(X0,y,X1,y+h,gd); rect(X0,y,X1,y+1,gl); rect(X0,y+h-1,X1,y+h,dk)
    for x in range(X0+4,X1-4,16): rect(x,109,x+12,125,(92,46,44)); rect(x,109,x+12,110,(150,86,60)); rect(x,124,x+12,125,(48,22,26))
    def window(x):      # a pointed window full of blue evening
        for y in range(30,100):
            hw=13 if y>48 else int(13*np.sqrt(max(0,1-((48-y)/18.)**2)))
            if hw<1: continue
            o[y,x-hw-2:x+hw+2]=(132,104,96); q=np.linspace(0,1,2*hw)[:,None]; c=np.array((58,74,168))*(1.25-.6*(y-30)/70.); o[y,x-hw:x+hw]=c*(.85+.3*r.random((2*hw,1))*.4)
            if y%11==0: o[y,x-hw:x+hw]=(28,26,58)
        o[34:100,x-1:x+1]=(28,26,58); o[34:100,x-7:x-6]=(34,32,70); o[34:100,x+6:x+7]=(34,32,70); rect(x-17,99,x+17,103,(150,118,104)); rect(x-17,102,x+17,103,(70,48,52))
    for x in(96,168,248,456,536,608): window(x)
    def pillar(x,y0,y1,w=22):
        for i in range(w): t=i/(w-1.); c=np.array((156,122,110))*(.42+.75*np.sin(np.pi*(t*.8+.12))**1.4); o[y0:y1,x-w//2+i]=c*(.9 if i%5 else .72)
        for y in(y0,y1-9): rect(x-w//2-3,y,x+w//2+3,y+9,(168,130,112)); rect(x-w//2-3,y,x+w//2+3,y+2,(226,184,150)); rect(x-w//2-3,y+7,x+w//2+3,y+9,(74,48,50)); rect(x-w//2-3,y+3,x+w//2+3,y+5,gd)
    for x in(48,132,208,296,408,496,572,656): pillar(x,18,134)
    # crimson drapes behind the throne
    for x in range(312,392):
        f=.72+.34*np.sin(x*.62)+.1*np.sin(x*1.7); y1=122-int(4*np.sin(x*.62)); o[24:y1,x]=np.array((132,22,34))*f; o[y1-3:y1,x]=np.array(gd)*f
    rect(306,20,398,26,gd); rect(306,20,398,21,gl); rect(306,25,398,26,dk)
    # the dais: three broad steps, and the carpet that runs from it to the doors
    for i,(a,b,c,d) in enumerate(((252,128,452,176),(264,128,440,168),(276,128,428,160))):
        rect(a,b,c,d,np.array((128,98,98))*(1+.14*i)); rect(a,d-7,c,d,np.array((86,62,68))*(1+.1*i)); rect(a,d-8,c,d-7,(206,166,140)); rect(a,d-1,c,d,(36,22,30))
    for y in range(128,592):
        inx=y>=544; x0,x1=322,382
        st=(y in(159,160,167,168,175)) ; c=np.array((122,24,34))*(1.0 if (y//2)%2 else .93)*(1.1 if y<160 else 1.0)*(.6 if st else 1)
        o[y,x0:x1]=c; 
        for a in(x0+2,x1-4): o[y,a:a+2]=gd
        o[y,x0]=(70,10,20); o[y,x1-1]=(70,10,20)
        if y>180 and (y-190)%48<14:
            d=abs((y-190)%48-7); o[y,352-(7-d):352+(7-d)]=gd; o[y,352-max(0,5-d):352+max(0,5-d)]=(150,22,34)
    # the musicians' stage, left of the throne
    def stage(x0,x1,y0,y1):
        rect(x0,y0,x1,y1,(120,78,48)); 
        for x in range(x0,x1,9): o[y0:y1,x]=(70,42,30); o[y0:y1,x+1]*=1.12
        rect(x0,y1,x1,y1+13,(84,52,38)); rect(x0,y1,x1,y1+2,gl); rect(x0,y1+11,x1,y1+13,(36,20,20))
        for x in range(x0+8,x1-8,22): rect(x,y1+4,x+12,y1+9,(58,34,30)); rect(x,y1+4,x+12,y1+5,gd)
    stage(64,216,140,192)
    # side walls and the near wall, seen from above
    cp=stones(H,W,(13,16),20,36,(120,100,112),.05,(46,34,44),.2,.2,9)
    for a,b,c,d in((8,16,32,568),(672,16,696,568),(8,544,320,568),(384,544,696,568),(8,2,696,16)): o[b:d,a:c]=cp[b:d,a:c]
    for a,b,c,d in((30,128,32,544),(672,128,674,544),(32,542,320,544),(384,542,672,544)): o[b:d,a:c]=(26,18,26)
    rect(312,544,322,592,(150,98,52)); rect(382,544,392,592,(150,98,52)); o[568:,:312]=(9,7,12); o[568:,392:]=(9,7,12)
    # soft pools of candlelight on the floor, shade under the wall
    for i in range(20): o[Y0+i,X0:X1]*=.6+.02*i
    o=np.round(o/7)*7; im=np.clip(o,0,255).astype(np.uint8); g=np.zeros((37,44),np.uint8)
    g[:8]=1; g[8:9]=1; g[34:]=1; g[34:,20:24]=0; g[:, :2]=1; g[:,42:]=1
    save('hall',im,g,[],[],{'door':[352,560],'king':[352,158],'cap':[448,214],'stage':[[92,168],[128,176],[164,168],[196,178]]})
def throne():
    s=np.zeros((78,52,4),np.uint8); g=[(110,62,26),(176,112,40),(226,162,62),(255,218,128)]; rd=[(92,12,22),(136,20,32),(170,34,44)]
    def b(x0,y0,x1,y1,c): s[y0:y1,x0:x1]=(*c,255)
    b(8,10,44,70,g[1]); b(10,12,42,68,g[2]); b(13,16,39,52,rd[1]); b(13,16,39,18,rd[0]); b(13,16,15,52,rd[0]); b(17,20,35,48,rd[2])
    for y in range(22,48,8):
        for x in range(20,34,6): b(x+(y//8%2)*2,y,x+1+(y//8%2)*2,y+1,g[3])
    for i in range(18): h=int(6*np.sin(np.pi*i/17.)); b(17+i,10-h,18+i,12,g[2]); b(17+i,10-h,18+i,11-h,g[3])
    for x in(8,40): b(x,2,x+4,12,g[2]); b(x-1,4,x+5,8,g[3]); b(x+1,0,x+3,3,g[3])
    b(24,2,28,8,(196,30,44)); b(25,3,26,5,(255,150,140)); b(4,42,12,72,g[1]); b(40,42,48,72,g[1]); b(4,40,13,45,g[3]); b(39,40,48,45,g[3]); b(12,50,40,60,rd[2]); b(12,50,40,52,(206,60,62)); b(12,58,40,60,rd[0]); b(12,60,40,68,g[1]); b(14,62,38,66,g[0]); b(5,72,11,76,g[0]); b(41,72,47,76,g[0])
    Image.fromarray(C.ring(s)).save(OUT+'props/throne.png')
def vase():
    s=np.zeros((58,30,4),np.uint8); r=np.random.default_rng(8)
    for y in range(30,56): w=int(5+4*np.sin((y-30)/8.)) if y<44 else 4+(y>52)*3; s[y,15-w:15+w]=(*[(206,146,58),(150,96,38),(240,196,104)][(y%7==0)+(y in(31,45,53))*1 if y%7 else 1],255); s[y,15-w:15-w+2]=(250,208,120,255); s[y,15+w-2:15+w]=(112,66,30,255)
    for _ in range(150): a,d=r.uniform(0,6.28),r.uniform(0,12); x,y=int(15+d*np.cos(a)),int(17+d*np.sin(a)); s[y:y+2,x:x+2]=(*[(38,66,40),(58,92,50),(30,48,36)][r.integers(3)],255)
    for _ in range(15): a,d=r.uniform(0,6.28),r.uniform(0,10); x,y=int(14+d*np.cos(a)),int(15+d*np.sin(a)); s[y:y+4,x+1:x+3]=(244,238,226,255); s[y+1:y+3,x:x+4]=(244,238,226,255); s[y+1,x+1:x+3]=(232,190,90,255)
    Image.fromarray(C.ring(s)).save(OUT+'props/vase.png')
hall(); throne(); vase()
# the chandelier, out of his own painting
a=np.asarray(Image.open(sys.argv[3]).convert('RGB'))[0:168,930:1232]; q=cv2.resize(a,(124,69),interpolation=cv2.INTER_AREA); mx=q.max(2).astype(int); mn=q.min(2).astype(int); m=(mx>128)&(mx-mn>58); m=N.binary_closing(m,iterations=1); l,n=N.label(m,np.ones((3,3))); m=l==1+np.argmax([(l==i+1).sum() for i in range(n)]); Image.fromarray(C.ring(C.clean(q,m,20,.8))).save(OUT+'props/chandelier.png')
json.dump(D,open(OUT+'m2.json','w')); print({k:(v['w'],v['h']) for k,v in D['lv'].items()},len(PR))
