"""The wardrobe. dress(R, d) hangs the clothes, hair, hats, tools and arms of design d on a posed skeleton."""
import math, numpy as np
from rig import *
def legs(R,d):
    b=R.b; w=b['bulk']; k=d.get('legs','trousers'); q=.78 if b['kid'] else 1.
    up,lo={'trousers':(B,B),'bare':(SKIN,SKIN),'baggy':(B,B),'wrap':(B,LIN),'plate':(MET,MET),'mail':(MET,MET),'kilt':(SKIN,LIN),'shin':(B,B)}[k]
    f=1.45 if k=='baggy' else 1.
    for h,kn,an,pit in((R.hpl,R.kl,R.al,R.p['flp']),(R.hpr,R.kr,R.ar,R.p['frp'])):
        g=R.grp(); sk=d.get('skirt',0); up_=abs(R.p['tilt'])<.5 and abs(R.p['side'])<.6; bs=-3.4 if sk>.3 and up_ else 0
        if sk<.8 or not up_: R.cone(h,kn,2.15*q*w**.5*f*(.8 if bs else 1),1.6*q*f*(.85 if bs else 1),up,g=g,bias=bs)
        R.cone(kn,an,1.6*q*f*(.85 if sk>.8 else 1),1.2*q,lo,g=g,bias=bs if sk>.8 else bs*.25,**({'pat':(1,LEA,1.6,0)} if k=='wrap' else {}))
        if k=='plate' and sk<.8: R.ball(kn+R.PF@v(0,0,.7),1.45,GOLD if d.get('gild') else MET,g=R.grp(),shade=.08)
        bt=d.get('boots','boot'); F=R.PF@rx(-pit)
        g2=R.grp(); ank=an+v(0,-.1,0)
        if bt!='bare' and bt!='sandal':
            top=an+(kn-an)*(.62 if bt=='tall' else .42)
            R.cone(ank,top,1.35*q,1.62*q,MET if bt=='plate' else BOOT,g=g2,**({'tr':(.75,2,FUR)} if bt=='fur' else {}))
        m={'bare':SKIN,'sandal':LEA,'plate':MET}.get(bt,BOOT)
        R.cone(ank+F@v(0,-.35,-.5),ank+F@v(0,-.6,2.1*q),1.12*q,.98*q,m,g=g2,front=(0,1,0))
def skirt(R,d):
    """a skirt, robe or the tail of a tunic, pushed about by the knees beneath it"""
    b=R.b; ln=d.get('skirt',0)
    if ln<=0: return
    L=b['leg']*ln; m=d.get('skm',A); P=R.p
    mid=(R.al+R.ar)*.5; kn=(R.kl+R.kr)*.5; t=min(1,ln)
    base=R.hip+v(0,.9,0)
    c=R.hip*(1-t)+ (kn if t<.6 else mid)*t; c=v(c[0],max(.7,R.hip[1]-L*.985),c[2]*.8+R.hip[2]*.2-P['flap']*1.2*t)
    if abs(P['tilt'])>.5: c=R.hip+v(0,-L,0)
    sx=abs(R.al[0]-R.ar[0])*.5*t; sz=abs(R.al[2]-R.ar[2])*.5*t if t>.55 else abs(R.kl[2]-R.kr[2])*.5
    w=d.get('flare',1.); r0=(2.9+.9*b['bulk'])*(.72 if b['kid'] else 1); rh=(r0+1.0*t+.5)*w
    fx=(rh+sx*.55)/rh; fz=max(.82,(rh*.8+sz*.75)/rh)
    kw=dict(fold=(d.get('fn',5),.34*t+.12,P['flap']*2.2+R.p['x']),front=R.PF@v(0,0,1),t=1,rnd=.25)
    if d.get('hem') is not None: kw['tr']=(1-1.9/max(3,L),2,d['hem'])
    if d.get('hem2') is not None: kw['tr2']=(1-3.4/max(4,L),1-2.3/max(4,L),d['hem2'])
    if d.get('skpat'): kw['pat']=d['skpat']
    if d.get('apron'): kw['pat']=(5,d.get('apm',LIN),2.5*q_(b),0); kw['fold']=(4,.12,0)
    g=R.grp(); R.cone(base,c,r0*.93,rh,m,sx=fx,sz=fz,g=g,**kw)
    if d.get('over'):                        # a shorter, second layer over the first
        o=d['over']; c2=base+(c-base)*o[0]
        R.cone(base+v(0,.1,0),c2,r0*1.02,(r0*.93+(rh-r0*.93)*o[0])*1.10+.35,o[1],sx=1+(fx-1)*o[0],sz=1+(fz-1)*o[0],**dict(kw,tr=(1-1.5/max(3,L*o[0]),2,o[2]) if len(o)>2 else (1,0,0),tr2=(1,0,0),pat=(0,0,0,0)))
