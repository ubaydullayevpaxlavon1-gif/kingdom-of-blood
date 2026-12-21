"""Mission I sounds: goblin war horn, war drums, a cave-in rumble, a goblin shriek. Uses sfx_synth's blocks."""
import sys, importlib.util
import numpy as np
from scipy import signal
spec = importlib.util.spec_from_file_location("ss", "tools/sfx_synth.py")
src = open("tools/sfx_synth.py").read().split("# ---------------------------------------------------------------- building blocks")[0]
# load only the helpers (the module writes files at import time)
ns = {}
code = open("tools/sfx_synth.py").read()
cut = code.index("def heel(")
exec(code[:cut], ns)
SR, t_, noise, pink, brown, bp, lp, hp, env, room, norm, soft, fade, save = [ns[k] for k in ("SR", "t_", "noise", "pink", "brown", "bp", "lp", "hp", "env", "room", "norm", "soft", "fade", "save")]
rng = np.random.default_rng(7)

# war horn: a rough bull-horn, sawtooth-ish with vibrato, two blasts
def horn():
    out = []
    for dur, f0 in ((1.1, 98.0), (2.0, 92.0)):
        t = t_(dur)
        vib = 1.0 + 0.012 * np.sin(2 * np.pi * 5.2 * t) + 0.02 * np.minimum(1, t * 4) * (-1)
        ph = np.cumsum(f0 * vib / SR) * 2 * np.pi
        x = sum((1.0 / k) * np.sin(k * ph) for k in range(1, 14))
        x = soft(x * 1.4, 2.2)
        x = lp(x, 1800)
        x += 0.15 * bp(noise(len(t)), 300, 1500) * np.abs(x)
        a = np.minimum(1, t / 0.12) * np.minimum(1, (dur - t) / 0.35)
        out.append(x * a)
        out.append(np.zeros(int(0.18 * SR)))
    return norm(room(np.concatenate(out), 0.3, 0.6), 0.85)

def drums():
    n = int(4.0 * SR)
    x = np.zeros(n)
    beat = 0.0
    pattern = [0, 0.32, 0.64, 1.0, 1.16, 1.32, 1.64, 2.0, 2.32, 2.64, 3.0, 3.16, 3.32, 3.64]
    for i, b in enumerate(pattern):
        s = int(b * SR)
        L = int(0.5 * SR)
        t = t_(0.5)
        f = 62 + 30 * np.exp(-t * 30)
        body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)
        slap = bp(noise(L), 120, 900) * np.exp(-t * 40) * 0.5
        amp = 1.0 if i % 3 == 0 else 0.7
        e = min(n, s + L)
        x[s:e] += (body + slap)[:e - s] * amp
    return norm(room(soft(x, 1.6), 0.25, 0.5), 0.9)

def rumble():
    n = int(1.8 * SR)
    t = t_(1.8)
    x = lp(brown(n), 140) * np.exp(-t * 1.6) * np.minimum(1, t / 0.05)
    deb = np.zeros(n)
    for k in range(40):
        s = rng.integers(0, int(1.2 * SR))
        L = int(0.06 * SR)
        g = bp(noise(L), 600, 3000) * np.exp(-np.arange(L) / SR * 60) * rng.uniform(0.1, 0.4)
        deb[s:s + L] += g
    return norm(room(x * 1.0 + deb, 0.3, 0.5), 0.9)

def shriek():
    d = 0.55
    t = t_(d)
    f = 900 + 500 * np.sin(np.pi * t / d) + 120 * np.sin(2 * np.pi * 23 * t)
    ph = np.cumsum(f / SR) * 2 * np.pi
    x = np.sin(ph) + 0.5 * np.sin(2 * ph + 0.3) + 0.3 * np.sin(3 * ph)
    x = soft(x * 2.0, 3.0) * (1 + 0.4 * bp(noise(len(t)), 1000, 4000))
    x *= np.minimum(1, t / 0.03) * np.minimum(1, (d - t) / 0.2)
    return norm(room(hp(x, 300), 0.3, 0.4), 0.7)

save("war_horn", horn())
save("war_drums", drums())
save("rumble", rumble())
save("goblin_shriek", shriek())
print("ok")


# ---- Shadowmane: a hoof on packed earth and a whinny
def hoof():
    d = 0.16
    t = t_(d)
    f = 140 + 220 * np.exp(-t * 60)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 38)
    click = bp(noise(len(t)), 900, 3500) * np.exp(-t * 120) * 0.6
    return norm(room(body + click, 0.15, 0.2), 0.55)

def whinny():
    d = 1.3
    t = t_(d)
    f = 520 + 380 * np.exp(-((t - 0.25) / 0.18) ** 2) - 160 * t + 40 * np.sin(2 * np.pi * 14 * t) * np.minimum(1, t * 3)
    ph = np.cumsum(f / SR) * 2 * np.pi
    x = np.sin(ph) + 0.45 * np.sin(2 * ph) + 0.25 * np.sin(3 * ph)
    x = soft(x * 1.6, 2.0) * (1 + 0.5 * bp(noise(len(t)), 600, 3000))
    x *= np.minimum(1, t / 0.05) * np.clip((d - t) / 0.5, 0, 1)
    snort = bp(noise(int(0.25 * SR)), 300, 1500) * np.exp(-np.arange(int(0.25 * SR)) / SR * 14) * 0.6
    x = np.concatenate([x, np.zeros(int(0.05 * SR)), snort])
    return norm(room(hp(x, 200), 0.3, 0.4), 0.7)

save("hoof", hoof())
save("whinny", whinny())
print("horse sounds")
