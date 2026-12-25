"""THE FORGE. Every weapon and every thing Kael can carry, wrought once in high relief (outline, height, metal), then lit from the
upper left and struck into hard pixels: a model at 48 angles for the hand, a 44 px icon, a 20 px icon, a large one for the paper doll.
python3 tools/forge.py  ->  assets/arms/  (arms.json, <id>.dat, icons.png, small.png, held/*.png, items.png)"""
import os,sys,json,math,numpy as np,cv2,zstandard
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=HERE+'/../assets/arms/'
Q=16; X0,X1,Y0,Y1=-36,34,-16,16; W,H=(X1-X0)*Q,(Y1-Y0)*Q
PAL=dict(steel='aab4bd',bright='ccd4da',dark='5c626e',black='34363f',iron='7c8088',rust='7d6a5c',gold='c79a45',brass='a9803e',bronze='96683a',wood='855f39',darkwood='573d28',pale='b89a6c',leather='674428',dleather='3d2a20',
 bone='d2c6a4',ice='8cc2e2',frost='c4e4f2',blood='a01c26',ruby='d02c34',ember='f08030',coal='38302e',jade='38a078',emerald='38b060',violet='7a52b0',teal='3c9a98',sand='d0a860',cloth='8a2a2e',white='e2dccb',root='6a4a34',leaf='5a7a34',void='241e30',obs='3c4650',sapph='3a72c8',lion='d8a040',rope='b09a6c',feather='d8d2c4')
def ramp(h,metal):
    c=np.array([int(h[i:i+2],16) for i in(0,2,4)])/255.; f=(.28,.55,.88,1.22,1.62) if metal else (.32,.60,.88,1.12,1.36)
    return [np.clip(c*k+np.array([.02,0,-.02])*(i-2)*.5,0,1)*255 for i,k in enumerate(f)]
METAL={'steel','bright','dark','black','iron','gold','brass','bronze','ice','frost','ruby','emerald','sapph','obs','jade','blood','lion'}
MAT=list(PAL); RAMP=np.array([ramp(PAL[m],m in METAL) for m in MAT]); _g=RAMP.mean(2,keepdims=True); RAMP=_g+(RAMP-_g)*.86
class Piece:
    def __init__(s): s.h=np.zeros((H,W),np.float32); s.m=np.full((H,W),255,np.uint8); s.e=np.zeros((H,W),np.uint8); s.z=1.
    def mask(s,poly,hole=None):
        k=np.zeros((H,W),np.uint8); p=np.array([[(x-X0)*Q,(y-Y0)*Q] for x,y in poly],np.float32); cv2.fillPoly(k,[np.round(p*16).astype(np.int32)],255,cv2.LINE_8,4); return k>0
    def put(s,k,mat,bev=1.,ht=.9,dz=0.,glow=0,shape='ridge',keep=False):
        if not k.any(): return
        d=cv2.distanceTransform(k.astype(np.uint8),cv2.DIST_L2,5)/Q
        if shape=='ridge': g=np.minimum(d,bev)*ht
        elif shape=='round': r=max(d.max(),.1); g=np.sqrt(np.maximum(0,r*r-(r-d)**2))*ht
        elif shape=='flat': g=np.minimum(d,.35)*ht
        s.z+=dz; base=s.h[k] if keep else s.z
        s.h[k]=(base if keep else s.z)+g[k]; s.m[k]=MAT.index(mat); s.e[k]=glow
    def poly(s,pts,mat,**k): s.put(s.mask(pts),mat,**k)
    def rib(s,pts,ws,mat,**k): s.poly(ribbon(pts,ws),mat,**k)
    def rod(s,x0,x1,r,mat,y=0,y1=None,**k): k.setdefault('shape','round'); s.rib([(x0,y),(x1,y if y1 is None else y1)],[r,r],mat,**k)
    def disc(s,x,y,r,mat,**k): k.setdefault('shape','round'); s.poly([(x+r*math.cos(a*.196),y+r*math.sin(a*.196)) for a in range(32)],mat,**k)
    def groove(s,pts,ws,dep=.35):          # a fuller, a carved line
        k=s.mask(ribbon(pts,ws)); d=cv2.distanceTransform(k.astype(np.uint8),cv2.DIST_L2,5)/Q; s.h[k]-=np.minimum(d[k],.5)*dep*2
    def paint(s,pts,ws,mat,glow=0): k=s.mask(ribbon(pts,ws))&(s.m<255); s.m[k]=MAT.index(mat); s.e[k]=glow
    def wrap(s,x0,x1,r,a,b,n=4,y=0):        # a bound grip
        s.rod(x0,x1,r,a,y=y); L=(x1-x0)/n
        for i in range(n): s.paint([(x0+L*(i+.15),y-r),(x0+L*(i+.65),y+r)],[.22,.22],b); s.groove([(x0+L*(i+.15),y-r),(x0+L*(i+.65),y+r)],[.22,.22],.5)
def ribbon(pts,ws):
    p=np.array(pts,float); t=np.gradient(p,axis=0); t/=np.linalg.norm(t,axis=1,keepdims=True)+1e-9; n=np.stack([-t[:,1],t[:,0]],1)
    w=[x if isinstance(x,tuple) else (x,x) for x in ws]; a=p-n*np.array([[q[0]] for q in w]); b=p+n*np.array([[q[1]] for q in w]); return list(map(tuple,a))+list(map(tuple,b[::-1]))
def curve(x0,x1,c,n=12,y=0): return [(x0+(x1-x0)*i/n,y+c*(i/n)**2) for i in range(n+1)]
def lerpw(a,b,n=12,tip=2): return [a+(b-a)*i/n if i<=n-tip else (a+(b-a)*(n-tip)/n)*(n-i)/tip for i in range(n+1)]
def blade(P,x0,x1,w0,w1,mat='steel',c=0,tip=2,full=True,n=16,**k):
    pts=curve(x0,x1,c,n); P.rib(pts,lerpw(w0,w1,n,tip),mat,bev=9,ht=k.pop('ht',.85),dz=.2,**k)
    if full: P.groove(pts[1:int(n*.66)],[w0*.26]*(int(n*.66)-1),.7)
def hilt(P,g0=-2,g1=3.4,gx=4,gw=3.2,gr='leather',gr2='dleather',gm='gold',pom=1.15,gem=None,n=4,r=.72,droop=0,gt=.62):
    P.wrap(g0,g1,r,gr,gr2,n); P.disc(g0-pom*.6,0,pom,gm,dz=.2)
    if gem: P.disc(g0-pom*.6,0,pom*.5,gem,dz=.2)
    P.rib([(gx+droop,-gw),(gx+droop*.3,-gw*.5),(gx,0),(gx+droop*.3,gw*.5),(gx+droop,gw)],[gt*1.15,gt*.8,gt*1.2,gt*.8,gt*1.15],gm,shape='round',dz=.3)
    if gem: P.disc(gx,0,.7,gem,dz=.4)
def shaft(P,x0,x1,r=.6,mat='wood',bands='brass',at=()):
    P.rod(x0,x1,r,mat); 
    for a in at: P.rod(a,a+.7,r*1.35,bands,dz=.1)
A={}
def arm(id,name,kind,desc,rar=0,**k):
    def d(f): A[id]=dict(name=name,kind=kind,desc=desc,rar=rar,f=f,**k); return f
    return d
