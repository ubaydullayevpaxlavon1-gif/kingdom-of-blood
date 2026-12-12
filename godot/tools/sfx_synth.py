"""Synthesize the world's foley and ambience: assets/audio/sfx/*.wav

Footsteps come in 6 takes per surface (<kind>_1..6.wav); Sfx.play picks one at random, so
no two steps in a row sound the same. Ambience beds are seamless loops (stereo, decorrelated
left/right so they feel wide); the game crossfades them by zone, weather, water nearby and time of day.

Everything is built from shaped noise, resonators and grains - the same pieces a foley artist
records - so it all shares one acoustic space: a short early reflection and a soft room tail.
"""
import os
import numpy as np
from scipy import signal

SR = 44100
OUT = "assets/audio/sfx"
rng = np.random.default_rng(2026)


# ---------------------------------------------------------------- building blocks
def t_(d):
    return np.arange(int(round(d * SR))) / SR


def tn(n):
    return np.arange(n) / SR


def noise(n):
    return rng.standard_normal(n)


def pink(n):
    # Voss-ish: filter white noise with a -3 dB/oct slope
    b = [0.049922035, -0.095993537, 0.050612699, -0.004408786]
    a = [1, -2.494956002, 2.017265875, -0.522189400]
    return signal.lfilter(b, a, noise(n)) * 6.0


def brown(n):
    x = np.cumsum(noise(n))
    x = signal.lfilter([1, -1], [1, -0.995], x)
    return x / (np.abs(x).max() + 1e-9)


def bp(x, lo, hi, order=2):
    sos = signal.butter(order, [lo, min(hi, SR / 2 - 100)], "bandpass", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "lowpass", fs=SR, output="sos"), x)


def hp(x, f, order=2):
    return signal.sosfilt(signal.butter(order, f, "highpass", fs=SR, output="sos"), x)


def env(n, a, d, curve=4.0):
    """attack seconds, decay seconds (exponential-ish)"""
    e = np.zeros(n)
    na = max(1, int(a * SR))
    t = np.arange(n) / SR
    e[:na] = np.linspace(0, 1, na) ** 1.5
    e[na:] = np.exp(-(t[na:] - a) * curve / max(d, 1e-3))
    return e


def res(x, f, q):
    """resonant bandpass (a struck body)"""
    b, a = signal.iirpeak(f, q, fs=SR)
    return signal.lfilter(b, a, x)


def grains(n, count, lo, hi, dur=(0.002, 0.008), amp=(0.3, 1.0), span=None, shape=2.0):
    """scattered short noise grains (crunch, crackle, rustle, droplets)"""
    out = np.zeros(n)
    span = span or (0, n)
    for _ in range(count):
        L = int(rng.uniform(*dur) * SR)
        if L < 4:
            continue
        p = int(span[0] + (rng.random() ** shape) * (span[1] - span[0] - L))
        if p < 0 or p + L >= n:
            continue
        f = rng.uniform(lo, hi)
        g = res(noise(L), f, rng.uniform(4, 14)) * np.hanning(L) * rng.uniform(*amp)
        out[p:p + L] += g
    return out


def room(x, wet=0.12, tail=0.18):
    """early reflection + short diffuse tail, same 'space' for every sound"""
    n = len(x)
    y = np.copy(x)
    for dly, g in ((0.011, 0.35), (0.019, 0.25), (0.029, 0.18)):
        d = int(dly * SR)
        y[d:] += x[:-d] * g * wet * 3
    ir_n = int(tail * SR)
    ir = noise(ir_n) * np.exp(-np.arange(ir_n) / (tail * SR / 5))
    ir = lp(ir, 5000)
    wetsig = signal.fftconvolve(x, ir)[:n] * wet * 0.05
    return y + wetsig


def norm(x, peak=0.9):
    m = np.abs(x).max()
    return x * (peak / m) if m > 0 else x


def soft(x, drive=1.5):
    return np.tanh(x * drive) / np.tanh(drive)


def fade(x, a=0.002, r=0.02):
    n = len(x)
    na, nr = int(a * SR), int(r * SR)
    x = x.copy()
    if na:
        x[:na] *= np.linspace(0, 1, na)
    if nr:
        x[-nr:] *= np.linspace(1, 0, nr)
    return x


