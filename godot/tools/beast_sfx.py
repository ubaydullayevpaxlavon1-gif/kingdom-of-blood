"""Voices of the isle creatures, synthesised."""
import numpy as np, wave
from scipy.signal import lfilter
R = 22050; rg = np.random.default_rng(11)
def save(n, x, g):
    x = x-x.mean(); x = x/np.abs(x).max()*g; k = np.minimum(1, np.arange(len(x))/80)*np.minimum(1, np.arange(len(x))[::-1]/300); w = wave.open('assets/audio/sfx/%s.wav' % n, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*k*32000).astype('<i2').tobytes()); w.close()
lp = lambda x, a: lfilter([a], [1, a-1], x)
T = lambda s: np.arange(int(R*s))/R
def saw(f): p = np.cumsum(f)/R; return 2*(p % 1)-1
def form(x, fs):   # vowel-like resonances
    o = 0
    for f, bw, g in fs: r = np.exp(-np.pi*bw/R); o = o+g*lfilter([1-r], [1, -2*r*np.cos(2*np.pi*f/R), r*r], x)
    return o
t = T(1.5); u = t/1.5; f = 78*(1+.5*np.sin(np.pi*u)-.35*u)*(1+.05*lp(rg.normal(size=len(t)), .02)*6); x = form(np.tanh(saw(f)*1.5+saw(f*1.013)+rg.normal(size=len(t))*.5*np.sin(np.pi*u)), ((320+260*np.sin(np.pi*u).mean(), 90, 1), (820, 140, .7), (1900, 300, .3)))*np.sin(np.pi*u)**.6*(1+.4*np.sin(t*2*np.pi*31)); save('beast_roar', np.tanh(x/np.abs(x).max()*2.4), .85)
t = T(.8); u = t/.8; f = 62*(1+.25*np.sin(np.pi*u)); x = form(saw(f)+rg.normal(size=len(t))*.4, ((260, 70, 1), (640, 120, .6), (1500, 260, .2)))*np.sin(np.pi*u)**.5*(1+.6*np.sin(t*2*np.pi*24)); save('beast_growl', np.tanh(x/np.abs(x).max()*2), .65)
t = T(1.1); u = t/1.1; f = 118*(1+.35*np.sin(np.pi*u*.9)-.25*u); x = form(saw(f)+.4*saw(f*2.01), ((420, 80, 1), (900, 120, .6), (2300, 300, .2)))*np.sin(np.pi*u)**.6; save('beast_low', x, .6)
t = T(.7); u = t/.7; f = 1500+900*np.sin(np.pi*u)-700*u+160*np.sin(2*np.pi*38*t); x = (np.sin(2*np.pi*np.cumsum(f)/R)+.5*saw(f*.5)+rg.normal(size=len(t))*.35)*np.sin(np.pi*u)**.5; save('beast_screech', lp(x, .6), .42)
t = T(.6); x = np.zeros_like(t)
for i in range(11): s = int((i*.045+rg.uniform(0, .012))*R); n = 420; k = np.arange(n)/R; x[s:s+n] += (np.sin(2*np.pi*(1900+rg.uniform(-500, 900))*k)+rg.normal(size=n)*.6)*np.exp(-k*260)*rg.uniform(.5, 1)
save('beast_chitter', x, .5)
t = T(.8); u = t/.8; n = rg.normal(size=len(t)); x = (n-lp(n, .35))*np.sin(np.pi*u)**.7*(1+.35*np.sin(t*2*np.pi*19)); save('beast_hiss', x, .4)
t = T(.7); x = np.zeros_like(t)
for s, l, f0 in ((0, .24, 92), (.3, .34, 78)): k = (t >= s) & (t < s+l); v = (t[k]-s)/l; x[k] += (saw(f0*(1+.4*v))*(np.sin(2*np.pi*f0*.5*(t[k]-s)) > -.2)*np.sin(np.pi*v)**.5)
save('beast_croak', form(x, ((380, 70, 1), (980, 110, .8), (2100, 200, .3))), .6)
t = T(1.2); x = sum(a*np.sin(2*np.pi*f*t+.8*np.sin(2*np.pi*7*t))*np.exp(-d*t) for f, a, d in ((1318, 1, 4), (1975, .7, 5), (2637, .6, 6), (3951, .4, 8), (5274, .3, 10))); save('beast_glass', x, .4)
t = T(.5); x = np.zeros_like(t)
for s, a, b in ((0, 2900, 3700), (.13, 3500, 2700), (.27, 3000, 4100)): k = (t >= s) & (t < s+.09); v = (t[k]-s)/.09; x[k] += np.sin(2*np.pi*np.cumsum(a+(b-a)*v)/R)*np.sin(np.pi*v)
save('chirp', x, .25)
t = T(.6); n = rg.normal(size=len(t)); x = lp(n, .25)*(np.sin(2*np.pi*13*t) > 0)*np.exp(-3*t)*np.minimum(1, t*30); save('flutter', x, .4)
t = T(.5); u = t/.5; f = 520+260*np.sin(np.pi*u)+30*np.sin(2*np.pi*26*t); x = form(saw(f), ((700, 100, 1), (1600, 200, .6)))*np.sin(np.pi*u)**.7; save('purr', x, .3)