# =============================================================== Kael's own arms and the common smith's
@arm('sword','Longsword','sword','Balanced. Three-strike combo.')
def _(P): blade(P,4.4,20.5,1.15,.9); hilt(P,droop=.4)
@arm('greatsword','Greatsword','greatsword','Slow, wide, breaks stances.',1,price=1300)
def _(P): blade(P,6,29,1.9,1.5,tip=2); P.rib([(6.4,0),(8.4,0)],[1.0,1.0],'dleather',dz=.2); hilt(P,-4.5,4.6,5.4,4.4,n=6,pom=1.4,gm='brass',droop=.7); 
@arm('axe','Bearded Axe','axe','Heavy chops, bites deep.',1,price=700)
def _(P):
    shaft(P,-5,17.5,at=(-4.6,11)); P.poly([(12.4,-.9),(16.6,-.9),(17.6,-1.8),(18.6,-1.2),(18.2,2.4),(18.8,6.8),(14.6,7.6),(11.0,6.4),(12.6,3.4),(12.8,1.0)],'steel',bev=1.4,ht=.8,dz=.3); P.rod(12.2,17.0,1.0,'iron',dz=.3)
@arm('spear','Pike','spear','Long thrusts, keeps foes away.',1,price=550)
def _(P): shaft(P,-10,21,at=(-9.6,18.6)); P.rib([(20.6,0),(22,0),(24,0),(29.5,0)],[.7,1.0,1.9,.05],'steel',bev=9,ht=.8,dz=.3)
@arm('dagger','Rondel Dagger','dagger','Lightning fast, deadly ripostes.',1,price=400)
def _(P): blade(P,3.2,12.4,.95,.5,tip=5,full=False); P.wrap(-1.6,2.6,.62,'leather','dleather',4); P.disc(-2.2,0,1.0,'brass'); P.rib([(2.9,-1.7),(2.9,1.7)],[.5,.5],'brass',shape='round',dz=.3)
@arm('bow','Hunting Bow','bow','Arrows. Heavy shot pierces.',1,price=800)
def _(P,p=0): bow(P,p,'wood','leather','rope')
def bow(P,p,wood,grip,string,horn=None,w=.8,H_=11.,rc=1.6):
    b=5.2-p*1.0; e=11.0-p*1.6*1.0; pts=[]
    for i in range(17): a=(i-8)/8.; pts.append((b*(1-abs(a)**2*1.05)+(rc if abs(a)>.93 else 0)*0+ -p*1.6*abs(a)**2, a*(H_-p*.8)))
    P.rib(pts,[w*(.45+.75*(1-abs((i-8)/8.))) for i in range(17)],wood,shape='round',dz=.2)
    if horn: P.rib(pts[:3],[w*.7,w*.7,w*.6],horn,shape='round',dz=.2); P.rib(pts[-3:],[w*.6,w*.7,w*.7],horn,shape='round',dz=.2)
    P.rib(pts[6:11],[w*1.35]*5,grip,shape='round',dz=.2)
    m=(pts[0][0]-p*5.2,0); P.rib([pts[0],m],[.24,.24],string,shape='flat',dz=.2); P.rib([m,pts[-1]],[.24,.24],string,shape='flat')
    if p>0: P.rib([m,(m[0]+14,0)],[.3,.3],'pale',shape='flat',dz=.3); P.poly([(m[0]+13.6,-1.0),(m[0]+16.8,0),(m[0]+13.6,1.0)],'bright',dz=.2); P.poly([(m[0]-.4,-1.0),(m[0]+2.6,-.9),(m[0]+3.2,0),(m[0]+2.6,.9),(m[0]-.4,1.0)],'feather',dz=.1)
@arm('shortsword','Arming Sword','sword','Short and quick. A soldier\'s first blade.',0,price=300,mod=dict(spd=.86,dmg=.88,reach=.9))
def _(P): blade(P,4.0,17,1.05,.8); hilt(P,-1.6,3.2,3.7,2.6,gm='iron',pom=1.0)
@arm('messer','Hunter\'s Messer','sword','A knife that grew up. Cuts wide and wet.',1,price=520,mod=dict(dmg=1.08,crit=.18,reach=.95))
def _(P): P.rib(curve(3.8,18.8,-1.4,14),[(1.0,.9)]*8+[(1.05,1.15),(1.1,1.35),(1.1,1.5),(.9,1.6),(.3,1.4),(-.3,.9),(-.8,.8)],'steel',bev=1.0,ht=.9,dz=.2); hilt(P,-1.8,3.2,3.7,1.8,gm='iron',gr='darkwood',gr2='leather',pom=.8)
@arm('morningstar','Morning Star','axe','A ball of spikes. Armour is only a suggestion.',1,price=760,mod=dict(poise=2.1,spd=1.32,crit=.1))
def _(P):
    shaft(P,-5,14,at=(-4.6,2.4,12.2)); star(P,16.6,0,2.9,'iron','bright')
def star(P,x,y,r,m,sp,n=10):
    for i in range(n): a=i*math.tau/n; P.poly([(x+math.cos(a+.26)*r*.8,y+math.sin(a+.26)*r*.8),(x+math.cos(a)*r*1.62,y+math.sin(a)*r*1.62),(x+math.cos(a-.26)*r*.8,y+math.sin(a-.26)*r*.8)],sp,bev=9)
    P.disc(x,y,r,m,dz=.6)
    for a in range(5): P.poly([(x+math.cos(a*1.256+q)*r*(.28 if q else .55)*.9*(1 if q else 0)+math.cos(a*1.256)*r*.45,y+math.sin(a*1.256)*r*.45+math.sin(a*1.256+q)*r*.28*(1 if q else 0)) for q in(0,2.1,4.2)],sp,bev=9,ht=2.2,dz=.05)
@arm('crossbow','Crossbow','bow','Slow to span, hits like a mule.',2,price=1600,mod=dict(spd=1.55,dmg=1.65,poise=1.2,crit=.2))
def _(P,p=0): xbow(P,p)
def xbow(P,p,stock='wood',limb='iron',tr='brass'):
    P.poly([(-9,-1.0),(-4,-1.1),(0,-.8),(13,-.8),(13,.8),(0,.8),(-4,2.0),(-9,2.6)],stock,shape='round'); P.rod(3,11,.4,'pale',dz=.2); P.rod(12.2,13.6,1.3,tr,dz=.3)
    k=p*1.4; pts=[(11.5-abs(a)**1.7*(4.2+k),a*(9.6-k*.6)) for a in np.linspace(-1,1,15)]; P.rib(pts,[.42+.42*(1-abs(a)) for a in np.linspace(-1,1,15)],limb,shape='round',dz=.3)
    m=(pts[0][0]-.4-p*3.0,0); P.rib([pts[0],m],[.24,.24],'rope',shape='flat',dz=.1); P.rib([m,pts[-1]],[.24,.24],'rope',shape='flat'); P.rib([(2.2,1),(1.2,2.8)],[.3,.3],'iron',shape='round')
    P.rib([(m[0]+.2,0),(15.4,0)],[.34,.34],'pale',shape='flat',dz=.3); P.poly([(15,-1),(18,0),(15,1)],'bright',dz=.2)
# =============================================================== the kingdoms' men-at-arms
@arm('k_town','Crownsworn Sword','sword','Carried by the knights of Stefan XV. The oath is engraved where only the bearer can see it.',2,zone='town',price=1500,mod=dict(dmg=1.18,poise=1.2))
def _(P): blade(P,4.4,21.5,1.35,1.05); P.paint([(5,0),(13,0)],[.2,.2],'gold'); hilt(P,droop=-.8,gw=3.6,gem='ruby',gr='cloth',gr2='dleather',pom=1.3)
@arm('k_town2','Stormhold Halberd','spear','The gate guard\'s argument. Axe, hook and spike on six feet of ash.',2,zone='town',price=1700,mod=dict(dmg=1.32,spd=1.22,arc=.9,poise=1.5))
def _(P): halberd(P,'steel','brass','wood')
def halberd(P,m,b,w,big=1.):
    shaft(P,-10,20,mat=w,bands=b,at=(-9.6,8,14)); P.poly([(14.8,.4),(19.4,.4),(20.4,1.6),(21.0,5.4),(18.6,6.9),(14.6,6.6),(13.0,4.9),(14.6,2.4)],m,bev=1.4,ht=.8,dz=.3); P.poly([(15.6,-.4),(18.6,-.4),(17.6,-2.6),(15.0,-5.2),(15.8,-2.6)],m,bev=9,dz=.1)
    P.rib([(19.4,0),(21,0),(23,0),(28.4,0)],[.7,.8,1.25,.05],m,bev=9,dz=.3); P.rod(14.4,19.6,.95,b,dz=.3)
