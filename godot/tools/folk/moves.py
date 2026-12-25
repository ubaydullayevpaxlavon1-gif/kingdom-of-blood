"""How they move: every animation is a list of poses."""
import math
from rig import *
T=math.tau; sn,cs=math.sin,math.cos
def stepz(u,s,l):   # one foot over a cycle: planted sliding back, then swung through
    u%=1.
    if u<.56: k=u/.56; return s-2*s*k,0,(.35 if k<.12 else 0)-(.55*max(0,(k-.72)/.28))
    k=(u-.56)/.44; e=k*k*(3-2*k); return -s+2*s*e,l*sn(k*math.pi),-.55*(1-k)+.35*k
def gait(N,s,l,lean=.05,arm=3.6,bob=.7,tw=.16,run=False,sp=2.4,base=None,**k):
    o=[]
    for i in range(N):
        u=i/N; zl,yl,pl=stepz(u,s,l); zr,yr,pr=stepz(u+.5,s,l); a=sn(u*T+.9)   # left foot forward -> right arm forward
        p=dict(base or {})
        q=dict(fl=(sp,yl,zl),fr=(-sp,yr,zr),flp=pl,frp=pr,lean=lean,twist=tw*cs(u*T),pyaw=-tw*.5*cs(u*T),y=-.55+bob*abs(sn(u*T*1.+.55)) ,flap=.55+.25*sn(2*u*T)+(1.0 if run else 0),side=.03*sn(u*T))
        c=cs(u*T)
        if run: q.update(hl=(6.0,-6.3+1.5*-c,1.6-arm*c),hr_=(-6.0,-6.3+1.5*c,1.6+arm*c),y=-.9+1.5*abs(sn(u*T+.3)),z=.4)
        else: q.update(hl=(6.5,-10.4,1.0-arm*c),hr_=(-6.5,-10.4,1.0+arm*c))
        p={**q,**p}; p.update(k); o.append(p)
    return o
