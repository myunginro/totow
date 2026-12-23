"""Round-by-round battle auto-resolve for Twilight of the Old World (v0.3 test).

A battle is a series of short exchanges. Each round:
  1. Fire: units with a ranged attack shoot (artillery spreads its damage over two targets).
  2. Shock: front-line units clash; cavalry charges on its first engagement; wing units that find
     an open enemy wing turn the flank.
  3. Morale: every unit that took damage tests its nerve. Shaken units fight worse; broken ones retreat.
  4. Rally and regroup: retreating units may rally into the reserve; the reserve fills gaps in the line.
  5. Pursuit: free cavalry harries retreating enemies.
The battle ends when one side breaks (most of its strength retreating or destroyed) or after the
last round (a stalemate). Retreating units mostly escape: wipe-outs need an overwhelming win.
"""
import math

# fire: shots a round; rng: 0 front only, 1 can fire from second line, 2 from the rear
# dmg: damage per hit (units have 10 hp); shock: melee strength; armor: damage soaked per hit
# morale: nerve; aoe: extra targets hit at half damage; charge: shock bonus on first engagement
STATS = {
    'Levy':        dict(fire=0.6, rng=0, dmg=1.0, shock=0.8, armor=0.0, morale=4, aoe=0, charge=0.0, role='line'),
    'Conscripts':  dict(fire=1.2, rng=0, dmg=1.2, shock=1.0, armor=0.0, morale=6, aoe=0, charge=0.0, role='line'),
    'Grenadiers':  dict(fire=1.4, rng=0, dmg=1.4, shock=1.8, armor=0.3, morale=9, aoe=0, charge=0.3, role='line'),
    'Jager':       dict(fire=1.5, rng=1, dmg=1.3, shock=0.5, armor=0.0, morale=6, aoe=0, charge=0.0, role='skirm'),
    'Uhlans':      dict(fire=0.3, rng=0, dmg=1.0, shock=1.7, armor=0.0, morale=7, aoe=0, charge=0.8, role='cav'),
    'Cuirassiers': dict(fire=0.2, rng=0, dmg=1.0, shock=3.0, armor=0.5, morale=8, aoe=0, charge=1.0, role='cav'),
    'Artillery':   dict(fire=1.1, rng=2, dmg=1.7, shock=0.3, armor=0.0, morale=5, aoe=1, charge=0.0, role='art'),
    'Landship':    dict(fire=2.4, rng=1, dmg=2.0, shock=2.5, armor=1.5, morale=10, aoe=1, charge=0.5, role='line'),
    'Battle Wizards': dict(fire=1.3, rng=1, dmg=1.5, shock=0.4, armor=0.0, morale=6, aoe=1, charge=0.0, role='skirm'),
    'Mamluks':     dict(fire=0.4, rng=0, dmg=1.1, shock=3.4, armor=0.6, morale=9, aoe=0, charge=1.2, role='cav'),
    'Giant':       dict(fire=0.0, rng=0, dmg=2.5, shock=3.5, armor=1.0, morale=9, aoe=1, charge=0.6, role='line'),
    'Legend':      dict(fire=2.0, rng=1, dmg=2.0, shock=2.0, armor=0.8, morale=10, aoe=1, charge=0.3, role='line'),
}
TERRAIN = {  # frontage, defender cover (fraction of hits avoided), cavalry multiplier, artillery multiplier
    'open':   dict(front=4, cover=0.0, cav=1.0, art=1.0),
    'hills':  dict(front=3, cover=0.15, cav=0.7, art=1.2),
    'forest': dict(front=3, cover=0.2, cav=0.5, art=0.7),
    'fort':   dict(front=3, cover=0.3, cav=0.6, art=1.3),
    'city':   dict(front=3, cover=0.3, cav=0.5, art=1.0),
    # v0.10 terrain
    'steppe':   dict(front=5, cover=0.0, cav=1.25, art=1.0),
    'marsh':    dict(front=2, cover=0.1, cav=0.4, art=0.5),
    'jungle':   dict(front=2, cover=0.25, cav=0.3, art=0.5),
    'mountain': dict(front=2, cover=0.35, cav=0.3, art=0.8),
}


def terrain_of(r):
    rt, tag, imps = r.get('rtype', ''), r.get('tag', ''), r.get('imps', [])
    if 'City' in imps or r.get('kind') == 'capital': return 'city'
    if 'Fortifications' in imps or 'Fort' in imps or rt in ('Fortress City', 'Old Castle'): return 'fort'
    if rt in ('Mountain Pass',) or tag == 'Frontier' and rt not in ('Forest March', 'Wild Moor'): return 'hills'
    if rt in ('Forest March', 'Wild Moor'): return 'forest'
    return 'open'


