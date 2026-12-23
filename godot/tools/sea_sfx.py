"""Sea sounds, synthesised: gulls, a ship's bell, timber creaking, a sail filling, the moonstones' chord."""
import numpy as np, wave
R = 22050; rg = np.random.default_rng(3)
def save(n, x, g=.8):
    x = x/np.abs(x).max()*g; w = wave.open('assets/audio/sfx/%s.wav' % n, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32000).astype('<i2').tobytes()); w.close()
def lp(x, a):
    y = np.zeros_like(x); s = 0
    for i, v in enumerate(x): s += a*(v-s); y[i] = s
    return y
t = np.arange(int(R*2.2))/R; x = np.zeros_like(t)
for k, (st, ln, f) in enumerate(((0, .34, 1500), (.42, .26, 1650), (.74, .22, 1600), (1.0, .2, 1500), (1.24, .3, 1350))):
    q = (t >= st) & (t < st+ln); u = (t[q]-st)/ln; fr = f*(1+.35*np.sin(np.pi*u)-.25*u); ph = np.cumsum(fr)/R*2*np.pi; x[q] += (np.sin(ph)+.5*np.sin(2*ph+np.sin(ph*.5))+.25*np.sin(3*ph))*np.sin(np.pi*u)**.6*(1+.4*np.sin(u*90))
d = int(.11*R); x[d:] += .3*x[:-d]; d = int(.23*R); x[d:] += .2*x[:-d]; save('gull', x, .5)
t = np.arange(int(R*2.6))/R; x = np.zeros_like(t)
for st in (0, .42):
    u = np.clip(t-st, 0, None); on = t >= st
    for f, a, dc in ((820, 1, 2.2), (1648, .6, 3.4), (2270, .5, 4.2), (3390, .3, 6), (4600, .2, 9)): x += on*a*np.sin(2*np.pi*f*u)*np.exp(-dc*u)
save('ship_bell', x, .6)
t = np.arange(int(R*1.5))/R; f = 90+40*np.sin(t*3)+lp(rg.normal(size=len(t)), .002)*900; ph = np.cumsum(f)/R; x = np.where((ph % 1) < .12, 1, 0)*rg.uniform(.6, 1, len(t)); x = lp(x-x.mean(), .35)*np.sin(np.pi*t/1.5)**1.5; save('ship_creak', x, .4)
t = np.arange(int(R*.9))/R; x = lp(rg.normal(size=len(t)), .12)*np.exp(-6*t)*(1+np.sin(t*70)*.6)+np.sin(2*np.pi*70*t)*np.exp(-14*t)*.4; save('sail', x, .7)
t = np.arange(int(R*3.4))/R; x = sum(a*np.sin(2*np.pi*f*t+.6*np.sin(2*np.pi*5*t))*np.minimum(1, t/(.05+i*.12))*np.exp(-1.1*t) for i, (f, a) in enumerate(((220, 1), (329.6, .8), (440, .7), (659.3, .6), (987.8, .4), (1318, .25)))); save('moonstone', x, .7)
# --- the living sea: cannon, water, whales, dolphins, splintering oak, the thing below
t = np.arange(int(R*1.7))/R; n = rg.normal(size=len(t))
x = lp(n, .45)*np.exp(-34*t)*1.6+lp(n, .06)*np.exp(-4.2*t)*4.5+np.sin(2*np.pi*(52*t+22*(1-np.exp(-16*t))))*np.exp(-5*t)*1.3; x = np.tanh(x*1.5); save('cannon', x, .85)
t = np.arange(int(R*1.1))/R; n = rg.normal(size=len(t)); x = (n-lp(n, .3))*.5*np.exp(-5*t)*np.minimum(1, t/.02)+lp(n, .10)*2.2*np.exp(-7*t)+sum(np.sin(2*np.pi*(f*(u:=np.clip(t-s, 0, None))+900*u*u))*np.exp(-26*u)*(t > s)*.25 for s, f in ((.2, 420), (.31, 560), (.42, 380), (.5, 640), (.63, 500))); save('splash', x, .6)
t = np.arange(int(R*4.2))/R; f = 150+70*np.sin(2*np.pi*.23*t-.6)+60*np.exp(-((t-2.6)/.5)**2)+5*np.sin(2*np.pi*5*t); ph = 2*np.pi*np.cumsum(f)/R; x = (np.sin(ph)+.45*np.sin(2*ph)+.2*np.sin(3*ph))*np.sin(np.pi*t/4.2)**.8
for d_, g in ((.31, .45), (.53, .32), (.87, .22)): d = int(d_*R); y = x.copy(); y[d:] += g*x[:-d]; x = y
save('whale', x, .55)
t = np.arange(int(R*.9))/R; x = np.zeros_like(t)
for s, l, a, b in ((0, .16, 5200, 7600), (.2, .12, 6400, 5000), (.36, .22, 4600, 8000)): q = (t >= s) & (t < s+l); u = (t[q]-s)/l; x[q] += np.sin(2*np.pi*np.cumsum(a+(b-a)*u+300*np.sin(u*30))/R)*np.sin(np.pi*u)
for k in range(14): i = int((.62+k*.017)*R); x[i:i+40] += np.hanning(40)*rg.uniform(-1, 1, 40)*1.4
save('dolphin', x, .28)
t = np.arange(int(R*.8))/R; n = rg.normal(size=len(t)); x = np.zeros_like(t)
for s in (0, .05, .09, .16, .24, .33): u = np.clip(t-s, 0, None); x += (t > s)*(lp(n, .5)*np.exp(-60*u)+np.sin(2*np.pi*rg.uniform(160, 420)*u)*np.exp(-30*u)*.8)*rg.uniform(.5, 1)
save('splinter', x, .7)
t = np.arange(int(R*3.2))/R; f = 46+16*np.sin(t*2.2)+lp(rg.normal(size=len(t)), .004)*260; ph = 2*np.pi*np.cumsum(f)/R; x = np.tanh((np.sin(ph)+.7*np.sin(1.51*ph)+.5*np.sin(2.03*ph)+lp(rg.normal(size=len(t)), .08)*2)*1.8)*np.sin(np.pi*t/3.2)**.7; save('kraken', x, .8)
