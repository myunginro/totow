"""Content audit: how often each card, enhancement family, rite, circle, landmark, policy and issue actually appears.
python -m v7.audit N SEATS [seed0]"""
import sys, collections, os
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import v10.game as G
from v10.data import CARDS, SIGNATURE, ENH, CIRCLES, LANDMARKS, POLICIES, ISSUES


def one(a):
    seed, n = a
    g = G.Game(seed, {'n_seats': n, 'subvert_share': 0.17})
    C = collections.Counter()
    orig = g.play
    def play(p, c, mode, arg=None):
        if c.startswith('C:'): C['card:' + c[2:]] += 1
        elif c.startswith('S:'): C['sig'] += 1
        elif c.startswith('R:'): C['mode:' + mode] += 1
        return orig(p, c, mode, arg)
    g.play = play
    g.run()
    for p in g.players:
        for pol in p.policies: C['policy:' + pol] += 1
        for r in g.owned(p.pid):
            for f, t in r['enh']: C[f'enh:{f}'] += 1
    for r in g.R.values():
        c = r.get('circle')
        if c:
            C['circle_exists:' + c['name']] += 1
            if c['revealed']: C['circle_revealed:' + c['name']] += 1
            if c['favour'] >= 2: C['circle_allied:' + c['name']] += 1
        if r.get('landmark'):
            C['landmark_owned:' + r['landmark']] += r['owner'] is not None and r['owner'] >= 0
    C.update({k: v for k, v in g.stats.items()})
    return C


if __name__ == '__main__':
    N, n = int(sys.argv[1]), int(sys.argv[2]); s0 = int(sys.argv[3]) if len(sys.argv) > 3 else 6000
    with Pool(2) as pool: res = pool.map(one, [(s0 + i, n) for i in range(N)])
    S = collections.Counter()
    for r in res: S.update(r)
    def show(title, keys):
        print(title + ': ' + ', '.join(f'{k} {S[pfx] / N:.2f}' for k, pfx in keys))
    show('cards per game', sorted(((k, 'card:' + k) for k in CARDS), key=lambda x: -S[x[1]]))
    show('enhancement families held at end', sorted(((k, 'enh:' + k) for k in ENH), key=lambda x: -S[x[1]]))
    show('circles allied/exists', [(f'{k} {S["circle_allied:" + k] / N:.2f}/{S["circle_exists:" + k] / N:.1f}', 'circle_allied:' + k) for k in sorted(CIRCLES)])
    show('rites', sorted(((k[5:], k) for k in S if k.startswith('rite_')), key=lambda x: -S[x[1]]))
    show('landmarks held at end', [(k, 'landmark_owned:' + k) for k in LANDMARKS])
    show('policies enacted', [(k, 'policy:' + k) for k in POLICIES])
    show('issues', sorted(((k, 'issue_' + k) for k in ISSUES), key=lambda x: -S[x[1]]))
    show('modes', sorted(((k[5:], k) for k in S if k.startswith('mode:')), key=lambda x: -S[x[1]]))
    misc = ('door_opened', 'pentagramaticon', 'penta_bind', 'delves', 'kaleido', 'beasts', 'enc_giant', 'giants', 'mamluks', 'mamluk_mutiny',
            'deserted', 'subs_used', 'cs_alliances', 'wonders_built', 'defections', 'riots', 'policies', 'temp_store', 'concessions', 'invest',
            'covert_stolen_enh', 'spies_bought', 'renown_cure', 'renown_calm', 'renown_estate', 'callups', 'fieldworks', 'blast_used')
    show('misc', [(k, k) for k in misc])
