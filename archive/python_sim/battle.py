"""Kleinstaaten battle auto-resolve prototype.

Armies of units (Fire, Melee, Defense, Morale, Mobility) fight in three phases:
Bombardment (Fire vs Defense), Clash (Melee vs Defense), then a morale-weighted
comparison decides Stalemate / Repulse / Rout / Collapse. Stances, terrain, morale,
supply and entrenchment modify the result. Battles are measured, not annihilations.
"""
import random, math, statistics, collections, json, itertools, sys

# name: Fire, Melee, Defense, Morale, Mobility, Works, Manpower, upkeep Gold, tags
UNITS = {
    'Levy':        dict(F=1, M=2, D=2, Mo=3, Mb=2, W=1, MP=2, up=0, tags=()),
    'Conscripts':  dict(F=3, M=3, D=3, Mo=5, Mb=2, W=2, MP=1, up=1, tags=('line',)),
    'Jager':       dict(F=4, M=2, D=2, Mo=5, Mb=4, W=3, MP=1, up=1, tags=('skirm',)),
    'Grenadiers':  dict(F=3, M=5, D=4, Mo=7, Mb=2, W=3, MP=1, up=1, tags=('line',)),
    'Cuirassiers': dict(F=0, M=6, D=3, Mo=6, Mb=5, W=4, MP=1, up=2, tags=('cav',)),
    'Uhlans':      dict(F=1, M=4, D=2, Mo=5, Mb=6, W=3, MP=1, up=1, tags=('cav',)),
    'Artillery':   dict(F=7, M=1, D=1, Mo=4, Mb=1, W=4, MP=0.5, up=2, tags=('art',)),
    'Landship':    dict(F=4, M=7, D=7, Mo=8, Mb=2, W=6, MP=0.5, up=2, tags=('armor',)),
}
STANCES = ['Assault', 'Hold', 'Envelop', 'Skirmish', 'Feigned Retreat']
TERRAIN = ['plains', 'forest', 'hills', 'river', 'city']

K = dict(kF=0.35, kM=0.45, noise=0.32, stalemate=1.2, repulse=1.75, rout=2.8, frontage=6, frontage_exp=0.35,
         repulse_extra=0.05, rout_extra=0.15, collapse_loss=0.6, mo_base=0.7, mo_slope=0.06,
         stance_big=1.2, stance_small=0.9)


def cost(u):
    s = UNITS[u]
    return s['W'] + s['MP'] + 2 * s['up']


class Army:
    def __init__(self, units, morale=7, supplied=True, general=0, entrenched=False):
        self.units = [dict(t=u, hp=10.0) for u in units]
        self.morale = morale
        self.supplied = supplied
        self.general = general
        self.entrenched = entrenched

    def alive(self):
        return [u for u in self.units if u['hp'] > 0.05]

    def hp(self):
        return sum(u['hp'] for u in self.units)

    def avg(self, stat):
        a = self.alive()
        tot = sum(u['hp'] for u in a)
        return sum(UNITS[u['t']][stat] * u['hp'] for u in a) / tot if tot else 0

    def count(self):
        return len(self.alive())