@arm('k_forest','Thornleaf Blade','sword','Forged leaf upon leaf by the Blackwood rangers. It never rings, it whispers.',2,zone='forest',price=1500,mod=dict(spd=.88,dmg=1.05,crit=.2))
def _(P): P.rib([(4.4,0),(7,0),(11,0),(15,0),(18,0),(21.6,0)],[.9,.9,1.35,1.85,1.45,.05],'steel',bev=9,ht=.85,dz=.2); P.paint([(5,0),(17.5,0)],[.18,.14],'leaf'); hilt(P,gm='bronze',gr='root',gr2='leaf',droop=1.3,gw=3.3,gem='emerald')
@arm('k_forest2','Stag Spear','spear','A ranger\'s spear crowned with antler. The deer gave it willingly, they say.',1,zone='forest',price=1100,mod=dict(spd=.95,crit=.18))
def _(P):
    shaft(P,-10,20,mat='darkwood',bands='leaf',at=(-3,3,16)); [P.rib([(17.4,s*.4),(19.2,s*2.4),(21.6,s*3.2)],[.5,.42,.1],'bone',shape='round',dz=.05) for s in(-1,1)]; [P.rib([(18.6,s*1.8),(18.2,s*3.8)],[.35,.1],'bone',shape='round') for s in(-1,1)]; P.rib([(19.6,0),(21,0),(23.4,0),(29,0)],[.6,.8,1.6,.05],'steel',bev=9,dz=.3); P.rib([(15.6,.6),(13.6,3.0)],[.5,.2],'feather'); P.rib([(15,.6),(12.4,2.0)],[.5,.2],'leaf')
@arm('k_desert','Sunscar Scimitar','sword','The dunes taught its curve. One long, thirsty cut.',2,zone='desert',price=1500,mod=dict(spd=.92,dmg=1.12,arc=1.25,crit=.16))
def _(P): scim(P,'steel','gold','cloth',1.0)
def scim(P,m,g,gr,k=1.,gem='ruby'):
    pts=[(4.2,0),(7,-.1),(10,-.7),(13,-1.9),(16,-3.8),(18.6,-6.2),(20.2,-8.6)]; P.rib(pts,[(.8,.8),(.85,.85),(.9,1.0),(.95,1.35),(1.0,1.75),(.7,1.4),(.05,.05)],m,bev=1.1,ht=.9,dz=.2); P.paint([(5.4,0),(9.8,-.5),(12.6,-1.5)],[.16,.16,.16],g)
    P.wrap(-1.4,3.2,.7,gr,'dleather',4); P.rib([(-1.2,0),(-2.6,.4),(-3.4,1.6)],[.8,.9,.7],g,shape='round',dz=.2); P.rib([(3.0,-2.6),(3.7,-1),(3.7,1),(4.6,2.8)],[.45,.55,.55,.45],g,shape='round',dz=.3); P.disc(3.7,0,.62,gem,dz=.3)
@arm('k_desert2','Dune Glaive','spear','The palace guard dances with it. The dance ends once.',2,zone='desert',price=1600,mod=dict(dmg=1.22,arc=1.0,spd=1.12))
def _(P): shaft(P,-10,16,mat='darkwood',bands='gold',at=(-9.6,2,9,14)); P.rib([(15.6,0),(18,.1),(21,-.3),(24,-1.6),(27.2,-4.0)],[(.8,.8),(1.0,1.5),(.9,2.1),(.7,1.7),(.05,.05)],'steel',bev=1.2,dz=.3); P.poly([(18.4,-.8),(20.6,-1.1),(17.6,-3.0)],'steel',bev=9); P.rod(14.6,16.6,1.1,'gold',dz=.3); P.rib([(14.6,.8),(12.6,3.6)],[.8,.3],'teal')
@arm('k_snow','Frostbeard','axe','Double-bitted, rune-cut, and older than the snow lords who swing it.',2,zone='snow',price=1700,mod=dict(dmg=1.55,spd=1.34,poise=1.95,arc=1.2))
def _(P):
    shaft(P,-6,17.6,r=.7,mat='darkwood',bands='iron',at=(-5.6,3,9.6)); 
    for s in(-1,1): P.poly([(12.8,s*.6),(17.0,s*.6),(18.2,s*2.0),(20.2,s*4.4),(18.6,s*6.6),(15.4,s*7.4),(12.0,s*6.9),(10.0,s*5.0),(11.8,s*2.4)],'steel',bev=1.5,ht=.8,dz=.3*(s>0)); P.paint([(14.4,s*2.0),(14.0,s*3.4),(15.6,s*4.2)],[.24]*3,'ice',1)
    P.rod(12.2,17.8,1.15,'iron',dz=.4); P.rib([(1,.6),(-.6,2.2)],[.9,.4],'bone')
@arm('k_snow2','Boar Spear','spear','Cross-winged so the boar cannot climb the shaft to reach you.',1,zone='snow',price=1100,mod=dict(dmg=1.18,poise=1.3,spd=1.14))
def _(P): shaft(P,-10,19,r=.68,mat='darkwood',bands='iron',at=(-9.6,15)); P.rib([(17.4,-3.2),(18.4,0),(17.4,3.2)],[.4,.7,.4],'iron',shape='round',dz=.2); P.rib([(18.6,0),(20.4,0),(22.6,0),(29,0)],[.7,1.5,2.0,.05],'steel',bev=9,dz=.3); P.groove([(20,0),(26,0)],[.3,.2],.6)
@arm('k_high','Highland Claymore','greatsword','Four quatrefoils and a grudge. Handed down with both.',2,zone='high',price=2100,mod=dict(dmg=1.88,spd=1.5,reach=1.34))
def _(P):
    blade(P,6,30,1.6,1.3,tip=2); P.wrap(-5,4.8,.75,'leather','dleather',7); P.disc(-5.6,0,1.35,'iron'); 
    for s in(-1,1): P.rib([(5.4,0),(6.4,s*2.6),(8.2,s*5.0)],[.75,.6,.5],'iron',shape='round',dz=.1); [P.disc(8.6+a,s*(5.4+b),.62,'iron') for a,b in((0,0),(.8,.5),(-.5,.7))]
@arm('k_swamp','Mire Trident','spear','For eels. Mostly for eels.',1,zone='swamp',price=1000,mod=dict(dmg=1.12,arc=.65,crit=.16))
def _(P): trident(P,'rust','root','rope'); P.rib([(12,.5),(10.6,3.2)],[.5,.2],'bone')
def trident(P,m,w,b,barb=1,gem=None):
    shaft(P,-10,19,mat=w,bands=b,at=(-3,4,14.6)); P.rib([(21.4,-3.4),(19.6,-3.0),(18.6,-1.4),(18.4,0),(18.6,1.4),(19.6,3.0),(21.4,3.4)],[.55]*7,m,shape='round',dz=.3)
    for y,x in((-3.4,26.6),(0,28.6),(3.4,26.6)):
        P.rib([(20.6 if y else 18.4,y),(x-1.6,y),(x,y)],[.5,.45,.05],m,shape='round',dz=.1)
        if barb: P.poly([(x-3.2,y-1.2),(x+.2,y),(x-3.2,y+1.2),(x-2.4,y)],m,bev=9,dz=.1)
    if gem: P.disc(18.6,0,1.0,gem,dz=.4,glow=1)
