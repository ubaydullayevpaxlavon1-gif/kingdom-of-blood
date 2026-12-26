"""MISSION II paintings: the user's seven pictures without their text boxes, the portraits, the two ships seen from the side,
the figures lifted out of the ballroom, the skies they stand against and the eight-sided sphere.  -> assets/m2/cine/"""
import sys, numpy as np, cv2
from PIL import Image
from scipy import ndimage as N
U='/mnt/user-data/uploads/'; O='assets/m2/cine/'
L=lambda f: np.asarray(Image.open(U+f+'-image.png').convert('RGB'))
PIC=[('b1','9dbab57d',4,0,1655,562),('b2','bccbe76b',12,8,1676,556),('b3','c14d6cc3',4,2,1662,562),('b4','c3c46475',2,4,1664,572),('b5','9651010b',2,2,1662,532),('b6','297ba306',4,2,1668,568),('b7','f4c85251',2,2,1658,538)]
sv=lambda a,n,q=84: Image.fromarray(a).save(O+n+'.webp',quality=q,method=6)
if 'pics' in sys.argv or len(sys.argv)<2:
    for n,f,x0,y0,x1,y1 in PIC: sv(L(f)[y0:y1,x0:x1],n)
    for n,f,b in(('p_king','9dbab57d',(36,586,238,884)),('p_kael','bccbe76b',(42,582,242,890)),('p_cap','c3c46475',(35,600,230,868))):
        a=L(f)[b[1]:b[3],b[0]:b[2]]; sv(a,n,88)
    from PIL import Image as I
    for n,b in(('pl_captain',(35,600,230,868)),): print(I.open('assets/portraits/pl_king.png').size,I.open('assets/portraits/pl_king.png').mode)
if 'cut' in sys.argv or len(sys.argv)<2:
    def lift(f,box,rect,name,fgl,bgl):
        a=L(f)[box[1]:box[3],box[0]:box[2]]; b=cv2.cvtColor(a,cv2.COLOR_RGB2BGR); m=np.full(a.shape[:2],cv2.GC_PR_BGD,np.uint8); x0,y0,x1,y1=rect; m[y0:y1,x0:x1]=cv2.GC_PR_FGD
        for p in fgl: cv2.fillPoly(m,[np.array(p)],cv2.GC_FGD)
        for p in bgl: cv2.fillPoly(m,[np.array(p)],cv2.GC_BGD)
        cv2.grabCut(b,m,None,np.zeros((1,65)),np.zeros((1,65)),7,cv2.GC_INIT_WITH_MASK); s=(m==1)|(m==3); s=N.binary_opening(s,iterations=1); l,n=N.label(s); s=l==1+np.argmax([(l==i+1).sum() for i in range(n)]); s=N.binary_fill_holes(s)
        al=cv2.GaussianBlur(s.astype(np.float32)*255,(0,0),.9); al=np.clip((al-90)*1.6,0,255).astype(np.uint8); o=np.dstack([a,al]); Image.fromarray(o).save(O+name+'.webp',quality=86,method=6); return o
    KP=[(352,14),(296,32),(256,74),(234,130),(208,200),(196,240),(208,274),(226,288),(156,328),(104,372),(98,420),(54,496),(42,545),(28,592),(716,592),(716,556),(694,498),(654,418),(638,372),(624,326),(562,290),(506,254),(506,212),(486,168),(476,116),(446,66),(404,26)]
    CP_=[(235,8),(186,20),(158,48),(118,92),(104,158),(122,186),(144,232),(178,262),(160,326),(196,344),(110,344),(66,352),(62,388),(8,528),(18,568),(640,568),(694,536),(748,532),(796,474),(790,462),(716,436),(708,416),(688,416),(632,444),(610,488),(556,536),(530,548),(508,500),(484,412),(478,382),(404,356),(400,316),(424,244),(430,190),(418,126),(390,74),(344,38),(290,38)]
    def core(P,k):
        c=np.mean(P,0); return [tuple(int(v) for v in c+(np.array(q)-c)*k) for q in P]
    def lift2(f,box,P,name,k):
        a=L(f)[box[1]:box[3],box[0]:box[2]]; b=cv2.cvtColor(a,cv2.COLOR_RGB2BGR); h,w=a.shape[:2]; pm=np.zeros((h,w),np.uint8); cv2.fillPoly(pm,[np.array(P)],1); far=N.binary_erosion(pm,iterations=16,border_value=1)
        m=np.where(pm==0,cv2.GC_BGD,np.where(far,cv2.GC_FGD,cv2.GC_PR_FGD)).astype(np.uint8); cv2.grabCut(b,m,None,np.zeros((1,65)),np.zeros((1,65)),4,cv2.GC_INIT_WITH_MASK); s=(m==1)|(m==3); s=N.binary_opening(s,iterations=2); l,n=N.label(s); s=l==1+np.argmax([(l==i+1).sum() for i in range(n)]); s=N.binary_fill_holes(s)
        al=cv2.GaussianBlur(s.astype(np.float32)*255,(0,0),1.); al=np.clip((al-100)*1.7,0,255).astype(np.uint8); o=np.dstack([a,al]); Image.fromarray(o).save(O+name+'.webp',quality=86,method=6); return o
    k=lift2('bccbe76b',(860,8,1676,600),KP,'f_kael',.8); c=lift2('c3c46475',(225,4,1030,572),CP_,'f_cap',.8)
    v=Image.new('RGB',(1640,600),(40,110,90)); 
    for i,q in enumerate((k,c)): im=Image.fromarray(q); v.paste(im,(i*820,0),im)
    v.save('/tmp/m2/lift.png')
