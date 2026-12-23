"""Cuts the CC0 Freesound recordings (see CREDITS-FREESOUND.txt) into the game's step takes, hooves, one-shots and loops.
usage: python3 -I freesound_cut.py <raw ogg dir> <old wav dir (loudness reference)> <out dir>"""
import sys,glob,subprocess,os
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfiltfilt,find_peaks
RAW,OLD,OUT=sys.argv[1:4]
SR=32000
rng=np.random.default_rng(7)
def load(i,ch=1,sr=SR,af=None):
    f=glob.glob(f"{RAW}/*_{i}.ogg")[0]
    c=["ffmpeg","-nostdin","-v","error","-i",f]+(["-af",af] if af else [])+["-ac",str(ch),"-ar",str(sr),"-f","f32le","-"]
    a=np.frombuffer(subprocess.run(c,capture_output=True,check=True).stdout,np.float32).astype(np.float64)
    return a.reshape(-1,ch) if ch>1 else a
def filt(a,lo=None,hi=None,sr=SR):
    if lo: a=sosfiltfilt(butter(2,lo,'high',fs=sr,output='sos'),a,axis=0)
    if hi: a=sosfiltfilt(butter(2,hi,'low',fs=sr,output='sos'),a,axis=0)
    return a
def loud(a,sr):
    """loudest 80 ms, bass discounted as the ear (and a phone speaker) does"""
    b=filt(a,180,sr=sr);n=int(sr*.08)
    if len(b)<n:return np.sqrt((b**2).mean())
    c=np.cumsum(np.r_[0,b**2]);return np.sqrt(((c[n:]-c[:-n])/n).max())
def old(k):
    v=[]
    for f in sorted(glob.glob(f"{OLD}/{k}_[0-9].wav")) or [f"{OLD}/{k}.wav"]:
        sr,a=wavfile.read(f);a=a/32768.
        if a.ndim>1:a=a.mean(1)
        v.append(loud(a,sr))
    return float(np.median(v))
