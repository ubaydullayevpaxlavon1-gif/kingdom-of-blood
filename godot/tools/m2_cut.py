"""Cuts the pieces of the user's own sheets (abandoned outpost, royal ship) into single sprites: python3 tools/m2_cut.py <outpost.png> <ship.png>"""
import sys, json, numpy as np, cv2
from PIL import Image, ImageDraw
from scipy import ndimage as N
def clean(rgb, mask, colors=26, sh=.5):
    """soft, blocky upscaled pixels -> firm ones of a small palette with a one pixel dark outline"""
    c=rgb.astype(np.float32); b=cv2.GaussianBlur(c,(0,0),1.1); c=np.clip(c+(c-b)*sh,0,255)
    p=c[mask]; 
    if len(p)<40: return None
    r=np.random.default_rng(2); s=p[r.choice(len(p),min(len(p),6000))]
    _,_,pal=cv2.kmeans(s,min(colors,len(s)//4),None,(3,30,.5),2,cv2.KMEANS_PP_CENTERS)
    k=np.concatenate([((c[y:y+64,:,None]-pal[None,None])**2).sum(3).argmin(2) for y in range(0,len(c),64)])
    o=np.zeros(mask.shape+(4,),np.uint8); o[...,:3]=pal[k]; o[...,3]=mask*255
    return o
def ring(o):
    o=np.pad(o,((1,1),(1,1),(0,0))); B=o[...,3]>0; g=np.zeros_like(B); g[1:]|=B[:-1]; g[:-1]|=B[1:]; g[:,1:]|=B[:,:-1]; g[:,:-1]|=B[:,1:]; o[g&~B]=(12,9,14,255); return o
def pieces(img, box, thr=38, join=2, minpx=90):
    x0,y0,x1,y1=box; a=img[y0:y1,x0:x1]; m=a.max(2)>thr; j=N.binary_dilation(m,iterations=join); l,n=N.label(j); out=[]
    for i,o in enumerate(N.find_objects(l)):
        s=(l[o]==i+1)&m[o]
        if s.sum()<minpx: continue
        s=N.binary_fill_holes(N.binary_closing(np.pad(s,3),iterations=2))[3:-3,3:-3]
        ys,xs=np.nonzero(s); s=s[ys.min():ys.max()+1,xs.min():xs.max()+1]; r=a[o][ys.min():ys.max()+1,xs.min():xs.max()+1]
        out.append((x0+o[1].start+xs.min(),y0+o[0].start+ys.min(),r,s))
    return out
if __name__=='__main__':
    A=np.asarray(Image.open(sys.argv[1]).convert('RGB')); B=np.asarray(Image.open(sys.argv[2]).convert('RGB'))
    S={'in':pieces(A,(846,392,1266,612)),'out':pieces(A,(12,656,498,838)),'fr':pieces(A,(12,70,462,346),join=3),'ob':pieces(B,(826,350,1155,602)),'me':pieces(B,(1180,430,1512,574)),'mo':pieces(B,(12,815,548,982),join=2)}
    import pickle; pickle.dump(S,open('/tmp/m2/pieces.pkl','wb'))
    for k,L in S.items():
        W=max(p[0]+p[3].shape[1] for p in L)-min(p[0] for p in L)+10; x0=min(p[0] for p in L); y0=min(p[1] for p in L); H=max(p[1]+p[3].shape[0] for p in L)-y0+10
        im=Image.new('RGB',(W,H),(70,110,80)); d=None
        for x,y,r,s in L: q=ring(np.dstack([r,s*255]).astype(np.uint8)); im.paste(Image.fromarray(q),(x-x0,y-y0),Image.fromarray(q))
        im=im.resize((W*3,H*3),0); d=ImageDraw.Draw(im)
        for i,(x,y,r,s) in enumerate(L): d.text(((x-x0)*3,(y-y0)*3),str(i),fill=(255,255,0),stroke_width=2,stroke_fill=(0,0,0),font_size=26)
        im.save(f'/tmp/m2/cut/{k}.png'); print(k,len(L),im.size)