def q_(b): return .74 if b['kid'] else 1.
def torso(R,d):
    b=R.b; w=b['bulk']; q=q_(b); fem=b['fem']; m=d.get('topm',A); g=R.grp(); F=R.CF@v(0,0,1)
    r1=(3.5*w**.6 if fem else 4.15*w**.7)*q; r0=(2.65*w if fem else 3.35*w)*q
    k={}
    if d.get('pat'): k['pat']=d['pat']
    if d.get('toptr'): k['tr']=d['toptr']
    a=R.hip+R.CF@v(0,.4,0); c=R.top-R.CF@v(0,2.7*q,0)
    R.cone(a,c,r0,r1,m,sx=1.10,sz=.92,front=F,g=g,**k)
    R.cone(R.top-R.CF@v(2.5*q,1.9*q,0),R.top-R.CF@v(-2.5*q,1.9*q,0),1.75*q,1.75*q,m,g=g,front=F)
    if fem and not b['kid'] and not d.get('flat'): R.cone(c+R.CF@v(-1.35,-.2,1.75),c+R.CF@v(1.35,-.2,1.75),1.6,1.6,d.get('bod',m),g=g)
    R.cone(R.top-R.CF@v(0,1,0),R.head-R.HF@v(0,1.6*q,0),1.5*q,1.4*q,d.get('neck',SKIN),g=g)
    if d.get('vest') is not None:            # an open waistcoat / jerkin
        for s in(-1,1): R.cone(a+R.CF@v(s*1.9*q,-.6,.25),c+R.CF@v(s*2.1*q,1.4,.25),r0*.70,r1*.70,d['vest'],sx=1.,sz=1.12,front=F)
    if d.get('bodice') is not None:
        R.cone(a+R.CF@v(0,.6,0),a+(c-a)*.66,r0*1.07,r1*.96,d['bodice'],sx=1.10,sz=.97,front=F,t=1,rnd=.3,**({'pat':(5,GOLD,.5,0)} if d.get('lace') else {}))
    if d.get('belt') is not None:
        z=a+R.CF@v(0,d.get('beltw',1.)*.3,0)
        R.cone(z,z+R.CF@v(0,1.15*d.get('beltw',1.),0),r0*1.10,r0*1.10,d['belt'],sx=1.11,sz=.97,front=F,t=1,rnd=.2)
        if d.get('buckle') is not None: R.ball(z+R.CF@v(0,.6,r0*.98),.85,d['buckle'],bias=.3)
    if d.get('sash') is not None:            # knot and tails at the hip
        z=a+R.CF@v(2.4*q,.2,r0*.7); R.ball(z,1.05,d['sash']); R.cone(z,z+v(.5,-4.6*q,.3-R.p['flap']),.7,1.0,d['sash'],sz=.5)
    if d.get('strap') is not None:
        for i in range(7):
            t=i/6; p=R.CF@v((-3.1+6.0*t)*q,(-1.2-7.3*t)*q,(3.0+.55*math.sin(t*3.14))*q*.98); R.ball(R.top+p,.78,d['strap'],g=g+900,bias=.35)
        R.box(R.hip+R.CF@v(4.1*q,-.6,.5),1.1,1.7,1.5,d['strap'],F=R.CF,r=.5)
    if d.get('beads') is not None:
        for i in range(7):
            t=(i-3)/3.; R.ball(R.top+R.CF@v(t*2.3*q,(-1.0-1.5*(1-t*t))*q,(2.7+.5*(1-t*t))*q),.58,d['beads'] if i%2 else d.get('beads2',d['beads']),g=g+901,bias=.35)
    if d.get('collar') is not None:           # wide jewelled or furred collar
        k={'pat':(8,0,0,0)} if d['collar'] in(FUR,HAIR) else {}
        if d.get('colpat'): k={'pat':d['colpat']}
        R.cone(R.top+R.CF@v(0,-.2,0),R.top-R.CF@v(0,2.3*q,0),2.3*q,4.7*q*(.86 if fem else 1),d['collar'],sx=1.12,sz=.80,front=F,t=1,rnd=.55,**k)
    if d.get('scarf') is not None:
        R.cone(R.top+R.CF@v(0,-.4,.2),R.top+R.CF@v(0,1.0,.25),2.5*q,2.15*q,d['scarf'],front=F,sz=.95)
        if not d.get('scarfshort'):
            z=R.top+R.CF@v(1.6*q,-1.0,2.6*q); R.cone(z,z+R.CF@v(.5,-4.6*q,.6-R.p['flap']),.95,1.1,d['scarf'],sz=.5)
    if d.get('shawl') is not None:
        ln=d.get('shl',4.6)*q; k=dict(tr=(.80,2,d['shhem'])) if d.get('shhem') is not None else {}
        if d.get('shpat'): k['pat']=d['shpat']
        rr=(5.5 if fem else 6.5)*q
        R.cone(R.top+R.CF@v(0,.2,0),R.top+R.CF@v(0,-ln,0),2.0*q,rr,d['shawl'],sx=1.08,sz=.80,front=F,t=1,rnd=.4,fold=(4,.3,1.0),**k)
    if d.get('plaid') is not None:            # a great length of cloth over one shoulder
        pt=d.get('skpat',(0,0,0,0))
        R.cone(R.top+R.CF@v(-3.6,-7.6,1.2),R.top+R.CF@v(3.7,.1,.3),1.5,2.0,d['plaid'],sz=1.7,front=R.CF@v(.6,.6,1),pat=pt)
        z=R.top+R.CF@v(3.9,-.2,-1.6); R.cone(z,z+R.CF@v(.8,-10,-1.2-R.p['flap']*1.4),1.7,2.2,d['plaid'],sz=.45,pat=pt)
        R.ball(R.top+R.CF@v(3.4,-.6,2.2),.9,GOLD,bias=.8)
def arms(R,d):
    b=R.b; q=q_(b); w=(1.42 if b['fem'] else 1.62)*q*(.7+.3*b['bulk']); sl=d.get('sleeve','long'); m=d.get('slm',d.get('topm',A)); cu=d.get('cuff')
    for s,sh,el,ha in((1,R.sl,R.el,R.hl),(-1,R.sr,R.er,R.hr)):
        g=R.grp()
        u={'long':m,'short':m,'none':SKIN,'wide':m,'plate':MET,'mail':MET,'roll':m}[sl]; f={'long':m,'short':SKIN,'none':SKIN,'wide':m,'plate':MET,'mail':MET,'roll':SKIN}[sl]
        R.cone(sh,el,w*1.12,w*.95,u,g=g,**({'pat':(4,0,1.3,2.2)} if sl=='mail' else {}))
        if sl=='wide': R.cone(el,el+(ha-el)*.92,w*.95,w*1.75,m,g=g,t=1,rnd=.3,**({'tr':(.72,2,cu)} if cu is not None else {}))
        else:
            k={'tr':(.55,2,cu)} if cu is not None else {}
            R.cone(el,ha,w*.95,w*.78,f,g=g,**k)
        gl=d.get('glove',MET if sl=='plate' else SKIN)
        R.ball(ha+n(ha-el)*.35,1.18*q,gl,g=g)
        if d.get('band') is not None: R.cone(sh+(el-sh)*.45,sh+(el-sh)*.72,w*1.2,w*1.2,d['band'],t=1,g=g+902)
        pa=d.get('pauld')
        if pa is not None and (s==1 or not d.get('onep')):
            z=sh+R.CF@v(s*.55,.75,0); r=d.get('pr',2.6)*q
            k={'pat':(8,0,0,0)} if pa==FUR else ({'pat':(4,0,1.2,2.4)} if d.get('lam') else {})
            R.ball(z,r,pa,sy=.82,F=R.CF@rz(-s*.25),**k)
            if d.get('ptrim') is not None: R.cone(z-R.CF@v(-s*.5,1.25,0),z-R.CF@v(-s*.8,2.1,0),r*.98,r*.92,d['ptrim'],t=1)
            if d.get('spike'): R.cone(z+R.CF@v(s*1.2,1.2,0),z+R.CF@v(s*2.9,4.0,0),.9,.15,d['spike'])
