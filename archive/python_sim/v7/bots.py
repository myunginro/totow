"""Bot decisions for the v0.7 ruleset. Greedy, focus-weighted, readable rather than clever."""
import collections
from .data import *

POWER = dict(UNITS); POWER.update({'Levy': 1.2, 'Legend': 8, 'Battle Wizards': 4.5})

FOCUS_W = {   # how much each bot focus values a unit of each currency
    'build':   dict(works=1.2, gold=0.8, draw=1.2, spies=0.5, renown=0.8, calm=1.0, unit=0.6, route=3.0, exp=1.0, covert=2.0, campaign=0.0, patron=2.5, envoy=1.0),
    'explore': dict(works=0.9, gold=0.9, draw=1.2, spies=0.6, renown=1.0, calm=0.8, unit=0.6, route=3.0, exp=4.0, covert=2.0, campaign=0.0, patron=1.5, envoy=1.0),
    'trade':   dict(works=1.0, gold=1.05, draw=1.2, spies=0.7, renown=0.8, calm=0.8, unit=0.5, route=5.0, exp=1.5, covert=2.2, campaign=0.0, patron=1.5, envoy=2.0),
    'war':     dict(works=1.0, gold=0.9, draw=1.2, spies=0.5, renown=1.0, calm=0.8, unit=1.6, route=2.6, exp=1.0, covert=1.8, campaign=7.0, patron=0.8, envoy=0.6),
    'subvert': dict(works=0.9, gold=0.9, draw=1.2, spies=1.6, renown=0.8, calm=0.8, unit=0.5, route=2.5, exp=1.0, covert=5.0, campaign=0.0, patron=1.0, envoy=1.0),
}


def W(p):
    base = FOCUS_W[p.focus]
    if p.secondary:     # modest investment in other routes: 15% weight each
        k = 0.15 * len(p.secondary)
        w = {key: base[key] * (1 - k) + sum(0.15 * FOCUS_W[s][key] for s in p.secondary) for key in base}
        w['campaign'] = max(w['campaign'], 0.0)
    else: w = dict(base)
    if p.plan == 'subvert': w.update(spies=1.6, covert=4.0, campaign=min(w['campaign'], 2.0))
    return w


def eff_value(g, p, e):
    w = W(p); v = 0.0
    v += e.get('gold', 0) * w['gold'] + e.get('works', 0) * w['works'] + e.get('draw', 0) * w['draw'] + e.get('prepare', 0) * w['draw'] * 0.8
    v += e.get('spies', 0) * w['spies'] + e.get('renown', 0) * w['renown'] + e.get('cycle', 0) * 0.6
    if e.get('gold_per_route'): v += e['gold_per_route'] * min(4, len(p.routes)) * w['gold']
    unrest = sum(1 for r in g.owned(p.pid) if r['unrest'] or r['restless'])
    v += min(e.get('calm', 0), unrest) * 2.0 * w['calm']
    issues = sum(1 for c in p.hand + p.discard + p.deck if c.startswith('I:'))
    v += min(e.get('purge', 0), issues) * 2.5
    if e.get('cure'): v += 2.5 if any(c.startswith('I:' + e['cure']) for c in p.hand + p.discard + p.deck) else 0
    atwar = bool(g.wars_of(p.pid))
    if 'unit' in e: v += UNITS.get(e['unit'], 3) * 0.5 * w['unit']
    if 'unit2' in e: v += 2 * UNITS.get(e['unit2'], 1) * 0.5 * w['unit']
    if 'war_unit' in e and atwar: v += UNITS[e['war_unit']] * 0.5 * w['unit']
    if 'peace_unit' in e and not atwar: v += UNITS[e['peace_unit']] * 0.5 * w['unit']
    if 'peace_gold' in e and not atwar: v += e['peace_gold'] * w['gold']
    if e.get('energy') and not p.surged: v += 3
    if e.get('recall'): v += 0.5
    if e.get('envoy'): v += e['envoy'] * w['envoy']
    if e.get('court'): v += 1.5
    if e.get('settle'): v += 4 if any(g.R[n]['owner'] is None and g.R[n]['kind'] == 'wild' for n in g.adj_owned(p.pid)) else 0
    if e.get('route'): v += w['route'] if (len(p.routes) < g.route_slots(p) or e.get('route_slot')) else 0
    if e.get('route_slot'): v += 0.4 * w['route']
    if e.get('invest'): v += 2 if p.gold >= 3 else 0
    if e.get('expedition'): v += w['exp']
    if e.get('rail'): v += 2
    if e.get('college'): v += 2
    if e.get('drill'): v += 2 if atwar else 0.3
    if e.get('campaign'): v += w['campaign'] * 0.6 if atwar or p.focus == 'war' else 0
    if e.get('callup'): v += 3 if (atwar and p.mob < 2) else (1 if p.focus == 'war' and p.mob == 0 and g.turn >= 4 else -1)
    if e.get('security'): v += 1
    if e.get('levelup'): v += 4
    if e.get('mamluks'): v += 3.5 * w['unit']
    if e.get('giant'): v += 3.5 * w['unit'] - (1.0 if g.food(p)[0] <= g.food(p)[1] else 0)
    if e.get('seek_circle'): v += 1.4 if len(g.circles_of(p)) < 2 else 0.4
    if e.get('market'): v += market_day_value(g, p, e['market']) * w['gold']
    if e.get('policy'): v += 1.5 + 0.5 * min(4, p.overflow_last)
    if e.get('temp_store'): v += 0.4 * min(3, p.overflow_last)
    if e.get('store') or e.get('store_all'): v += 0.3 + 0.3 * min(3, p.overflow_last) * (e.get('store', 0) + 3 * e.get('store_all', 0))
    if e.get('subs') or e.get('transmute') or e.get('requisition'):
        gap = g.unmet_total(p) - p.subs
        n = e.get('subs', 0) + e.get('transmute', 0) * (g.income(p)['Aether'] > 0) + e.get('requisition', 0) * bool(g.wars_of(p.pid))
        v += 1.5 * max(0, min(n, gap))
    if e.get('sell_best'): v += market_day_value(g, p, 2 + e['sell_best']) * w['gold']
    if 'est' in e: v += 0.6 * e['est'][1] if e['est'][0] in p.estates else 0
    if e.get('est_low'): v += 1
    if 'gold' in e and e['gold'] < 0 and p.gold < -e['gold']: v -= 5
    return v