def save(name, x, stereo=False):
    import wave
    os.makedirs(OUT, exist_ok=True)
    if stereo:
        data = np.clip(x, -1, 1)
        inter = np.empty(data.shape[1] * 2)
        inter[0::2], inter[1::2] = data[0], data[1]
        pcm = (inter * 32767).astype("<i2")
        ch = 2
    else:
        pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
        ch = 1
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def loopify(x, xf=1.5):
    """seamless loop: crossfade the tail into the head"""
    n = int(xf * SR)
    head, body, tail = x[..., :n], x[..., n:-n], x[..., -n:]
    w = np.linspace(0, 1, n)
    mixed = tail * (1 - w) + head * w
    return np.concatenate([body, mixed], axis=-1) if x.ndim == 1 else np.concatenate([body, mixed], axis=1)


# ---------------------------------------------------------------- footsteps
def heel(n, f=110, amp=1.0, dec=0.035):
    """boot heel landing: a low thud"""
    th = lp(noise(n), 400) * env(n, 0.002, dec, 5) * amp
    th += np.sin(2 * np.pi * f * tn(n)) * env(n, 0.001, dec * 0.8, 6) * amp * 0.6
    return th


def step_grass(k):
    d = 0.32
    n = int(d * SR)
    x = heel(n, rng.uniform(90, 120), 0.55, 0.03)
    # blades brushing and snapping under the sole, then the toe
    x += grains(n, 70, 1800, 7000, (0.002, 0.006), (0.15, 0.6), (0, int(0.16 * SR)), 1.6)
    x += bp(noise(n), 2500, 8000) * env(n, 0.012, 0.09, 4) * 0.25
    toe = int(rng.uniform(0.07, 0.1) * SR)
    x[toe:] += (grains(n - toe, 30, 2000, 6500, (0.002, 0.005), (0.1, 0.4), (0, int(0.08 * SR)), 1.4))
    return room(x, 0.06)


def step_dirt(k):
    d = 0.28
    n = int(d * SR)
    x = heel(n, rng.uniform(80, 105), 1.0, 0.04)
    x += grains(n, 45, 900, 3500, (0.002, 0.007), (0.2, 0.7), (0, int(0.12 * SR)), 1.8)   # grit
    x += bp(noise(n), 600, 3000) * env(n, 0.004, 0.06, 5) * 0.35
    toe = int(rng.uniform(0.06, 0.09) * SR)
    x[toe:] += heel(n - toe, 140, 0.35, 0.025) + grains(n - toe, 20, 1000, 3000, (0.002, 0.005), (0.1, 0.4), (0, int(0.06 * SR)))
    return room(x, 0.07)


def step_stone(k):
    d = 0.34
    n = int(d * SR)
    click = noise(n) * env(n, 0.0005, 0.012, 6)
    x = res(click, rng.uniform(1700, 2600), 6) * 0.9 + res(click, rng.uniform(3800, 5200), 9) * 0.4
    x += heel(n, rng.uniform(95, 125), 0.7, 0.03)
    x += bp(noise(n), 3000, 9000) * env(n, 0.01, 0.05, 5) * 0.12     # grit scrape
    toe = int(rng.uniform(0.07, 0.1) * SR)
    c2 = noise(n - toe) * env(n - toe, 0.0005, 0.01, 6)
    x[toe:] += res(c2, rng.uniform(2200, 3200), 7) * 0.45
    return room(x, 0.22, 0.3)    # hard surfaces ring in the street


def step_wood(k):
    d = 0.38
    n = int(d * SR)
    knock = noise(n) * env(n, 0.0005, 0.008, 6)
    x = sum(res(knock, f * rng.uniform(0.95, 1.05), q) * g for f, q, g in ((170, 8, 1.2), (390, 10, 0.8), (880, 14, 0.4), (2100, 12, 0.25)))
    x += heel(n, 90, 0.5, 0.05)
    if rng.random() < 0.35:   # a board creaks now and then
        cn = int(0.18 * SR)
        st = int(0.05 * SR)
        f0 = rng.uniform(500, 800)
        ph = np.cumsum(f0 * (1 + 0.15 * np.sin(2 * np.pi * 7 * tn(cn)) + 0.3 * tn(cn))) / SR
        cr = np.sign(np.sin(2 * np.pi * ph)) * np.hanning(cn) * 0.05
        x[st:st + cn] += bp(cr, 400, 3000)
    toe = int(rng.uniform(0.08, 0.11) * SR)
    k2 = noise(n - toe) * env(n - toe, 0.0005, 0.006, 6)
    x[toe:] += res(k2, 420, 10) * 0.5 + res(k2, 1100, 12) * 0.25
    return room(x, 0.18, 0.35)