def onsets(a,gap):
    n=int(SR*.005);e=np.sqrt((filt(a,150)[:len(a)//n*n].reshape(-1,n)**2).mean(1)+1e-13)
    s=np.convolve(e,np.hanning(9)/np.hanning(9).sum(),'same');d=20*np.log10(s)
    p,_=find_peaks(d,prominence=7,distance=max(1,int(gap/.005)))
    p=[x for x in p if d[x]>np.percentile(d[p],50)-9]
    o=[]
    for x in p:
        j=x
        while j>0 and d[j]>d[x]-22 and x-j<30:j-=1
        o.append(max(0,int(j*n-.006*SR)))
    return sorted(set(o))
def head(x):
    """drop the shuffle before the foot lands, so the sound sits on the animation frame"""
    n=int(SR*.004);e=np.sqrt(np.convolve(filt(x,150)**2,np.ones(n)/n,'same'));j=int(np.argmax(e>e.max()*.38));j=max(0,j-int(.007*SR))
    y=x[j:].copy();f=int(.003*SR);y[:f]*=np.linspace(0,1,f);return y
def takes(i,n,L,gap,lo=70,hi=None,dn=0):
    a=filt(load(i,af=f"afftdn=nr={dn}:nf=-45" if dn else None),lo,hi);o=onsets(a,gap);c=[]
    for k,s in enumerate(o):
        e=min(s+int((L+.09)*SR),len(a),(o[k+1]-int(.02*SR)) if k+1<len(o) else len(a))
        if e-s<L*SR*.45:continue
        x=head(a[s:e])[:int(L*SR)]
        f=int(len(x)*.45);x[-f:]*=np.cos(np.linspace(0,np.pi/2,f))**2
        S=np.abs(np.fft.rfft(x,16384))**2;bands=np.array([b.sum() for b in np.array_split(S[8:],1)[0:1]]) 
        ed=np.geomspace(100,14000,13);F=np.fft.rfftfreq(16384,1/SR)
        v=np.array([10*np.log10(S[(F>=p)&(F<q)].sum()+1e-12) for p,q in zip(ed,ed[1:])])
        c.append((x,v-v.mean(),loud(x,SR)))
    M=np.median([v for _,v,_ in c],0);lm=np.median([l for *_,l in c])
    r=sorted(range(len(c)),key=lambda k:np.abs(c[k][1]-M).mean()+6*abs(np.log(c[k][2]/lm)))
    return [c[k][0] for k in sorted(r[:n])]
def limit(x,pk=.93):
    m=np.abs(x).max()
    if m>pk:
        x=np.tanh(x/pk*1.0)*pk if m<pk*1.8 else x*pk/m
    return x
def save(k,xs,ref,db=0):
    t=ref*10**(db/20)
    for i,x in enumerate(xs):
        x=limit(x*t/max(loud(x,SR),1e-6));x=x/max(1,np.abs(x).max()/.95)
        wavfile.write(f"{OUT}/{k}.wav" if len(xs)==1 else f"{OUT}/{k}_{i+1}.wav",SR,(x*32767).astype(np.int16))
    print(f"{k:12s} {len(xs)} takes  {np.mean([len(x) for x in xs])/SR:.2f}s")
def lay(a,b,g,off=0.0):
    """b laid over a at relative loudness g"""
    b=b*loud(a,SR)/max(loud(b,SR),1e-6)*g;o=int(off*SR);x=np.zeros(max(len(a),len(b)+o));x[:len(a)]+=a;x[o:o+len(b)]+=b;return x
T={}
def step(k,i,n,L,gap,ref,db=0,**kw):
    T[k]=takes(i,n,L,gap,**kw);save(k,T[k],old(ref),db)
step("step_grass",331167,8,.34,.28,"step_grass",lo=120)
step("step_dirt",264469,8,.28,.22,"step_dirt",lo=90)
step("step_stone",521590,6,.32,.35,"step_stone",lo=80)
step("step_wood",459970,8,.34,.32,"step_wood",lo=70)
step("step_snow",613849,8,.46,.45,"step_snow",lo=90)
step("step_sand",403605,8,.40,.30,"step_sand",lo=160)
step("step_water",861369,8,.46,.36,"step_water",lo=90)
step("step_mud",548384,8,.44,.50,"step_dirt",1,lo=90)
step("step_wet",326543,7,.30,.24,"step_stone",0,lo=110)
# hooves: a clean hoof for the weight, the ground it lands on laid over it
soft=takes(479691,8,.24,.16,lo=60,dn=8);hard=takes(345656,8,.24,.16,lo=70);walk=takes(581833,8,.26,.18,lo=60,dn=6)
R=old("hoof")
save("hoof_dirt",walk,R)
save("hoof_stone",hard,R)
P=lambda L,i:L[i%len(L)]
save("hoof_grass",[lay(P(walk,i),P(T["step_grass"],i),.55,.01) for i in range(8)],R)
save("hoof_sand",[lay(filt(P(soft,i),hi=1400),P(T["step_sand"],i),.8) for i in range(8)],R,-1)
save("hoof_snow",[lay(filt(P(soft,i),hi=1200),P(T["step_snow"],i),.95) for i in range(8)],R,-1)
save("hoof_wet",[lay(P(walk,i),P(T["step_mud"],i),.8,.01) for i in range(8)],R)
save("hoof_water",[lay(filt(P(soft,i),hi=1500),P(T["step_water"],i),1.4) for i in range(8)],R,1)
def one(k,i,ref,s=None,e=None,lo=40,db=0,n=None):
    a=filt(load(i),lo);a=a[int((s or 0)*SR):int(e*SR) if e else None]
    p=np.abs(a);on=np.argmax(p>p.max()*.04);a=a[max(0,on-200):].copy();f=min(len(a)//3,int(.5*SR));a[-f:]*=np.cos(np.linspace(0,np.pi/2,f))**2;a[:100]*=np.linspace(0,1,100)
    x=limit(a*ref*10**(db/20)/loud(a,SR));x/=max(1,np.abs(x).max()/.95);wavfile.write(f"{OUT}/{k}.wav",SR,(x*32767).astype(np.int16));print(f"{k:12s} {len(x)/SR:.2f}s")
s=old("splash")
one("splash_1",398032,s);one("splash_2",442773,s);one("splash_3",9508,s)
w=old("whinny");one("whinny_1",149024,w,3.35,6.75,lo=120);one("whinny_2",479668,w,.55,2.75,lo=120)
w=old("snort");one("snort_1",397236,w,.36,.95,lo=90);one("snort_2",397236,w,1.85,2.4,lo=90)
def ogg(k,x,sr,q):
    subprocess.run(["ffmpeg","-nostdin","-v","error","-y","-f","f32le","-ar",str(sr),"-ac",str(x.shape[1]),"-i","-","-c:a","libvorbis","-q:a",str(q),f"{OUT}/{k}.ogg"],input=x.astype(np.float32).tobytes(),check=True)
    print(f"{k:12s} {len(x)/sr:.1f}s {os.path.getsize(f'{OUT}/{k}.ogg')//1024} KB")
for n,i in enumerate([242048,244053,399656]):
    a=filt(load(i,2),30);p=np.abs(a).max(1);on=np.argmax(p>p.max()*.3);a=a[max(0,on-600):on+11*SR].copy();f=int(3*SR);f=min(f,len(a)//2);a[-f:]*=(np.cos(np.linspace(0,np.pi/2,f))**2)[:,None]
    a*=.22/loud(a.mean(1),SR);a=np.tanh(a);ogg(f"thunder_{n+1}",a,SR,3)
def rms(a,sr):
    b=filt(a if a.ndim==1 else a.mean(1),180,sr=sr);return np.sqrt((b**2).mean())
def refl(k):
    sr,a=wavfile.read(f"{OLD}/{k}.wav");return rms(a/32768.,sr)
AMB=-6   # headroom: rain and surf are all peaks; ambience.gd's GAIN gives it back
def loop(k,srcs,ref,db=0,s=0,e=None,lo=40,x=2.0,q=3):
    """srcs: [(id, gain)] summed, then the tail folded over the head at equal power so the loop has no seam"""
    A=None
    for i,g in srcs:
        a=filt(load(i,2),lo);a=a[int(s*SR):int(e*SR) if e else None];a=a[int(.1*SR):len(a)-int(.1*SR)];a=a*g/max(rms(a,SR),1e-6)
        if A is None:A=a
        else:A=A+np.tile(a,(len(A)//len(a)+1,1))[:len(A)]
    n=int(x*SR);w=np.linspace(0,np.pi/2,n)[:,None];h=A[:n]*np.sin(w)+A[-n:]*np.cos(w);A=np.r_[h,A[n:-n]]
    A=A*ref*10**((db+AMB)/20)/rms(A,SR);p=np.abs(A);
    if p.max()>.9:A=np.where(p>.6,np.sign(A)*(.6+.35*np.tanh((p-.6)/.35)),A)
    ogg(k,A,SR,q)
loop("amb_rain",[(788209,1)],refl("amb_rain"))
loop("amb_downpour",[(507902,1)],refl("amb_rain"),2,e=32)
loop("amb_roof",[(242889,1)],refl("amb_rain"),-1,e=30)
loop("amb_wind",[(210220,1)],refl("amb_wind"),lo=60)
loop("amb_dunes",[(645305,1)],refl("amb_wind"),lo=110,e=34)
loop("amb_snow",[(117136,1)],refl("amb_snow"),lo=70,e=36)
loop("amb_water",[(528067,1),(231536,.45)],refl("amb_water"))
loop("amb_sea",[(376804,1)],refl("amb_water"),1)
loop("amb_ship",[(438357,1)],refl("amb_water"),-6,s=3,e=42)
loop("amb_birds",[(723913,1)],refl("amb_birds"),-4,lo=300)
loop("amb_gulls",[(510917,1)],refl("amb_birds"),-3,lo=300,x=1.5)
loop("amb_crickets",[(167304,1)],refl("amb_crickets"),lo=300)
loop("amb_frogs",[(346536,1)],refl("amb_frogs"),lo=120,e=34)
loop("amb_cave",[(883375,1),(234554,.55)],refl("amb_cave"))
loop("fire_loop",[(813328,1)],refl("fire_loop"),lo=60,e=20)