def head(R,d):
    b=R.b; q=b['hd']/4.; H=R.HF; c=R.head; g=R.grp(); P=R.p; fem=b['fem']
    R.ball(c+H@v(0,-.3*q,.15),3.55*q,SKIN,sx=.96,sy=1.12,sz=.98,F=H,g=g)
    R.ball(c+H@v(0,-.6*q,3.25*q),.72*q,SKIN,g=g,shade=.08)
    hs=d.get('hair','short'); hat=d.get('hat'); hm=HAIR
    cover=hat in('hood','turban','greathelm','nasal','wimple','veil','spiked','kabuto','knighthelm','sallet','sack','bonehelm','barbute','horned','bascinet','crownhelm','closed','jaguar')
    if hs!='bald' and not cover:
        R.ball(c+H@v(0,.75*q,-.62*q),3.95*q,hm,sx=1.0,sy=.98,sz=.98,F=H,cut=(1.55*q,.55*q),g=R.grp())
    if hs=='ring': R.cone(c+H@v(0,-1.2*q,-.5),c+H@v(0,.5*q,-.5),3.85*q,3.85*q,hm,t=1,F=None,cut=(1.0,9))
    fl=P['flap']
    if hs in('long','veryl'):
        L=(5.2 if hs=='long' else 9.0)*q; R.cone(c+H@v(0,.6*q,-1.8*q),c+H@v(0,.6*q-L,-2.4*q-fl*1.6),3.5*q,2.7*q,hm,sz=.62,front=H@v(0,0,1))
        if hs=='long' and not cover:
            for s in(-1,1): R.cone(c+H@v(s*3.2*q,.4*q,.3),c+H@v(s*3.1*q,-3.9*q,.6),1.05*q,.8*q,hm)
    if hs in('braid','braids'):
        for s in((1,) if hs=='braid' else(-1,1)):
            z=c+H@v(s*2.7*q,-1.6*q,-1.0 if hs=='braids' else -2.4)
            for i in range(4): R.ball(z+R.CF@v(s*.32*i,-1.75*i*q,(.5 if hs=='braids' else -.35)*i*.8-fl*.3*i),(1.12-.1*i)*q,hm if i<3 else ACC)
    if hs=='bun': R.ball(c+H@v(0,2.6*q,-3.3*q),1.9*q,hm)
    if hs=='topknot': R.ball(c+H@v(0,4.6*q,-1.2*q),1.35*q,hm); R.cone(c+H@v(0,3.4*q,-1.1*q),c+H@v(0,4.0*q,-1.1*q),1.2*q,1.2*q,ACC,t=1)
    if hs=='pony': R.cone(c+H@v(0,2.4*q,-3.2*q),c+H@v(0,-3.6*q,-4.8*q-fl*2),1.5*q,.7*q,hm)
    if hs=='mohawk':
        for i in range(5): a=-.5+i*.55; R.cone(c+H@v(0,3.0*math.cos(a),-3.0*math.sin(a)),c+H@v(0,6.0*math.cos(a),-5.8*math.sin(a)),.9,.35,hm)
    if hs=='wild':
        for i in range(9): a=i*.7; R.cone(c+H@v(0,1,-.8),c+H@v(5.0*math.sin(a),2.6+2.6*math.cos(a*1.7),-2.4+2.*math.cos(a)),1.9,.4,hm,bias=-.5)
    if hs=='puffs':
        for s in(-1,1): R.ball(c+H@v(s*3.2*q,2.4*q,-1.0),1.9*q,hm)
    if hs=='locks':
        for i in range(7): a=(i-3)*.62; R.cone(c+H@v(3.0*math.sin(a),1.8,-3*math.cos(a)*.8),c+H@v(4.2*math.sin(a),-4.6,-3.6*math.cos(a)*.8-fl),1.0,.7,hm)
    bd=d.get('beard')
    if bd:
        g2=R.grp()
        if bd=='stub': R.ball(c+H@v(0,-2.5*q,1.45*q),2.35*q,hm,sy=.72,F=H,g=g2)
        if bd in('full','long','fork'):
            R.ball(c+H@v(0,-2.45*q,1.3*q),2.7*q,hm,sy=.80,F=H,g=g2)
            L={'full':2.0,'long':6.0,'fork':3.5}[bd]; R.cone(c+H@v(0,-3.0*q,1.9*q),c+H@v(0,(-3.4-L)*q,2.4*q),2.1*q,1.0*q,hm,sz=.75,g=g2)
        if bd=='mous':
            for s in(-1,1): R.cone(c+H@v(s*.3,-1.5*q,3.5*q),c+H@v(s*2.3*q,-2.4*q,2.7*q),.62*q,.42*q,hm,g=g2)
    # eyes
    if P['eyes'] and not d.get('noeyes'):
        for s in(-1,1):
            p=c+H@v(s*1.45*q,.12*q,2.75*q); R.stamp(p,d.get('eye',EYE),2.1)
            if b['kid'] or fem and not b['kid'] and False: R.stamp(p+v(0,1,0),d.get('eye',EYE),1.4)
    HATS.get(hat,lambda *a:None)(R,d,c,H,q)
    if d.get('mask') : h_mask(R,d,c,H,q)
# ---------------------------------------------------------------- hats
def h_straw(R,d,c,H,q):
    m=d.get('hatm',WOOD); g=R.grp(); R.cone(c+H@v(0,2.1*q,-.5),c+H@v(0,2.7*q,-.5),6.2*q,5.7*q,m,front=H@v(0,0,1),t=1,g=g,shade=.05); R.cone(c+H@v(0,2.5*q,-.5),c+H@v(0,4.8*q,-.5),3.5*q,2.8*q,m,g=g,tr=(-1,.35,d.get('hatb',ACC)))
def h_wide(R,d,c,H,q): h_straw(R,dict(d,hatm=d.get('hatm',LEA)),c,H,q); R.cone(c+H@v(3.0,3,-.5),c+H@v(4.8,5.5,-4.5),.7,.35,ACC)
def h_kasa(R,d,c,H,q): R.cone(c+H@v(0,1.7*q,-.5),c+H@v(0,5.6*q,-.6),6.8*q,.7*q,d.get('hatm',WOOD),front=H@v(0,0,1),t=1,rnd=.2,pat=(1,d.get('hatb',WOOD),1.6,0))
def h_reed(R,d,c,H,q): R.cone(c+H@v(0,1.6*q,-.5),c+H@v(0,5.0*q,-.6),7.2*q,1.6*q,d.get('hatm',WOOD),front=H@v(0,0,1),t=1,rnd=.2,fold=(9,.5,0))
def h_fur(R,d,c,H,q):
    R.cone(c+H@v(0,1.3*q,-.4),c+H@v(0,2.9*q,-.4),4.35*q,4.4*q,FUR,front=H@v(0,0,1),pat=(8,0,0,0),sy=1.); R.ball(c+H@v(0,3.7*q,-.4),3.5*q,d.get('hatm',B),sy=.8,F=H)
    for s in(-1,1): R.cone(c+H@v(s*3.5*q,.8*q,-.2),c+H@v(s*3.4*q,-2.2*q,.3),1.35*q,1.0*q,FUR,pat=(8,0,0,0))
def h_cap(R,d,c,H,q): R.ball(c+H@v(0,1.7*q,-.7),4.0*q,d.get('hatm',C),sy=.86,F=H,cut=(1.6*q,-.4*q),bias=.4); R.cone(c+H@v(-2.8*q,1.6*q,2.7*q),c+H@v(2.8*q,1.6*q,2.7*q),.75*q,.75*q,d.get('hatb',d.get('hatm',C)))
def h_coif(R,d,c,H,q): R.ball(c+H@v(0,.7*q,-.5),4.15*q,d.get('hatm',LIN),F=H,cut=(1.5*q,1.2*q),bias=.3)
def h_kerchief(R,d,c,H,q):
    m=d.get('hatm',C); g=R.grp(); R.ball(c+H@v(0,.95*q,-.7),4.15*q,m,F=H,cut=(1.5*q,1.0*q),bias=.4,g=g); R.cone(c+H@v(0,-1.2*q,-3.0*q),c+H@v(0,-4.2*q,-4.0*q-R.p['flap']),2.0*q,.8*q,m,sz=.6,g=g)
