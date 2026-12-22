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