def W(k,**q): return dict(k,**q)
def seq(ks,N,ease=None): return [keys(ks,(ease(i/(N-1)) if ease else i/(N-1))) for i in range(N)]
def loop(f,N): return [f(i/N) for i in range(N)]
def folk(d):
    """a resident's repertoire"""
    kid=d.get('kid',0); old=d.get('old',0); tl=d.get('tool'); of=d.get('off')
    sl=.34 if old else 0; ST=dict(lean=sl,hp=-.12 if old else 0)
    long=tl in('pitchfork','hoe','broom','rod','staff','trident','spear','glaive')
    if long: C=dict(hr_=(-6.8,-6.2,3.0),wd=(-.04,1,.10),wf=(0,0,1))       # carried upright like a staff
    elif tl=='cane': C=dict(hr_=(-6.0,-9.0,4.6))
    elif tl in('lantern','bucket'): C=dict(hr_=(-6.8,-8.0,3.0))
    elif tl in('book','mug','flowers'): C=dict(hr_=(-3.6,-6.4,4.6),wd=(0,1,.2))
    elif tl: C=dict(hr_=(-6.6,-9.0,1.8),wd=(0,.1,1),wf=(0,-1,.1))
    else: C={}
    if of in('basket',): C=W(C,hl=(5.6,-6.6,3.0))
    if of=='bucket': C=W(C,hl=(6.6,-9.4,1.2))
    if of=='jug': C=W(C,hl=(6.4,-1.8,1.4))
    B=W(ST,**C); FREE=dict(ST)
    A={}
    A['idle']=loop(lambda u:W(B,br=.45*sn(u*T),y=-.12+.12*sn(u*T),flap=.12+.12*sn(u*T),hp=B.get('hp',0)+.03*sn(u*T+1),lean=sl+.012*sn(u*T)),6)
    st=(2.2 if old else 3.9)
    A['walk']=gait(8,st,1.3 if old else 2.0,lean=.06+sl,arm=1.6 if old else 3.4,bob=.5 if old else .85,base={k:v_ for k,v_ in C.items()},**({'hp':-.12} if old else {}))
    if tl=='cane':
        for i,p in enumerate(A['walk']): p['hr_']=(-6.0,-9.0+.6*abs(sn(i/8*T)),4.6-1.6*cs(i/8*T))
    A['run']=gait(8,6.2 if not old else 3.8,4.2 if not old else 2.2,lean=.34+sl*.5,arm=5.0,bob=1.2,tw=.24,run=True,base=dict(tool=0,shield=0,hp=.05))
    def tk(u):
        g=max(0,sn(u*T)); h=max(0,sn(u*T+2.2))
        q=W(B,hl=(5.6-1.2*g,-7.0+3.2*g,3.4+2.2*g),hp=B.get('hp',0)+.10*sn(2*u*T),hy=.10*sn(u*T),lean=sl+.03*g,twist=-.10*g,y=-.1*h)
        if not tl: q['hr_']=(-5.6+1.4*h,-7.4+2.8*h,3.2+2.4*h)
        return q
    A['talk']=loop(tk,8)
    wv=[]
    for i in range(8):
        u=i/7; up=min(1,u*3.2)*min(1,(1-u)*3.2+.05); s=sn(u*T*2.4)
        wv.append(W(B,hl=(6.4+ (1.0+2.0*s)*up,-9.6+13.0*up,1.2+.8*up),side=-.05*up,hr=.08*s*up,hp=B.get('hp',0)-.06*up))
    A['wave']=wv
    A['look']=seq([(0,B),(.2,W(B,hy=.75,twist=.12)),(.42,W(B,hy=.75,twist=.12)),(.6,W(B,hy=-.75,twist=-.12)),(.85,W(B,hy=-.75,twist=-.12)),(1,B)],8)
    S=W(FREE,tool=0,shield=0)
    A['stretch']=seq([(0,S),(.35,W(S,hl=(3.6,8.6,-.2),hr_=(-3.6,8.6,-.2),lean=-.16,hp=-.35,y=.3,br=.5)),(.7,W(S,hl=(5.8,8.0,-.8),hr_=(-5.8,8.0,-.8),lean=-.20,hp=-.4,y=.3,br=.6)),(1,S)],8)
    A['work']=work(d,B,sl)
    A['startle']=seq([(0,W(FREE,y=1.8,lean=-.16,hl=(7.4,-1.5,4.0),hr_=(-7.4,-1.5,4.0),fl=(3.4,1.5,1.0),fr=(-3.4,1.5,-.6),tool=0,shield=0)),(1,W(FREE,y=-.6,lean=.02,hl=(5.6,-3.0,4.6),hr_=(-5.6,-3.0,4.6),fl=(3.2,0,1.2),fr=(-3.2,0,-.8),tool=0,shield=0))],3)
    A['cower']=loop(lambda u:W(FREE,y=-6.0 if not kid else -3.4,lean=.62,hp=.35,hl=(2.6,2.6,3.2),hr_=(-2.6,2.6,3.2),fl=(2.8,0,1.6),fr=(-2.8,0,-1.8),x=.35*(-1)**int(u*4),tool=0,shield=0),4)
    A['hurt']=seq([(0,W(FREE,lean=-.30,hp=-.4,twist=.3,hl=(7.4,-5.0,-1.0),hr_=(-7.2,-4.0,2.5),fl=(2.8,0,2.4),fr=(-2.8,0,-2.2),z=-.8,tool=0,shield=0)),(1,W(FREE,lean=.30,hp=.2,hl=(3.0,-6.4,3.8),hr_=(-3.0,-6.0,3.8),y=-1.2,tool=0,shield=0))],3)
    A['die']=die(FREE)
    sit=dict(y=-7.6 if not kid else -4.6,z=-1.5,fl=(3.0,0,5.6),fr=(-3.0,0,5.6),tool=0,shield=0)
    A['sit']=loop(lambda u:W(S,**W(sit,hl=(3.4,-8.2,5.2),hr_=(-3.4,-8.2,5.2),lean=sl*.4+.14,br=.4*sn(u*T),hp=.08+.04*sn(u*T))),4)
    A['warm']=loop(lambda u:W(S,hl=(3.6+.4*sn(u*T*2),-5.6,6.0),hr_=(-3.6+.4*sn(u*T*2),-5.6,6.0),lean=sl+.12,hp=.12,br=.4*sn(u*T)),4)
    A['cheer']=loop(lambda u:W(S,y=1.8*abs(sn(u*T))-.4,fl=(2.6,max(0,1.6*sn(u*T)),.6),fr=(-2.6,max(0,1.6*sn(u*T)),0),hl=(6.4,6.4+2.0*sn(u*T),1.6),hr_=(-6.4,6.4+2.0*sn(u*T),1.6),hp=-.22),6)
    A['pray']=loop(lambda u:W(S,y=-6.4 if not kid else -3.6,fl=(2.2,0,2.4),fr=(-2.4,.4,-5.0),frp=-.9,hl=(1.0,-5.2,4.6),hr_=(-1.0,-5.2,4.6),lean=.18,hp=.36+.03*sn(u*T),br=.3*sn(u*T)),4)
    if kid:
        A['play']=loop(lambda u:W(S,y=2.6*abs(sn(u*T)),roll=0,twist=.5*sn(u*T),hl=(6.4,-2+3*sn(u*T),1.5),hr_=(-6.4,-2-3*sn(u*T),1.5),fl=(2.2,2.2*max(0,sn(u*T)),1.8*sn(u*T)),fr=(-2.2,2.2*max(0,-sn(u*T)),-1.8*sn(u*T))),8)
    else: 
        def dn(u): s=sn(u*T); return W(S,y=1.0*abs(sn(u*T*2)),roll=0,twist=.35*s,side=.10*s,hl=(6.6,-3.+4.5*max(0,s),2.0),hr_=(-6.6,-3.+4.5*max(0,-s),2.0),fl=(2.6,1.8*max(0,s),1.6*s),fr=(-2.6,1.8*max(0,-s),-1.6*s),hr=.12*s)
        A['play']=loop(dn,8)
    A.update(more(d,B,S,sl))
    return A