def h_bandana(R,d,c,H,q):
    m=d.get('hatm',C); g=R.grp(); R.ball(c+H@v(0,1.5*q,-.6),4.0*q,m,F=H,cut=(1.0*q,.2*q),bias=.4,g=g,**({'pat':(4,LIN,2,2)} if 0 else {})); R.cone(c+H@v(0,.9*q,-3.8*q),c+H@v(1.6,-2.2*q,-5.4*q-R.p['flap']*1.5),.9*q,.6*q,m,g=g)
def h_hood(R,d,c,H,q):
    m=d.get('hatm',C); g=R.grp()
    R.ball(c+H@v(0,.55*q,-.55),4.75*q,m,sx=.98,sy=1.04,sz=1.0,F=H,cut=(1.75*q,2.3*q),g=g)
    R.cone(c+H@v(0,3.0*q,-1.9*q),c+H@v(0,2.6*q,-5.6*q),2.6*q,.8*q,m,g=g)
    R.cone(R.top+R.CF@v(0,1.6*q,-.2),R.top+R.CF@v(0,-2.2*q,0),3.0*q,5.3*q*(.86 if R.b['fem'] else 1),m,sx=1.08,sz=.80,front=R.CF@v(0,0,1),t=1,rnd=.4,g=g,**({'tr':(.72,2,d['hoodhem'])} if d.get('hoodhem') is not None else {}))
def h_turban(R,d,c,H,q):
    m=d.get('hatm',LIN); mb=d.get('hatb',m)
    R.ball(c+H@v(0,2.6*q,-.5),4.35*q,m,sy=.80,F=H,pat=(3,mb,.55,0)); R.cone(c+H@v(-2.9*q,1.35*q,.4),c+H@v(2.9*q,2.0*q,.4),2.2*q,2.2*q,m,sz=1.55,front=H@v(0,0,1))
    R.ball(c+H@v(0,2.4*q,4.0*q),.95*q,d.get('jewel',GOLD),bias=.6)
    if d.get('tail'): R.cone(c+H@v(2.0,.6,-3.6),c+H@v(2.6,-6.5,-4.4-R.p['flap']*1.6),1.3,1.0,mb,sz=.5)
    if d.get('plume'): R.cone(c+H@v(0,3.4,3.8),c+H@v(.2,8.2,2.6),.9,.5,ACC)
def h_veil(R,d,c,H,q):
    m=d.get('hatm',LIN); g=R.grp(); R.ball(c+H@v(0,.6*q,-.5),4.4*q,m,F=H,cut=(1.6*q,1.5*q),g=g)
    R.cone(c+H@v(0,.4*q,-1.6*q),c+H@v(0,-8.0*q,-3.3*q-R.p['flap']*1.6),4.1*q,4.7*q,m,sz=.55,front=H@v(0,0,1),t=1,rnd=.3,g=g,fold=(4,.3,0))
    if d.get('facev'): R.ball(c+H@v(0,-1.9*q,1.0*q),3.35*q,d['facev'],sy=.75,F=H)
    if d.get('circ') is not None: R.cone(c+H@v(0,1.9*q,-.4),c+H@v(0,2.7*q,-.4),4.45*q,4.35*q,d['circ'],t=1)
def h_wimple(R,d,c,H,q): h_veil(R,d,c,H,q); R.ball(c+H@v(0,-3.0*q,.6),3.3*q,LIN,sy=.8,F=H)
def h_hennin(R,d,c,H,q):
    h_coif(R,dict(d,hatm=d.get('hatm',C)),c,H,q); a=c+H@v(0,2.3*q,-1.8); e=c+H@v(0,8.6*q,-6.2); R.cone(a,e,3.0,.5,d.get('hatm',C),tr=(-1,.16,GOLD)); R.cone(e,e+v(0,-9,-1.6-R.p['flap']*2),.5,2.2,LIN,sz=.4)
def h_beret(R,d,c,H,q):
    R.ball(c+H@v(.7,3.0*q,-.5),4.7*q,d.get('hatm',C),sy=.48,F=H@rz(-.18)); R.cone(c+H@v(0,1.7*q,-.4),c+H@v(0,2.5*q,-.4),3.95*q,4.0*q,d.get('hatb',GOLD),t=1)
    if d.get('plume'): R.cone(c+H@v(2.6,3.4,1.0),c+H@v(5.0,6.0,-3.4),.95,.4,ACC)
def h_tam(R,d,c,H,q): h_beret(R,dict(d,plume=0,hatb=d.get('hatb',C)),c,H,q); R.ball(c+H@v(.8,5.2*q,-.6),1.05*q,ACC)
def h_crown(R,d,c,H,q):
    g=R.grp(); R.cone(c+H@v(0,2.0*q,-.3),c+H@v(0,3.5*q,-.3),4.0*q,4.15*q,GOLD,t=1,g=g)
    for i in range(6): a=i*math.pi/3; R.cone(c+H@v(3.9*math.sin(a),3.4,3.9*math.cos(a)-.3),c+H@v(4.3*math.sin(a),5.9,4.3*math.cos(a)-.3),.95,.35,GOLD,g=g)
    R.ball(c+H@v(0,2.7*q,3.9*q),.8,ACC,bias=.6)
def h_circlet(R,d,c,H,q): R.cone(c+H@v(0,1.7*q,-.3),c+H@v(0,2.5*q,-.3),4.15*q,4.15*q,d.get('hatb',GOLD),t=1); R.ball(c+H@v(0,2.1*q,3.9*q),.75,ACC,bias=.6)
def h_flowers(R,d,c,H,q):
    for i in range(10): a=i*.628; R.ball(c+H@v(3.9*q*math.sin(a),2.5*q,3.9*q*math.cos(a)-.4),1.0*q,[ACC,LIN,C][i%3])
def h_leaf(R,d,c,H,q):
    for i in range(9): a=(i-4)*.5; R.cone(c+H@v(3.6*q*math.sin(a),1.9*q,3.6*q*math.cos(a)-.5),c+H@v(5.0*q*math.sin(a),4.0*q,4.4*q*math.cos(a)-1.3),1.0,.3,C if i%2 else ACC)
def h_antler(R,d,c,H,q):
    R.cone(c+H@v(0,1.8*q,-.3),c+H@v(0,2.6*q,-.3),4.1*q,4.1*q,LEA,t=1)
    for s in(-1,1):
        a=c+H@v(s*2.2,3.0,0); m=c+H@v(s*4.6,6.6,-.6); R.cone(a,m,.85,.7,WOOD); R.cone(m,c+H@v(s*4.2,9.6,-.3),.7,.35,WOOD); R.cone(m,c+H@v(s*7.2,8.2,-.4),.65,.3,WOOD); R.cone(a+(m-a)*.5,c+H@v(s*5.8,4.7,.8),.6,.3,WOOD)