def enh_value(g, p, r):
    return sum(eff_value(g, p, ENH[f][t] or {}) for i, (f, t) in enumerate(r['enh']) if i not in r.get('dormant', ()))


def campaign_target(g, p):
    """Return (target, army, ratio) for the best attack available, or None."""
    best = None
    for a in g.armies_of(p.pid):
        if not a['units']: continue
        mine = sum(POWER.get(u['t'], 3) * u['hp'] / 10 for u in a['units'])
        for n in g.R[a['reg']]['adj'] | {a['reg']}:
            tr = g.R[n]; o = tr['owner']
            if o == p.pid: continue
            if o is None and tr['kind'] not in ('kingdom', 'militarist', 'lordship', 'gp'): continue
            if o is not None and o >= 0:
                if not g.at_war(p.pid, o):
                    if (p.focus != 'war' and not ('war' in p.secondary and g.turn >= 6)) or g.truces.get(g.key(p.pid, o), -1) >= g.turn or len(g.wars_of(p.pid)) >= 1: continue
                    if g.turn < 4: continue
            if o is None and tr['kind'] in ('kingdom', 'militarist') and p.focus != 'war' and not g.wars_of(p.pid): continue
            if o is None and tr['kind'] == 'gp' and g.turn < 8: continue
            if o is not None and o >= 0:
                d = next((x for x in g.armies_of(o) if x['reg'] == n), None)
                du = d['units'] if d else (tr['garrison'] or [dict(t='Levy', hp=10.0)] * tr['level'] + ([dict(t='Conscripts', hp=10.0)] if 'Fort' in tr['imps'] or tr['kind'] == 'capital' else []))
            else: du = tr['garrison']
            theirs = sum(POWER.get(u['t'], 3) * u['hp'] / 10 for u in du) + 0.1
            siege = 'City' in tr['imps'] or 'Fort' in tr['imps'] or tr['kind'] == 'capital' or tr['rtype'] in ('Fortress City', 'Old Castle')
            need = (2.2 if siege else 1.5) - (0.3 if p.focus == 'war' else 0) + (0.3 if p.focus != 'war' else 0)
            ratio = mine / theirs
            if ratio < need: continue
            val = ratio + (3 if (o is not None and o >= 0) else 0) + tr['level'] + min(2, g.unmet_count(p, g.good(tr))) + (2 if n in p.claims else 0) + (4 if tr['kind'] == 'capital' else 0)
            if best is None or val > best[0]: best = (val, n, a, ratio)
    return best and best[1:]


def spare_goods(g, p):
    """Goods a bot is willing to export: stock above what next round's demand and its plans need."""
    inc = g.income(p); need = collections.Counter()
    for it in g.demand(p):
        for gd in g.CLASS.get(it[2], (it[2],))[:1]: need[gd] += it[3]
    for pt in p.petitions:
        if pt['kind'] == 'deliver': need[pt['good']] += pt['need']
    for r in g.owned(p.pid):
        gd = g.dev_need(r)
        if gd: need[gd] += 1
    return {gd: max(0, p.stock[gd] + inc[gd] - need[gd] - 1) for gd in set(p.stock) | set(inc)}


def market_day_value(g, p, extra):
    spare = spare_goods(g, p); used = sum(p.orders.values())
    left = sorted((p.seen_price.get(gd, PRICE[gd]) for gd, k in spare.items() for _ in range(k)), reverse=True)
    cap = g.export_capacity(p)
    return 0.8 * sum(left[cap:cap + extra])


def place_exports(g, p):
    """Blind orders: sell spare goods, best last-seen price first, while it beats a reservation price."""
    cap = g.export_capacity(p)
    spare = {gd: k for gd, k in spare_goods(g, p).items() if k > 0}
    # goods above the warehouse cap will spoil anyway: sell those first
    for gd in list(p.stock):
        over = p.stock[gd] - g.warehouse(p, gd)
        if over > 0: spare[gd] = max(spare.get(gd, 0), over)
    lots = sorted(((p.seen_price.get(gd, PRICE[gd]) + (5 if p.stock[gd] - g.warehouse(p, gd) > i else 0), gd) for gd, k in spare.items() for i in range(min(k, p.stock[gd]))), reverse=True)
    for pr, gd in lots[:cap]:
        if pr < 1.5 and p.stock[gd] <= g.warehouse(p, gd): continue
        p.orders[gd] += 1


def sig_value(g, p, r, kind, amt, w):
    if kind == 'gold': return (amt + r['level'] - 1) * w['gold']
    if kind == 'gold_rel': return amt * w['gold'] + 0.5
    if kind == 'draw': return amt * w['draw']
    if kind == 'unit': return UNITS.get(amt, 3) * 0.5 * w['unit']
    if kind == 'recall': return 1.0
    if kind == 'sell': return market_day_value(g, p, 1 + amt + (r['level'] >= 3)) * w['gold']
    if kind == 'renown': return (amt + (r['level'] >= 3)) * w['renown']
    if kind == 'works': return (amt + r['level']) * w['works']
    if kind == 'calm': return eff_value(g, p, {'calm': amt})
    if kind == 'settle': return eff_value(g, p, {'settle': 1})
    if kind == 'route': return eff_value(g, p, {'route': 1})
    if kind == 'purge': return eff_value(g, p, {'purge': 1}) + 0.3
    return 1.0