if 'ship' in sys.argv or len(sys.argv)<2:
    a=L('7391f912')[50:650,18:962]; mx=a.max(2).astype(int); lb,n=N.label(mx<30); big=np.zeros(n+1,bool); sz=np.bincount(lb.ravel()); big[sz>260]=1; big[0]=0; bg=big[lb]; 
    yy,xx=np.mgrid[0:600,0:944]; bg[(yy>455)&(yy<588)&(xx>170)&(xx<890)]=0; bg[yy>588]=1; bg[(yy<40)&(xx<600)]=1; bg[(yy<66)&(xx<330)]=1
    # the hull's own outline under the gunwale
    bg|=(yy>420)&(xx<190-(yy-430)*0.0)&(xx<165+(yy-480)*.22)&(yy>470)&~((xx>150)&(yy<590)&(xx>165+(yy-480)*.22)); bg|=(yy>500)&(xx>900-(yy-500)*.62)
    s=N.binary_opening(~bg,iterations=1); s=N.binary_dilation(s,iterations=1)&~(bg&(mx<20)&N.binary_erosion(bg,iterations=2)); o=np.dstack([a,s.astype(np.uint8)*255]); 
    sm=cv2.resize(o,(472,300),interpolation=cv2.INTER_AREA); sm[...,3]=(sm[...,3]>110)*255; Image.fromarray(sm).save(O+'ship_r.png')
    # the pirates: the same lines gone black; the King's ship painted out under a skull
    h=cv2.cvtColor(sm[...,:3],cv2.COLOR_RGB2HSV).astype(np.float32); red=((h[...,0]<9)|(h[...,0]>168))&(h[...,1]>120); gold=(h[...,0]>=9)&(h[...,0]<30)&(h[...,2]>110)&(h[...,1]>90); p=sm[...,:3].astype(np.float32); g=p.mean(2,keepdims=True)
    y,x=np.mgrid[0:300,0:472]; em=gold&(x>205)&(x<300)&(y>112)&(y<196); red|=em
    p=np.where(red[...,None],np.clip(g*.62+14,0,96)*np.array((.92,.86,1.0)),p); p=np.where((gold&~em)[...,None],p*np.array((.62,.50,.46)),p); p[em]=(40,36,44)
    cx,cy=252,150; e1=((x-cx)/17.)**2+((y-cy)/15.)**2<1; jaw=(abs(x-cx)<9)&(y>cy+8)&(y<cy+21); eye=((abs(x-cx)-7)/4.5)**2+((y-cy-1)/5.)**2<1; nose=(abs(x-cx)<2.2)&(abs(y-cy-9)<3); teeth=(y>cy+15)&((x-cx)%4==0)
    bone=((abs((y-cy-28)-(x-cx)*.36)<2.4)|(abs((y-cy-28)+(x-cx)*.36)<2.4))&(abs(x-cx)<32); sk=(e1|jaw)&~eye&~nose&~(teeth&jaw); p[bone|sk]=(206,198,184); p[(bone|sk)&~np.roll(bone|sk,1,0)]=(236,230,214)
    q=sm.copy(); q[...,:3]=np.clip(p,0,255); Image.fromarray(q).save(O+'ship_p.png')
    v=Image.new('RGB',(960,620),(60,90,130)); 
    for i,q2 in enumerate((sm,q)): im=Image.fromarray(q2); v.paste(im,(i*480,0),im)
    v.save('/tmp/m2/ships.png')