def more(d,B,S,sl,man=False):
    """the smaller things people do all day"""
    kid=d.get('kid',0); q=.6 if kid else 1.; A={}
    A['bow']=seq([(0,B),(.35,W(B,lean=sl+.62,hp=.30,z=-1.0,y=-.8,hl=(2.2,-7.6,4.2))),(.7,W(B,lean=sl+.66,hp=.34,z=-1.0,y=-.8,hl=(2.2,-7.6,4.2))),(1,B)],6)
    A['clap']=[W(S,hl=(x,-3.4,6.2),hr_=(-x,-3.4,6.2),hp=-.10,y=-.2) for x in(4.2,1.6,.7,2.6)]
    A['laugh']=loop(lambda u:W(S,lean=sl-.14+.05*sn(u*T*2),hp=-.36,y=.35*sn(u*T*2),br=.5*sn(u*T*2),hl=(3.4,-6.8,4.0),hr_=(-3.4,-6.6,4.0)),4)
    A['listen']=loop(lambda u:W(B,hp=B.get('hp',0)+.13*max(0,sn(u*T)),hr=.10,side=.03,hl=(1.8,-5.4,4.4) if not d.get('off') else B.get('hl',BASE['hl'])),6)
    A['point']=seq([(0,B),(.3,W(B,hl=(4.4,-1.6,8.8),twist=-.25,lean=sl+.06,shield=0)),(.8,W(B,hl=(4.4,-1.2,9.0),twist=-.25,lean=sl+.08,shield=0)),(1,B)],6)
    arg=lambda u:W(S,hl=(5.6,-4.6+3.4*sn(u*T*2),5.0),hr_=(-5.6,-4.6-3.4*sn(u*T*2),5.0),lean=sl+.16,hp=-.06,hy=.14*sn(u*T),fl=(2.8,0,2.4),fr=(-2.8,0,-1.8),y=-.5)
    A['argue']=loop(arg,8)
    A['gather']=seq([(0,S),(.25,W(S,y=-6.4*q,lean=sl+.55,hp=.2,fl=(3.0,0,2.6),fr=(-3.0,0,-2.2),hl=(2.4,-9.6,6.4),hr_=(-2.4,-9.6,6.4))),(.45,W(S,y=-6.6*q,lean=sl+.60,hp=.2,fl=(3.0,0,2.6),fr=(-3.0,0,-2.2),hl=(3.6,-10.4,6.0),hr_=(-1.2,-9.0,6.8))),(.65,W(S,y=-6.4*q,lean=sl+.52,hp=.2,fl=(3.0,0,2.6),fr=(-3.0,0,-2.2),hl=(1.2,-9.0,6.8),hr_=(-3.6,-10.4,6.0))),(1,W(S,hl=(1.8,-6.2,4.8),hr_=(-1.8,-6.2,4.8),hp=.2))],8)
    A['open']=seq([(0,S),(.4,W(S,hr_=(-2.6,-4.6,7.8),lean=sl+.06)),(1,W(S,hr_=(-5.6,-4.4,7.4),lean=sl+.14,z=1.2,twist=-.3,fl=(2.5,0,2.6)))],4)
    dr=[0,.45,1,1,1,.85,.4,0]; M=dict(S); 
    A['drink']=[W(M,hr_=(-3.6+1.8*k,-7.0+6.0*k,4.6),hp=-.34*k,lean=sl-.06*k,cup=1) for k in dr]
    lg=gait(8,2.4 if not kid else 2.0,1.2,lean=.16+sl*.6,arm=1.2,bob=.5,base=dict(hl=(1.8,-7.4,3.6),shield=0,**({} if man else {'tool':0})),hp=.16)
    for i,p in enumerate(lg): p['side']=.14*max(0,sn(i/8*T)); p['y']=p['y']-1.1*max(0,sn(i/8*T))
    A['limp']=lg
    return A
