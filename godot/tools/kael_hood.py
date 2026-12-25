"""Kael's HUD portrait: the hooded stranger of the prologue (assets/cine/o_hood.jpg), 32x34 hard pixels, face lost in the dark."""
import os,numpy as np; from PIL import Image,ImageDraw
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); k=1024/700
im=Image.open(R+'/assets/cine/o_hood.jpg').convert('RGB')
sil=[(283,108),(300,75),(330,42),(365,24),(400,20),(432,30),(462,55),(483,96),(472,95),(488,140),(498,185),(498,212),(540,235),(585,262),(610,290),(640,394),(200,394),(205,340),(240,300),(255,262),(290,238),(282,205),(292,165),(290,130)]
hole=[(287,122),(300,104),(330,98),(352,112),(374,128),(372,148),(392,150),(408,190),(414,225),(392,240),(374,262),(345,250),(300,238),(286,212),(298,170)]
m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon([(x*k,y*k) for x,y in sil],fill=255)
h=Image.new('L',im.size,0); ImageDraw.Draw(h).polygon([(x*k,y*k) for x,y in hole],fill=255)
x0,y0,w=222,6,352; box=tuple(int(v*k) for v in(x0,y0,x0+w,y0+w*34/32))
S=(32,34)
a=np.asarray(im.crop(box).resize(S,Image.BOX),float); mk=np.asarray(m.crop(box).resize(S,Image.BOX))>120; ho=np.asarray(h.crop(box).resize(S,Image.BOX))>150
a=np.clip((a-14)*2.15+16,0,255); g=a.mean(2,keepdims=True); a=g+(a-g)*.80
a=a*np.array([.92,.98,1.12])
yy,xx=np.mgrid[0:34,0:32]
d=np.hypot((xx-17)/20,(yy-13)/20)[...,None]; bg=np.array([74,20,26])*(1-np.clip(d,0,1))+np.array([22,8,13])*np.clip(d,0,1); out=np.round(bg/9)*9
out[mk]=np.round(a[mk]/11)*11
out[ho]=[7,6,10]
# rim: moonlight on the left edge of the hood, embers on the right; dark line round the figure
for y in range(34):
    for x in range(32):
        if mk[y,x] and not ho[y,x]:
            if x and not mk[y,x-1] or y and not mk[y-1,x]: out[y,x]=out[y,x]*.45+np.array([96,104,122])*.55 if x<18 else out[y,x]*.45+np.array([150,62,44])*.55
            elif x<31 and not mk[y,x+1]: out[y,x]=out[y,x]*.45+np.array([150,58,40])*.55
        elif not mk[y,x] and any(0<=y+j<34 and 0<=x+i<32 and mk[y+j,x+i] for i,j in((1,0),(-1,0),(0,1),(0,-1))): out[y,x]=[9,6,10]
ex,ey=int((373-x0)/w*32),int((149-y0)/w*32); out[ey,ex]=[226,40,34]
for i,j in((-1,0),(1,0),(0,1),(0,-1)): out[ey+j,ex+i]=np.maximum(out[ey+j,ex+i]*.6,[74,12,16])
Image.fromarray(np.clip(out,0,255).astype(np.uint8)).save(R+'/assets/portraits/kael_hud.png')