def stance_mods(me, them, my_st, their_st, attacking, terrain):
    """Return multipliers dict for Fire, Melee, Defense and extra effects for side `me`."""
    big, small = K['stance_big'], K['stance_small']
    m = dict(F=1.0, M=1.0, D=1.0, clash_taken=1.0, bomb_taken=1.0, morale=0)
    if my_st == 'Assault':
        m['M'] *= big; m['D'] *= small
        if their_st == 'Hold':
            m['M'] *= 0.85
        if their_st == 'Skirmish':
            m['M'] *= 1.1
    elif my_st == 'Hold':
        m['D'] *= (1.15 if not attacking else 1.05); m['M'] *= small
        if their_st == 'Skirmish':
            m['bomb_taken'] *= 1.2
    elif my_st == 'Envelop':
        if me.count() >= them.count() and me.avg('Mb') >= them.avg('Mb') - 0.5:
            m['M'] *= 1.15
        else:
            m['M'] *= 0.97
        if their_st == 'Hold':
            m['M'] *= 1.15
        if their_st == 'Skirmish':
            m['M'] *= 0.88
    elif my_st == 'Skirmish':
        m['F'] *= big; m['M'] *= 0.9
        if me.avg('Mb') > them.avg('Mb'):
            m['clash_taken'] *= 0.9
        if their_st == 'Assault':
            m['clash_taken'] *= 1.15
    elif my_st == 'Feigned Retreat':
        m['D'] *= 1.05; m['M'] *= 0.95
        if their_st != 'Assault':
            m['morale'] -= 1
    if their_st == 'Feigned Retreat' and my_st == 'Assault':
        m['M'] *= 0.8 if them.avg('Mb') >= me.avg('Mb') else 0.9
    # terrain
    if terrain == 'forest':
        m['F'] *= 0.85
    if terrain == 'hills' and not attacking:
        m['D'] *= 1.1
    if terrain == 'river' and attacking:
        m['M'] *= 0.85
    if terrain == 'city' and not attacking:
        m['D'] *= 1.2
    if me.entrenched and not attacking:
        m['D'] *= 1.2
    if not me.supplied:
        m['M'] *= 0.9; m['morale'] -= 1
    m['M'] *= 1 + 0.05 * me.general
    m['F'] *= 1 + 0.05 * me.general
    return m


def unit_terrain(u, terrain):
    s = UNITS[u['t']]
    f, mm = 1.0, 1.0
    if 'cav' in s['tags']:
        mm *= {'plains': 1.15, 'forest': 0.75, 'city': 0.8}.get(terrain, 1.0)
    if 'skirm' in s['tags'] and terrain == 'forest':
        f *= 1.25
    if 'art' in s['tags'] and terrain in ('hills', 'city'):
        f *= 1.15
    return f, mm


EXPOSURE = {'art': 0.5, 'skirm': 0.8, 'cav': 0.9}


def exposure(u):
    tags = UNITS[u['t']]['tags']
    return min([EXPOSURE.get(t, 1.0) for t in tags] or [1.0])


def apply_damage(army, dmg):
    a = army.alive()
    tot = sum(u['hp'] * exposure(u) for u in a)
    if tot <= 0:
        return 0
    taken = 0
    for u in a:
        share = dmg * u['hp'] * exposure(u) / tot
        d = min(u['hp'], share)
        u['hp'] -= d; taken += d
    return taken


def phase(att, dfn, ma, md, terrain, rng, stat, k, taken_key):
    out = []
    for me, them, mm, mt in ((att, dfn, ma, md), (dfn, att, md, ma)):
        power = 0
        for u in me.alive():
            f, m_ = unit_terrain(u, terrain)
            base = UNITS[u['t']][stat]
            mult = (mm['F'] * f) if stat == 'F' else (mm['M'] * m_)
            if stat == 'M' and 'art' in UNITS[u['t']]['tags']:
                base = max(base, 0.5 * UNITS[u['t']]['F']); mult = mm['F'] * f
            power += base * u['hp'] / 10 * mult
        n = max(1, me.count())
        power *= (n / K['frontage']) ** (-K['frontage_exp']) if n > K['frontage'] else 1.0
        dfnD = max(0.5, them.avg('D') * mt['D'])
        dmg = power * k / dfnD * math.exp(rng.gauss(0, K['noise']))
        dmg *= mt[taken_key]
        out.append(dmg)
    return out  # damage dealt by att, by dfn


def morale_factor(army, extra):
    eff = (army.morale + extra) * army.avg('Mo') / 5
    return K['mo_base'] + K['mo_slope'] * max(0, min(eff, 12))