def die(F,**k):
    """struck, knees going, then over sideways like a felled tree - and one small bounce"""
    a=W(F,lean=-.25,hp=-.4,hl=(6.4,-5,2),hr_=(-6.4,-5,2),z=-.5,**k); b=W(F,y=-3.6,lean=.26,hp=.4,hl=(5,-7.5,3),hr_=(-5,-7.5,3),fl=(2.7,0,2.0),fr=(-2.7,0,-2.4),**k)
    c=W(F,y=-3.0,lean=.05,side=.2,hp=.2,fall=-.62,hl=(7,-4,3),hr_=(-5.5,-8,2),fl=(2.4,0,1.6),fr=(-2.6,0,-1.8),**k)
    d=W(F,y=-.8,lean=-.04,hp=-.15,hr=.12,fall=-1.57,hl=(8.0,-3,2),hr_=(-6.4,-7,3),fl=(3.0,0,1.8),fr=(-2.6,.8,-1.2),eyes=0,**k)
    return [a,lerp(a,b,.6),b,lerp(b,c,.6),W(c,fall=-1.12),d,W(d,fall=-1.40,hp=-.05),d]
def work(d,B,sl):
    t=d.get('tool'); L=dict(fl=(3.2,0,2.6),fr=(-3.0,0,-2.4),lean=sl)
    if t in('pitchfork','hoe'):
        a=W(L,hr_=(-3.6,-3.6,4.0),hl=(3.6,-1.0,5.2),wd=(.25,.75,.55),lean=sl-.02); b=W(L,hr_=(-3.4,-7.4,4.6),hl=(2.6,-7.8,7.2),wd=(.10,-.62,1),lean=sl+.42,y=-1.4,hp=.12); c=W(b,hr_=(-3.6,-7.4,3.0),hl=(2.6,-7.0,5.6),wd=(.10,-.45,1),lean=sl+.30)
        a['wf']=b['wf']=c['wf']=(0,-1,-.6); return seq([(0,a),(.18,a),(.42,b),(.62,c),(.8,c),(1,a)],8)
    if t=='broom':
        f=lambda u:W(L,hr_=(-3.0,-4.4,4.2),hl=(2.8+1.6*sn(u*T),-8.4,5.0),wd=(.35*sn(u*T)+.12,-1,.45),wf=(1,0,0),lean=sl+.16,twist=.22*sn(u*T),hp=.14); return loop(f,8)
    if t in('hammer','axe','pick','sickle','war','club','mace'):
        a=W(L,hr_=(-4.4,4.2,-.4),hl=(4.0,-6.2,4.4),wd=(.1,.75,-.65),lean=sl-.10,twist=-.25); b=W(L,hr_=(-2.6,-6.6,6.4),hl=(3.4,-7.4,3.6),wd=(.05,-.35,1),lean=sl+.34,twist=.12,y=-1.0,hp=.12)
        a['wf']=b['wf']=(0,-1,-.4); m=lerp(a,b,.35); return seq([(0,a),(.2,a),(.42,b),(.58,W(b,y=-.7)),(1,a)],8)
    if t=='rod':
        f=lambda u:W(L,hr_=(-3.4,-6.8+.5*sn(u*T),5.0),hl=(2.2,-6.6+.5*sn(u*T),6.4),wd=(.05,.62+.10*sn(u*T),1),wf=(0,1,0),lean=sl+.04); return loop(f,8)
    if t=='book': return loop(lambda u:W(B,hp=.26,hy=.18*sn(u*T),hl=(1.6,-6.0,5.0+.5*sn(u*T))),8)
    if t=='mug': return [W(B,hr_=(-3.6+1.6*k,-6.4+5.2*k,4.6),hp=-.30*k) for k in(0,.4,.9,1,1,.8,.4,0)]
    # kneading, scrubbing, mending: both hands busy in front
    f=lambda u:W(B,tool=B.get('tool',1),shield=0,hr_=(-2.6,-6.8+1.0*sn(u*T),5.0+1.6*sn(u*T)),hl=(2.6,-6.8-1.0*sn(u*T),5.0-1.6*sn(u*T)),lean=sl+.20,hp=.18,y=-.4); return loop(f,8)