@arm('k_hollow','Veilflame','greatsword','A waved blade that burns without heat. The mourners carry it to funerals. And from them.',2,zone='hollow',price=2300,mod=dict(dmg=1.72,spd=1.42,crit=.16),el='shadow')
def _(P): flam(P,'dark','violet','iron')
def flam(P,m,g,h,x1=28.5):
    n=26; pts=[(6+(x1-6)*i/n,math.sin(i*1.05)*.55*(1-i/n*.5)) for i in range(n+1)]; P.rib(pts,[1.5-.5*i/n if i<n-3 else (1.0)*(n-i)/3 for i in range(n+1)],m,bev=9,ht=.85,dz=.2); P.paint(pts[1:20],[.24]*19,g,1); hilt(P,-4.4,4.6,5.4,4.2,n=6,gm=h,gr='void',gr2='violet',pom=1.35,gem=g,droop=1.2)
@arm('k_japan','Crimson Katana','sword','Folded a thousand times by a smith who no longer has a village.',2,zone='japan',price=2000,mod=dict(spd=.84,dmg=1.16,crit=.24,reach=1.08))
def _(P): pts=curve(4.6,23.4,-1.9,14); P.rib(pts,[(.72,.72)]*12+[(.7,.6),(.5,.45),(.02,.02)],'bright',bev=.55,ht=1.2,dz=.2); P.paint(pts[1:13],[.12]*12,'steel'); P.wrap(-4.4,3.8,.72,'cloth','white',7); P.disc(4.2,0,1.5,'black',dz=.2); P.disc(4.2,0,1.0,'gold',dz=.1); P.rod(-5,-4.2,.8,'black')
@arm('k_lava','Cinder Maul','axe','Heated in the river of fire, quenched in whoever is nearest.',2,zone='lava',price=2100,mod=dict(dmg=1.78,spd=1.58,poise=2.6,reach=1.02,st=1.6),el='fire')
def _(P):
    shaft(P,-7,16,r=.8,mat='coal',bands='bronze',at=(-6.6,1,8)); P.poly([(12,-5.6),(18.6,-5.6),(19.4,-4.6),(19.4,4.6),(18.6,5.6),(12,5.6),(11.2,4.6),(11.2,-4.6)],'black',bev=1.0,ht=1,dz=.3)
    for a in([(12.6,-3.6),(14.6,-1.6),(13.8,.6),(16.4,2.4)],[(17.8,-4.4),(16.4,-2.2),(18.2,-.4)],[(13,4.4),(15,3.4)]): P.paint(a,[.3]*len(a),'ember',1)
    for y in(-4.2,4.2): P.rib([(11.0,y),(19.6,y)],[.35,.35],'bronze',shape='round',dz=.1)
@arm('k_sunken','Tidecaller','spear','Coral grew over the shaft while its owner slept on the sea floor. He has not asked for it back.',2,zone='sunken',price=1900,mod=dict(dmg=1.25,arc=.7,spd=1.02),el='frost')
def _(P): trident(P,'teal','obs','gold',1,'frost'); [P.rib([(x,.4),(x-1,s*2.2)],[.5,.2],'ruby',shape='round') for x,s in((13,1),(11.6,-1),(9.6,1))]
@arm('k_blood','Penitent\'s Mace','axe','Every flange carries the name of a sin. There is room for more.',2,zone='blood',price=2000,mod=dict(dmg=1.5,poise=2.4,spd=1.3),el='blood')
def _(P):
    shaft(P,-5,14,r=.7,mat='black',bands='iron',at=(-4.6,3.6,11.6)); 
    for y in(-3.4,-1.8,0,1.8,3.4): P.poly([(12.6,y*.35),(14.0,y),(17.8,y*1.05),(19.6,y*.35),(16,y*.2)],'dark',bev=.8,ht=1.2,dz=.15)
    P.disc(20,0,.9,'dark',dz=.1); P.paint([(14,-3),(17,-3.2)],[.25,.25],'blood'); P.paint([(14.6,1.8),(17.4,1.9)],[.3,.3],'blood'); P.rib([(2.6,.6),(.4,3.4)],[.6,.2],'blood')
@arm('k_capital','Gilded Halberd','spear','Valdoria\'s guard polished it daily and used it never. That has changed.',2,zone='capital',price=2300,mod=dict(dmg=1.42,arc=.95,spd=1.18,poise=1.6))
def _(P): halberd(P,'bright','gold','sapph'); P.paint([(17,2.4),(17.4,4.8)],[.4,.4],'gold')
@arm('k_jungle','Jaguar Macuahuitl','axe','Obsidian teeth set in cedar. Sharper than any steel, once.',2,zone='jungle',price=2100,mod=dict(dmg=1.46,spd=1.1,crit=.26,poise=1.3),el='bleed')
def _(P):
    P.poly([(-3,-.7),(5,-.8),(7,-2.2),(19,-2.6),(20.4,-1.6),(20.4,1.6),(19,2.6),(7,2.2),(5,.8),(-3,.7)],'wood',bev=.8,dz=.1)
    for i in range(6):
        for s in(-1,1): x=8+i*2.05; P.poly([(x-.9,s*2.0),(x-.6,s*3.9),(x+.7,s*3.7),(x+1.0,s*2.0)],'obs',bev=9,ht=1.2,dz=.05)
    P.paint([(9,-.9),(12,.9),(15,-.9),(18,.9)],[.3]*4,'jade'); P.disc(13.4,0,.8,'gold',dz=.2); P.wrap(-2.6,4.4,.85,'rope','cloth',5); P.rib([(-3,.4),(-5.4,2.4)],[.6,.2],'emerald'); P.rib([(-3,0),(-6,.8)],[.6,.2],'ruby')
@arm('k_coral','Corsair Cutlass','sword','Won at dice, lost at dice, won again.',2,zone='coral',price=1500,mod=dict(spd=.88,dmg=1.1,crit=.18))
def _(P): P.rib(curve(4.2,18.6,-2.4,14),[(1.0,1.0)]*9+[(1.0,1.25),(1.0,1.5),(.9,1.6),(.5,1.4),(.1,.9),(-.4,.42)],'steel',bev=1.1,dz=.2); P.wrap(-1.6,3.4,.7,'leather','dleather',4); P.disc(-2.2,0,.95,'gold'); P.rib([(4.4,-2.0),(4.6,0),(4.0,2.6),(1.6,3.4),(-1.0,2.6),(-2.2,.6)],[.4,.8,.7,.55,.5,.4],'gold',shape='round',dz=.3)
@arm('k_aval','Dawn Lance','spear','It throws light, not shade. Sentinels of Avalorn sleep beside it.',3,zone='aval',price=2800,mod=dict(dmg=1.36,reach=1.6,crit=.2),el='holy')
def _(P):
    shaft(P,-10,17,mat='white',bands='gold',at=(-9.6,-2,5,12)); [P.rib([(16.4,s*.6),(15.6,s*3.0),(18.4,s*4.8)],[.7,.8,.05],'gold',dz=.05) for s in(-1,1)]; [P.rib([(17.4,s*.6),(18.0,s*2.2),(20.8,s*3.0)],[.6,.6,.05],'gold',dz=.05) for s in(-1,1)]; P.rib([(17,0),(19.4,0),(22,0),(30.5,0)],[.8,1.3,1.75,.05],'bright',bev=9,dz=.3); P.disc(17.4,0,1.15,'gold',dz=.3); P.disc(17.4,0,.6,'ember',glow=1,dz=.1)
