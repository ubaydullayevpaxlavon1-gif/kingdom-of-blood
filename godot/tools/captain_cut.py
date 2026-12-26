"""The Captain, cut from the user's own sheet (4 walks of 8 frames + the throw of 3 knives) into one game sheet.
cells 56x56, feet at (28,52); rows: 0 front 1 back 2 left 3 right 4 throw (4, facing right)"""
import sys, itertools, numpy as np, cv2
from PIL import Image
from scipy import ndimage as N
a=np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(np.float32); a[930:985,915:]=250
rows=[(8,214),(222,424),(441,631),(646,835),(862,1055)]; H=44/200.0; CW,CH,FX,FY=56,56,28,52
out=np.zeros((5*CH,8*CW,4),np.uint8); d=255-a.min(2)
m0=d>70
frames=[]
for r,(y0,y1) in enumerate(rows):
    m=N.binary_fill_holes(N.binary_closing(m0[y0:y1],iterations=1)); l,n=N.label(m,np.ones((3,3)))
    ob=[(o[1].start,i+1,o) for i,o in enumerate(N.find_objects(l)) if (l[o]==i+1).sum()>2500]; ob.sort(); print(r,len(ob),[(o[1].stop-o[1].start,o[0].stop-o[0].start) for _,_,o in ob])
    ground=max(o[0].stop for _,_,o in ob)
    for c,(x,i,o) in enumerate(ob[:8]):
        s=l[o]==i; rgb=a[y0:y1][o]; h,w=s.shape
        s=s&(d[y0:y1][o]>25)|N.binary_erosion(s,iterations=3)
        tw,th=max(1,round(w*H)),max(1,round(h*H))
        pm=np.dstack([rgb*s[...,None],s*255.]).astype(np.float32); q=cv2.resize(pm,(tw,th),interpolation=cv2.INTER_AREA)
        al=q[...,3]; col=q[...,:3]*255/np.maximum(al[...,None],1); A=al>118
        bl=cv2.GaussianBlur(col,(0,0),1); col=np.clip(col+(col-bl)*0.55,0,255); col=np.clip((col-90)*1.06+94,0,255)
        frames.append((r,c,col,A,x,w,o[0].stop-ground))
allp=np.concatenate([f[2][f[3]] for f in frames]).astype(np.float32)
_,lb,pal=cv2.kmeans(allp[np.random.default_rng(1).choice(len(allp),12000)],30,None,(3,40,.5),3,cv2.KMEANS_PP_CENTERS)
for r,c,col,A,x,w,dy in frames:
    k=((col[:,:,None]-pal[None,None])**2).sum(3).argmin(2); s=np.zeros(A.shape+(4,),np.uint8); s[...,:3]=pal[k]; s[...,3]=A*255
    s=np.pad(s,((1,1),(1,1),(0,0))); B=s[...,3]>0; g=np.zeros_like(B); g[1:]|=B[:-1]; g[:-1]|=B[1:]; g[:,1:]|=B[:,:-1]; g[:,:-1]|=B[:,1:]; s[g&~B]=(12,9,12,255)
    # stand her on the middle of her head and shoulders, so she does not sway from frame to frame
    B=s[...,3]>0; up=B[:int(len(B)*.45)]; cx=int(round(np.nonzero(up)[1].mean()))
    y=r*CH+FY-s.shape[0]+1+round(dy*H); xx=c*CW+FX-cx
    for j in range(s.shape[0]):
        for i in range(s.shape[1]):
            if s[j,i,3] and 0<=y+j<out.shape[0] and c*CW<=xx+i<(c+1)*CW: out[y+j,xx+i]=s[j,i]
Image.fromarray(out).save('assets/folk/captain.png')
v=Image.new('RGBA',(8*CW,5*CH),(70,90,60,255)); v.alpha_composite(Image.fromarray(out)); v.resize((8*CW*3,5*CH*3),0).save('/tmp/m2/cap.png')
