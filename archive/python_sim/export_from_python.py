"""Export content tables and sample worlds from the Python simulator to JSON for the Godot prototype.

Run from the repository root:  PYTHONHASHSEED=0 python3 godot/tools/export_from_python.py
Writes godot/data/content.json and godot/data/worlds/<seats>_<seed>.json.
"""
import json, os, random, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, ROOT)
import sim, sim3, world8
from v10 import data as D
from v10 import growth as GR
from v10.game import Q

OUT = os.path.join(ROOT, 'godot', 'data')


def clean(x):
    if isinstance(x, dict): return {str(k): clean(v) for k, v in x.items()}
    if isinstance(x, (list, tuple)): return [clean(v) for v in x]
    if isinstance(x, set): return sorted(clean(v) for v in x)
    if isinstance(x, float) and x == int(x): return x
    return x


def content():
    out = {}
    for n in dir(D):
        if not n.isupper(): continue
        v = getattr(D, n)
        if callable(v): continue
        try:
            out[n] = clean(v); json.dumps(out[n])
        except TypeError:
            out.pop(n, None)
    from v10 import battle as B
    out['STATS'] = clean(B.STATS); out['TERRAIN'] = clean(B.TERRAIN)
    q = dict(GR.GQ); q.update(Q)   # v10 Q overrides the growth defaults, as in the Python game
    out['RULES'] = clean(q)
    return out


def world(seed, n):
    base = dict(sim.PARAMS_BASE); base.update(sim3.GEN_DEFAULTS); sim.P.clear(); sim.P.update(base)
    w = world8.gen_world8(random.Random(seed * 7919 + 13 + n), n, dict(world8.W8_DEFAULTS))
    regions = []
    for name in sorted(w['R']):
        r = w['R'][name]
        regions.append(dict(name=name, cell=list(r['cell']), kind=r['kind'], feat=r['feat'], prov=r['prov'], npc=r.get('npc'),
                            seat=bool(r.get('seat')), far=bool(r['far']), island=bool(r['island']), ruins=bool(r['ruins']),
                            slots=r['slots'], adj=sorted(r['adj']), seas=sorted(r['seas'])))
    seas = [dict(name=k, adj=sorted(v['adj']), regions=sorted(v['regions']), far=bool(v['far']), cells=[list(c) for c in v['cells']])
            for k, v in sorted(w['seas'].items())]
    return dict(seed=seed, seats=n, W=w['W'], H=w['H'], seat_names=w['seats'], regions=regions, seas=seas,
                minors=clean(w['minors']), gps=clean(w['gps']))


if __name__ == '__main__':
    os.makedirs(os.path.join(OUT, 'worlds'), exist_ok=True)
    with open(os.path.join(OUT, 'content.json'), 'w') as f: json.dump(content(), f, indent=1, sort_keys=True)
    for n, seeds in ((4, range(5000, 5005)), (6, range(6000, 6005)), (8, range(7000, 7005))):
        for s in seeds:
            with open(os.path.join(OUT, 'worlds', f'{n}_{s}.json'), 'w') as f: json.dump(world(s, n), f, sort_keys=True)
    print('exported')