@arm('k_sava','Lion Assegai','spear','Light enough to throw, too good to throw away.',2,zone='sava',price=1500,mod=dict(spd=.86,dmg=1.06,crit=.2))
def _(P): shaft(P,-9,16,r=.55,mat='darkwood',bands='lion',at=(-8,1,5,13)); P.rib([(15.6,0),(18,0),(21,0),(25,0),(28.6,0)],[.6,1.4,2.0,1.4,.05],'steel',bev=9,dz=.3); P.rib([(14.6,.5),(12.0,3.4)],[.9,.4],'lion'); P.rib([(14.2,-.5),(11.6,-2.6)],[.8,.3],'cloth'); [P.disc(x,0,.75,c) for x,c in((9,'ruby'),(10.2,'white'),(11.4,'sapph'))]
# =============================================================== taken from the hands of lords
@arm('b_butcher','The Butcher\'s Cleaver','axe','It has never been cleaned. You can feel it getting hungry.',3,boss='butcher',mod=dict(dmg=1.7,spd=1.28,poise=2.1,crit=.2),el='bleed')
def _(P):
    P.wrap(-3,5,.95,'darkwood','dleather',4); P.disc(-3.2,0,1.2,'iron'); P.poly([(5,-1.8),(18.4,-3.0),(20,-1.8),(19.4,2.4),(19.8,5.4),(12.6,6.2),(6.2,5.4),(5.4,3.6),(5.8,1.6)],'rust',bev=1.3,ht=.8,dz=.3); P.rib([(6.4,5.2),(12.6,5.9),(19.4,5.1)],[.5,.55,.5],'bright',dz=.0,keep=True)
    P.poly([(17,-.4),(18.2,-1.2),(18.6,.2),(17.6,.8)],'void',ht=-.5); [P.paint(a,w,'blood') for a,w in(([(9,5),(9.8,2),(9.2,0)],[.9,.7,.2]),([(14,5.4),(13.6,2.8)],[1.2,.3]),([(16.8,4.6),(16.4,3)],[.6,.2]))]
@arm('b_mirewitch','Mirewitch\'s Crook','spear','The lamp at its head still looks at you.',3,boss='mirewitch',mod=dict(dmg=1.28,reach=1.5,spd=1.0,crit=.2),el='poison')
def _(P): crook(P,'root','emerald','leaf')
def crook(P,w,g,l,thorn=None):
    pts=[(-10,0),(-5,.4),(0,-.3),(6,.3),(12,-.2),(16.5,0)]; P.rib(pts,[.5,.6,.6,.65,.75,.95],w,shape='round'); 
    for q in([(16,0),(18,-2.6),(21,-3.8),(24,-2.6),(25,0),(24,2.4)],[(16,0),(18.2,2.4),(21,3.4),(23.4,3.0)]): P.rib(q,[.9-.13*i for i in range(len(q))],w,shape='round',dz=.1)
    P.disc(21.2,-.3,1.9,g,dz=.2,glow=1); P.disc(20.8,-.8,.6,'white',dz=.1,glow=1); [P.rib([(x,0),(x+1.2,s*2.0)],[.5,.1],l) for x,s in((10,1),(13,-1),(4,-1))]
    if thorn: [P.poly([(x,0),(x+.8,s*2.0),(x+1.5,0)],thorn,bev=9) for x,s in((-6,1),(-2,-1),(2,1),(7.6,-1),(11.6,1),(14,-1))]
@arm('b_hollowking','Hollow King\'s Oath','greatsword','He swore it would never leave his hand. It is lighter than you expect, and colder.',3,boss='hollowking',mod=dict(dmg=1.95,spd=1.38,crit=.18,reach=1.36),el='shadow')
def _(P):
    P.rib(curve(6,30,-1.6,16),[(1.3,1.5)]*4+[(1.2,1.6)]*6+[(1.1,1.7)]*3+[(.9,1.5),(.6,1.1),(.3,.6),(.02,.02)],'dark',bev=1.2,ht=.9,dz=.2)
    for x in(11,15.4,19.8): P.poly([(x,1.0),(x+.8,2.9),(x+2.0,1.0)],'dark',bev=9)
    P.paint(curve(7,24,-.95,10),[.26]*11,'violet',1); P.wrap(-5,4.8,.78,'void','violet',7); P.disc(-5.6,0,1.5,'gold'); P.disc(-5.6,0,.7,'violet',glow=1,dz=.2); P.rib([(8.4,-5),(6.4,-3.2),(5.4,0),(6.4,3.2),(8.4,5)],[.1,.75,1.0,.75,.1],'gold',shape='round',dz=.3); [P.poly([(5.6,s*1.6),(3.2,s*2.6),(5.8,s*2.8)],'gold',bev=9) for s in(-1,1)]
@arm('b_demon','Ashen King\'s Brand','greatsword','The fire in it is not a reflection.',3,boss='demon',mod=dict(dmg=2.15,spd=1.6,poise=2.6,reach=1.34),el='fire')
def _(P):
    P.poly([(6,-1.8),(10,-2.3),(11,-3.6),(13,-2.4),(18,-2.5),(19.4,-3.7),(21,-2.3),(25.6,-2.0),(30.6,.2),(26,2.4),(22,2.4),(20.6,3.8),(18.6,2.5),(13.6,2.4),(12,3.7),(10.4,2.3),(6,1.8)],'black',bev=2.0,ht=.8,dz=.2)
    P.paint([(7,0),(10,.5),(13,-.4),(17,.4),(21,-.3),(26,.2)],[.5,.35,.5,.35,.4,.1],'ember',1); [P.paint(a,[.2,.12],'ember',1) for a in([(10,.4),(11.6,2)],[(13,-.4),(14.6,-1.8)],[(17,.4),(18.6,1.9)],[(21,-.3),(22.4,-1.7)])]
    P.wrap(-5,4.8,.85,'coal','bronze',6); P.disc(-5.7,0,1.5,'bronze'); P.rib([(9,-5.4),(6.2,-4),(5.4,0),(6.2,4),(9,5.4)],[.1,.9,1.1,.9,.1],'dark',shape='round',dz=.3); P.disc(5.4,0,1.0,'ember',glow=1,dz=.2)
@arm('b_regent','Aldric\'s Last Lesson','sword','The sword he taught you with. It remembers every mistake you made.',3,boss='regent',mod=dict(dmg=1.45,spd=.92,crit=.22,poise=1.4,reach=1.1),el='blood')
def _(P): blade(P,4.6,23.6,1.25,.95,'bright'); P.paint([(5,0),(17,0)],[.3,.14],'ruby',1); P.wrap(-3,3.6,.7,'black','blood',5); P.disc(-3.7,0,1.25,'gold'); P.disc(-3.7,0,.62,'ruby',dz=.2); [P.rib([(4.2,0),(3.6,s*1.9),(5.2,s*3.4),(7.6,s*4.0)],[.8,.7,.6,.05],'gold',shape='round',dz=.1) for s in(-1,1)]; P.poly([(3.2,-1.1),(6.4,0),(3.2,1.1)],'gold',bev=9,dz=.2); P.disc(4.3,0,.75,'ruby',glow=1,dz=.2)
@arm('b_sylvaine','Sylvaine\'s Heartroot','spear','Cut it and it grows back. Drop it and it takes root.',3,boss='sylvaine',mod=dict(dmg=1.34,crit=.18,spd=1.04,arc=.7),el='bleed')
def _(P): crook(P,'darkwood','ruby','blood','blood'); P.rib([(24,-1),(27,-.4),(30,0)],[.7,.6,.05],'bone',dz=.3)
@arm('b_ozymar','Khopesh of Ozymar','sword','Three thousand years under the sand, and the edge never noticed.',3,boss='ozymar',mod=dict(dmg=1.42,arc=1.3,spd=1.0,crit=.18,poise=1.4),el='fire')
def _(P): pts=[(4.4,0),(8,0),(11,.2),(13,1.4),(15,3.0),(17.6,3.6),(20.2,2.6),(21.8,.2),(22.0,-2.0)]; P.rib(pts,[(.75,.75),(.75,.75),(.8,.85),(1.0,1.2),(1.1,1.6),(1.1,1.8),(1.0,1.7),(.7,1.2),(.05,.05)],'sand',bev=1.0,ht=1,dz=.2); P.paint(pts[:7],[.22]*7,'sapph'); P.wrap(-2.6,3.6,.75,'sapph','gold',5); P.disc(-3.2,0,1.3,'gold'); P.rib([(4.2,-1.8),(4.2,1.8)],[.7,.7],'gold',shape='round',dz=.3); P.disc(4.2,0,.6,'ruby',dz=.2)
@arm('b_halvard','Halvard\'s Frozen Vow','greatsword','He held the line for a hundred winters. The ice on the blade is not melting.',3,boss='halvard',mod=dict(dmg=2.0,spd=1.5,poise=2.5,reach=1.32),el='frost')
def _(P):
    P.poly([(6,-1.7),(25,-1.9),(30.4,0),(25,1.9),(6,1.7)],'ice',bev=9,ht=.8,dz=.2); P.rib([(7,0),(26,0)],[.7,.3],'steel',dz=.3); [P.poly([(x,s*1.2),(x+1.4,s*3.2),(x+2.6,s*1.2)],'frost',bev=9,ht=1.1) for x,s in((9,1),(12.6,-1),(16,1),(20,-1),(22.6,1))]; P.paint([(8,0),(14,0)],[.2,.2],'frost',1)
    P.wrap(-5,4.8,.8,'dark','ice',6); P.disc(-5.7,0,1.45,'iron'); P.disc(-5.7,0,.7,'frost',glow=1,dz=.2); P.rib([(6.8,-5),(5.6,-3),(5.4,0),(5.6,3),(6.8,5)],[.5,.75,1.0,.75,.5],'iron',shape='round',dz=.3); [P.poly([(6.2,s*4.0),(9.6,s*5.4),(6.4,s*5.6)],'frost',bev=9) for s in(-1,1)]
