"""The skeleton: joints from a pose (two-bone IK for arms and legs), and the solids hung on it."""
import numpy as np, ctypes, math
LIB=ctypes.CDLL('/tmp/folk3d.so')
fp=ctypes.POINTER(ctypes.c_float)
LIB.render.argtypes=[fp,ctypes.c_int,ctypes.c_int,ctypes.c_int,ctypes.c_float,ctypes.c_float,fp,ctypes.c_int,ctypes.POINTER(ctypes.c_ubyte)]
SKIN,HAIR,A,B,C,LEA,BOOT,MET,GOLD,WOOD,FUR,ACC,STEEL,SHD,LIN,GLOW=range(16)
EYE,LIP,WHT,EGL=90,91,92,93
def v(*a): return np.array(a,float)
def n(a): return a/(np.linalg.norm(a)+1e-9)
def rx(a): c,s=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def ry(a): c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rz(a): c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
BASE=dict(x=0,y=0,z=0,lean=0,side=0,twist=0,pyaw=0,hy=0,hp=0,hr=0,
  fl=(2.5,0,0.4),fr=(-2.5,0,0.2),flp=0,frp=0, hl=(6.5,-10.8,1.0),hr_=(-6.5,-10.8,1.0), wd=(0,.35,1),wf=(0,1,-.35), ld=(0,0,1),
  tilt=0,roll=0,cz=0,cx=0,flap=0,br=0,smear=None,tool=1,shield=1,eyes=1,armr=0,fall=0,cup=0)
def lerp(a,b,k):
    o={}
    for q in BASE:
        x,y=a.get(q,BASE[q]),b.get(q,BASE[q])
        if q in('smear','cup','tool','shield','eyes'): o[q]=x if k<.5 else y; continue
        o[q]=tuple(p+(r-p)*k for p,r in zip(x,y)) if isinstance(x,tuple) else x+(y-x)*k
    return o
def keys(ks,u):
    """ks: [(time, pose)...]; linear in time between them"""
    for i in range(len(ks)-1):
        if u<=ks[i+1][0]: return lerp(ks[i][1],ks[i+1][1],(u-ks[i][0])/max(1e-6,ks[i+1][0]-ks[i][0]))
    return lerp(ks[-1][1],ks[-1][1],0)
def ik(a,t,l1,l2,hint):
    d=t-a; L=np.linalg.norm(d); m=(l1+l2)*.995
    if L>m: t=a+d*m/L; d=t-a; L=m
    L=max(L,abs(l1-l2)+.05); u=n(d); k=(l1*l1-l2*l2+L*L)/(2*L); h=math.sqrt(max(0,l1*l1-k*k))
    p=hint-u*np.dot(hint,u); return a+u*k+n(p)*h,t