def battle(att, dfn, st_a, st_d, terrain='plains', rng=None, no_retreat=False):
    rng = rng or random.Random()
    ma = stance_mods(att, dfn, st_a, st_d, True, terrain)
    md = stance_mods(dfn, att, st_d, st_a, False, terrain)
    hp_a0, hp_d0 = att.hp(), dfn.hp()
    b_a, b_d = phase(att, dfn, ma, md, terrain, rng, 'F', K['kF'], 'bomb_taken')
    apply_damage(dfn, b_a); apply_damage(att, b_d)
    c_a, c_d = phase(att, dfn, ma, md, terrain, rng, 'M', K['kM'], 'clash_taken')
    apply_damage(dfn, c_a); apply_damage(att, c_d)
    sa = (b_a + c_a) * morale_factor(att, ma['morale'])
    sd = (b_d + c_d) * morale_factor(dfn, md['morale'])
    if sa >= sd:
        winner, loser, r, wm = 'att', 'dfn', sa / max(sd, 1e-6), (att, dfn)
    else:
        winner, loser, r, wm = 'dfn', 'att', sd / max(sa, 1e-6), (dfn, att)
    W, L = wm
    if r < K['stalemate']:
        res = 'Stalemate'
        att.morale -= 1; dfn.morale -= 1
    elif r < K['repulse'] and not no_retreat:
        res = 'Repulse'
        apply_damage(L, L.hp() * K['repulse_extra']); L.morale -= 2
    elif r < K['rout'] and not no_retreat:
        res = 'Rout'
        pursuit = max(0.5, min(1.5, W.avg('Mb') / max(0.5, L.avg('Mb'))))
        apply_damage(L, L.hp() * K['rout_extra'] * pursuit); L.morale -= 3
    else:
        res = 'Collapse'
        apply_damage(L, L.hp() * K['collapse_loss']); L.morale = 0
    if res == 'Stalemate':
        winner = 'none'
    return dict(result=res, winner=winner, ratio=r,
                att_loss=1 - att.hp() / hp_a0, dfn_loss=1 - dfn.hp() / hp_d0)


# ------------------------------------------------------------------ tests
def build(budget, spec, rng):
    """spec: list of (unit, weight). Fill budget proportionally."""
    units = []
    remaining = budget
    order = []
    for u, w in spec:
        n = max(0, int(round(budget * w / cost(u))))
        order += [u] * n
    rng.shuffle(order)
    for u in order:
        if cost(u) <= remaining + 0.01:
            units.append(u); remaining -= cost(u)
    while remaining >= cost('Levy') and len(units) < 14:
        units.append('Conscripts' if remaining >= cost('Conscripts') else 'Levy')
        remaining -= cost(units[-1])
    return units


def matrix(n=400, budget=40, seed=1):
    rng = random.Random(seed)
    names = list(UNITS)
    res = {}
    for x in names:
        for y in names:
            if x == y:
                continue
            w = t = 0
            for i in range(n):
                ua = build(budget, [('Conscripts', 0.5), (x, 0.5)], rng)
                ub = build(budget, [('Conscripts', 0.5), (y, 0.5)], rng)
                terr = rng.choice(TERRAIN)
                sa, sb = rng.choice(STANCES[:4]), rng.choice(STANCES[:4])
                if i % 2 == 0:
                    r = battle(Army(ua), Army(ub), sa, sb, terr, rng); xw = r['winner'] == 'att'; yw = r['winner'] == 'dfn'
                else:
                    r = battle(Army(ub), Army(ua), sb, sa, terr, rng); xw = r['winner'] == 'dfn'; yw = r['winner'] == 'att'
                if xw or yw:
                    t += 1; w += xw
            res[(x, y)] = round(w / max(1, t), 2)
    return res


def stance_matrix(n=2000, seed=2):
    rng = random.Random(seed)
    out = {}
    for sa in STANCES:
        for sd in STANCES:
            w = t = 0
            for i in range(n):
                spec = [('Conscripts', 0.4), (rng.choice(['Jager', 'Grenadiers', 'Uhlans', 'Cuirassiers', 'Artillery']), 0.3),
                        (rng.choice(['Levy', 'Jager', 'Grenadiers', 'Uhlans', 'Artillery']), 0.3)]
                ua = build(40, spec, rng); ub = build(40, spec, rng)
                r = battle(Army(ua), Army(ub), sa, sd, rng.choice(TERRAIN), rng)
                if r['winner'] != 'none':
                    t += 1; w += r['winner'] == 'att'
            out[(sa, sd)] = round(w / max(1, t), 2)
    return out