class _U:
    __slots__ = ('ref', 't', 'hp', 'hp0', 'm', 'm0', 'state', 'engaged', 'xp', 'dealt')

    def __init__(self, ref, morale_bonus):
        self.ref = ref; self.t = ref['t']; self.hp = ref['hp']; self.hp0 = ref['hp']
        xp = ref.get('xp', 0); vet = 1 if xp >= 2 else 0; elite = 1 if xp >= 4 else 0
        self.xp = xp
        self.m0 = STATS[self.t]['morale'] + vet + elite + morale_bonus
        self.m = self.m0 * (0.6 + 0.4 * self.hp / 10)
        self.state = 'ok'; self.engaged = False; self.dealt = 0.0

    def vet(self):
        return 1.0 + (0.1 if self.xp >= 2 else 0) + (0.1 if self.xp >= 4 else 0)

    def eff(self):
        return (self.hp / 10.0) * (0.7 if self.state == 'shaken' else 1.0) * self.vet()

    def val(self):
        return STATS[self.t]['shock'] + STATS[self.t]['fire'] + 0.5


class _Side:
    def __init__(self, units, morale_bonus, edge, general, frontage, defending):
        self.units = [_U(u, morale_bonus) for u in units]
        self.edge = edge; self.general = general; self.frontage = frontage; self.defending = defending
        self.str0 = sum(u.val() * u.hp for u in self.units) or 1.0
        self.form()

    def form(self):
        """Default formation: line infantry and walkers in front, cavalry on the wings, guns and skirmishers behind."""
        alive = [u for u in self.units if u.state in ('ok', 'shaken')]
        line = sorted([u for u in alive if STATS[u.t]['role'] == 'line'], key=lambda u: -u.hp * STATS[u.t]['shock'])
        cav = [u for u in alive if STATS[u.t]['role'] == 'cav']
        back = [u for u in alive if STATS[u.t]['role'] in ('art', 'skirm')]
        self.front = line[:self.frontage]
        self.reserve = line[self.frontage:]
        self.wings = cav[:2]
        self.reserve += cav[2:]
        self.rear = back
        if not self.front:  # nobody to hold the line: whatever is left stands in front
            spare = self.wings + self.rear + self.reserve
            self.front = spare[:self.frontage]

    def fighting(self):
        return [u for u in self.units if u.state in ('ok', 'shaken')]

    def broken(self, thresh=0.55):
        gone = sum(u.val() * u.hp0 for u in self.units if u.state in ('routing', 'dead'))
        hurt = sum(u.val() * (u.hp0 - u.hp) for u in self.units if u.state in ('ok', 'shaken'))
        return (gone + hurt) / self.str0 >= thresh or not self.fighting()


def _hit(rng, target, dmg, cover, log):
    dmg = max(0.3, dmg - STATS[target.t]['armor'] * 0.4)
    if rng.random() < cover: return 0.0
    target.hp = max(0.0, target.hp - dmg)
    log[target] = log.get(target, 0.0) + dmg
    return dmg