def h_feathers(R,d,c,H,q):
    R.cone(c+H@v(0,1.5*q,-.3),c+H@v(0,2.8*q,-.3),4.15*q,4.15*q,GOLD,t=1,pat=(6,C,1.6,1.6)); N=d.get('nf',7)
    for i in range(N):
        a=(i-(N-1)/2)*(2.6/N); L=d.get('fl',5.2)*(1-.12*abs(a)); m=[ACC,C,B][i%3]; R.cone(c+H@v(2.8*math.sin(a),2.6+.6*math.cos(a),-1.2),c+H@v((2.8+L)*math.sin(a),2.6+(1.0+L)*math.cos(a),-2.6),.85,1.0,m,sz=.5,tr=(.82,2,GOLD))
def h_tricorn(R,d,c,H,q):
    m=d.get('hatm',LEA); R.ball(c+H@v(0,2.7*q,-.3),3.5*q,m,sy=.8,F=H)
    for i in range(3): a=i*2.094; b_=a+2.094; R.cone(c+H@v(5.6*math.sin(a),2.5,5.0*math.cos(a)),c+H@v(5.6*math.sin(b_),2.5,5.0*math.cos(b_)),.9,.9,m,sy=1,sx=1.5,front=(0,1,0)); 
    R.cone(c+H@v(-2.0,3.2,3.6),c+H@v(2.0,3.2,3.6),.45,.45,GOLD,bias=.6)
def h_bone(R,d,c,H,q):
    R.ball(c+H@v(0,2.2*q,-.2),4.1*q,LIN,sy=.8,F=H,cut=(2.0,-.2)); R.cone(c+H@v(0,2.6,3.2),c+H@v(0,1.6,6.0),1.7,.9,LIN)
    for s in(-1,1): R.cone(c+H@v(s*3.4,3.2,-.5),c+H@v(s*6.2,6.4,-1.0),1.0,.25,LIN); R.stamp(c+H@v(s*1.6,2.5,4.4),EYE,2)
def h_plague(R,d,c,H,q):
    h_hood(R,d,c,H,q); R.ball(c+H@v(0,-.2,.6),3.7*q,LEA,F=H); R.cone(c+H@v(0,-.6,3.2),c+H@v(0,-2.2,7.6),1.5,.35,LEA)
    for s in(-1,1): R.stamp(c+H@v(s*1.5,.4,4.2),EGL,2)
def h_mask(R,d,c,H,q): R.ball(c+H@v(0,-1.9*q,.75*q),3.35*q,d.get('maskm',C),sy=.72,F=H,sz=1.05)
def h_goldmask(R,d,c,H,q):
    R.ball(c+H@v(0,-.2*q,.5),3.75*q,GOLD,sy=1.1,F=H); [R.stamp(c+H@v(s*1.45,.3,4.3),EYE,2) for s in(-1,1)]
def h_shell(R,d,c,H,q):
    for i in range(5): a=(i-2)*.42; R.cone(c+H@v(1.6*math.sin(a),2.6,1.6),c+H@v(4.8*math.sin(a),3.0+3.6*math.cos(a),1.0),.5,.95,d.get('hatm',LIN),sz=.5)
def h_flower(R,d,c,H,q): R.ball(c+H@v(3.1*q,2.0*q,1.6),1.25,ACC); R.ball(c+H@v(3.3*q,2.0*q,2.6),.6,GOLD,bias=.5)
def h_pins(R,d,c,H,q):
    for s in(-1,1): R.cone(c+H@v(0,2.8,-3.4),c+H@v(s*4.6,5.2,-3.2),.4,.4,GOLD); R.ball(c+H@v(s*4.4,5.0,-3.0),.8,ACC)
def h_band(R,d,c,H,q): R.cone(c+H@v(0,1.5*q,-.45),c+H@v(0,2.6*q,-.45),4.15*q,4.1*q,d.get('hatm',C),t=1); 
def h_feather1(R,d,c,H,q): h_band(R,d,c,H,q); R.cone(c+H@v(2.6,2.6,-2.0),c+H@v(4.0,8.0,-3.6),.75,.55,ACC,sz=.5)
def h_tall(R,d,c,H,q): m=d.get('hatm',C); R.cone(c+H@v(0,1.9*q,-.3),c+H@v(0,2.5*q,-.3),6.0,6.0,m,t=1); R.cone(c+H@v(0,2.3,-.3),c+H@v(0,7.4,-.6),3.5,2.7,m,t=1,rnd=.3,tr=(.0,.22,ACC))
# ---- helms
def visor(R,c,H,q,m=EYE):
    for x in(-2,-1,1,2): R.stamp(c+H@v(x*.95*q,.25*q,4.2*q),m,2.2)
def h_greathelm(R,d,c,H,q):
    R.cone(c+H@v(0,-3.6*q,0),c+H@v(0,2.6*q,-.1),3.9*q,4.25*q,MET,front=H@v(0,0,1),t=1,rnd=.3); R.ball(c+H@v(0,2.6*q,-.1),4.15*q,MET,sy=.62,F=H)
    R.cone(c+H@v(0,-3.0*q,4.2*q),c+H@v(0,3.4*q,4.0*q),.55,.55,d.get('hatb',GOLD),bias=.4); visor(R,c,H,q); crest(R,d,c,H,q)
def h_closed(R,d,c,H,q):
    R.ball(c+H@v(0,.5*q,-.2),4.35*q,MET,sy=1.05,F=H); R.cone(c+H@v(0,-1.0*q,1.0),c+H@v(0,-1.6*q,4.2*q),3.3*q,1.3*q,MET); R.cone(c+H@v(0,-3.6*q,0),c+H@v(0,-1.5*q,0),3.7*q,3.6*q,MET,t=1); visor(R,c,H,q); crest(R,d,c,H,q)