LIB.light.argtypes=[ctypes.c_float]*3
class Rig:
    def __init__(s,p,b):
        P=dict(BASE); P.update(p); s.p=P; s.b=b; s.pr=[]; s.st=[]; s.g=0
        G=ry(P['roll'])@rx(P['tilt']); s.G=G; k=b['sc']
        s.hip=v(P['x'],b['leg']+P['y'],P['z'])
        s.PF=ry(P['pyaw']); s.CF=ry(P['pyaw']+P['twist'])@rx(P['lean'])@rz(P['side'])
        s.top=s.hip+s.CF@v(0,b['tor']+P['br'],0)
        s.HF=ry(P['pyaw']+P['twist']*.6+P['hy'])@rx(P['lean']*.5+P['hp'])@rz(P['hr']+P['side']*.4)
        s.neck=s.top+s.CF@v(0,.3,0); s.head=s.neck+s.HF@v(0,b['hd']*1.02,.35)
        sw=b['sh']; al=b['arm']
        s.sl=s.top+s.CF@v(sw,-1.1+P['armr'],0); s.sr=s.top+s.CF@v(-sw,-1.1+P['armr'],0)
        q=b['ak']
        s.el,s.hl=ik(s.sl,s.top+s.CF@(np.array(P['hl'])*q),al,al,s.CF@v(.34,-.3,-.9)); s.er,s.hr=ik(s.sr,s.top+s.CF@(np.array(P['hr_'])*q),al,al,s.CF@v(-.34,-.3,-.9))
        lh=b['leg']; fk=b['lk']
        s.hpl=s.hip+s.PF@v(b['hw'],0,0); s.hpr=s.hip+s.PF@v(-b['hw'],0,0)
        def ft(f): f=np.array(f)*fk; return v(f[0],f[1]+1.5*k,f[2])
        s.kl,s.al=ik(s.hpl,ft(P['fl']),lh*.5,lh*.5,s.PF@v(.18,.1,1)); s.kr,s.ar=ik(s.hpr,ft(P['fr']),lh*.5,lh*.5,s.PF@v(-.18,.1,1))
        s.wd=n(s.CF@np.array(P['wd'],float)); s.wf=s.CF@np.array(P['wf'],float)
    def grp(s): s.g+=1; return s.g
    def cone(s,a,b,ra,rb,mat,sx=1.,sz=1.,front=(0,0,1),t=0,g=None,**k):
        a=np.asarray(a,float);b=np.asarray(b,float); d=b-a; L=np.linalg.norm(d); Y=n(d) if L>1e-4 else v(0,1,0)
        if L<1e-4 and 'up' in k: Y=n(k['up'])
        F=np.asarray(front,float); F=F-Y*np.dot(F,Y)
        if np.linalg.norm(F)<1e-3: F=v(0,1,0)-Y*Y[1] if abs(Y[1])<.9 else v(0,0,-1)-Y*(-Y[2])
        Z=n(F); X=np.cross(Y,Z); s._add(t,mat,a,X*sx,Y*k.get('sy',1.),Z*sz,L/k.get('sy',1.) if L>1e-4 else 0,ra,rb,g,k)
    def ball(s,c,r,mat,sx=1.,sy=1.,sz=1.,F=None,g=None,**k):
        F=np.eye(3) if F is None else F
        s._add(0,mat,np.asarray(c,float),F[:,0]*sx,F[:,1]*sy,F[:,2]*sz,0,r,r,g,k)
    def box(s,c,hx,hy,hz,mat,F=None,r=.3,g=None,**k):
        F=np.eye(3) if F is None else F
        s._add(2,mat,np.asarray(c,float),F[:,0],F[:,1],F[:,2],hy,hx,hz,g,dict(k,rnd=r))
    def _add(s,t,mat,o,X,Y,Z,L,ra,rb,g,k):
        if g is None: g=s.grp()
        fo=k.get('fold',(0,0,0)); cut=k.get('cut',(-99,0)); tr=k.get('tr',(1,0,0)); tr2=k.get('tr2',(1,0,0)); pt=k.get('pat',(0,0,0,0))
        s.pr.append([t,mat,pt[1],pt[0],*o,*X,*Y,*Z,L,ra,rb,k.get('rnd',0),fo[0],fo[1],fo[2],pt[2],pt[3],tr[0],tr[1],tr[2],tr2[0],tr2[1],tr2[2],g,k.get('bias',0),cut[0],cut[1],k.get('shade',0)]+[0]*4)
    def stamp(s,p,idx,tol=.9): s.st.append((np.asarray(p,float),idx,tol))
    def out(s,view,W,H,cx,feet,pitch=.30):
        Rv=rx(pitch)@ry({0:0,1:math.pi/2,2:math.pi}[view])@s.G; k=s.b['sc']; ys=1/math.cos(pitch)*.985
        fa=s.p['fall']; Fz=rz(fa); D=Fz@np.diag([1,ys,1])@Rv*k; dn=v(-11.5*math.sin(-fa) if fa else 0,3.4*math.sin(-fa),0)*k; a=np.array(s.pr,np.float32)
        a[:,4:7]=a[:,4:7]@D.T+dn
        for c in(7,10,13): a[:,c:c+3]=a[:,c:c+3]@D.T
        st=[]
        for p,i,t in s.st: q=D@p+dn; st+=[q[0],q[1],q[2],i,t]
        st=np.array(st or [0],np.float32); o=np.zeros((H,W),np.uint8); a=np.ascontiguousarray(a)
        assert a.shape[1]==40,a.shape
        LIB.light(*((.22,.76,.61) if view==1 else (-.36,.70,.62)))
        LIB.render(a.ctypes.data_as(fp),len(a),W,H,cx,feet,st.ctypes.data_as(fp),len(s.st),o.ctypes.data_as(ctypes.POINTER(ctypes.c_ubyte)))
        return o
def body(fem=0,kid=0,bulk=1.,old=0,tall=1.):
    if kid: return dict(leg=8.4,tor=7.6,sh=3.5,arm=4.3,hd=4.0,hw=1.6,ak=.70,lk=.7,sc=1.,bulk=.8,fem=fem,kid=1)
    k=.94 if fem else 1.
    return dict(leg=13.0*k,tor=10.0*k,sh=(4.1 if fem else 5.1)*(.6+.4*bulk),arm=5.5*k,hd=3.9 if fem else 4.0,hw=1.9 if fem else 2.1,ak=.93 if fem else 1.,lk=k,sc=tall*(.96 if old else 1.),bulk=bulk*(.9 if fem else 1.),fem=fem,kid=0)