def step_snow(k):
    d = 0.42
    n = int(d * SR)
    x = heel(n, 85, 0.35, 0.05)
    # compacting snow: a dense, squeaky crunch that rises then settles
    span = (0, int(0.24 * SR))
    x += grains(n, 260, 900, 5500, (0.0015, 0.005), (0.15, 0.8), span, 0.9)
    x += bp(noise(n), 1500, 6000) * env(n, 0.03, 0.12, 4) * 0.25
    sq = int(0.12 * SR)
    st = int(rng.uniform(0.05, 0.1) * SR)
    f = rng.uniform(900, 1400)
    squeak = np.sin(2 * np.pi * np.cumsum(f + 300 * tn(sq)) / SR) * np.hanning(sq) * 0.04
    x[st:st + sq] += squeak
    return room(x, 0.04)


def step_sand(k):
    d = 0.36
    n = int(d * SR)
    x = heel(n, 70, 0.35, 0.06)
    # a soft sliding hush with a few loose grains
    sw = lp(bp(noise(n), 250, 3500), 2500) * env(n, 0.03, 0.14, 3.5)
    x += sw * 0.7
    x += grains(n, 40, 2500, 7000, (0.001, 0.003), (0.05, 0.25), (0, int(0.2 * SR)), 1.2)
    return room(x, 0.03)


def step_water(k):
    d = 0.5
    n = int(d * SR)
    x = heel(n, 75, 0.4, 0.05)
    sp = bp(noise(n), 500, 5000) * env(n, 0.004, 0.12, 4)
    x += sp * 0.8
    # bubbles: little rising sine chirps
    for _ in range(rng.integers(5, 10)):
        L = int(rng.uniform(0.02, 0.06) * SR)
        p = int(rng.uniform(0.01, 0.25) * SR)
        f0 = rng.uniform(500, 1400)
        tt = tn(L)
        b = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2.5 * tt / tt[-1])) / SR) * np.exp(-tt * 60) * rng.uniform(0.1, 0.35)
        x[p:p + L] += b
    x += grains(n, 50, 3000, 9000, (0.001, 0.004), (0.05, 0.3), (int(0.02 * SR), int(0.3 * SR)), 1.3)   # drips falling back
    return room(x, 0.08)


def swim(k):
    d = 0.9
    n = int(d * SR)
    tt = t_(d)
    # the arms sweep: a broad whoosh of water, then the trickle off the gauntlets
    sw = bp(pink(n), 250, 2500) * np.sin(np.pi * np.clip(tt / 0.45, 0, 1)) ** 2
    x = sw * 0.8
    for _ in range(14):
        L = int(rng.uniform(0.02, 0.05) * SR)
        p = int(rng.uniform(0.15, 0.7) * SR)
        f0 = rng.uniform(450, 1300)
        t2 = tn(L)
        x[p:p + L] += np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2.0 * t2 / t2[-1])) / SR) * np.exp(-t2 * 55) * rng.uniform(0.08, 0.25)
    x += grains(n, 90, 2500, 8000, (0.001, 0.004), (0.04, 0.25), (int(0.35 * SR), n - 100), 0.8)
    return room(x, 0.06)


# ---------------------------------------------------------------- ambience beds (stereo loops)
def stereo(fn, d):
    return np.stack([fn(d, 0), fn(d, 1)])