@arm('b_colossus','Riftshard','axe','A piece of the Colossus, still trying to open the sky.',3,boss='colossus',mod=dict(dmg=1.9,spd=1.52,poise=2.9,reach=1.08),el='shadow')
def _(P):
    shaft(P,-7,15,r=.85,mat='obs',bands='iron',at=(-6.6,0,8)); P.poly([(11,-3.6),(14,-6.0),(19,-5.4),(21.6,-1.4),(20.6,3.0),(17,6.4),(12.4,5.2),(10.4,1.4)],'dark',bev=2.0,ht=.8,dz=.3); [P.paint(a,[.4,.3,.15],'violet',1) for a in([(16,0),(18.4,-2.4),(19,-4.6)],[(16,0),(13.4,1.6),(12.6,4)],[(16,0),(18,2.2),(17.6,5)],[(16,0),(14,-2),(13.8,-4.6)])]; P.disc(16,0,1.5,'violet',glow=1,dz=.3)
@arm('b_champion','Champion\'s Gladius','sword','The sand of the arena is ground into the grip. Nobody has asked for it to be cleaned.',2,boss='champion',mod=dict(spd=.8,dmg=1.12,crit=.2,reach=.92))
def _(P): P.rib([(4,0),(7,0),(11,0),(14.6,0),(18.4,0)],[1.3,1.15,1.35,1.45,.05],'bright',bev=9,ht=.8,dz=.2); P.wrap(-1.2,3.2,.75,'bone','leather',4); P.disc(-2.2,0,1.5,'brass'); P.rib([(3.6,-2.2),(3.6,2.2)],[.8,.8],'brass',shape='round',dz=.3)
# ---- outlaws
@arm('o_club','Spiked Club','axe','A branch, some nails, no imagination.',0,price=250,mod=dict(dmg=1.2,spd=1.18,poise=1.6,reach=.88))
def _(P): P.rib([(-3,0),(4,0),(10,0),(15,0),(17.6,0)],[.7,.75,1.4,2.1,1.7],'wood',shape='round'); [P.poly([(x-.5,s*1.2),(x,s*3.2),(x+.5,s*1.2)],'iron',bev=9) for x,s in((11,1),(13,-1),(15,1),(16.6,-1),(9.6,-1))]; P.wrap(-2.6,2.6,.85,'cloth','dleather',3); [P.disc(x,y,.4,'iron',dz=.1) for x,y in((12,0),(14.6,.6),(14.4,-.8))]
@arm('o_sickle','Cultist\'s Sickle','dagger','Harvest tool. The crop used to scream.',1,price=650,mod=dict(dmg=.72,crit=.34,arc=1.0),el='bleed')
def _(P): P.wrap(-2,4,.62,'darkwood','dleather',4); P.disc(-2.2,0,.85,'iron'); P.rib([(4,0),(6,-1.6),(9,-2.2),(12,-1.0),(13.4,1.8),(12.6,4.4)],[(.6,.6),(.6,.7),(.6,.95),(.6,.95),(.4,.7),(.02,.02)],'steel',bev=.7,ht=1.1,dz=.2); P.paint([(9,-2.0),(12,-.8),(13.2,1.6)],[.3,.35,.2],'blood')
# =============================================================== things
I={}
def item(*n):
    def d(f): 
        for q in n: I[q]=f
        return f
    return d
def P2(x,y,c=20,k=1.): return ((x-c)*k+6,(y-c)*k)        # icon space 40x40 -> piece space
class Ic:
    def __init__(s): s.p=Piece(); s.k=.76
    def t(s,pts): return [((x-20)*s.k+6,(y-20)*s.k) for x,y in pts]
    def poly(s,pts,m,**k): s.p.poly(s.t(pts),m,**k)
    def rib(s,pts,w,m,**k): s.p.rib(s.t(pts),[(a[0]*s.k,a[1]*s.k) if isinstance(a,tuple) else a*s.k for a in w],m,**k)
    def disc(s,x,y,r,m,**k): (a,b),=s.t([(x,y)]); s.p.disc(a,b,r*s.k,m,**k)
    def paint(s,pts,w,m,glow=0): s.p.paint(s.t(pts),[a*s.k for a in w],m,glow)
    def ell(s,x,y,rx,ry,m,**k): s.poly([(x+rx*math.cos(a*.196),y+ry*math.sin(a*.196)) for a in range(32)],m,**dict(dict(shape='round'),**k))
def ringi(band,gem,style=0):
    def f(c):
        pts=[(20+10*math.sin(a*.2618),25+9.6*math.cos(a*.2618)) for a in range(25)]
        el=lambda r:c.p.mask(c.t([(20+r*math.sin(a*.098),25+(r-.4)*math.cos(a*.098)) for a in range(64)])); c.p.put(el(12)&~el(7.8),band,shape='round',ht=1.1)
        if style==1: c.rib([(9,20),(13,12),(20,9),(27,12),(30,17)],[1.5,2.2,2.6,2.4,1.8],band,shape='round',dz=.2); c.disc(28.6,14.4,1.4,gem,glow=1,dz=.2); c.disc(24.8,11.6,1.2,gem,glow=1)
        else: c.poly([(12.6,16),(15,10.6),(25,10.6),(27.4,16),(24,19.6),(16,19.6)],band,bev=1.4,dz=.4); c.poly([(14.6,14),(17,8.6),(20,6.6),(23,8.6),(25.4,14),(20,17.4)],gem,bev=9,ht=1.1,dz=.3); c.paint([(17.6,10.4),(18.4,9.4)],[.9,.9],'white',1)
    return f
