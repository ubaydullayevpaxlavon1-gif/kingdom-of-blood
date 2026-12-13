import json, os
from PIL import Image
import houses as H
OUT = '/home/claude/kob/godot/assets/env/houses/'
DB = json.load(open(OUT + 'houses.json'))
for k in [k for k in DB if '_oga' in k]: del DB[k]
NORM = dict(sat=0.82, mul=(0.95, 0.93, 0.93), gamma=1.0)
BLOOD = dict(sat=0.7, mul=(1.0, 0.8, 0.8), gamma=1.04)
SWAMP = dict(sat=0.7, mul=(0.9, 0.95, 0.86), gamma=1.04)
COLD = dict(sat=0.65, mul=(0.95, 0.98, 1.05), gamma=1.0)
variants = {
  'hip_yw': lambda: H.hip_house('y', 'w', 0, seed=0), 'hip_bs': lambda: H.hip_house('b', 's', 1, seed=1),
  'hip_by': lambda: H.hip_house('b', 'y', 2, seed=2), 'hip_ys': lambda: H.hip_house('y', 's', 2, seed=3),
  'gab_yw': lambda: H.gable_house('y', 'w', 1), 'gab_bs': lambda: H.gable_house('b', 's', 0), 'gab_yy': lambda: H.gable_house('y', 'y', 2),
  'gab_bw': lambda: H.gable_house('b', 'w', 0),
  'manor21': lambda: H.stone_manor(), 'manor20': lambda: H.stone_manor(door_kind=20, keep=90),
  'hut': lambda: H.swamp_hut(), 'hutb': lambda: H.swamp_hut(bamboo=True)}
built = {}
def make(name, var, grade):
    if name in built: return built[name]
    im, m = variants[var]()
    im = H.grade(im, **grade)
    im.save(OUT + 'oga_%s.png' % name)
    W, Hh = im.size; fx = 4; base = m['base']; h = max(40, round(base * 0.68)); fy = base - h
    e = {'w': W - 2 * fx, 'h': h, 'd': m['door'] - fx, 'fx': fx, 'fy': fy, 'file': 'oga_' + name,
         'lights': [[x - fx, y - fy, '#ffc861', 0.9] for x, y in m['wins']] + [[m['door'] - fx, base - 14 - fy, '#ffb04a', 0.7]]}
    if m.get('smoke'): e['smoke'] = list(m['smoke'])
    built[name] = e
    return e
PLAN = {
 'town':    {'cottage': [('hip_yw', 'hip_yw', NORM), ('hip_by', 'hip_by', NORM), ('gab_yw', 'gab_yw', NORM), ('gab_yy', 'gab_yy', NORM), ('gab_bw', 'gab_bw', NORM)], 'manor': [('manor21', 'manor21', NORM), ('hip_bs', 'hip_bs', NORM)]},
 'forest':  {'cottage': [('hip_bs', 'hip_bs', NORM), ('gab_bs', 'gab_bs', NORM), ('hip_ys', 'hip_ys', NORM), ('gab_bw', 'gab_bw', NORM)], 'manor': [('manor20', 'manor20', NORM)]},
 'capital': {'cottage': [('manor21', 'manor21', NORM), ('hip_bs', 'hip_bs', NORM), ('gab_bs', 'gab_bs', NORM)], 'manor': [('manor21', 'manor21', NORM), ('manor20', 'manor20', NORM)]},
 'high':    {'cottage': [('hip_bs_c', 'hip_bs', COLD), ('gab_bs_c', 'gab_bs', COLD)], 'manor': [('manor20_c', 'manor20', COLD)]},
 'snow':    {'cottage': [('hip_bs_c', 'hip_bs', COLD), ('gab_bs_c', 'gab_bs', COLD)], 'manor': [('manor21_c', 'manor21', COLD)]},
 'swamp':   {'cottage': [('hut_s', 'hut', SWAMP), ('hutb_s', 'hutb', SWAMP)], 'manor': [('hut_s', 'hut', SWAMP)]},
 'hollow':  {'cottage': [('hut_s', 'hut', SWAMP), ('gab_bs_s', 'gab_bs', SWAMP)], 'manor': [('manor20_s', 'manor20', SWAMP)]},
 'blood':   {'cottage': [('hut_b', 'hut', BLOOD), ('hip_bs_b', 'hip_bs', BLOOD), ('gab_bs_b', 'gab_bs', BLOOD)], 'manor': [('manor20_b', 'manor20', BLOOD)]},
}
n = 0
for z, kinds in PLAN.items():
    for hk, lst in kinds.items():
        for i, (name, var, g) in enumerate(lst):
            e = make(name, var, g)
            for rep in range(2):      # listed twice: the new houses come up more often than the older ones
                DB['%s_%s_oga%d%s' % (z, hk, i, 'ab'[rep])] = e; n += 1
json.dump(DB, open(OUT + 'houses.json', 'w'))
print(n, 'entries,', len(built), 'sprites')