def candidate_plays(g, p, energy):
    out = []
    w = W(p)
    used_covert = g.cur.get('covert', 0)
    for c in set(p.hand):
        if c.startswith('R:'):
            r = g.R.get(c[2:])
            if not r or r['owner'] != p.pid: continue
            cost = g.card_cost(p, c, 'order')
            base = enh_value(g, p, r)
            opts = [('order', None, (r['level'] + 1) * w['works'] + (0.5 if p.focus == 'build' else 0))]
            kind, amt = SIG.get(r['rtype'], ('gold', 1))
            sv = sig_value(g, p, r, kind, amt, w)
            opts.append(('sig', None, sv))
            if r['rtype'] in SELLABLE and g.good(r): opts.append(('sell', None, market_day_value(g, p, 2 + (r['level'] >= 3)) * w['gold']))
            if (r['tag'] in ('Mercantile', 'Maritime') or 'Port' in r['imps'] or r['kind'] == 'capital') and len(p.routes) < g.route_slots(p): opts.append(('route', None, w['route']))
            if p.spies >= 1 and (used_covert == 0 or p.plan == 'subvert' and used_covert < 2):
                cv = covert_options(g, p, r)
                if cv: opts.append(('covert', None, max(v for v, *_ in cv) + (0.3 if p.plan == 'subvert' else 0.0) * p.spies - (0 if p.plan == 'subvert' else 0.8)))
            mu = muster_choice(g, p, r)
            if mu: opts.append(('muster', mu, mu[2]))
            if p.gold >= 4 and g.cur.get('exp', 0) < 1: opts.append(('expedition', None, w['exp'] - 1.0))
            et = envoy_target(g, p)
            if et is not None: opts.append(('envoy', et, w['envoy'] + (1.5 if not isinstance(et, int) and 5 <= g.get_rel(p.pid, et) < 7 else 0)))
            if p.gold >= 4 and invest_target(g, p): opts.append(('invest', None, 3.5 if p.focus == 'trade' else 1.2))
            if g.wrow and r['level'] >= 2: opts.append(('patronage', None, w['patron'] * r['level'] / 2))
            for mode, arg, v in opts:
                mc = g.card_cost(p, c, mode)
                if mc is None: continue
                out.append((v + base, mc, c, mode, arg))
        elif c.startswith('C:'):
            cost, e = CARDS[c[2:]]
            out.append((eff_value(g, p, e) + (1.0 if e.get('exhaust') else 0), cost, c, 'card', None))
        elif c.startswith('S:'):
            out.append((eff_value(g, p, SIGNATURE[c[2:]]) + 0.5, 1, c, 'card', None))
        elif c.startswith('I:Debt Due') and p.gold >= 3:
            out.append((3.0, 0, c, 'issue', None))
    return out


def play_hand(g, p, energy):
    spent = 0
    for _ in range(30):
        avail = energy + g.cur.get('bonus_energy', 0) - spent
        cands = [x for x in candidate_plays(g, p, avail) if x[1] <= avail and x[0] > 0.2]
        if not cands: break
        cands.sort(key=lambda x: (x[0] / max(0.6, x[1]) if x[1] else x[0] + 50, x[0]), reverse=True)
        v, cost, c, mode, arg = cands[0]
        spent += cost
        if mode == 'covert': g.cur['covert'] = g.cur.get('covert', 0) + 1
        if mode == 'expedition': g.cur['exp'] = g.cur.get('exp', 0) + 1
        if cost == 0 and c.startswith('R:'): g.stats['free_plays'] += 1
        g.play(p, c, 'card' if mode in ('card', 'issue') else mode, arg)
    g.stats['energy_spent'] += spent; g.stats['turns'] += 1
    if spent < energy: g.stats['energy_wasted'] += energy - spent


def cycle(g, p, k):
    order = sorted(p.hand, key=lambda c: (0 if c.startswith('I:') else 1, c))
    for c in order[:k]:
        p.hand.remove(c); p.discard.append(c)
        if c.startswith('I:'): g.stats['issue_cycled'] += 1
    g.draw(p, k)


# ---------------------------------------------------------------- Works
def slots(r):
    return (r['level'] >= 2) + (r['level'] >= 3) + ('City' in r['imps']) + ('Port' in r['imps']) + bool(r.get('circle') and r['circle']['favour'] >= 2) + ('Fort' in r['imps'])