for n,b,g,s in(('ring_life','brass','emerald',0),('ring_wind','bright','ice',0),('ring_fury','gold','ruby',0),('ring_greed','gold','lion',0),('ring_guard','iron','obs',0),('ring_viper','bright','emerald',1)): I[n]=ringi(b,g,s)
@item('herb')
def _(c): [c.rib([(20,34),(20+dx*.4,24),(20+dx,y)],[.8,3.4,.05],m,bev=9,dz=.2) for dx,y,m in((-13,14,'leaf'),(13,13,'leaf'),(-6,7,'emerald'),(8,6,'leaf'),(0,5,'emerald'))]; c.rib([(20,37),(20,16)],[.9,.4],'root',shape='round',dz=.2); c.rib([(15,32),(25,32)],[1.3,1.3],'rope',shape='round',dz=.2)
@item('fish')
def _(c): c.poly([(30,18),(37,10),(35,20),(37,30),(30,23)],'dark',bev=1); c.poly([(14,12),(22,7),(26,13)],'dark',bev=1); c.poly([(3,21),(8,14.6),(16,11.6),(25,13.6),(32,19),(32,22),(25,27),(15,28.6),(7,26)],'ice',shape='round',ht=.8,dz=.2); c.poly([(5,23),(12,24),(24,23),(30,21.6),(24,26.4),(15,28),(8,26)],'white',ht=.2,keep=True); c.rib([(12,14),(13.4,20),(11.6,26)],[.5]*3,'dark',keep=True,ht=0); c.disc(8.4,19,1.3,'void'); 
@item('bread')
def _(c): c.poly([(4,25),(6,17),(13,11),(22,9),(31,12),(36,19),(35,26),(28,31),(12,32)],'root',shape='round',ht=.9); [c.paint([(x,14+abs(x-20)*.12),(x+3.4,23)],[1.3,.5],'pale') for x in(11,18,25)]
@item('ember')
def _(c): c.poly([(8,30),(6,22),(12,15),(20,13),(29,15),(34,23),(31,31),(20,35)],'coal',bev=2.4,ht=.9); [c.paint(a,[1.0,1.2,.5],'ember',1) for a in([(13,28),(17,22),(15,17)],[(17,22),(24,24),(28,20)],[(24,24),(22,30),(25,33)])]; c.poly([(15,15),(13,9),(17,11),(19,3),(23,10),(26,7),(26,14),(21,17)],'ember',glow=1,shape='flat',dz=.1); c.poly([(18,14),(19.6,8.6),(22.4,13.6)],'lion',glow=1,shape='flat')
def flask(c,liq,glass='white',cork='pale',w=11):
    c.poly([(16.4,5),(23.6,5),(23,14),(29+w-11,20),(31+w-11,27),(27+w-11,34),(20,36),(13-w+11,34),(9-w+11,27),(11-w+11,20),(17,14)],glass if 0 else 'obs',shape='round',ht=.6); c.poly([(12-w+11,23),(28+w-11,23),(29.6+w-11,27),(26+w-11,33),(20,34.6),(14-w+11,33),(10.4-w+11,27)],liq,shape='round',ht=.9,dz=.2,glow=0); c.rib([(16,9.6),(24,9.6)],[1.2,1.2],'brass',shape='round',dz=.2); c.poly([(17,2.6),(23,2.6),(22.4,7),(17.6,7)],cork,bev=1,dz=.1); c.paint([(13.4,22),(12.6,28)],[.9,.7],'white',1)
@item('stoneskin')
def _(c): flask(c,'iron')
@item('estus')
def _(c): flask(c,'ember',w=12); c.paint([(17,30),(24,31)],[1.4,1.0],'lion',1)
def soul(a,b):
    def f(c): c.poly([(20,2),(24,10),(30,13),(33,22),(29,32),(20,36),(11,32),(7,22),(10,14),(15,12),(17,7)],a,shape='round',glow=1,ht=.5); c.poly([(20,11),(26,18),(27,25),(20,31),(13,25),(14,18)],b,shape='round',glow=1,dz=.2); c.disc(17.4,21,1.7,'void'); c.disc(22.8,21,1.7,'void'); c.rib([(18,26),(22,26)],[.8,.8],'void')
    return f
I['soul_s']=soul('ice','frost'); I['soul_l']=soul('ember','white')
@item('bone')
def _(c): c.rib([(11,29),(20,20),(29,11)],[2.6,1.9,2.6],'bone',shape='round'); [c.disc(x,y,3.3,'bone',dz=.05) for x,y in((8,28),(12.4,32),(28,8),(32,12))]; c.paint([(17,22),(20,21)],[.4,.4],'root')
@item('cloth')
def _(c): c.poly([(5,10),(14,7),(24,10),(35,7),(36,18),(33,30),(27,27),(22,35),(16,28),(9,32),(6,22)],'cloth',bev=2,ht=.5); [c.p.groove(c.t(a),[.9]*3,.9) for a in([(12,9),(14,18),(11,29)],[(22,11),(21,20),(22,32)],[(30,10),(29,19),(31,28)])]; c.paint([(24,15),(28,20),(26,24)],[1.8,2.4,1.0],'blood')
def ore(v,g=0):
    def f(c): c.poly([(5,28),(8,16),(16,8),(26,7),(34,16),(36,27),(28,34),(13,34)],'coal' if g==0 else 'iron',bev=3.4,ht=.8); [c.poly(a,v,bev=1.4,ht=1.1,dz=.1) for a in([(12,18),(18,13),(21,17),(15,22)],[(23,22),(30,18),(31,24),(26,28)],[(13,27),(18,25),(20,30),(15,31)],[(24,11),(28,11),(28,15)])]
    return f
I['iron']=ore('bronze'); I['silver']=ore('bright')
def cryst(a,b):
    def f(c): c.poly([(7,34),(4,22),(9,16),(14,24),(15,34)],a,bev=9,ht=1.1); c.poly([(26,34),(27,22),(33,15),(36,24),(33,34)],a,bev=9,ht=1.1); c.poly([(12,35),(13,13),(20,3),(27,13),(28,35)],b,bev=9,ht=1.0,dz=.4); c.paint([(17,12),(17,24)],[.9,.6],'white',1)
    return f