def wind_bed(d, ch):
    n = int(d * SR)
    tt = t_(d)
    base = pink(n)
    # gusts: slow random swells, and the howl's centre drifting with them
    g = lp(noise(n), 0.35, 1)
    g = (g - g.min()) / (np.ptp(g) + 1e-9)
    gust = 0.35 + 0.65 * g ** 1.6
    lo = bp(base, 120, 700) * 0.9
    mid = bp(base, 500, 1800) * (0.2 + 0.8 * gust)
    # a hollow whistle that rises with the gusts
    f = 420 + 380 * g + (60 if ch else 0)
    whist = res(noise(n), 900, 25) * 0.0
    ph = np.cumsum(f) / SR
    whist = np.sin(2 * np.pi * ph) * bp(noise(n), 300, 1500) * 0.0 + bp(noise(n) * np.sin(2 * np.pi * ph), 600, 1400) * 0.25 * gust ** 2
    x = (lo + mid) * gust + whist
    return x


def rain_bed(d, ch):
    n = int(d * SR)
    hiss = bp(pink(n), 700, 11000) * 0.55
    body = bp(pink(n), 150, 900) * 0.35
    drops = grains(n, int(d * 900), 1500, 9000, (0.001, 0.004), (0.05, 0.7), None, 1.0)
    near = grains(n, int(d * 25), 400, 2500, (0.006, 0.02), (0.4, 1.0), None, 1.0)   # heavy drops on leaves
    return hiss + body + drops * 0.6 + near * 0.35


def snow_bed(d, ch):
    """blizzard: wind with a fine icy hiss"""
    w = wind_bed(d, ch) * 1.2
    n = len(w)
    hiss = hp(pink(n), 3000) * 0.25
    return w + hiss


def water_bed(d, ch):
    """a stream / lake shore: babble and lapping"""
    n = int(d * SR)
    tt = t_(d)
    base = bp(brown(n) + pink(n) * 0.3, 180, 1600) * 1.4
    lap = 0.6 + 0.4 * np.sin(2 * np.pi * 0.23 * tt + ch) * np.sin(2 * np.pi * 0.11 * tt)
    x = base * lap
    for _ in range(int(d * 22)):
        L = int(rng.uniform(0.015, 0.05) * SR)
        p = int(rng.uniform(0, n - L - 1))
        f0 = rng.uniform(300, 1200)
        t2 = tn(L)
        x[p:p + L] += np.sin(2 * np.pi * np.cumsum(f0 * (1 + 1.8 * t2 / t2[-1])) / SR) * np.exp(-t2 * 50) * rng.uniform(0.05, 0.2)
    x += grains(n, int(d * 120), 2500, 8000, (0.001, 0.003), (0.03, 0.18))
    return x


def fire_bed(d, ch):
    n = int(d * SR)
    tt = t_(d)
    roar = lp(brown(n), 300) * (0.75 + 0.25 * np.sin(2 * np.pi * 0.37 * tt + ch))
    hiss = bp(pink(n), 2500, 9000) * 0.12
    pops = grains(n, int(d * 45), 800, 5000, (0.001, 0.004), (0.3, 1.0))
    snaps = np.zeros(n)
    for _ in range(int(d * 2.2)):    # the big log snaps
        L = int(0.03 * SR)
        p = int(rng.uniform(0, n - L - 1))
        c = noise(L) * np.exp(-np.arange(L) / (0.004 * SR))
        snaps[p:p + L] += res(c, rng.uniform(900, 2500), 4) * rng.uniform(0.6, 1.2)
    return roar * 0.9 + hiss + pops * 0.5 + snaps * 0.6


def crickets_bed(d, ch):
    """night: crickets near and far, a soft breeze under them"""
    n = int(d * SR)
    tt = t_(d)
    x = bp(pink(n), 150, 800) * 0.08
    for c in range(5):
        f = rng.uniform(3900, 5200)
        rate = rng.uniform(2.5, 4.5)             # chirps per second
        pulse = rng.uniform(28, 42)              # wing pulses inside a chirp
        ph0 = rng.uniform(0, 1)
        gate = (np.sin(2 * np.pi * (rate * tt + ph0)) > 0.55).astype(float)
        gate = lp(gate, 60, 1)
        am = 0.5 + 0.5 * np.sin(2 * np.pi * pulse * tt)
        far = rng.uniform(0.15, 1.0) * (0.6 if (c % 2) == ch else 1.0)
        x += np.sin(2 * np.pi * f * tt) * gate * am * 0.12 * far
    return x