def crest(R,d,c,H,q):
    k=d.get('crest'); f=R.p['flap']
    if k=='plume':
        for i in range(6): a=-.35+i*.42; R.ball(c+H@v(0,4.9*math.cos(a)+.6,-4.9*math.sin(a)-f*.18*i),1.5-.04*i,ACC,sx=.75)
        R.cone(c+H@v(0,1.6,-5.0),c+H@v(0,-3.6,-6.0-f*1.8),1.3,.6,ACC)
    if k=='tail': R.cone(c+H@v(0,5.0,-.8),c+H@v(0,6.6,-1.4),.6,.8,GOLD); R.cone(c+H@v(0,6.4,-1.6),c+H@v(0,-1.8,-6.4-f*2),1.1,.7,ACC)
    if k=='horns':
        for s in(-1,1): m=c+H@v(s*6.0,3.4,-.3); R.cone(c+H@v(s*3.4,2.0,-.2),m,1.35,1.05,LIN); R.cone(m,c+H@v(s*7.0,7.4,.2),1.05,.25,LIN)
    if k=='spikes':
        for i in range(5): a=(i-2)*.55; R.cone(c+H@v(3.2*math.sin(a),3.4,-.4),c+H@v(6.0*math.sin(a),4.2+4.4*math.cos(a),-1.0),.8,.15,MET)
    if k=='wings':
        for s in(-1,1):
            for i in range(3): R.cone(c+H@v(s*4.0,1.6+i*.6,-.6),c+H@v(s*(5.6-i*.3),5.0+i*1.5,-3.4+i*.6),.95,.4,d.get('crm',LIN),sz=.6)
    if k=='leaf':
        for s in(-1,1): m=c+H@v(s*4.8,5.6,-1.6); R.cone(c+H@v(s*3.2,3.0,-.4),m,.8,.65,WOOD); R.cone(m,c+H@v(s*5.0,8.8,-1.8),.6,.25,WOOD); R.cone(m,c+H@v(s*7.4,7.0,-1.8),.55,.25,WOOD)
    if k=='sun':
        for i in range(7): a=(i-3)*.42; R.cone(c+H@v(2.4*math.sin(a),3.6,1.2),c+H@v(6.4*math.sin(a),3.2+4.6*math.cos(a),.6),.7,.2,GOLD)
def h_nasal(R,d,c,H,q):
    R.cone(c+H@v(0,.9*q,-.3),c+H@v(0,3.4*q,-.3),4.35*q,3.0*q,MET,tr=(-9,.12,d.get('hatb',GOLD))); R.cone(c+H@v(0,3.4*q,-.3),c+H@v(0,5.6*q,-.4),2.4,.5,MET); R.cone(c+H@v(0,1.6*q,4.1*q),c+H@v(0,-1.0*q,4.1*q),.62,.62,MET,bias=.3)
    if d.get('aven'): R.cone(c+H@v(0,.6*q,-.6),c+H@v(0,-4.4*q,-.6),4.1*q,4.9*q,d['aven'],t=1,cut=(1.4,9),pat=(4,0,1.3,2.4))
    crest(R,d,c,H,q)
def h_horned(R,d,c,H,q): h_nasal(R,dict(d,crest='horns'),c,H,q)
def h_kettle(R,d,c,H,q): g=R.grp(); R.cone(c+H@v(0,1.6*q,-.2),c+H@v(0,2.5*q,-.2),5.9*q,5.0*q,MET,t=1,g=g); R.ball(c+H@v(0,2.9*q,-.2),3.7*q,MET,sy=.85,F=H,g=g)
def h_spiked(R,d,c,H,q):
    R.ball(c+H@v(0,1.9*q,-.3),4.1*q,MET,sy=1.0,F=H,cut=(1.4,.2)); R.cone(c+H@v(0,5.2*q,-.3),c+H@v(0,9.0*q,-.3),.9,.2,GOLD); R.cone(c+H@v(-2.8*q,1.2*q,.3),c+H@v(2.8*q,1.6*q,.3),1.95*q,1.95*q,d.get('hatm',LIN),sz=1.7,front=H@v(0,0,1))
    R.cone(c+H@v(0,.4,-.8),c+H@v(0,-4.6,-1.2),4.0,4.9,d.get('aven',MET),t=1,cut=(1.2,9),pat=(4,0,1.3,2.4)); R.ball(c+H@v(0,-1.9*q,.9*q),3.3*q,d.get('hatm',LIN),sy=.75,F=H)
def h_kabuto(R,d,c,H,q):
    R.ball(c+H@v(0,1.7*q,-.3),4.3*q,MET,F=H,cut=(1.6,.1)); R.cone(c+H@v(0,1.6*q,-.4),c+H@v(0,-2.2*q,-.8),4.3*q,6.4*q,d.get('skm2',A),t=1,rnd=.3,cut=(1.6,9),pat=(1,GOLD,1.7,.4)); R.cone(c+H@v(-2.9*q,1.5*q,3.0*q),c+H@v(2.9*q,1.5*q,3.0*q),.85,.85,MET)
    for s in(-1,1): m=c+H@v(s*2.9,5.0,3.6); R.cone(c+H@v(s*.6,2.6,4.2),m,.75,.65,GOLD); R.cone(m,c+H@v(s*3.4,8.4,3.0),.65,.2,GOLD)
    R.ball(c+H@v(0,-2.0*q,.9*q),3.3*q,d.get('maskm',MET),sy=.75,F=H)
def h_jaguar(R,d,c,H,q):
    R.ball(c+H@v(0,1.6*q,-.5),4.7*q,FUR,F=H,cut=(1.9,.6),pat=(7,EYE%16 if 0 else BOOT,1.7,1.6)); R.cone(c+H@v(0,3.4,2.6),c+H@v(0,3.0,5.2),2.3,1.5,FUR); [R.ball(c+H@v(s*3.0,5.4,-.6),1.3,FUR) for s in(-1,1)]; [R.stamp(c+H@v(s*1.6,4.5,4.6),EGL,2) for s in(-1,1)]
HATS={k[2:]:f for k,f in list(globals().items()) if k.startswith('h_')}
# ---------------------------------------------------------------- capes, backs, hands full
def cape(R,d):
    m=d.get('cape')
    if m is None: return
    b=R.b; q=q_(b); L=d.get('capel',17.)*q*(.92 if b['fem'] else 1); f=R.p['flap']; w=d.get('capew',1.)
    a=R.top+R.CF@v(0,.1,-1.5*q); dn=v(0,-1,0) if abs(R.p['tilt'])<.5 else R.CF@v(0,-1,0); e=a+dn*L+R.CF@v(0,0,-1.6-f*2.6)
    k={}
    if d.get('capehem') is not None: k['tr']=(1-1.6/L,2,d['capehem'])
    if d.get('capepat'): k['pat']=d['capepat']
    R.cone(a,e,3.7*q*w,5.7*q*w,m,sz=.42,front=R.PF@v(0,0,1),t=1,rnd=.35,fold=(5,.75,f*2.5),**k)
    if not d.get('nocol'): R.cone(R.top+R.CF@v(0,.4,-.3),R.top-R.CF@v(0,1.5*q,.3),2.5*q,5.0*q*(.86 if b['fem'] else 1),d.get('capec',m),sx=1.1,sz=.78,front=R.CF@v(0,0,1),t=1,rnd=.5,**({'pat':(8,0,0,0)} if d.get('capec')==FUR else {}))