I['crystal']=cryst('sapph','ice'); I['blood_crystal']=cryst('blood','ruby')
@item('ashen')
def _(c): c.poly([(20,36),(7,24),(5,15),(10,9),(16,9),(20,13),(24,8),(31,9),(35,16),(32,25)],'coal',shape='round',ht=.8); [c.paint(a,[1.2,1.0,.4],'ember',1) for a in([(20,15),(17,22),(20,32)],[(17,22),(11,20),(9,15)],[(20,24),(27,21),(30,14)])]; c.rib([(24,9),(26,3)],[1.8,1.4],'dleather',shape='round')
@item('lantern')
def _(c): c.rib([(13,10),(15,4),(20,2),(25,4),(27,10)],[.9]*5,'dark',shape='round'); c.poly([(12,9),(28,9),(31,14),(9,14)],'dark',bev=1.2); c.poly([(11,14),(29,14),(29,32),(11,32)],'ember',glow=1,shape='flat'); c.poly([(16,29),(15,23),(20,15.6),(25,23),(24,29)],'lion',glow=1,shape='flat'); c.poly([(18.4,28),(18.4,24),(20,20),(21.6,24),(21.6,28)],'white',glow=1,shape='flat'); [c.rib([(x,14),(x,32)],[1.0,1.0],'dark',shape='round',dz=.1) for x in(11,29)]; c.rib([(20,14),(20,32)],[.4,.4],'dark',shape='round'); c.poly([(9,32),(31,32),(29,37),(11,37)],'dark',bev=1.2,dz=.1)
@item('bell')
def _(c): c.disc(20,33.6,3,'bronze'); c.poly([(17,6),(23,6),(28,13),(29.6,24),(34,31),(6,31),(10.4,24),(12,13)],'brass',shape='round',ht=.7); c.rib([(7,30),(33,30)],[1.5,1.5],'gold',shape='round',dz=.2); c.rib([(17,6),(17,2.4),(23,2.4),(23,6)],[1.2]*4,'bronze',shape='round'); c.paint([(24,18),(22,22),(25,27)],[.5,.5,.4],'void')
@item('journal')
def _(c): c.poly([(8,5),(31,5),(31,35),(8,35)],'white',bev=.6); c.poly([(7,4),(28.6,4),(28.6,34),(7,34)],'leather',bev=1.2,dz=.3); c.rib([(10.6,4.4),(10.6,33.6)],[1.6,1.6],'dleather',shape='round',dz=.1); c.poly([(15,14),(18.6,10),(22.4,14),(18.6,20)],'ruby',bev=9,dz=.2); c.rib([(27,18),(33,18)],[1.4,1.4],'brass',shape='round',dz=.2); [c.poly(a,'brass',bev=1) for a in([(24.6,4),(28.6,4),(28.6,8)],[(24.6,34),(28.6,34),(28.6,30)])]
# =============================================================== striking the pixels
LG=np.array([-.46,-.62,.64]); LG=LG/np.linalg.norm(LG)
def strike(P,ang,k,cw,ch,cx,cy,rim=True,S=6):
    """rotate the relief by ang (screen degrees, +x = along the blade), k pixels a unit, hand at (cx,cy)"""
    a=math.radians(ang); ca,sa=math.cos(a),math.sin(a); f=k*S/Q
    M=np.array([[ca*f,-sa*f,cx*S-(ca*-X0-sa*-Y0)*k*S],[sa*f,ca*f,cy*S-(sa*-X0+ca*-Y0)*k*S]],np.float64); sz=(cw*S,ch*S)
    if not hasattr(P,'nx'):
        h=cv2.GaussianBlur(P.h,(0,0),2.2); P.nx=-cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)/8*Q; P.ny=-cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)/8*Q; l=np.sqrt(P.nx**2+P.ny**2); c=np.minimum(1,1.5/(l+1e-6)); P.nx*=c; P.ny*=c
    m=cv2.warpAffine(P.m,M,sz,flags=cv2.INTER_NEAREST,borderValue=255); e=cv2.warpAffine(P.e,M,sz,flags=cv2.INTER_NEAREST); nx=cv2.warpAffine(P.nx,M,sz,flags=cv2.INTER_NEAREST); ny=cv2.warpAffine(P.ny,M,sz,flags=cv2.INTER_NEAREST)
    X=ca*nx-sa*ny; Y=sa*nx+ca*ny; l=np.sqrt(X*X+Y*Y+1); d=(X*LG[0]+Y*LG[1]+LG[2])/l
    def blk(a): return a.reshape(ch,S,cw,S).transpose(0,2,1,3).reshape(ch,cw,S*S)
    m,e,d=blk(m),blk(e),blk(d); cov=(m<255).sum(2); out=np.zeros((ch,cw,4),np.uint8); on=cov>=S*S*.42
    ys,xs=np.nonzero(on)
    for y,x in zip(ys,xs):
        q=m[y,x]; q0=q[q<255]; b=np.bincount(q0,minlength=len(MAT)).astype(float); ge=np.bincount(q0,weights=e[y,x][q<255],minlength=len(MAT)); b+=ge*1.6; i=int(b.argmax()); sel=q==i; v=d[y,x][sel].mean()
        t=0 if v<.12 else 1 if v<.44 else 2 if v<.76 else 3 if v<.92 else 4
        if ge[i]>0: t=max(t,3)
        out[y,x,:3]=np.clip(RAMP[i][t]*(1.12 if ge[i]>0 else 1),0,255); out[y,x,3]=255
    if rim:
        o=on; r=np.zeros_like(o); r[1:]|=o[:-1]; r[:-1]|=o[1:]; r[:,1:]|=o[:,:-1]; r[:,:-1]|=o[:,1:]; r&=~o; out[r]=(10,10,15,255)
    return out
def bbox(P): ys,xs=np.nonzero(P.m<255); return xs.min()/Q+X0,xs.max()/Q+X0,ys.min()/Q+Y0,ys.max()/Q+Y0
def fit(P,ang,size,cell,kmax=9):
    a=math.radians(ang); ys,xs=np.nonzero(P.m[::4,::4]<255); x=xs*4/Q+X0; y=ys*4/Q+Y0; u=x*math.cos(a)-y*math.sin(a); v=x*math.sin(a)+y*math.cos(a); k=min(kmax,size/max(u.max()-u.min(),v.max()-v.min())); return strike(P,ang,k,cell[0],cell[1],cell[0]/2-(u.max()+u.min())/2*k,cell[1]/2-(v.max()+v.min())/2*k)
N_ANG=48; CELL=68
def one(id):
    f=A[id]['f']; kind=A[id]['kind']; ps=[]
    for p in((0,.55,1.) if kind=='bow' else (0,)):
        P=Piece(); f(P,p) if kind=='bow' else f(P); ps.append(P)
    fr=np.concatenate([np.stack([strike(P,i*360/N_ANG,1.,CELL,CELL,CELL/2,CELL/2) for i in range(N_ANG)]) for P in ps]); pr=zstandard.ZstdCompressionParameters.from_level(22,window_log=23)
    z=zstandard.ZstdCompressor(compression_params=pr).compress(fr.tobytes())
    P=ps[0]; ic=-45; I_=P
    if kind=='spear': I_=Piece(); f(I_); c=int((1.5-X0)*Q); I_.m[:,:c]=255; I_.h[:,:c]=0      # poles are shown from the hands up
    big=fit(I_,ic,40,(44,44)); sm=fit(I_,ic,16.5,(20,20))
    # in the doll's left hand: blades hang point down, poles and bows stand upright
    if kind=='spear':
        L=Piece(); f(L); q=L.m[int((0-Y0)*Q)+2,int((-8.5-X0)*Q)]; keep=L.m.copy(); L.rod(-32.4,-9.4,.62,MAT[q if q<255 else MAT.index('wood')]); L.disc(-32.4,0,.9,'iron',dz=.1); he=strike(L,-90,3.0,70,200,35,95)
    elif id=='crossbow': he=strike(P,84,3.0,90,110,45,34)
    elif kind=='bow': he=strike(P,0,3.2,90,90,30,45)
    else: he=strike(P,66,3.3,120,130,34,34)
    return id,big,sm,he,z
if __name__=='__main__':
    from multiprocessing import Pool
    os.makedirs(OUT,exist_ok=True); held=Image.new('RGBA',(12*120,4*200)); book=b''; ids=list(A); its=list(I); tot=0
    with Pool(2) as p: R={r[0]:r for r in p.imap_unordered(one,ids)}
    cols=12; n=len(ids); big=Image.new('RGBA',(cols*44,-(-n//cols)*44)); sm=Image.new('RGBA',(cols*20,-(-n//cols)*20))
    for i,q in enumerate(ids):
        _,b,s,h,z=R[q]; A[q]['o']=[len(book),len(z)]; book+=z; tot+=len(z); big.paste(Image.fromarray(b),(i%cols*44,i//cols*44)); sm.paste(Image.fromarray(s),(i%cols*20,i//cols*20)); held.paste(Image.fromarray(h),(i%12*120,i//12*200))
    held.save(OUT+'held.png'); open(OUT+'arms.dat','wb').write(book); big.save(OUT+'icons.png'); sm.save(OUT+'small.png'); im=Image.new('RGBA',(cols*44,-(-len(its)//cols)*44))
    for i,q in enumerate(its): c=Ic(); I[q](c); im.paste(Image.fromarray(fit(c.p,0,38,(44,44),2.)),(i%cols*44,i//cols*44))
    im.save(OUT+'items.png'); im=Image.new('RGBA',(cols*20,-(-len(its)//cols)*20))
    for i,q in enumerate(its): c=Ic(); I[q](c); im.paste(Image.fromarray(fit(c.p,0,16,(20,20),2.)),(i%cols*20,i//cols*20))
    im.save(OUT+'items_s.png')
    db={'arms':[dict({k:v for k,v in A[q].items() if k!='f'},id=q) for q in ids],'items':its,'cols':cols,'cell':CELL,'ang':N_ANG}
    # a script, not a data file: the web build brings scripts first, and the armoury is asked for before anything else has arrived
    open(HERE+'/../scripts/arms_db.gd','w').write('extends RefCounted\n## Written by tools/forge.py - do not edit by hand.\nconst DB := '+json.dumps(db,ensure_ascii=False,indent='\t')+'\n'); print(n,'arms',len(its),'items',tot//1024,'KB')