def outcome_mix(n=4000, seed=3, spread=0.25):
    rng = random.Random(seed)
    cnt = collections.Counter(); loss = collections.defaultdict(list); ratios = []
    for i in range(n):
        ba = rng.uniform(30, 50)
        bb = ba * rng.uniform(1 - spread, 1 + spread)
        pool = list(UNITS)
        spec_a = [('Conscripts', 0.4)] + [(rng.choice(pool), 0.2) for _ in range(3)]
        spec_b = [('Conscripts', 0.4)] + [(rng.choice(pool), 0.2) for _ in range(3)]
        A = Army(build(ba, spec_a, rng), morale=rng.randint(5, 8), supplied=rng.random() > 0.15, general=rng.randint(0, 2))
        B = Army(build(bb, spec_b, rng), morale=rng.randint(5, 8), supplied=rng.random() > 0.15, general=rng.randint(0, 2),
                 entrenched=rng.random() < 0.2)
        r = battle(A, B, rng.choice(STANCES), rng.choice(STANCES), rng.choice(TERRAIN), rng)
        cnt[r['result']] += 1
        if r['winner'] == 'att':
            loss[r['result'] + ' winner'].append(r['att_loss']); loss[r['result'] + ' loser'].append(r['dfn_loss'])
        elif r['winner'] == 'dfn':
            loss[r['result'] + ' winner'].append(r['dfn_loss']); loss[r['result'] + ' loser'].append(r['att_loss'])
        else:
            loss['Stalemate both'] += [r['att_loss'], r['dfn_loss']]
    mix = {k: round(v / n, 2) for k, v in cnt.most_common()}
    losses = {k: round(statistics.mean(v), 3) for k, v in sorted(loss.items())}
    return mix, losses


def size_curve(n=2000, seed=4):
    rng = random.Random(seed)
    out = {}
    for ratio in (1.0, 1.25, 1.5, 2.0, 3.0):
        w = t = 0; res = collections.Counter()
        for i in range(n):
            spec = [('Conscripts', 0.5), ('Grenadiers', 0.2), ('Artillery', 0.15), ('Uhlans', 0.15)]
            A = Army(build(40 * ratio, spec, rng)); B = Army(build(40, spec, rng))
            r = battle(A, B, rng.choice(STANCES[:4]), rng.choice(STANCES[:4]), rng.choice(TERRAIN), rng)
            res[r['result']] += 1
            if r['winner'] != 'none':
                t += 1; w += r['winner'] == 'att'
        out[ratio] = dict(bigger_wins=round(w / max(1, t), 2), mix={k: round(v / n, 2) for k, v in res.items()})
    return out


if __name__ == '__main__':
    what = sys.argv[1] if len(sys.argv) > 1 else 'all'
    if what in ('all', 'mix'):
        print('OUTCOME MIX', outcome_mix())
    if what in ('all', 'size'):
        print('SIZE CURVE', json.dumps(size_curve()))
    if what in ('all', 'stance'):
        sm = stance_matrix(800)
        print('STANCE (attacker win% by attacker stance x defender stance)')
        for sa in STANCES:
            print(f'{sa:16s}', ' '.join(f'{sm[(sa, sd)]:.2f}' for sd in STANCES))
    if what in ('all', 'matrix'):
        mx = matrix(200)
        names = list(UNITS)
        print('MATRIX (row specialty vs column, half-conscript armies, equal cost)')
        print(' ' * 12 + ' '.join(f'{n[:6]:>6s}' for n in names))
        for x in names:
            print(f'{x:12s}' + ' '.join(f'{mx.get((x, y), 0.5):6.2f}' for y in names))
        avg = {x: round(statistics.mean(mx[(x, y)] for y in names if y != x), 2) for x in names}
        print('AVG', avg)