def resolve(att_units, def_units, rng, terrain='open', edge=0, att_general=0, def_general=0,
            att_morale=7, def_morale=6, rounds=8, pursuit_cap=0.7, def_stance='hold'):
    """Fight it out. Units are dicts with t, hp (0-10) and optional xp; they are changed in place.
    Returns dict(result, rounds, att_loss, def_loss) where losses are fractions of starting hp.
    result: 'att_win', 'def_win' or 'stalemate'; also 'margin' tags: decisive / costly / narrow."""
    T = TERRAIN.get(terrain, TERRAIN['open'])
    A = _Side(att_units, (att_morale - 7) * 0.4 + att_general * 0.5, 1.0 + 0.08 * edge, att_general, T['front'], False)
    D = _Side(def_units, (def_morale - 6) * 0.4 + def_general * 0.5 + (0.6 if def_stance == 'counter' else 0), (1.0 - 0.08 * edge) * (1.12 if def_stance == 'counter' else 1.0), def_general, T['front'], True)
    cov_m = {'hold': 1.0, 'delay': 1.3, 'counter': 0.3}.get(def_stance, 1.0)
    hp_a0 = sum(u.hp for u in A.units); hp_d0 = sum(u.hp for u in D.units)
    if hp_d0 <= 0: return dict(result='att_win', rounds=0, att_loss=0.0, def_loss=1.0, margin='decisive')
    winner = None; rnd = 0; ordered = False
    for rnd in range(1, rounds + 1):
        dmg_log = {}
        # 1. fire
        for side, foe in ((A, D), (D, A)):
            cover = T['cover'] * cov_m if foe.defending else 0.0
            targets = [u for u in foe.front if u.state in ('ok', 'shaken')] or [u for u in foe.fighting()]
            if not targets: continue
            shooters = side.front + [u for u in side.rear if STATS[u.t]['rng'] >= 1] + [u for u in side.reserve if STATS[u.t]['rng'] >= 2]
            for u in shooters:
                if u.state not in ('ok', 'shaken'): continue
                st = STATS[u.t]
                mult = side.edge * (T['art'] if st['role'] == 'art' else 1.0)
                shots = st['fire'] * u.eff() * mult
                n = int(shots) + (1 if rng.random() < shots - int(shots) else 0)
                for _ in range(n):
                    if rng.random() > 0.28: continue
                    tgt = rng.choice(targets)
                    u.dealt += _hit(rng, tgt, st['dmg'] * (0.8 + 0.4 * rng.random()), cover, dmg_log)
                    for _ in range(st['aoe']):
                        near = [x for x in targets if x is not tgt]
                        if near: _hit(rng, rng.choice(near), st['dmg'] * 0.5, cover, dmg_log)
        # 2. shock (from round 2; cavalry may charge in round 1)
        for side, foe in ((A, D), (D, A)):
            cover = T['cover'] * 0.5 * cov_m if foe.defending else 0.0
            foes_front = [u for u in foe.front if u.state in ('ok', 'shaken')]
            for i, u in enumerate(side.front + side.wings):
                if u.state not in ('ok', 'shaken'): continue
                st = STATS[u.t]
                is_cav = st['role'] == 'cav'
                if rnd == 1 and not is_cav and not (side is D and def_stance == 'counter'): continue
                on_wing = u in side.wings
                flank = False
                if on_wing:
                    foe_wing = [x for x in foe.wings if x.state in ('ok', 'shaken')]
                    if foe_wing:
                        tgt = rng.choice(foe_wing)
                    elif foes_front:
                        tgt = rng.choice(foes_front); flank = True
                    else:
                        continue
                else:
                    if not foes_front: continue
                    tgt = foes_front[min(i, len(foes_front) - 1)]
                charge = st['charge'] if not u.engaged else 0.0
                power = (st['shock'] + charge) * u.eff() * side.edge * (T['cav'] if is_cav else 1.0) * (1.3 if flank else 1.0)
                u.engaged = True
                dmg = power * 0.6 * (0.6 + 0.8 * rng.random())
                u.dealt += _hit(rng, tgt, dmg, cover, dmg_log)
                if flank: tgt.m -= 1.0
                # the target strikes back if it can
                if tgt.state in ('ok', 'shaken') and not flank:
                    back = STATS[tgt.t]['shock'] * tgt.eff() * foe.edge * 0.5 * (0.6 + 0.8 * rng.random())
                    _hit(rng, u, back, T['cover'] * 0.5 if side.defending else 0.0, dmg_log)
        # 3. morale
        for side in (A, D):
            lost_frac = 1 - sum(u.hp for u in side.units if u.state in ('ok', 'shaken')) / max(1.0, sum(u.hp0 for u in side.units))
            for u in side.units:
                if u.state in ('routing', 'dead'): continue
                if u.hp <= 1.0:
                    u.state = 'dead'; continue
                d = dmg_log.get(u, 0.0)
                if d <= 0: continue
                u.m -= d * 0.7 + lost_frac * 1.2
                if u.m <= 0 or (u.m < u.m0 * 0.3 and rng.random() < 0.5):
                    u.state = 'routing'
                elif u.m < u.m0 * 0.55:
                    u.state = 'shaken'
        # 4. rally and regroup
        for side in (A, D):
            for u in side.units:
                if u.state == 'routing' and rng.random() < 0.15 + 0.08 * side.general + 0.05 * (u.xp >= 2):
                    u.state = 'shaken'; u.m = u.m0 * 0.4
            for grp in ('front', 'wings', 'rear'):
                setattr(side, grp, [u for u in getattr(side, grp) if u.state in ('ok', 'shaken')])
            while len(side.front) < side.frontage:
                cand = [u for u in side.reserve if u.state in ('ok', 'shaken')]
                if not cand:
                    spare = [u for u in side.wings + side.rear if u.state in ('ok', 'shaken') and STATS[u.t]['role'] != 'art']
                    if not spare: break
                    cand = spare
                nxt = max(cand, key=lambda u: u.hp * STATS[u.t]['shock'])
                for grp in ('reserve', 'wings', 'rear'):
                    g = getattr(side, grp)
                    if nxt in g: g.remove(nxt)
                side.front.append(nxt)
            side.reserve = [u for u in side.reserve if u.state in ('ok', 'shaken')]
            side.reserve += [u for u in side.units if u.state == 'shaken' and u not in side.front + side.wings + side.rear + side.reserve]
        # 5. pursuit by free cavalry
        for side, foe in ((A, D), (D, A)):
            runners = [u for u in foe.units if u.state == 'routing']
            if not runners: continue
            free = [u for u in side.wings if u.state == 'ok' and not any(x.state in ('ok', 'shaken') for x in foe.wings)]
            for c in free:
                t = rng.choice(runners); t.hp = max(0.0, t.hp - STATS[c.t]['shock'] * 0.4 * rng.random())
        a_br, d_br = A.broken(), D.broken()
        withdrew = None
        if def_stance == 'delay' and rnd == 2 and not a_br:
            withdrew = 'D'   # a fighting withdrawal: trade ground for an intact army
        if not (a_br or d_br) and rnd >= 3:
            la_ = 1 - sum(u.hp for u in A.units if u.state in ('ok', 'shaken')) / max(0.01, hp_a0)
            ld_ = 1 - sum(u.hp for u in D.units if u.state in ('ok', 'shaken')) / max(0.01, hp_d0)
            if la_ >= 0.25 and la_ > ld_ + 0.08 and rng.random() < 0.5: withdrew = 'A'
            elif ld_ >= 0.3 and ld_ > la_ + 0.12 and rng.random() < 0.35: withdrew = 'D'
        if withdrew:
            winner = 'D' if withdrew == 'A' else 'A'
            ordered = True
            break
        if a_br or d_br:
            if a_br and d_br:
                winner = 'D' if D.defending else 'A'
            else:
                winner = 'D' if a_br else 'A'
            break
    # final pursuit: the loser's retreating units take some more, but most escape
    if winner and not ordered:
        win, lose = (A, D) if winner == 'A' else (D, A)
        cav = sum(STATS[u.t]['shock'] * u.eff() for u in win.units if STATS[u.t]['role'] == 'cav' and u.state in ('ok', 'shaken'))
        hp0 = sum(u.hp0 for u in lose.units)
        cap = hp0 * (1 - pursuit_cap)  # keep at least this much of the loser's hp alive
        for u in [x for x in lose.units if x.state == 'routing']:
            if sum(x.hp for x in lose.units) <= cap: break
            u.hp = max(0.0, u.hp - cav * 0.35 * rng.random())
    # write back
    for side in (A, D):
        won = (winner == 'A' and side is A) or (winner == 'D' and side is D)
        for u in side.units:
            u.ref['hp'] = round(u.hp, 2)
            if u.hp > 1.0 and (u.engaged or u.dealt > 0):
                u.ref['xp'] = u.ref.get('xp', 0) + (1 if won else 0) + (1 if u.dealt >= 3 else 0)
    la = 1 - sum(u.hp for u in A.units) / max(0.01, hp_a0)
    ld = 1 - sum(u.hp for u in D.units) / max(0.01, hp_d0)
    if winner is None:
        res = 'stalemate'; margin = 'narrow'
    else:
        res = 'att_win' if winner == 'A' else 'def_win'
        lw, ll = (la, ld) if winner == 'A' else (ld, la)
        margin = 'withdrew' if ordered else ('decisive' if ll - lw > 0.35 else ('costly' if lw > 0.3 else 'narrow'))
    return dict(result=res, rounds=rnd, att_loss=round(la, 3), def_loss=round(ld, 3), margin=margin)


def odds(att_units, def_units, rng, n=200, **kw):
    """Pre-battle odds: run the same battle n times on copies."""
    import copy
    out = {'att_win': 0, 'def_win': 0, 'stalemate': 0}
    for _ in range(n):
        r = resolve(copy.deepcopy(att_units), copy.deepcopy(def_units), rng, **kw)
        out[r['result']] += 1
    return {k: v / n for k, v in out.items()}