def back(R,d):
    k=d.get('back'); C_=R.CF; q=q_(R.b)
    if k=='sack': R.ball(R.top+C_@v(0,-4.2*q,-4.6*q),3.7*q,LIN,sy=1.15,F=C_,shade=-.05)
    if k=='wood':
        for i in range(5): z=R.top+C_@v(0,-1.8-(i%3)*1.9,-3.8-(i//3)*1.6); R.cone(z+C_@v(-5,0,0),z+C_@v(5,.4,0),1.0,1.0,WOOD,tr=(.9,2,LIN))
    if k=='basket': R.cone(R.top+C_@v(0,-8.2*q,-4.3*q),R.top+C_@v(0,-1.0*q,-4.7*q),2.7*q,3.5*q,WOOD,t=1,rnd=.3,pat=(2,LEA,1.3,3)); R.ball(R.top+C_@v(0,-.7*q,-4.7*q),2.7*q,d.get('load',C),sy=.6)
    if k=='quiver':
        R.cone(R.top+C_@v(2.4,-8,-3.3),R.top+C_@v(-2.4,-.6,-3.6),1.25,1.45,LEA)
        for i in range(3): R.cone(R.top+C_@v(-2.2-.3*i,-.4,-3.6),R.top+C_@v(-3.6-.5*i,3.0,-3.6+.6*i),.35,.6,[ACC,LIN,ACC][i])
    if k=='net': R.cone(R.top+C_@v(-3,-7,-3.0),R.top+C_@v(3,-.6,-3.0),2.2,2.6,LIN,pat=(7,LEA,1.4,1.6),sz=.6)
    if k=='shell': R.ball(R.top+C_@v(0,-4.8,-3.0),5.0,SHD,sy=1.2,sz=.55,F=C_,pat=(2,LEA,2.6,1.6))
def stick(R,g,a,b,r,m,**k): R.cone(a,b,r,r,m,g=g,**k)
def tool(R,d):
    P=R.p; t=d.get('tool')
    if P['tool'] and t:
        h=R.hr+n(R.hr-R.er)*.35; w=R.wd; f=R.wf-w*np.dot(R.wf,w); f=n(f); s=np.cross(w,f); g=R.grp()
        T(R,t,h,w,f,s,g,d)
    if P['cup']: h=R.hr+n(R.hr-R.er)*.4; T(R,'mug',h,R.wd,R.wf,R.wf,R.grp(),d)
    o=d.get('off')
    if P['shield'] and o: O(R,o,d)
def T(R,t,h,w,f,s,g,d):
    if t in('sword','rapier','great','flame'):
        L={'sword':14.5,'rapier':14,'great':20.,'flame':16}[t]; W={'great':1.25,'flame':1.35}.get(t,1.02); gm=d.get('hilt',GOLD)
        R.cone(h-w*(1.8 if t!='great' else 3.4),h+w*1.2,.62,.62,LEA,g=g); R.ball(h-w*(2.3 if t!='great' else 4.),.85,gm,g=g)
        R.cone(h+w*1.5-f*(2.3 if t!='great' else 3.4),h+w*1.5+f*(2.3 if t!='great' else 3.4),.62,.62,gm,g=g+500)
        R.cone(h+w*1.6,h+w*L,W,W*.72,STEEL,sz=1.,sx=.42,front=f,g=g,**({'fold':(1,0,0)} if t!='flame' else {'pat':(1,GLOW,3.,0)})); R.cone(h+w*L,h+w*(L+1.8),W*.72,.15,STEEL,sx=.42,front=f,g=g)
    if t in('scimitar','katana'):
        c=1.0 if t=='scimitar' else .42; p=h+w*1.4; dr=w.copy(); N=6; Lq=(14.5 if t=='scimitar' else 17.)/N
        R.cone(h-w*(1.6 if t=='scimitar' else 3.2),h+w*1.2,.62,.62,LEA if t=='scimitar' else ACC,g=g); R.cone(h+w*1.3-f*1.5,h+w*1.3+f*1.5,.6,.6,GOLD,g=g+500)
        for i in range(N):
            e=p+dr*Lq; r=(.85+.35*math.sin(i/(N-1)*2.6)) if t=='scimitar' else .78; R.cone(p,e,r,r*(.25 if i==N-1 else 1),STEEL,sx=.42,front=f,g=g); p=e; dr=n(dr-f*c*.17)
    if t in('spear','trident','halberd','pitchfork','hoe','broom','rod','staff','glaive','lance'):
        lo,hi={'spear':(9,17),'trident':(9,15),'halberd':(9,15),'pitchfork':(9,11),'hoe':(9,11.5),'broom':(9,10),'rod':(4,16),'staff':(9.5,10),'glaive':(9,13),'lance':(9,17)}[t]
        r=.42 if t=='rod' else .62; stick(R,g,h-w*lo,h+w*hi,r,WOOD); e=h+w*hi
        if t in('spear','lance'): R.cone(e,e+w*1.6,.5,1.15,STEEL,sx=.45,front=f,g=g); R.cone(e+w*1.6,e+w*4.4,1.15,.1,STEEL,sx=.45,front=f,g=g)
        if t=='spear' and d.get('pennon'): R.cone(e-w*.8,e-w*3.8-f*1.0-R.PF@v(0,0,2+R.p['flap']),1.0,.5,ACC,sz=.4)
        if t in('trident','pitchfork'):
            m=STEEL; R.cone(e-f*2.1,e+f*2.1,.5,.5,m,g=g); [R.cone(e+f*2.1*i,e+f*2.1*i+w*(3.8 if i else 4.6),.55,.2,m,g=g) for i in(-1,0,1)]
        if t=='halberd': R.cone(e,e+w*4,.7,.1,STEEL,g=g); R.cone(e-w*1.4+f*.4,e-w*1.4+f*3.0,1.1,2.1,STEEL,sx=.35,front=w,g=g); R.cone(e-w*1.4,e-w*1.4-f*2.6,.7,.2,STEEL,g=g)
        if t=='glaive':
            p=e; dr=w; 
            for i in range(4): q_e=p+dr*1.9; R.cone(p,q_e,1.05,1.0 if i<3 else .15,STEEL,sx=.4,front=f,g=g); p=q_e; dr=n(dr-f*.16)
        if t=='hoe': R.cone(e,e+f*3.2-w*.6,.65,1.0,STEEL,sx=1.3,g=g)
        if t=='broom': R.cone(e-w*.4,e+w*4.6,1.0,2.2,GOLD if 0 else WOOD,sx=.6,front=f,g=g+500,shade=.18,fold=(6,.4,0))
        if t=='rod': R.cone(e,e+f*.3-w*.2+v(0,-7,0),.22,.22,LIN,g=g)
        if t=='staff':
            k=d.get('stafft','knob')
            if k=='orb': R.ball(e+w*1.2,1.5,GLOW)
            elif k=='crook': R.cone(e,e+w*2+f*1.6,.65,.6,WOOD,g=g); R.cone(e+w*2+f*1.6,e+f*2.8,.6,.5,WOOD,g=g)
            elif k=='skull': R.ball(e+w*1.2,1.7,LIN)
            else: R.ball(e+w*.5,1.05,WOOD,g=g)
    if t in('hammer','axe','pick','mace','sickle','war','baxe','club'):
        L={'hammer':7,'axe':9,'pick':9,'mace':10,'sickle':3.5,'war':14,'baxe':13,'club':9}[t]; stick(R,g,h-w*2.6,h+w*L,.65,WOOD if t not in('mace',) else LEA); e=h+w*L
        if t=='hammer': R.cone(e-f*1.6,e+f*2.0,1.25,1.25,STEEL,t=1,rnd=.25,g=g+500)
        if t=='war': R.cone(e-f*2.9,e+f*2.9,1.9,1.9,MET,t=1,rnd=.3,g=g+500)
        if t=='axe': R.cone(e-w*.6,e-w*.6+f*2.8,.9,1.9,STEEL,sx=.4,front=w,g=g+500)
        if t=='baxe': R.cone(e-w*.8,e-w*.8+f*3.6,1.0,2.9,STEEL,sx=.36,front=w,g=g+500); R.cone(e-w*.8,e-w*.8-f*2.4,.9,1.6,STEEL,sx=.36,front=w,g=g+500)
        if t=='pick': R.cone(e,e+f*4.0-w*1.2,.8,.25,STEEL,g=g+500); R.cone(e,e-f*3.6-w*1.0,.8,.25,STEEL,g=g+500)
        if t=='mace': R.ball(e,2.0,MET,g=g+500); [R.cone(e,e+x*3.1,.6,.2,MET,g=g+500) for x in(f,-f,s,-s,w)]
        if t=='club': R.cone(h+w*3,h+w*(L+3),.9,1.9,WOOD,g=g)
        if t=='sickle':
            p=e; dr=n(w+f*.2)
            for i in range(5): q2=p+dr*1.7; R.cone(p,q2,.7,.6 if i<4 else .1,STEEL,g=g+500); p=q2; dr=n(dr+f*.55-w*.35*i*.5)
    if t in('cane',): stick(R,g,h+v(0,.6,0),v(h[0]-.2,.2,h[2]+1.4),.6,WOOD); R.ball(h+v(0,.7,.3),1.0,WOOD,g=g)
    if t=='lantern': R.cone(h,h+v(0,-1.6,0),.35,.35,LEA); R.box(h+v(0,-3.6,0),1.5,2.0,1.5,LEA); R.ball(h+v(0,-3.7,0),1.55,GLOW,sy=1.1,bias=.6)
    if t=='mug': R.cone(h+v(0,-1.2,1.2),h+v(0,1.5,1.2),1.3,1.4,WOOD,t=1,tr=(.8,2,LIN))
    if t=='book': R.box(h+R.CF@v(1.3,.4,.6),2.0,1.5,.55,ACC,F=R.CF@rx(-.9))
    if t=='flowers':
        for i in range(4): R.cone(h,h+v((i-1.5)*1.1,3.2,.9),.35,.35,C); R.ball(h+v((i-1.5)*1.2,3.9,1),.95,[ACC,LIN,GOLD,ACC][i])
def O(R,o,d):
    h=R.hl; el=R.el; u=n(h-el); out=R.CF@v(.25,0,1.) if 0 else R.CF@np.array(R.p['ld'],float); out=n(out); mid=(h+el*.35)/1.35+out*1.3
    upv=n(R.CF@v(0,1,0)-out*np.dot(R.CF@v(0,1,0),out)); X=np.cross(upv,out); F=np.stack([X,upv,out],1); m=d.get('shm',SHD); tr=d.get('sht',MET); k={'pat':d['shp']} if d.get('shp') else {}
    if o=='round': g=R.grp(); R.ball(mid,5.1,tr,sz=.26,F=F,g=g); R.ball(mid+out*.35,4.35,m,sz=.28,F=F,g=g+500,**k); R.ball(mid+out*1.2,1.35,tr,F=F)
    if o=='buckler': R.ball(mid,3.7,tr,sz=.3,F=F); R.ball(mid+out*.4,2.7,m,sz=.34,F=F,**k); R.ball(mid+out*1.0,1.0,GOLD)
    if o in('heater','kite','tower'):
        L={'heater':4.6,'kite':7.2,'tower':6.4}[o]; W=4.3 if o!='tower' else 4.4
        for e,mt,z in((.55,tr,0),(0,m,.35)):
            g=R.grp()
            if o=='tower': R.box(mid+out*z,W+e,L+e,.75,mt,F=F,r=.7,g=g,**(k if mt==m else {}))
            else:
                R.cone(mid+upv*1.6+out*z,mid-upv*(L+e*.5)+out*z,W+e,.5+e,mt,sz=.26,front=out,g=g,**(k if mt==m else {})); R.box(mid+upv*2.3+out*z,W-.1+e,1.9+e,.9,mt,F=F,r=.5,g=g,**(k if mt==m else {}))
        em=d.get('emb')
        if em=='cross': R.box(mid+upv*.8+out*1.35,.75,3.4,.4,d.get('embm',GOLD),F=F,r=.1,bias=.6); R.box(mid+upv*1.6+out*1.35,2.6,.75,.4,d.get('embm',GOLD),F=F,r=.1,bias=.6)
        if em=='orb': R.ball(mid+upv*.9+out*1.2,1.7,d.get('embm',GOLD),bias=.5)
        if em=='tree': R.cone(mid-upv*2.4+out*1.3,mid+upv*1+out*1.3,.6,.6,d.get('embm',GOLD),bias=.5); R.ball(mid+upv*2+out*1.1,1.9,d.get('embm',GOLD),bias=.5,sy=.8)
    if o=='basket':
        z=R.hl+v(0,-1.8,.8); R.cone(z+v(0,-1.4,0),z+v(0,1.0,0),2.0,2.9,WOOD,t=1,rnd=.3,pat=(2,LEA,1.2,3)); [R.ball(z+v(math.sin(i*1.3)*1.6,1.5,math.cos(i*1.3)*1.5),1.05,d.get('load',ACC) if i%2 else C) for i in range(5)]
    if o=='bucket': z=R.hl+v(0,-3.4,.2); R.cone(z+v(0,-2.2,0),z+v(0,1.4,0),1.7,2.2,WOOD,t=1,rnd=.2,tr=(.25,.4,MET)); R.cone(R.hl,z+v(0,1.3,0),.3,.3,MET)
    if o=='jug': z=R.top+R.CF@v(5.2,1.6,0); R.ball(z,2.8,ACC,sy=1.1,pat=(1,LIN,2.4,0)); R.cone(z+v(0,2.2,0),z+v(0,4.4,0),1.1,1.4,ACC)
def smear(R,d,prev):
    """the arc the blade cut through the air since the last frame"""
    P=R.p
    if not P['smear'] or prev is None: return
    h0,w0=prev; h1=R.hr; w1=R.wd; L=d.get('reach',15.); g=R.grp()
    for i in range(60):
        t=i/60; w=w0*(1-t)+w1*t
        if np.linalg.norm(w)<.05: continue
        w=n(w); h=h0*(1-t)+h1*t; R.cone(h+w*(L*(.90-.42*t)),h+w*(L*1.02),.5,.9,GLOW,g=g,bias=-1.0)
def dress(R,d,prev=None):
    cape(R,d); back(R,d); legs(R,d); skirt(R,d); torso(R,d); arms(R,d); head(R,d); tool(R,d); smear(R,d,prev)
    if d.get('tail2'): pass
