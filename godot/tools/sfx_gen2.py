"""Kingdom of Blood - extra sounds: terrain footsteps, bow, chests, merchant, night wraiths.
Reuses the synthesis helpers from sfx_gen.py.  usage: python3 sfx_gen2.py <audio_out_dir>"""
import os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sfx_gen.py")).read()
exec(src[: src.index("def swing():")])
rng = np.random.default_rng(23)

def _steps(base, n=1):
    return base
def step_grass():
    return mix(bp(noise(0.09), 2500, 9000) * env_exp(0.09, 45) * 0.5, lp(noise(0.06), 600) * env_exp(0.06, 80) * 0.6)
def step_dirt():
    return mix(lp(noise(0.08), 900) * env_exp(0.08, 60), bp(noise(0.08), 1500, 4000) * env_exp(0.08, 90) * 0.25)
def step_stone():
    tick = bp(noise(0.06), 2500, 7000) * env_exp(0.06, 160) * 0.7
    body = thump(0.07, 180, 90, 70) * 0.6
    grit = bp(noise(0.1), 4000, 10000) * env_ad(0.1, 0.01, 40) * 0.15
    return mix(tick, body, grit)
def step_wood():
    t = t_(0.14)
    knock = np.sin(2 * np.pi * 210 * t) * env_exp(0.14, 38) + np.sin(2 * np.pi * 330 * t) * env_exp(0.14, 55) * 0.5
    return mix(knock * 0.7, bp(noise(0.14), 800, 3000) * env_exp(0.14, 70) * 0.3)
def step_snow():
    crunch = np.zeros(int(SR * 0.16))
    for i in range(14):
        s = int(rng.uniform(0, 0.11) * SR)
        g = bp(noise(0.02), 1500, 6000) * env_exp(0.02, 200) * rng.uniform(0.3, 1)
        crunch[s:s + len(g)] += g[: len(crunch) - s]
    return mix(crunch * env_ad(0.16, 0.03, 12), lp(noise(0.16), 400) * env_exp(0.16, 30) * 0.4)
def step_sand():
    return bp(noise(0.14), 1200, 5000) * env_ad(0.14, 0.03, 22) * 0.8
def step_water():
    t = t_(0.22)
    blip = np.sin(2 * np.pi * (500 + 900 * t / 0.22) * t) * env_exp(0.22, 25) * 0.3
    return mix(bp(noise(0.22), 600, 3500) * env_ad(0.22, 0.02, 14), blip)
def bow():
    t = t_(0.35)
    twang = np.sin(2 * np.pi * 115 * t) * env_exp(0.35, 14) * 0.5 + np.sin(2 * np.pi * 230 * t) * env_exp(0.35, 20) * 0.25
    return mix(twang, whoosh(0.25, 1500, 6000, 0.3) * 0.7, thump(0.08, 140, 60, 50) * 0.4)
def arrow_hit():
    return mix(thump(0.1, 220, 80, 50) * 0.8, bp(noise(0.08), 2000, 6000) * env_exp(0.08, 90) * 0.4)
def chest():
    creak = np.zeros(int(SR * 0.6)); t = t_(0.45)
    f = 170 + 60 * np.sin(2 * np.pi * 3 * t)
    cr = np.sin(2 * np.pi * np.cumsum(f) / SR) * (rng.random(len(t)) > 0.4) * env_ad(0.45, 0.05, 4) * 0.25
    creak[: len(cr)] += bp(cr, 150, 2500)
    lid = at(thump(0.2, 120, 60, 25), 0.42, 0.62)
    shine = at(metal(0.6, 2100, decays=(6, 8, 10, 14, 18), amps=(1, .5, .3, .2, .1)) * 0.35, 0.45, 1.05)
    return reverb(mix(creak, lid, shine), 0.6, 0.2)
def buy():
    return mix(metal(0.3, 2400, decays=(10, 14, 18, 22, 28)) * 0.6, at(metal(0.4, 3000, decays=(9, 12, 16, 20, 26)) * 0.6, 0.08, 0.5),
               at(metal(0.4, 2700, decays=(9, 12, 16, 20, 26)) * 0.5, 0.15, 0.6))
def equip():
    return mix(bp(noise(0.12), 3000, 9000) * env_exp(0.12, 40) * 0.4, metal(0.35, 1700, decays=(12, 16, 20, 26, 30)) * 0.5)
def wraith():
    d = 1.6; t = t_(d)
    v = sum(np.sin(2 * np.pi * f * t + np.sin(2 * np.pi * 5 * t) * 2) for f in (196, 233, 277)) / 3
    return reverb(bp(v + noise(d) * 0.3, 200, 2500) * env_ad(d, 0.4, 2.5), 2.0, 0.5)

for name in ["step_grass", "step_dirt", "step_stone", "step_wood", "step_snow", "step_sand", "step_water",
             "bow", "arrow_hit", "chest", "buy", "equip", "wraith"]:
    save(name, globals()[name](), 0.8)