def birds_bed(d, ch):
    """day woods: sparse birdsong over leaves in the breeze"""
    n = int(d * SR)
    tt = t_(d)
    x = bp(pink(n), 300, 4000) * 0.12 * (0.6 + 0.4 * np.sin(2 * np.pi * 0.09 * tt + ch))
    for _ in range(int(d * 0.9)):
        p = int(rng.uniform(0, d - 1.2) * SR)
        notes = rng.integers(2, 6)
        f0 = rng.uniform(2200, 4200)
        q = p
        amp = rng.uniform(0.05, 0.16) * (0.5 if rng.random() < 0.5 == bool(ch) else 1.0)
        for _k in range(notes):
            L = int(rng.uniform(0.05, 0.14) * SR)
            t2 = tn(L)
            sweep = f0 * (1 + rng.uniform(-0.35, 0.45) * t2 / t2[-1])
            vib = 1 + 0.03 * np.sin(2 * np.pi * rng.uniform(25, 45) * t2)
            s = np.sin(2 * np.pi * np.cumsum(sweep * vib) / SR) * np.sin(np.pi * t2 / t2[-1]) ** 2 * amp
            if q + L < n:
                x[q:q + L] += s
            q += L + int(rng.uniform(0.02, 0.08) * SR)
    return x


def frogs_bed(d, ch):
    """swamp at night: frogs croaking, insects, wet air"""
    n = int(d * SR)
    tt = t_(d)
    x = bp(pink(n), 200, 2500) * 0.08
    for _ in range(int(d * 2.0)):
        p = int(rng.uniform(0, d - 0.6) * SR)
        L = int(rng.uniform(0.12, 0.3) * SR)
        t2 = tn(L)
        f = rng.uniform(140, 320)
        pulses = (np.sin(2 * np.pi * rng.uniform(18, 30) * t2) > 0).astype(float)
        carrier = signal.sawtooth(2 * np.pi * f * t2) * pulses
        cr = bp(carrier, 200, 1500) * np.sin(np.pi * t2 / t2[-1]) * rng.uniform(0.1, 0.3) * (0.6 if (p % 2) == ch else 1.0)
        x[p:p + L] += cr
    return x + crickets_bed(d, ch) * 0.4


def cave_bed(d, ch):
    """mines / dungeons: a low room tone and far-off drips"""
    n = int(d * SR)
    x = lp(brown(n), 160) * 0.5 + bp(pink(n), 200, 600) * 0.05
    for _ in range(int(d * 0.7)):
        L = int(0.12 * SR)
        p = int(rng.uniform(0, n - L - 1))
        t2 = tn(L)
        f0 = rng.uniform(900, 1700)
        drip = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 0.8 * t2 / t2[-1])) / SR) * np.exp(-t2 * 40) * rng.uniform(0.08, 0.25)
        x[p:p + L] += drip
        e = int(0.09 * SR)   # its echo off the walls
        if p + e + L < n:
            x[p + e:p + e + L] += drip * 0.35
    return x


# ---------------------------------------------------------------- build
def main():
    takes = {"step_grass": step_grass, "step_dirt": step_dirt, "step_stone": step_stone, "step_wood": step_wood,
             "step_snow": step_snow, "step_sand": step_sand, "step_water": step_water, "swim": swim}
    for name, fn in takes.items():
        for k in range(1, 7):
            x = fn(k)
            save("%s_%d" % (name, k), norm(fade(x, 0.001, 0.03), 0.85))
        print(name)
    beds = {"amb_wind": (wind_bed, 12.0), "amb_rain": (rain_bed, 10.0), "amb_snow": (snow_bed, 12.0), "amb_water": (water_bed, 10.0),
            "amb_crickets": (crickets_bed, 12.0), "amb_birds": (birds_bed, 16.0),
            "amb_frogs": (frogs_bed, 12.0), "amb_cave": (cave_bed, 14.0)}
    for name, (fn, d) in beds.items():
        x = stereo(fn, d + 1.5)
        x = loopify(x, 1.5)
        x = soft(norm(x, 0.8), 1.2)
        save(name, norm(x, 0.7), stereo=name != "fire_loop")
        if name == "fire_loop":
            pass
        print(name)
    # the fire loop stays mono (positional, AudioStreamPlayer2D)
    x = loopify(fire_bed(9.5, 0), 1.5)
    save("fire_loop", norm(soft(norm(x, 0.8), 1.2), 0.75))


if __name__ == "__main__":
    main()
