"""Supply: every unit and ship eats a basket from the national ledger each round (v0.8).

Baskets in data.py are written as players see them (x10); internal units divide by SCALE.
States: garrison (peace, at home / in port), mobilized (at war or mobilized), total (mobilization 3: x1.4).
Away from friendly land or port, baskets cost 10% more per step, up to +60%.
"""
import collections
from .data import UNIT_DEFS, NATIONAL_LAND, SHIPS, SCALE

TOTAL_MULT = 1.4


def unit_def(t):
    return UNIT_DEFS.get(t) or NATIONAL_LAND.get(t) or {}


def build_cost(t):
    """(Industry, goods, magic users) for a land unit or ship, internal units."""
    if t in SHIPS:
        ind, goods = SHIPS[t]['build']; return ind, goods, 0
    d = unit_def(t)
    return d.get('build', (3, {}, 0))


def is_flag(t, flag):
    return bool((SHIPS.get(t) or unit_def(t)).get(flag))


def army_state(g, p):
    if g.wars_of(p.pid) or p.mob >= 1:
        return 'mobil'
    return 'garrison'


def distance_mult(g, p, reg):
    """+10% per land step from the nearest friendly region, plus that region's sea leg if it lies overseas; max +60%."""
    own = set(g.owned_names(p.pid))
    if reg in own: return min(1.6, g.ship_mult(p, reg))
    seen, fr = {reg}, [reg]
    for d in range(1, 7):
        nx = []
        for x in fr:
            for n in sorted(g.R[x]['adj']):
                if n in own: return min(1.6, 0.1 * d + g.ship_mult(p, n))
                if n not in seen: seen.add(n); nx.append(n)
        fr = nx
    return 1.6


def front_demand(g, p):
    """Total front basket per good (internal units), with a breakdown per source."""
    tot = collections.Counter(); parts = []
    bm = g.q['basket_mult']
    state = army_state(g, p)
    mob = TOTAL_MULT if p.mob >= 3 else 1.0
    if 'Total War' in p.policies and g.wars_of(p.pid): mob *= 0.8
    for a in g.armies_of(p.pid):
        dm = distance_mult(g, p, a['reg'])
        c = collections.Counter()
        for u in a['units']:
            b = unit_def(u['t']).get(state if state == 'garrison' else 'mobil', {})
            for gd, k in b.items(): c[gd] += k / SCALE * dm * (mob if state != 'garrison' else 1.0) * (0.5 if gd == 'Fuel' and 'Hyperbaric Calculus' in p.policies else 1.0) * bm.get(gd, 1.0)
        tot.update(c); parts.append(('army', a['reg'], c))
    for f in g.fleets_of(p.pid):
        at_sea = f['sea'] not in g.home_seas(p) or g.wars_of(p.pid)
        dm = 1.0 + 0.1 * min(6, g.sea_dist_home(p, f['sea'])) if at_sea else 1.0
        c = collections.Counter()
        for s in f['ships']:
            b = SHIPS[s['t']]['sea' if at_sea else 'port']
            for gd, k in b.items(): c[gd] += k / SCALE * dm * bm.get(gd, 1.0)
        tot.update(c); parts.append(('fleet', f['sea'], c))
    return tot, parts


def apply_front_shortage(g, p, need, short):
    """Everything at the front degrades by the goods that were missing."""
    frac = {gd: (short[gd] / need[gd]) if need[gd] > 0 else 0.0 for gd in need}
    p.front_frac = frac
    armies = g.armies_of(p.pid); fleets = g.fleets_of(p.pid)
    fg = frac.get('Grain', 0)
    if fg > 0.05:
        g.stats['front_hungry'] += 1
        for a in armies:
            for u in a['units']: u['hp'] = max(1.5, u['hp'] - 3 * fg)
        for f in fleets:
            for s in f['ships']: s['hp'] = max(1.5, s['hp'] - 2 * fg)
        if fg >= 0.3:
            for a in armies:
                k = int(len(a['units']) * 0.15 * fg + 0.5)
                for _ in range(k):
                    if a['units']: a['units'].remove(min(a['units'], key=lambda u: u['hp'])); g.stats['deserted'] += 1
    fgo = max(frac.get('Gold', 0), frac.get('Luxuries', 0))
    if fgo > 0.1:
        g.stats['front_unpaid'] += 1
        for a in armies:
            a['morale'] = max(3, a['morale'] - (2 if fgo >= 0.5 else 1))
            if fgo >= 0.5:
                gone = [u for u in a['units'] if is_flag(u['t'], 'mutiny') or u['t'] == 'Condottieri']
                for u in gone: a['units'].remove(u); g.stats['mutinied'] += 1
                if gone: g.add_issue(p, 'Mutiny')
        for f in fleets: f['morale'] = max(3, f['morale'] - 1)
    p.steel_short = frac.get('Steel', 0) >= 0.3
    p.fuel_short = frac.get('Fuel', 0) >= 0.3
    if p.steel_short: g.stats['front_no_steel'] += 1
    if p.fuel_short: g.stats['front_no_fuel'] += 1
