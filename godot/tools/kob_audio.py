"""Kingdom of Blood sound design (ideas document): synthesized from scratch, no samples.

  music/bloodmoon.ogg   choir + low strings + slow timpani for Blood Moon nights (seamless loop)
  music/motif_lute.ogg  Crimson Hollow  - plucked lute, warm but uneasy
  music/motif_ney.ogg   Bloodroot Wilds - breathy reed flute, magical and secret
  music/motif_duduk.ogg Scarlet Dunes   - duduk over a drone, lonely and ancient
  music/motif_choir.ogg Frostfang Reach - swelling choir, epic and final
  sfx/bell_far_1..2     a bell tolling far away
  sfx/whisper_1..4      voices hidden in the wind
  sfx/heartbeat_1..2    the forest's slow heartbeat
"""
import numpy as np, os, subprocess
from scipy.signal import lfilter, butter, sosfilt

R = 32000
ROOT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rng = np.random.default_rng(7)


def note(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def t_(sec):
    return np.arange(int(sec * R)) / R


def env_adsr(n, a, d, s, r):
    e = np.ones(n) * s
    ai, di, ri = int(a * R), int(d * R), int(r * R)
    ai = min(ai, n); e[:ai] = np.linspace(0, 1, ai)
    if di > 0 and ai + di < n:
        e[ai:ai + di] = np.linspace(1, s, di)
    if ri > 0:
        e[-ri:] *= np.linspace(1, 0, ri)
    return e


def bp(x, lo, hi, order=2):
    sos = butter(order, [lo / (R / 2), hi / (R / 2)], btype='band', output='sos')
    return sosfilt(sos, x)


def lp(x, f, order=2):
    return sosfilt(butter(order, f / (R / 2), output='sos'), x)


def hp(x, f, order=2):
    return sosfilt(butter(order, f / (R / 2), btype='high', output='sos'), x)


def reverb(x, wet=0.35, size=1.0, damp=3000):
    """Schroeder/Freeverb-ish: parallel damped combs into series allpasses (stereo by detuned delays)."""
    out = []
    for ch, spread in enumerate((0, 23)):
        acc = np.zeros_like(x)
        for d, g in [(1557, 0.84), (1617, 0.83), (1491, 0.82), (1422, 0.81), (1277, 0.8), (1356, 0.82)]:
            dl = int((d + spread) * size * R / 44100)
            b = np.zeros(dl + 1); b[dl] = 1.0
            a = np.zeros(dl + 1); a[0] = 1.0; a[dl] = -g
            y = lfilter(b, a, x)
            acc += lp(y, damp, 1)
        acc /= 6
        for d in (225, 556, 441, 341):
            dl = int((d + spread) * R / 44100); g = 0.5
            b = np.zeros(dl + 1); b[0] = -g; b[dl] = 1
            a = np.zeros(dl + 1); a[0] = 1; a[dl] = -g
            acc = lfilter(b, a, acc)
        out.append(x * (1 - wet) + acc * wet * 2.2)
    return np.stack(out, 1)


def loopify(st, xf=2.0):
    """Make a stereo buffer loop seamlessly: crossfade its tail into its head."""
    n = int(xf * R)
    head, tail = st[:n].copy(), st[-n:].copy()
    k = np.linspace(0, 1, n)[:, None]
    st = st[:-n].copy()
    st[:n] = tail * (1 - k) + head * k
    return st


def save_ogg(st, path, q=4):
    st = st / max(1e-6, np.max(np.abs(st))) * 0.89
    wav = path.replace('.ogg', '.tmp.wav')
    import wave
    with wave.open(wav, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((st * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', str(q), path], check=True)
    os.remove(wav)


def save_wav(x, path, peak=0.85):
    import wave
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    x = x / max(1e-6, np.max(np.abs(x))) * peak
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype('<i2').tobytes())


# ---------------------------------------------------------------- voices
def saw(f, t, vib=0.0, vr=5.0, ph=0.0):
    fm = f * (1 + vib * np.sin(2 * np.pi * vr * t + ph))
    p = np.cumsum(fm) / R
    # band-limited-ish: sum of harmonics up to ~6 kHz
    y = np.zeros_like(t)
    for k in range(1, int(6000 / f)):
        y += np.sin(2 * np.pi * k * p) / k
    return y


VOWEL_A = [(730, 90, 1.0), (1090, 110, 0.5), (2440, 160, 0.25)]
VOWEL_O = [(570, 80, 1.0), (840, 100, 0.45), (2410, 160, 0.15)]


def choir_voice(f, t, vowel=VOWEL_A, seed=0):
    r = np.random.default_rng(seed)
    y = np.zeros_like(t)
    for d in (-0.006, 0.0, 0.007):   # three singers per part
        y += saw(f * (1 + d), t, vib=0.006, vr=5.0 + r.uniform(-0.6, 0.6), ph=r.uniform(0, 6))
    out = np.zeros_like(t)
    for fc, bw, g in vowel:
        out += bp(y, fc - bw, fc + bw) * g
    return out + 0.02 * hp(r.standard_normal(len(t)), 3000) * np.abs(out).mean()


def strings(f, t, seed=0):
    r = np.random.default_rng(seed)
    y = np.zeros_like(t)
    for d in (-0.004, 0.003, 0.0):
        y += saw(f * (1 + d), t, vib=0.004, vr=4.6 + r.uniform(-0.3, 0.3), ph=r.uniform(0, 6))
    return lp(y, 1400, 2)


def timpani(t):
    f = 62 * (1 + 0.6 * np.exp(-t * 20))
    p = np.cumsum(f) / R
    return (np.sin(2 * np.pi * p) + 0.4 * np.sin(2 * np.pi * p * 1.5)) * np.exp(-t * 2.6) + lp(rng.standard_normal(len(t)), 400) * np.exp(-t * 18) * 0.6


def pluck(f, dur, bright=0.5, seed=0):
    """Karplus-Strong lute string."""
    n = int(dur * R)
    N = int(R / f)
    r = np.random.default_rng(seed)
    buf = lp(r.uniform(-1, 1, N * 2), 2000 + bright * 5000, 1)[:N]
    out = np.zeros(n)
    for i in range(n):
        v = buf[i % N]
        out[i] = v
        buf[i % N] = 0.5 * (v + buf[(i + 1) % N]) * 0.996
    body = bp(out, 180, 3200) * 0.6 + out * 0.4
    return body * env_adsr(n, 0.002, 0.0, 1.0, 0.05)


def ney(f, dur, seed=0):
    t = t_(dur)
    r = np.random.default_rng(seed)
    vib = 0.012 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t * 1.5 - 0.3, 0, 1)
    p = np.cumsum(f * (1 + vib)) / R
    tone = np.sin(2 * np.pi * p) + 0.25 * np.sin(4 * np.pi * p) + 0.08 * np.sin(6 * np.pi * p)
    breath = bp(r.standard_normal(len(t)), f * 0.8, f * 3.0) * 0.9
    e = env_adsr(len(t), 0.18, 0.2, 0.85, 0.35)
    return (tone * 0.7 + breath * 0.45 * (1.2 - e * 0.5)) * e


def duduk(f, dur, seed=0, bend=0.0):
    t = t_(dur)
    vib = 0.009 * np.sin(2 * np.pi * 5.4 * t) * np.clip(t * 1.2 - 0.25, 0, 1)
    gl = bend * np.exp(-t * 7)       # scoop up into the note
    y = saw(f, t, vib=0.0) if False else None
    fm = f * (1 + vib - gl)
    p = np.cumsum(fm) / R
    y = np.zeros_like(t)
    for k in range(1, 18):
        y += np.sin(2 * np.pi * k * p) / k ** 1.25 * (1.0 if k % 2 else 0.55)
    y = lp(y, 2600, 2)
    y = y + bp(y, 1100, 1500) * 0.9     # the nasal reed formant
    return y * env_adsr(len(t), 0.12, 0.25, 0.8, 0.3)


# ---------------------------------------------------------------- pieces
def bloodmoon():
    dur = 48.0
    t = t_(dur)
    mix = np.zeros_like(t)
    # D minor: Dm - Bb - Gm - A, each 12 s
    prog = [[38, 50, 53, 57], [34, 46, 50, 53], [31, 43, 46, 50], [33, 45, 49, 52]]
    seg = int(12 * R)
    for ci, ch in enumerate(prog):
        st = int(ci * seg)
        tt = t_(12.0 + 2.0)
        e = env_adsr(len(tt), 2.5, 0.0, 1.0, 3.0)
        part = strings(note(ch[0]), tt, ci) * 0.9 + strings(note(ch[0] + 12), tt, ci + 9) * 0.35
        for k, m in enumerate(ch[1:]):
            part += choir_voice(note(m + 12), tt, VOWEL_A if ci % 2 == 0 else VOWEL_O, seed=ci * 7 + k) * 0.55
        part *= e
        end = min(len(mix), st + len(part))
        mix[st:end] += part[:end - st]
        if end - st < len(part):     # wrap the release into the start: seamless
            mix[:len(part) - (end - st)] += part[end - st:]
    for at in (0.0, 6.0, 12.0, 24.0, 30.0, 36.0):
        tt = t_(3.0)
        st = int(at * R)
        mix[st:st + len(tt)] += timpani(tt) * (0.9 if at % 12 == 0 else 0.5)
    st = reverb(mix, wet=0.42, size=1.3, damp=2600)
    return st


def motif_lute():
    # D dorian, a little uneasy on the 6th and the falling end
    mel = [(62, .5), (65, .5), (69, 1), (67, .5), (65, .5), (64, 1), (62, .5), (60, .5), (62, 1.5), (None, .5),
           (69, .5), (71, .5), (72, 1), (71, .5), (69, .5), (67, 1), (65, .5), (64, .5), (62, 2)]
    bpm = 84; beat = 60 / bpm
    total = sum(d for _, d in mel) * beat + 3
    out = np.zeros(int(total * R))
    pos = 0.0
    for i, (m, d) in enumerate(mel):
        if m is not None:
            x = pluck(note(m), d * beat + 1.2, bright=0.4, seed=i)
            s = int(pos * R); out[s:s + len(x)] += x[:len(out) - s]
        if i % 2 == 0:   # bass on the beat
            x = pluck(note(38 if i < 10 else 43), 1.6, bright=0.2, seed=100 + i) * 0.55
            s = int(pos * R); out[s:s + len(x)] += x[:len(out) - s]
        pos += d * beat
    return reverb(out, wet=0.3, size=0.9, damp=3500)


def motif_ney():
    # E phrygian-ish, slow, ornamented
    mel = [(64, 1.2), (65, .4), (67, 1.6), (65, .5), (64, .5), (62, 2.0), (None, .6),
           (67, .8), (69, 1.2), (70, .5), (69, .5), (67, 1.0), (65, .6), (64, 3.0)]
    total = sum(d for _, d in mel) + 3
    out = np.zeros(int(total * R))
    pos = 0.0
    for i, (m, d) in enumerate(mel):
        if m is not None:
            x = ney(note(m), d + 0.25, seed=i)
            s = int(pos * R); out[s:s + len(x)] += x[:len(out) - s]
        pos += d
    drone = np.sin(2 * np.pi * note(40) * t_(total)) * 0.12 * env_adsr(int(total * R), 2, 0, 1, 2)
    return reverb(out + drone, wet=0.45, size=1.4, damp=4000)


def motif_duduk():
    # Hijaz on D: D Eb F# G A Bb C, over a held drone
    mel = [(62, 2.0, 0.03), (63, 0.7, 0.0), (66, 1.4, 0.02), (67, 0.6, 0.0), (66, 0.6, 0.0), (63, 1.0, 0.0), (62, 2.4, 0.03), (None, .5, 0),
           (69, 1.6, 0.03), (70, 0.6, 0.0), (69, 0.8, 0.0), (67, 0.8, 0.0), (66, 1.2, 0.0), (63, 0.8, 0.0), (62, 3.2, 0.02)]
    total = sum(d for _, d, _ in mel) + 3
    out = np.zeros(int(total * R))
    pos = 0.0
    for i, (m, d, b) in enumerate(mel):
        if m is not None:
            x = duduk(note(m), d + 0.2, seed=i, bend=b)
            s = int(pos * R); out[s:s + len(x)] += x[:len(out) - s]
        pos += d
    dr = duduk(note(50), total, bend=0.0) * 0.35       # the dam: a second duduk holding the tonic
    return reverb(out + dr[:len(out)], wet=0.38, size=1.2, damp=3200)


def motif_choir():
    # D minor rising to a held major: Dm - Bb - F - A(maj)
    prog = [([50, 57, 62, 65], 4.0), ([46, 53, 58, 62], 4.0), ([41, 53, 57, 60], 4.0), ([45, 52, 57, 61], 6.0)]
    total = sum(d for _, d in prog) + 4
    out = np.zeros(int(total * R))
    pos = 0.0
    for ci, (ch, d) in enumerate(prog):
        tt = t_(d + 2.0)
        e = env_adsr(len(tt), 1.2, 0, 1.0, 2.0) * (0.7 + 0.3 * ci / 3)
        part = np.zeros_like(tt)
        for k, m in enumerate(ch):
            part += choir_voice(note(m), tt, VOWEL_O if k < 2 else VOWEL_A, seed=ci * 10 + k)
        part += strings(note(ch[0] - 12), tt, ci) * 0.6
        s = int(pos * R); out[s:s + len(part)] += (part * e)[:len(out) - s]
        pos += d
    tt = t_(3.0)
    out[int(12 * R):int(12 * R) + len(tt)] += timpani(tt) * 1.2
    return reverb(out, wet=0.45, size=1.4, damp=3000)


def bell_far(seed):
    t = t_(7.0)
    r = np.random.default_rng(seed)
    f0 = [196.0, 174.6][seed % 2]
    y = np.zeros_like(t)
    for ratio, g, dec in [(0.5, 0.6, 0.5), (1.0, 1.0, 0.9), (1.19, 0.5, 1.2), (1.5, 0.35, 1.5), (2.0, 0.5, 1.6), (2.67, 0.25, 2.4), (3.0, 0.2, 3.0)]:
        y += np.sin(2 * np.pi * f0 * ratio * t + r.uniform(0, 6)) * g * np.exp(-t * dec)
    y *= 1 - np.exp(-t * 300)
    y = lp(y, 1500, 2)                         # far away: the highs are lost
    return reverb(y, wet=0.55, size=1.6, damp=1800)


def whisper(seed):
    r = np.random.default_rng(seed)
    dur = r.uniform(1.4, 2.4)
    t = t_(dur)
    n = r.standard_normal(len(t))
    out = np.zeros_like(t)
    # syllables: noise through moving formants, each with its own little swell
    syl = r.integers(3, 6)
    for k in range(syl):
        a, b = k / syl * dur, (k + 0.9) / syl * dur
        m = (t >= a) & (t < b)
        f1, f2 = r.choice([(700, 1200), (400, 2000), (300, 900), (600, 1700), (350, 2300)])
        seg = bp(n, f1 * 0.8, f1 * 1.2) + 0.7 * bp(n, f2 * 0.85, f2 * 1.15) + 0.3 * bp(n, 4000, 7000)
        ee = np.zeros_like(t); x = (t[m] - a) / (b - a)
        ee[m] = np.sin(np.pi * x) ** 1.5
        out += seg * ee
    out *= env_adsr(len(t), 0.2, 0, 1.0, 0.4)
    st = reverb(out, wet=0.5, size=1.1, damp=5000)
    pan = r.uniform(-0.7, 0.7)
    st[:, 0] *= 1 - max(0, pan); st[:, 1] *= 1 + min(0, pan)
    return st


def heartbeat(seed):
    t = t_(3.2)
    out = np.zeros_like(t)
    for at in (0.0, 0.32, 1.5, 1.82):
        tt = t_(0.45)
        f = 48 * (1 + 0.8 * np.exp(-tt * 30))
        p = np.cumsum(f) / R
        th = np.sin(2 * np.pi * p) * np.exp(-tt * 9) * (1.0 if at in (0.0, 1.5) else 0.7)
        s = int(at * R); out[s:s + len(tt)] += th[:len(out) - s]
    out = lp(out, 180, 2) * (1 + 0.1 * seed)
    return reverb(out, wet=0.35, size=1.5, damp=900)


if __name__ == '__main__':
    mus = os.path.join(ROOT, 'music'); sfx = os.path.join(ROOT, 'sfx')
    save_ogg(loopify(bloodmoon(), 2.5), os.path.join(mus, 'bloodmoon.ogg')); print('bloodmoon')
    for name, fn in [('lute', motif_lute), ('ney', motif_ney), ('duduk', motif_duduk), ('choir', motif_choir)]:
        save_ogg(fn(), os.path.join(mus, 'motif_%s.ogg' % name)); print('motif', name)
    for i in (1, 2):
        save_wav(bell_far(i), os.path.join(sfx, 'bell_far_%d.wav' % i), 0.7)
        save_wav(heartbeat(i), os.path.join(sfx, 'heartbeat_%d.wav' % i), 0.8)
    for i in range(1, 5):
        save_wav(whisper(i), os.path.join(sfx, 'whisper_%d.wav' % i), 0.55)
    print('sfx done')