def gfoot(k=1): return dict(fl=(2.8,0,4.0*k),fr=(-3.2,0,-3.6*k),y=-1.6)
def knight(d):
    """a man-at-arms: everything a resident can do, and the whole art of the sword"""
    A=folk(d); t=d.get('tool'); two=d.get('two',0); pole=t in('spear','trident','halberd','glaive','lance')
    of=d.get('off'); sh=bool(of)
    HS=(6.0,-6.4,4.0) if sh else (5.8,-8.6,2.4)
    G=W(gfoot(),lean=.10,twist=-.22,hp=-.02,hl=HS,hr_=(-6.2,-6.8,3.4),wd=(.15,.75,.75),wf=(0,-1,.6),ld=(.35,0,1))
    if two: G=W(G,hl=(-1.2,-7.8,5.0),hr_=(-3.4,-6.2,4.8),wd=(.18,.85,.5),shield=0)
    if pole: G=W(G,hr_=(-5.4,-7.0,1.2),wd=(.12,.22,1),wf=(0,1,0)); 
    if pole and not sh: G=W(G,hl=(1.6,-6.4,6.0))
    down=dict(hr_=(-6.8,-9.0,2.2),wd=(-.10,-.42,1),wf=(0,-1,-.4),ld=(.8,0,.6),hl=(6.6,-8.4,1.8))
    if pole: down=dict(hr_=(-7.0,-6.4,2.6),wd=(0,1,.03),wf=(0,0,1),hl=(6.4,-8.6,1.6),ld=(.8,0,.6))
    if two and not pole: down=dict(hr_=(-6.4,-5.6,2.6),wd=(-.10,.80,-.72),wf=(0,-1,-.6),hl=(6.4,-9.4,1.2))   # rested on the shoulder
    A['idle']=loop(lambda u:W(down,br=.45*sn(u*T),y=-.1+.1*sn(u*T),flap=.15+.15*sn(u*T),lean=.01*sn(u*T)),6)
    A['walk']=gait(8,4.3,2.1,lean=.05,arm=2.2,bob=.9,base=dict(down))
    for i,p in enumerate(A['walk']):
        c=cs(i/8*T); x,y,z=p['hr_']; p['hr_']=(x,y+.3*c,z+(1.3*c if not pole else .4*c)); x,y,z=p['hl']; p['hl']=(x,y,z-1.6*c)
    A['run']=gait(8,6.6,4.4,lean=.30,arm=2.4,bob=1.3,tw=.22,run=True,base=dict(hl=HS,hr_=(-6.6,-7.2,1.6),wd=(-.15,.35,1) if not two else (-.2,.75,-.7),wf=(0,-1,.4),ld=(.5,0,1)))
    A['look']=seq([(0,down),(.2,W(down,hy=.8,twist=.2)),(.42,W(down,hy=.8,twist=.2)),(.6,W(down,hy=-.8,twist=-.15)),(.85,W(down,hy=-.8,twist=-.15)),(1,down)],8)
    # leaning on the weapon, point to the ground
    rest=dict(hr_=(-1.0,-7.2,6.4),hl=(1.0,-7.0,6.4),wd=(0,-1,.02),wf=(1,0,0),shield=0,fl=(3.2,0,.6),fr=(-3.2,0,.2)) if not pole else W(down,lean=.02,x=.3,hr_=(-7.0,-4.6,3.4),hr=-.08)
    A['rest']=loop(lambda u:W(rest,br=.45*sn(u*T),hp=.10+.03*sn(u*T),flap=.1+.1*sn(u*T)),6)
    A['guard']=loop(lambda u:W(G,y=-1.6+.35*sn(u*T),br=.35*sn(u*T),hr_=(G['hr_'][0],G['hr_'][1]+.35*sn(u*T),G['hr_'][2]),flap=.25+.15*sn(u*T)),6)
    s=[]
    for i in range(6):
        u=i/6; zl,yl,_=stepz(u,1.9,1.1); zr,yr,_=stepz(u+.5,1.9,1.1); s.append(W(G,fl=(2.9,yl,2.6+zl),fr=(-3.2,yr,-2.6+zr),y=-1.5+.4*abs(sn(u*T)),flap=.4))
    A['step']=s                                                              # closing in, weapon up
    dn=down; A['draw']=seq([(0,W(dn,tool=0,hr_=(-6.6,-9.2,1.4))),(.3,W(G,tool=0,hr_=(3.0,-8.6,3.0),hy=.2,twist=.3)),(.45,W(G,hr_=(3.0,-7.0,3.6),wd=(-.8,.5,.3),twist=.3)),(.75,W(G,hr_=(-5.6,3.2,2.4),wd=(-.25,1,.1),smear=1,twist=-.2)),(1,G)],7)
    A['sheath']=A['draw'][::-1]; A['sheath']=[W(p,smear=None) for p in A['sheath']]
    lh=(lambda a,b: {'hl':a}) if two else (lambda a,b:{'hl':b})
    # I  a falling cut from the right shoulder
    a=W(G,hr_=(-6.2,3.4,-1.6),wd=(-.35,.55,-.75),twist=-.62,lean=-.05,z=-.6,**lh((-2.6,1.6,.6),(6.2,-5.6,3.4)))
    b=W(G,hr_=(-1.2,-3.4,7.4),wd=(.55,.10,1),twist=.25,lean=.24,z=1.6,y=-2.4,fl=(2.8,0,5.6),smear=1,**lh((1.2,-4.6,6.8),(6.4,-7.0,1.0)))
    c=W(b,hr_=(2.6,-8.0,5.0),wd=(1.,-.62,.35),twist=.62,lean=.30,**lh((3.6,-8.6,4.0),(6.8,-7.4,-.6)))
    A['cut1']=seq([(0,lerp(G,a,.55)),(.18,a),(.34,a),(.5,b),(.66,c),(.84,W(c,smear=None)),(1,W(lerp(c,G,.55),smear=None))],8)
    # II the backhand that follows it
    a2=W(G,hr_=(3.6,-4.4,3.0),wd=(.95,.35,-.35),twist=.66,lean=.06,**lh((4.8,-5.0,2.0),(6.8,-6.6,-.8)))
    b2=W(G,hr_=(-3.6,-4.4,7.2),wd=(-.15,.12,1),twist=-.15,lean=.20,z=1.8,y=-2.2,fl=(2.8,0,5.4),smear=1,**lh((-1.0,-5.0,6.6),(6.4,-6.0,3.6)))
    c2=W(b2,hr_=(-7.6,-2.6,.8),wd=(-1.,.30,-.25),twist=-.70,lean=.10,**lh((-4.8,-3.6,1.8),(6.2,-5.4,4.4)))
    A['cut2']=seq([(0,lerp(G,a2,.6)),(.2,a2),(.32,a2),(.5,b2),(.68,c2),(.84,W(c2,smear=None)),(1,W(lerp(c2,G,.6),smear=None))],8)
    # III overhead, everything behind it
    a3=W(G,hr_=(-1.8,5.8,-1.2),wd=(.1,.35,-1),twist=0,lean=-.22,hp=-.1,z=-1.2,y=.3,hl=(1.6,5.0,-.6),shield=0)
    b3=W(G,hr_=(-1.2,-1.6,8.0),wd=(0,.35,1),lean=.30,z=2.4,y=-2.6,fl=(2.8,0,6.2),hl=(1.4,-2.6,7.4),shield=0,smear=1,twist=0)
    c3=W(b3,hr_=(-1.0,-8.0,6.4),wd=(0,-.75,.8),lean=.52,y=-3.6,hl=(1.4,-8.2,5.6),hp=-.1)
    A['over']=seq([(0,lerp(G,a3,.5)),(.18,a3),(.40,a3),(.52,b3),(.64,c3),(.86,W(c3,smear=None)),(1,W(lerp(c3,G,.5),smear=None))],9)
    # a thrust
    a4=W(G,hr_=(-5.6,-6.0,-2.6),wd=(.08,.10,1),wf=(0,-1,0),twist=-.70,lean=-.02,z=-1.4,**({'hl':(0.6,-6.0,4.8)} if pole and not sh else lh((-3.,-6.4,.6),(5.8,-6.0,4.4))))
    b4=W(G,hr_=(-1.8,-4.8,9.6),wd=(.02,.05,1),wf=(0,-1,0),twist=.55,lean=.30,z=3.0,y=-3.2,fl=(2.8,0,7.4),fr=(-3.2,0,-4.6),frp=-.4,smear=1,**({'hl':(3.4,-5.4,6.2)} if pole and not sh else lh((.4,-5.4,8.2),(6.8,-7.0,-1.4))))
    A['stab']=seq([(0,lerp(G,a4,.6)),(.2,a4),(.36,a4),(.5,b4),(.72,W(b4,smear=None)),(1,W(lerp(b4,G,.65),smear=None))],8)
    # the whole body round: a level sweep
    sp=[]
    for i in range(9):
        u=i/8; r=-T*max(0,min(1,(u-.18)/.62)); q=W(G,roll=r,hr_=(-7.2,-4.2,4.2),wd=(-.75,.02,.8),twist=-.5+.2*u,lean=.12,y=-2.6,**lh((-3.4,-4.8,5.6),(6.4,-6.,1.5)))
        if .2<u<.86: q['smear']=1
        sp.append(q)
    A['spin']=sp
    # shield bash / shoulder charge
    b5=W(G,hl=(3.4,-3.4,8.6) if sh else (4.6,-4.4,5.2),ld=(0,0,1),twist=-.55 if sh else -.8,lean=.34,z=3.4,y=-2.4,fl=(2.8,0,6.6),hr_=(-6.8,-7.6,-1.6),wd=(-.3,.3,-.9) if not pole else (0,.6,.5))
    A['bash']=seq([(0,W(G,z=-1.2,lean=-.08,twist=.3,hl=(6.2,-6,1.0))),(.3,W(G,z=-1.4,lean=-.1,twist=.35,hl=(6.2,-6,.6))),(.5,b5),(.72,b5),(1,G)],7)
    # on guard behind the shield; then the shock of a blow taken on it
    bl=W(G,hl=(3.0,-2.6,6.4) if sh else (3.6,-1.6,5.4),ld=(-.1,.05,1),lean=.04,y=-2.8,hr_=(-6.6,-6.4,.4) if sh else (-3.6,-.6,6.0),wd=(-.1,.5,.8) if sh else (1.,.45,.1),hp=.14)
    A['block']=[lerp(G,bl,.6),bl,W(bl,z=-1.6,lean=-.14,y=-3.4,hl=(bl['hl'][0],bl['hl'][1],bl['hl'][2]-1.6)),W(bl,z=-.7,lean=-.04)]
    A['parry']=seq([(0,W(G,hr_=(-7.6,2.6,1.0),wd=(-.8,.7,-.2),twist=-.5,lean=-.30,z=-2.0,hl=(7.2,-4.6,1.0))),(.4,W(G,hr_=(-8.0,1.0,-1.0),wd=(-.9,.2,-.5),twist=-.6,lean=-.34,z=-3.0,y=-2.2,hl=(7.6,-5,-.6),hp=-.3)),(1,W(G,hr_=(-7.2,-7.4,1.4),wd=(-.4,-.4,.9),lean=.24,y=-2.6,hp=.3))],5)
    A['hurt']=seq([(0,W(G,lean=-.26,hp=-.4,twist=.35,z=-1.6)),(.5,W(G,lean=-.12,hp=-.2,twist=.2,z=-1.8,y=-2.2)),(1,W(G,lean=.16,hp=.15,y=-2.0))],4)
    A['salute']=seq([(0,down),(.3,W(down,hr_=(-2.2,-2.6,5.0),wd=(0,1,.05),wf=(1,0,0))),(.7,W(down,hr_=(-2.2,-2.6,5.0),wd=(0,1,.05),wf=(1,0,0),hp=.22)),(1,down)],7) if not pole else seq([(0,down),(.3,W(down,hl=(1.0,-4.4,4.6),hp=.05)),(.7,W(down,hl=(1.0,-4.4,4.6),hp=.30,lean=.12)),(1,down)],7)
    A['cheer']=loop(lambda u:W(dict(fl=(3.0,0,1.2),fr=(-3.0,0,-.6)),hr_=(-5.6,4.4+1.2*sn(u*T),1.4),wd=(-.12,1,.12),wf=(0,-1,0),hl=(6.0,-4.4+3*max(0,sn(u*T)),2.6),hp=-.24,y=.5*abs(sn(u*T)),lean=-.06,flap=.4),6)
    A['kneel']=seq([(0,down),(.4,W(down,y=-3.4,lean=.14,fl=(2.6,0,2.0),fr=(-2.6,0,-2.4))),(.8,dict(y=-6.8,fl=(2.6,0,3.8),fr=(-2.8,.4,-4.8),frp=-.9,lean=.16,hp=.42,hr_=(-1.4,-5.4,6.8),hl=(1.2,-5.2,6.6),wd=(0,-1,.05),wf=(1,0,0),shield=0) if not pole else dict(y=-6.8,fl=(2.6,0,3.8),fr=(-2.8,.4,-4.8),frp=-.9,lean=.16,hp=.42,hr_=(-6.6,-3.0,4.6),wd=(0,1,.05),wf=(0,0,1),hl=(2.0,-6.6,5.0),shield=0)),(1,dict(y=-6.8,fl=(2.6,0,3.8),fr=(-2.8,.4,-4.8),frp=-.9,lean=.18,hp=.48,hr_=(-1.4,-5.4,6.8),hl=(1.2,-5.2,6.6),wd=(0,-1,.05),wf=(1,0,0),shield=0) if not pole else dict(y=-6.8,fl=(2.6,0,3.8),fr=(-2.8,.4,-4.8),frp=-.9,lean=.18,hp=.48,hr_=(-6.6,-3.0,4.6),wd=(0,1,.05),wf=(0,0,1),hl=(2.0,-6.6,5.0),shield=0))],6)
    A['point']=seq([(0,down),(.35,W(down,hl=(4.4,-1.6,8.6),twist=-.25,lean=.05,shield=1 if of=='buckler' else 0)),(.8,W(down,hl=(4.4,-1.4,8.8),twist=-.25,lean=.06,shield=1 if of=='buckler' else 0)),(1,down)],6)
    fall=die({},hr_=None) if 0 else None
    A['die']=die(dict(shield=0,tool=0))
    A['rise']=[W(p,shield=0) for p in A['die'][::-1]][1:]
    for k in('work','wave','talk','startle'):
        if k!='talk': continue
        A[k]=loop(lambda u:W(down,hl=(5.4-1.4*max(0,sn(u*T)),-7.0+3.2*max(0,sn(u*T)),3.6+2.4*max(0,sn(u*T))),shield=0,hp=.08*sn(2*u*T),hy=.1*sn(u*T)),8)
    A['wave']=[W(p,hr_=down['hr_'],wd=down['wd'],wf=down['wf'],shield=0) for p in A['wave']]
    for k in('work','play','rise','startle','cower','pray') : A.pop(k,None)
    A.pop('draw'); A.pop('sheath')
    # smaller things, in armour
    for k in('clap','listen','argue','gather','open'): A.pop(k,None)
    SA=dict(tool=0,shield=0)
    A.update({k:v_ for k,v_ in more(d,down,W(SA),0,True).items() if k in('bow','laugh','drink','limp')})
    for p in A['limp']: p.update(hr_=down['hr_'],wd=down['wd'],wf=down['wf'])
    # up from the ground: a hand, a knee, the weapon again
    dd=die(dict(shield=0,tool=0)); kn=dict(y=-6.6,fl=(2.6,0,3.8),fr=(-2.8,.4,-4.6),frp=-.9,lean=.34,hp=.2,hl=(3.4,-6.4,5.2),hr_=(-3.0,-9.4,5.4),tool=0,shield=0)
    A['rise']=[dd[7],dd[6],W(dd[4],eyes=1),W(kn,fall=-.55,y=-4.6),kn,W(lerp(kn,W(down,shield=0,tool=0),.5)),W(down,lean=.08),down]
    # out of the way: a hop back, blade between them
    A['dodge']=seq([(0,G),(.3,W(G,z=-3.0,y=.8,lean=-.20,fl=(3.0,2.2,2.0),fr=(-3.0,1.4,-4.6),flap=1.2)),(.6,W(G,z=-5.4,y=-2.6,lean=.12,fl=(3.4,0,-1.0),fr=(-3.4,0,-8.0))),(1,W(G,z=-3.0,fl=(2.8,0,1.2),fr=(-3.2,0,-6.0)))],6)
    A['kick']=seq([(0,G),(.25,W(G,y=-.6,z=.6,lean=-.10,fl=(2.6,0,1.0),fr=(-1.6,5.0,3.6))),(.42,W(G,y=-.6,z=.8,lean=-.14,fl=(2.6,0,.8),fr=(-1.4,6.6,3.0))),(.52,W(G,y=-.4,z=2.2,lean=-.34,fl=(2.6,0,1.8),fr=(-1.0,8.4,13.0),frp=1.2,hp=.2)),(.72,W(G,y=-.4,z=2.2,lean=-.30,fl=(2.6,0,1.8),fr=(-1.0,8.0,12.6),frp=1.2,hp=.2)),(1,G)],8)
    # a roar before the fight
    rr=W(gfoot(1.1),lean=-.16,hp=-.34,hl=(7.6,-1.2,2.6),hr_=(-7.0,3.8,1.2),wd=(-.30,1,.05),wf=(0,-1,0),ld=(.8,0,.6))
    A['shout']=[lerp(down,rr,.5),rr,W(rr,x=.4,br=.4),W(rr,x=-.4,br=.4),W(rr,x=.4,br=.4),W(rr,x=-.4,br=.4),lerp(rr,G,.6)]
    return A
FPS=dict(idle=5,walk=10,run=14,talk=8,wave=9,look=3.2,stretch=6,work=9,startle=9,cower=12,hurt=10,die=11,sit=4,warm=5,cheer=9,pray=3,play=10,rest=4,guard=6,step=9,draw=12,sheath=11,
 cut1=17,cut2=17,over=16,stab=17,spin=18,bash=14,block=12,parry=10,salute=6,kneel=7,point=6,bow=6,clap=8,laugh=8,listen=5,argue=10,gather=6,open=11,drink=5,limp=8,rise=9,dodge=16,kick=16,shout=8)
ONCE={'wave','look','stretch','startle','hurt','die','draw','sheath','cut1','cut2','over','stab','spin','bash','block','parry','salute','kneel','point','bow','open','drink','rise','dodge','kick','shout'}