def spend_works(g, p):
    works0 = g.cur['works']; topup = max(0, int(p.gold) - 3) // 2; pool = works0 + topup
    cats = g.categories(p)
    orders = [g.R[n] for n in dict.fromkeys(g.cur['orders']) if g.R[n]['owner'] == p.pid]
    w = W(p)
    for _ in range(12):
        opts = []
        for r in orders:
            disc = 1 if ('ind_levelup' in p.perks and r['tag'] == 'Industrial') else 0
            ok = g.dev_ok(p, r)
            if r['level'] == 1 and ok: opts.append((4 - disc, 'level', r, 5))
            elif r['level'] == 2 and len(cats) >= 3 and ok: opts.append((8 - disc, 'level', r, 7))
            if r['level'] >= 3 and 'City' not in r['imps'] and {'Materiel', 'Provisions'} <= cats and ok: opts.append((8, 'city', r, 9))
            if 'Fort' not in r['imps'] and (p.focus == 'war' or any(g.R[n]['owner'] not in (None, p.pid) for n in r['adj'])) and r['level'] >= 2: opts.append((3, 'fort', r, 2.5))
            if 'Port' not in r['imps'] and r['seas'] and r['level'] >= 2: opts.append((3, 'port', r, 6 if p.focus == 'trade' else 2))
            if not r['rail'] and r['level'] >= 2 and ('rails' in p.perks or p.tier['Industrialists'] >= 2 or g.cur.get('rail_free')):
                opts.append((0 if g.cur.get('rail_free') else 3, 'rail', r, 2))
        hungry = g.food(p)[0] <= g.food(p)[1]
        wild = sorted((n for n in g.adj_owned(p.pid) if g.R[n]['owner'] is None and g.R[n]['kind'] == 'wild'),
                      key=lambda n: (-(hungry and bool(g.good(g.R[n])) and 'Provisions' in CATEGORY[g.good(g.R[n])]), -g.unmet_count(p, g.good(g.R[n])) - 3 * bool(g.R[n].get('landmark')), n))
        if wild and not g.cur.get('settled'): opts.append((max(2, 2 + (3 * len(g.owned(p.pid))) // 4 - 3 * ('settlers' in p.perks)) + (0 if p.stock['Timber'] > 0 else 2), 'settle', g.R[wild[0]], 4))
        opts = [(c + (2 if (w in BUILD_GOOD and c > 0 and not any(p.stock[x] > 0 for x in BUILD_GOOD[w])) else 0), w, rr, v) for c, w, rr, v in opts]
        opts = [o for o in opts if o[0] <= pool]
        if not opts: break
        c, what, r, val = max(opts, key=lambda o: (o[3] / max(1, o[0]) + (o[3] * 0.05), o[1]))
        if val / max(1, c) < 0.4: break
        pool -= c
        for x in BUILD_GOOD.get(what, ()):
            if p.stock[x] > 0: p.stock[x] -= 1; g.stats['dev_' + x] += 1; break
        if what in ('level', 'city'):
            gd = g.dev_need(r)
            if gd and p.stock[gd] > 0: p.stock[gd] -= 1; g.stats['dev_' + gd] += 1
            elif gd: p.subs -= 1; g.stats['subs_used'] += 1
        if what == 'level': r['level'] += 1; g.develop(p, r, 'level')
        elif what == 'city': r['imps'].add('City'); g.develop(p, r, 'city')
        elif what == 'fort': r['imps'].add('Fort'); g.develop(p, r, 'fort')
        elif what == 'port': r['imps'].add('Port'); g.develop(p, r, 'port')
        elif what == 'college':
            r['imps'].add('College'); g.develop(p, r, 'college'); g.cur['college_disc'] = 0
            if g.rng.random() < 0.25: g.add_issue(p, 'Miscast', r['name'])
        elif what == 'rail':
            r['rail'] = True; g.stats['dev_rail'] += 1
            if g.cur.get('rail_free'): g.cur['rail_free'] -= 1
        elif what == 'settle':
            if p.stock['Timber'] > 0: p.stock['Timber'] -= 1; g.stats['dev_Timber'] += 1
            g.take(p, r['name'], 'settle'); g.stats['settled'] += 1; g.cur['settled'] = 1
        elif what.startswith('unit:'):
            if what == 'unit:Battle Wizards':
                k = 1 if p.wiz_discount else 2; p.mages -= k; g.stats['mages_spent'] += k; g.stats['mages_wizards'] += k
                g.magic_use(p, 'wizards', r['name'])
            for x in UNIT_GOOD.get(what[5:], ()):
                if p.stock[x] > 0: p.stock[x] -= 1; g.stats['dev_' + x] += 1; break
            g.add_unit(p, what[5:], r)
    used = works0 + topup - pool
    if used > works0: p.gold -= 2 * (used - works0); g.stats['gold_to_works'] += used - works0
    else:
        left = works0 - used
        if left > 0: p.gold = min(g.q['gold_cap'], p.gold + left // 3); g.stats['works_to_gold'] += left // 3


def free_levelup(g, p):
    rs = [r for r in g.owned(p.pid) if r['level'] < 3 and g.dev_ok(p, r)]
    if rs:
        r = max(rs, key=lambda r: (r['level'], r['name'])); r['level'] += 1; g.develop(p, r, 'level')


def best_slot_region(g, p):
    rs = [r for r in g.owned(p.pid) if len(r['enh']) < min(5, max(1, slots(r)))]
    return max(rs, key=lambda r: (r['level'], r['name']))['name'] if rs else None


def pick_enhancement(g, p, r, offers):
    sup = g.supply_of(p)
    def val(o):
        f, t = o
        v = eff_value(g, p, ENH[f][t] or {}) + t * 0.8
        gd = ENH_INPUT.get(f)
        if t >= 1 and gd and gd not in [x for _, x in g.wants(r)[1]] and g.unmet_count(p, gd) + (1 if sup[gd] == 0 else 0) > 0: v *= 0.5
        if f in ('free', 'surge'): v += 6
        if f in p.favoured or f == p.unique: v += 0.5
        if f == 'intrigue': v += 2 * (p.plan == 'subvert') + 0.5
        return v
    return max(offers, key=lambda o: (val(o), o))


def pick_card(g, p, opts):
    def val(n):
        cost, e = CARDS[n]
        return eff_value(g, p, e) - cost * 0.5 + (0.5 if n in ('Informers', 'Black Chamber') and p.plan == 'subvert' else 0)
    return max(opts, key=lambda n: (val(n), n))


# ---------------------------------------------------------------- diplomacy and trade
def envoy_target(g, p):
    best = None
    for k in g.minors:
        v = g.get_rel(p.pid, k)
        if v >= 9: continue
        s = v + (2 if 5 <= v < 7 else 0)
        if best is None or s > best[0]: best = (s, k)
    return best and best[1]


def court_best(g, p, amt):
    t = envoy_target(g, p)
    if t is not None: g.envoy(p, t, amt)


def invest_target(g, p):
    mine = set(g.owned_names(p.pid))
    cands = [n for n in g.adj_owned(p.pid) if g.R[n]['owner'] is not None and g.R[n]['owner'] >= 0 and g.R[n]['owner'] != p.pid
             and n not in p.concessions and not g.at_war(p.pid, g.R[n]['owner'])]
    cands += [n for n in p.routes if g.R[n]['owner'] is not None and g.R[n]['owner'] >= 0 and n not in p.concessions]
    return sorted(cands)[0] if cands else None


def wonder_pick(g, p):
    return max(g.wrow, key=lambda w: (g.wprog[w[0]][p.pid] / w[1], w[2] in g.categories(p), w[0]))


# ---------------------------------------------------------------- covert
def covert_options(g, p, r):
    """Three context-dependent options for a region card's covert mode: (value, kind, target, defence)."""
    w = W(p); opts = []
    bonus = sum((ENH[f][t] or {}).get('intrigue', 0) for f, t in r['enh'])
    # 1. domestic
    agit = [c for c in p.hand + p.discard + p.deck if c.startswith('I:Agitators') or c.startswith('I:Scandal')]
    if agit: opts.append((3.0, 'purge_agitators', None, 7 - bonus))
    elif not g.circles_of(p) and g.turn <= 14: opts.append((1.8, 'seek', None, 6 - bonus))
    else: opts.append((1.0 + 0.5 * (p.plan == 'subvert'), 'counterintel', None, 6 - bonus))
    # 2. foreign, within 2 tiles of this region
    near = set(r['adj']) | {m for n in r['adj'] for m in g.R[n]['adj']}
    rivals = {}
    for n in near:
        o = g.R[n]['owner']
        if o is not None and o >= 0 and o != p.pid: rivals.setdefault(o, []).append(n)
    best = None
    for o, regs in rivals.items():
        d = g.spy_defence(o)
        for n in regs:
            tr = g.R[n]
            if tr['kind'] == 'capital': continue
            claim = n in p.claims
            adjmine = bool(tr['adj'] & set(g.owned_names(p.pid)))
            v = (2.0 + 1.5 * adjmine + 1.0 * claim + 0.5 * g.disp[(n, p.pid)]) * w['covert'] / 3.0
            v -= 0.25 * d
            if best is None or v > best[0]: best = (v, 'incite', n, g.spy_defence(o, tr) - bonus)
    if best: opts.append(best)
    # 3. a third: dossier on an enemy at war, sabotage an army, or steal from a wonder rival
    wars = g.wars_of(p.pid)
    if wars:
        k = wars[0]; o = k[0] if k[1] == p.pid else k[1]
        if o not in p.dossiers: opts.append((2.5, 'dossier', o, g.spy_defence(o) - bonus))
        else: opts.append((2.0, 'sabotage', o, g.spy_defence(o) - bonus))
    elif rivals:
        o = max(rivals, key=lambda o: g.players[o].vp)
        opts.append((2.0 + (2.5 if p.spies >= 3 else 0) * (1 + (p.plan == 'subvert')), 'steal', o, g.spy_defence(o) - bonus))
    return opts[:3]


def covert(g, p, r):
    opts = covert_options(g, p, r)
    if not opts or p.spies < 1: return
    v, kind, tgt, dfn = max(opts, key=lambda o: (o[0], o[1]))
    # commit enough spies for an expected margin of about +2 (d6 + 2 per Spy vs d6 + defence + 2)
    need = dfn + 2 + 2
    k = max(1, min(p.spies, 4, -(-need // 2)))
    if kind == 'steal' and p.spies >= 3: k = max(k, min(4, p.spies) if p.plan == 'subvert' else 3)
    p.spies -= k
    att = g.rng.randint(1, 6) + 2 * k
    if kind in ('purge_agitators', 'counterintel', 'seek'): m = att - (g.rng.randint(1, 6) + dfn - 2)
    else: m = att - (g.rng.randint(1, 6) + dfn + 2)
    g.stats['covert'] += 1; g.stats['covert_spies'] += k; g.stats['covert_' + kind] += 1
    if m >= 5: band = 'great'
    elif m >= 2: band = 'success'
    elif m >= -1: band = 'nothing'
    elif m >= -4: band = 'fail'
    else: band = 'discovered'
    g.stats['covert_band_' + band] += 1
    p.covert_log[band] += 1
    if band in ('great', 'success'):
        p.covert_log['wins'] += 1
        if kind not in ('purge_agitators', 'counterintel', 'seek') and k >= 2:
            p.covert_log['coups'] += 1
            if p.covert_log['coups'] % 2 == 0 and p.covert_log['coups'] <= 8: g.vp(p, 'Intelligence', 1)
    if band in ('nothing', 'success'): p.spies += k - 1
    if band == 'great': p.spies += k
    if band in ('great', 'success'):
        mult = 2 if band == 'great' else 1
        if kind == 'purge_agitators':
            g.remove_issue(p, 'Agitators') or g.remove_issue(p, 'Scandal')
            if mult == 2: g.calm(p, 1)
        elif kind == 'seek':
            g.seek_circle(p, 0.6 * mult, near=sorted(set(g.owned_names(p.pid)) | g.adj_owned(p.pid)))
        elif kind == 'counterintel': p.security_until = g.turn + 2 + mult; p.spies += mult - 1
        elif kind == 'incite':
            tr = g.R[tgt]; o = tr['owner']
            g.disp[(tgt, p.pid)] += 0.7 if mult == 1 else 1.4
            if mult == 2 or g.disp[(tgt, p.pid)] >= 2: g.add_issue(g.players[o], 'Agitators', tgt)
        elif kind == 'dossier': p.dossiers.add(tgt)
        elif kind == 'sabotage':
            for a in g.armies_of(tgt): a['morale'] = max(3, a['morale'] - mult); a['works'] = 0
        elif kind == 'steal':
            q = g.players[tgt]; take = min(q.gold, 3); q.gold -= take; p.gold = min(g.q['gold_cap'], p.gold + take)
            if k >= 3:   # a big network steals plans, not just purses
                best = best_slot_region(g, p)
                if best and mult == 2: g.draft_enhancement(p, best); g.stats['covert_stolen_enh'] += 1
    elif band == 'discovered':
        if tgt is not None and kind not in ('purge_agitators', 'counterintel'):
            o = tgt if isinstance(tgt, int) else g.R[tgt]['owner']
            if o is not None and o >= 0:
                g.set_rel(p.pid, o, min(g.get_rel(p.pid, o) - 2, 3))
                g.players[o].spies = min(g.q['spy_cap'], g.players[o].spies + 1)
        g.add_issue(p, 'Scandal'); g.stats['covert_exposed'] += 1


def is_target(g, p, n):
    r = g.R[n]; o = r['owner']
    if o == p.pid: return False
    if o is not None and o >= 0: return g.turn >= 3 or g.at_war(p.pid, o)
    return r['kind'] in ('kingdom', 'militarist', 'lordship') or (r['kind'] == 'gp' and g.turn >= 7)


def march_step(g, p, a):
    """One step along the shortest path through own or empty land toward the nearest target."""
    start = a['reg']
    if any(is_target(g, p, n) for n in g.R[start]['adj']): return None
    prev = {start: None}; frontier = [start]
    while frontier:
        nxt = []
        for x in frontier:
            for n in sorted(g.R[x]['adj']):
                if n in prev: continue
                prev[n] = x
                if is_target(g, p, n):
                    # walk back to the first step
                    cur = x
                    if cur == start: return None
                    while prev[cur] != start: cur = prev[cur]
                    return cur
                r = g.R[n]
                if r['owner'] == p.pid or (r['owner'] is None and r['kind'] == 'wild'): nxt.append(n)
        frontier = nxt
    return None


def unit_cap(g, p):
    units = sum(len(a['units']) for a in g.armies_of(p.pid))
    ucap = 4 + 3 * (p.focus == 'war' or 'war' in p.secondary) + 2 * bool(g.wars_of(p.pid)) + g.turn // 3
    if g.army_upkeep(p, units + 1) > 0.35 * max(4, p.gold + 6) or p.strain >= 4: ucap = min(ucap, units)
    return units, ucap


def muster_choice(g, p, r):
    """Best (unit, army, value) to raise from region r, or None."""
    units, ucap = unit_cap(g, p)
    if units >= ucap: return None
    w = W(p); atwar = bool(g.wars_of(p.pid))
    ar = g.armies_of(p.pid)
    best = None
    for t in ('Conscripts', 'Grenadiers', 'Artillery', 'Battle Wizards', 'Cuirassiers', 'Jager', 'Uhlans'):
        need = UNIT_GOOD.get(t)
        if need and not any(p.stock[x] > 0 for x in need): continue
        if t == 'Battle Wizards': continue          # wizards are raised by magic users, not muster
        if t == 'Cuirassiers' and 'cavalry' not in p.perks: continue
        for a in ar + [None]:
            if a is not None and len(a['units']) >= ARMY_CAP: continue
            d = 0 if a is None else g.dist(r['name'], a['reg'])
            if d > 6: continue
            cost = UNITS[t] + d
            if cost > g.cur['works'] + max(0, p.gold - 4): continue
            v = UNITS[t] * 0.6 * w['unit'] * (1.6 if atwar else 1.0) - 0.35 * cost + (0.8 if a is not None and atwar else 0) - (1.0 if a is None and ar else 0)
            if best is None or v > best[2]: best = (t, a, v)
    return best if best and best[2] > 0.3 else None


def army_phase(g, p, energy):
    """Each army acts: attack an adjacent target (attack_cost Energy; +1 to storm a fortified one), else move a step (free)."""
    spent = 0
    for a in list(g.armies_of(p.pid)):
        if not a['units']: continue
        t = best_attack(g, p, a) if a.get('rest', -1) < g.turn else None     # an army needs a turn to regroup after a battle
        if t and energy - spent >= g.q['attack_cost']:
            n, ratio, siege = t
            storm = siege and 1.5 <= ratio < 2.4 and energy - spent >= g.q['attack_cost'] + 1 and p.focus == 'war'
            if storm or not siege or ratio >= 2.2 - 0.3 * (p.focus == 'war'):
                spent += g.q['attack_cost'] + (1 if storm else 0)
                g.attack(p, a, n, storm=storm); g.stats['army_attacks'] += 1; a['rest'] = g.turn + 1
                continue
        if p.focus == 'war' or 'war' in p.secondary or g.wars_of(p.pid):
            step = march_step(g, p, a)
            if step: g.move_army(a, step)
    return spent


def best_attack(g, p, a):
    mine = sum(POWER.get(u['t'], 3) * u['hp'] / 10 for u in a['units'])
    best = None
    for n in g.R[a['reg']]['adj']:
        tr = g.R[n]; o = tr['owner']
        if o == p.pid: continue
        if o is None and tr['kind'] not in ('kingdom', 'militarist', 'lordship', 'gp'): continue
        if o is not None and o >= 0 and not g.at_war(p.pid, o):
            if (p.focus != 'war' and not ('war' in p.secondary and g.turn >= 6)) or g.truces.get(g.key(p.pid, o), -1) >= g.turn or len(g.wars_of(p.pid)) >= 1 or g.turn < 4: continue
        if o is None and tr['kind'] in ('kingdom', 'militarist') and p.focus != 'war' and not g.wars_of(p.pid): continue
        if o is None and tr['kind'] == 'gp' and g.turn < 8: continue
        if o is not None and o >= 0:
            d = next((x for x in g.armies_of(o) if x['reg'] == n), None)
            du = d['units'] if d else (tr['garrison'] or [dict(t='Levy', hp=10.0)] * tr['level'] + ([dict(t='Conscripts', hp=10.0)] if 'Fort' in tr['imps'] or tr['kind'] == 'capital' else []))
        else: du = tr['garrison']
        theirs = sum(POWER.get(u['t'], 3) * u['hp'] / 10 for u in du) + 0.1
        siege = 'City' in tr['imps'] or 'Fort' in tr['imps'] or tr['kind'] == 'capital' or tr['rtype'] in ('Fortress City', 'Old Castle')
        ratio = mine / theirs
        if ratio < (1.5 - (0.3 if p.focus == 'war' else 0) + (0.3 if p.focus != 'war' else 0)): continue
        val = ratio + (3 if (o is not None and o >= 0) else 0) + tr['level'] + (2 if n in p.claims else 0) + (4 if tr['kind'] == 'capital' else 0) + min(2, g.unmet_count(p, g.good(tr)))
        if best is None or val > best[0]: best = (val, n, ratio, siege)
    return best and best[1:]


def extra_campaign(g, p):
    t = campaign_target(g, p)
    if t: g.campaign(p, g.R[t[1]['reg']], t[0])


# ---------------------------------------------------------------- end of round
def magic_turn(g, p, phase='post'):
    """Leftover magic users don't keep: spend pairs on rites, best circle first."""
    circ = g.circles_of(p)
    if not circ: return
    door = next((r for r in g.owned(p.pid) if r.get('landmark') == 'The Geometric Sealed Door' and not r.get('opened')), None)
    if door and p.mages >= g.door_cost(p):
        p.mages -= g.door_cost(p); g.stats['mages_spent'] += g.door_cost(p); g.open_door(p, door)
    pref = {'war': ('warcraft', 'ward', 'raise', 'hex', 'ballistics', 'blast', 'assassinate'), 'trade': ('foresee', 'storm', 'transmute'), 'build': ('labour', 'lecture', 'transmute', 'harvest'),
            'explore': ('vision', 'lecture', 'harvest')}.get(p.focus, ())
    issues = sum(1 for c in p.hand + p.discard + p.deck if c.startswith('I:'))
    def val(r):
        k = r['circle']['rite']
        v = 2 + (2 if k in pref else 0)
        if k == 'cure': v += min(3, issues)
        if k == 'harvest' and g.food(p)[0] <= g.food(p)[1]: v += 3
        if k in ('warcraft', 'ward', 'raise', 'hex', 'ballistics', 'blast') and not g.wars_of(p.pid) and p.focus != 'war': v -= 1.5
        if k in ('ballistics', 'blast') and not g.wars_of(p.pid): v -= 1
        if k == 'mindtake' and p.plan == 'subvert': v += 2
        if k in ('smuggle', 'foresee') and p.focus == 'trade': v += 1
        if k == 'glamour': v += sum(1 for x in g.owned(p.pid) if x['restless'] or x['unrest'])
        return v
    MIL = ('warcraft', 'ward', 'raise', 'ballistics', 'blast', 'assassinate')
    if phase == 'pre': circ = [r for r in circ if r['circle']['rite'] in MIL]
    if not circ: return
    def val2(r): return val(r) - g.turb / 15          # a thin Veil makes casters cautious
    while p.mages >= 2:
        r = max(circ, key=lambda r: (val2(r), r['name']))
        if val2(r) <= 0.5: break
        if not g.rite(p, r): break


DEMAND_OK = {
    'gold_renown': lambda g, p, r: p.gold >= 8 and p.renown >= 1,
    'tithe': lambda g, p, r: p.gold >= 7,
    'morale': lambda g, p, r: not g.wars_of(p.pid),
    'wild': lambda g, p, r: r['level'] <= 2 and p.focus != 'build',
    'curse': lambda g, p, r: sum(1 for c in p.hand + p.discard + p.deck if c.startswith('I:')) <= 2,
    'fey': lambda g, p, r: sum(1 for c in p.hand + p.discard + p.deck if c.startswith('I:')) <= 2,
    'luxury': lambda g, p, r: sum(p.stock[x] for x in ('Spice', 'Tea', 'Wine', 'Cloth')) >= 3,
    'renown': lambda g, p, r: p.renown >= 3,
    'sacrifice': lambda g, p, r: sum(len(a['units']) for a in g.armies_of(p.pid)) >= 5,
    'unrest': lambda g, p, r: not g.wars_of(p.pid),
    'contract': lambda g, p, r: p.gold >= 9,
    'bribe': lambda g, p, r: p.gold >= 5,
}


def cs_pick(g, p, k, opts):
    if p.focus == 'war' and p.gold >= 4: return 'mercenaries'
    if p.focus in ('trade', 'build'): return 'trade_deal'
    return 'quest' if 'quest' in opts else opts[0]


def pick_war_measure(g, p, offer):
    """Take the measure that best fits the moment, or decline if nothing is worth its price."""
    w = W(p); short = g.unmet_total(p)
    def val(c):
        cost, e = CARDS[c]
        v = eff_value(g, p, {k: x for k, x in e.items() if k not in ('policy', 'est2', 'sullen', 'seize', 'stock', 'sell_colony', 'bonds', 'ration', 'strain')})
        v += -1.0 * e.get('strain', 0) * (1 + p.strain / 3)
        if 'est2' in e: v += 0.6 * e['est2'][1]
        if e.get('seize'): v += min(4, short) * 0.8
        if e.get('ration') and g.food(p)[0] < g.food(p)[1]: v += 2.5
        if 'stock' in e: v += 2
        if e.get('sell_colony'): v += 2.5 if p.gold < 6 else 0.5
        if e.get('sullen'): v -= 1.2
        if e.get('bonds'): v -= 2.0
        pol = e.get('policy')
        if pol == 'Nationalized Foundries': v += 1.5 + 0.5 * p.strain
        if pol == 'Conscription Act': v += 2.0 if p.focus == 'war' else 0.5
        if pol == 'Total War': v += (2.0 + p.strain * 0.6) if p.focus == 'war' else -1
        return v - cost * 0.4
    best = max(offer, key=lambda c: (val(c), c))
    return best if val(best) > 0.8 else None


def court_circles(g, p):
    for r in sorted(g.circles_of(p, allied=False), key=lambda r: (-r['circle']['favour'], -r['circle']['size'], r['name'])):
        if r['circle']['favour'] >= 2: continue
        if DEMAND_OK[r['circle']['demand']](g, p, r) and g.court(p, r): return


def end_of_round(g, p):
    court_circles(g, p)
    # renown: a domestic currency
    while p.renown >= 3:
        issues = [c for c in p.deck + p.discard if c.startswith('I:')]
        unrest = [r for r in g.owned(p.pid) if r['unrest']]
        if issues and p.renown >= 3:
            p.renown -= 3; g.remove_issue(p); g.stats['renown_cure'] += 1
        elif p.renown >= 6:
            low = min(p.estates, key=lambda e: p.est[e]); p.renown -= 3; g.est_add(p, low, 1.5); g.stats['renown_estate'] += 1
        else: break
    # mobilization: stand down when calm
    if g.wars_of(p.pid) and p.mob == 0 and p.gold >= 4: g.callup(p)
    # gold sinks
    if p.gold >= 14:
        if p.focus == 'war' or g.wars_of(p.pid): g.add_unit(p, 'Conscripts'); p.gold -= 4
    if p.gold >= 10 and g.wrow and not (p.focus == 'war' or g.wars_of(p.pid)):
        wd = wonder_pick(g, p); amt = int(p.gold - 6) // 3; p.gold -= 3 * amt; g.fund_wonder(p, wd, amt)
    # public works contracts: Gold buys a development anywhere at 2 Gold per Work (goods still needed)
    if p.gold >= g.q['contract_at']:
        cands = [r for r in g.owned(p.pid) if r['level'] < 3 and g.dev_ok(p, r)]
        if cands:
            r = max(cands, key=lambda r: (r['level'], r['name']))
            cost = 2 * (4 if r['level'] == 1 else 8)
            if p.gold - cost >= 4:
                gd = g.dev_need(r)
                if gd and p.stock[gd] > 0: p.stock[gd] -= 1
                p.gold -= cost; r['level'] += 1; g.develop(p, r, 'level'); g.stats['contracts'] += 1
    # recruiting agents is a deliberate purchase: 3 Gold each, at most 2 a round
    want = 5 if p.plan == 'subvert' else (1 if g.wars_of(p.pid) else 0)
    k = 0
    while p.spies < want and p.gold >= 7 and k < 2:
        p.gold -= 3; p.spies += 1; k += 1; g.stats['spies_bought'] += 1


def peace_talks(g, k, w):
    a, b = k
    if g.turn - w['start'] < 2: return
    stance = {}
    for x, y in ((a, b), (b, a)):
        px = g.players[x]
        weary = px.strain / 1.5
        diff = w['score'][x] - w['score'][y]
        momentum = 1 if (w['score'][x] - w.get('prev_score', {}).get(x, 0)) > 0 else 0
        lost = sum(1 for n in w['occ'][y] if g.R[n]['owner'] == y)
        gains = sum(1 for n in w['occ'][x] if g.R[n]['owner'] == x)
        s = 2 + diff / 6 - weary * 0.6 + 0.8 * momentum + (0.4 * min(2, lost) if px.strain < 3 else 0) + (0.2 if px.focus == 'war' else 0) + (0.5 if y in px.dossiers else 0) - (0.6 if gains >= 2 else 0)
        s += 0.3 * (px.tier['Crown'] >= 2 or px.tier['Chancery'] >= 2)
        stance[x] = max(0, min(4, round(s)))
    w['prev_score'] = dict(w['score'])
    if g.turn - w['start'] >= 9: stance = {x: min(v, 2) for x, v in stance.items()}
    if stance[a] + stance[b] > 4 and abs(stance[a] - stance[b]) > 0: g.stats['talks_fight_on'] += 1; return
    if stance[a] + stance[b] > 5: g.stats['talks_fight_on'] += 1; return
    # settle: winner keeps what they hold if their stance is at least moderate; reparations by gap
    win = a if w['score'][a] >= w['score'][b] else b; lose = b if win == a else a
    pw, pl = g.players[win], g.players[lose]
    if stance[win] < 2:
        for n in list(w['occ'][win]):
            if g.R[n]['owner'] == win and g.R[n]['prev'] == lose: g.take(pl, n, 'return'); g.stats['returned'] += 1
    else:
        held = sum(1 for n in w['occ'][win] if g.R[n]['owner'] == win)
        if held:
            kk = min(4, held + 1, g.q['goals_cap'] - pw.vp_src['War goals'])
            if kk > 0: g.vp(pw, 'War goals', kk)
            pw.goals += 1
        for n in w['occ'][win]:
            if g.R[n]['owner'] == win: g.R[n]['lean'] = None; g.R[n]['restless'] = False   # ceded by treaty: the old loyalty fades
    rep = max(0, stance[win] - stance[lose]) * 2
    pay = min(pl.gold, rep); pl.gold -= pay; pw.gold = min(g.q['gold_cap'], pw.gold + pay)
    if rep - pay >= 2: g.add_issue(pl, 'Debt Due')
    g.stats['peace'] += 1; g.stats[f'peace_gap_{abs(stance[a] - stance[b])}'] += 1
    for x in (a, b):
        px = g.players[x]
        px.dossiers.discard(b if x == a else a)
    del g.wars[k]; g.truces[k] = g.turn + g.q['truce']
    g.stats['war_len'] += g.turn - w['start']
