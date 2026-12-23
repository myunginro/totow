"""Twilight of the Old World, v0.8 card-driven ruleset: simulator engine (supply ledger, Industry, navies).

A round: every nation takes a turn (draw 5, 3 Energy, play cards; then spend Works), then the
round ends (estates, issues, unrest and defection, routes, mobilization, wars and peace talks,
wonders, award reveals). The game lasts 18 rounds. Bots (bots.py) make every decision.
"""
import random, collections, math, json, os, pickle, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import sim, sim3, world8          # world generation only
from . import battle as B
from .data import *
from . import bots
from . import supply as SU
from .navy import NavyMixin
from .growth import GrowthMixin
from .territories import TerritoryMixin
from .terrain import TerrainMixin, BATTLE as T_BATTLE

Q = dict(rounds=18, hand=5, energy=3, max_energy=4, n_seats=6, spy_cap=6, renown_cap=15, gold_cap=25,
         tree_at=(4, 10, 28), dominion_ms=(12, 15, 18, 22, 26), dev_ms=(4, 7, 11, 15, 20), towns_track=False, territories=True, army_moves=2, expand_per_turn=3, terr_grow=2, conquest_terr=3, expand_terr=3, conquest_inherit=True, terr_sizes={2: 0.2, 3: 0.5, 4: 0.25, 5: 0.05}, partial_enh=1, conquest_mopup=1, whole_out=0.25, terrain=True, attack_from_holding=True, mtn_by_seats=True, held_by_seats=True, coast_rough=1.0, bays=6, peninsulas=3, lake_density=1.0, lake_food=0.5, mp_base=3, attrition=1.0, terrain_expand=0.5, river_food=0.5, river_goods=0.25, mountainousness=1.0, river_density=1.0, colonial_bonus=1, dom_overseas=1.5, pirate_block=3, pirate_skim=0.05, pirate_per_wealth=0.4, dom_hold=3, offer_every=2, petition_every=4, award_reveal=4, issue_cap_per_round=1,
         truce=3, defect_at=3.0, unrest_riot=3,
         wonder_vp=2, relic_vp=(1, 2), import_vp_cap=3, town_vp_cap=5, enh_vp_every=3, enh_vp_cap=4,
         subvert_share=0.0, food_per=5, admin=0.25, admin_sq=0.01, colony_upkeep='gold', colony_gold=1.0, stock_cap=4, spoils=True,
         hybrid=False, market=True, attack_cost=1, held_cap=6, goals_cap=6, conc_cap=3, contract_at=14, navy=True, raid_cost=1, basket_mult={'Grain': 0.6, 'Gold': 0.85}, export_factor=0.32, turb_scale=160, breach_at=30, turb_decay=0.8)


SHAPE_KEYS = ('coast_rough', 'bays', 'peninsulas')


def load_world(seed, n, q=None):
    base = dict(sim.PARAMS_BASE); base.update(sim3.GEN_DEFAULTS); sim.P.clear(); sim.P.update(base)
    wp = dict(world8.W8_DEFAULTS)
    for k in SHAPE_KEYS:
        if q and q.get(k): wp[k] = q[k]
    key = os.path.join(os.path.dirname(HERE), f'worlds/{n}_{seed}_{abs(hash(json.dumps(wp, sort_keys=True))) % 10**8}.pkl')
    if os.path.exists(key):
        with open(key, 'rb') as f: return pickle.load(f)
    w = world8.gen_world8(random.Random(seed * 7919 + 13 + n), n, wp)
    try:
        with open(key, 'wb') as f: pickle.dump(w, f)
    except OSError: pass
    return w


for _n, _d in NATIONAL_LAND.items():
    _s = dict(B.STATS[_d['base']])
    for _k, _m in _d['mods'].items(): _s[_k] = _s[_k] * _m
    B.STATS[_n] = _s
    UNITS.setdefault(_n, UNITS.get(_d['base'], 3))


class Player:
    def __init__(self, pid, civ, focus):
        self.pid, self.civ, self.focus = pid, civ, focus
        self.plan = focus
        N = NATIONS[civ]
        self.estates = tuple(N['estates']); self.favoured = tuple(N['favoured']); self.unique = N['unique']; self.perks = set(N['perks'])
        self.deck, self.hand, self.discard = [], [], []
        self.gold, self.renown, self.spies, self.vp, self.discovery = 6, 0, 1, 0, 0
        self.vp_src = collections.Counter()
        self.est = collections.Counter(); self.stand = collections.Counter(); self.tier = collections.Counter()
        self.mob = 0; self.prepare = 0; self.fourth = set(); self.first_four = None
        self.routes = {}            # foreign region -> mode
        self.concessions = []
        self.claims = {}            # region -> (holder, until)
        self.known_awards = []; self.petitions = []
        self.dossiers = set(); self.security_until = -1
        self.imports_seen = set(); self.import_vp = 0; self.towns_vp = set(); self.enh_vp = 0
        self.held_credit = set(); self.bwins = 0; self.goals = 0; self.last_war = 0
        self.issue_log = 0; self.covert_log = collections.Counter()
        self.surged = False; self.wonders = []; self.legends = 0; self.trade_ms = set(); self.conc_vp = 0; self.subs = 0; self.surplus = collections.Counter(); self.stock = collections.Counter({'Grain': 2}); self.ledger = None; self.secondary = ()
        self.orders = collections.Counter(); self.export_bonus = 0; self.seen_price = dict(PRICE)
        self.mages = 0; self.policies = set(); self.temp_store = 0; self.overflow_last = 0
        self.foresee = False; self.wiz_discount = False; self.bonus_works = 0
        self.ballistics = False; self.blast = False; self.pentagramaticon = False; self.hedge = 0; self.legacy = False
        self.magic_round = 0; self.cs_cool = {}; self.cs_quests = []
        self.steel_short = False; self.fuel_short = False; self.front_frac = {}; self.route_f = {}; self.blockaded = False
        self.bonds = []; self.ration_until = -1; self.last_offer = -9
        self.contact_t = None; self.sea_contact_t = None


def i_ok(r, f, t):
    return not (r.get('dormant') and any(r['enh'][i] == (f, t) for i in r['dormant']))


class Game(NavyMixin, GrowthMixin, TerritoryMixin, TerrainMixin):
    def __init__(self, seed, params=None):
        self.q = dict(Q); self.q.update(params or {})
        self.rng = random.Random(seed); self.seed = seed
        self.n = self.q['n_seats']
        self.world = load_world(seed, self.n, self.q)
        self.R = self.world['R']
        self.stats = collections.Counter()
        self.turn = 0
        civs = self.rng.sample(sorted(NATIONS), self.n)
        foci = list(FOCI) * 2 + list(FOCI)
        self.rng.shuffle(foci)
        self.players = [Player(i, civs[i], foci[i]) for i in range(self.n)]
        k = int(round(self.q['subvert_share'] * self.n))
        for p in self.rng.sample(self.players, k): p.plan = 'subvert'
        if self.q['hybrid']:
            for p in self.players:
                n2 = self.rng.choice((0, 1, 2, 3))
                p.secondary = tuple(self.rng.sample([f for f in FOCI if f != p.focus], n2))
        self.rel = collections.defaultdict(lambda: 5)          # (a, b) sorted for players; (pid, minor) for city-states
        self.wars = {}; self.truces = {}; self.pentagramaticon_taken = False
        self.turb = 0.0; self.turb_log = []
        self.disp = collections.Counter()                       # (region, pid) -> disposition toward pid
        self.armies = []
        self.price = dict(PRICE)
        self.clearing = {gd: PRICE[gd] for gd in PRICE}
        self._fleet_epoch = 0; self._lost = 0.0; self.firsts = {}
        self.init_regions()
        if self.q.get('territories'): self.init_territories()
        if self.q.get('territories') and self.q.get('terrain'): self.init_terrain()
        self.init_players(); self.init_circles()
        self.init_navy(); self.init_growth()
        wild = sorted((r for r in self.R.values() if r['owner'] is None and r['kind'] == 'wild' and not r['far']), key=lambda r: r['name'])
        for lm, r in zip(sorted(LANDMARKS), self.rng.sample(wild, min(len(wild), len(LANDMARKS)))):
            r['landmark'] = lm
            if lm == 'The Hole into the Dark' and not r.get('circle'):
                r['circle'] = dict(name='Mind Takers', favour=0, revealed=False, **CIRCLES['Mind Takers'])
        for r in self.R.values():
            lst = list(WANTS[r['tag']]); self.rng.shuffle(lst); r['want_order'] = lst; r['unmet'] = 0; r['content'] = True; r['dormant'] = set()
            r['lean'] = None
            if r['owner'] is not None:
                fo = sorted({self.R[n]['owner'] for n in r['adj']} - {None, r['owner']}, key=str)
                fm = sorted({self.R[n]['npc'] for n in r['adj'] if self.R[n]['owner'] is None and self.R[n]['kind'] in ('kingdom', 'militarist') and self.R[n]['npc']})
                if fo or fm: r['lean'] = self.rng.choice(fo + fm)
        deck = list(WONDERS); self.rng.shuffle(deck)
        self.wdeck = deck; self.wrow = [self.wdeck.pop() for _ in range(3)]; self.wprog = collections.defaultdict(collections.Counter)
        ka = {4: 4, 5: 5, 6: 5, 7: 6, 8: 6}.get(self.n, 5)
        self.award_set = self.rng.sample(sorted(AWARDS), ka)
        order = list(self.award_set); self.rng.shuffle(order)
        for i, p in enumerate(self.players): p.known_awards = [order[i % ka]]

    # ------------------------------------------------------------------ setup
    def init_regions(self):
        for name, r in self.R.items():
            r['level'] = 1; r['imps'] = set(); r['enh'] = []; r['unrest'] = False; r['unrest_t'] = 0; r['restless'] = False
            r['conq'] = None; r['prev'] = None; r['garrison'] = []; r['rail'] = False
            if r['kind'] == 'capital': r['rtype'] = 'Residenz'; r['level'] = 2
            elif r['kind'] == 'wild' and r.get('far') and self.rng.random() < 0.7:
                r['rtype'] = self.rng.choice(['Spice Coast', 'Tea Hills', 'Rubber Forest', 'Spice Coast', 'Tea Hills', 'Vineyard Hills'])
            elif r['kind'] == 'wild': r['rtype'] = self.rng.choice(RTYPES[r['feat']] + WILD_EXTRA)
            else: r['rtype'] = self.rng.choice(RTYPES[r['feat']])
            r['tag'] = TAG[r['rtype']]
            if r['kind'] == 'gp': r['level'] = 2; r['garrison'] = [dict(t='Conscripts', hp=10.0) for _ in range(3)] + [dict(t='Grenadiers', hp=10.0)]
            elif r['kind'] in ('kingdom', 'militarist'):
                r['level'] = 2 if r.get('seat') else 1
                r['garrison'] = [dict(t='Conscripts', hp=10.0), dict(t='Conscripts', hp=10.0), dict(t='Levy', hp=10.0)] + ([dict(t='Jager', hp=10.0)] if r['kind'] == 'militarist' else [])
            elif r['kind'] == 'lordship': r['garrison'] = [dict(t='Levy', hp=10.0), dict(t='Levy', hp=10.0)]
        self.minors = sorted(set(r['npc'] for r in self.R.values() if r['kind'] in ('kingdom', 'militarist') and r['npc']))

    def init_players(self):
        for p in self.players:
            seat = self.world['seats'][p.pid]
            cap = f'{seat} Capital'; p.capital = cap
            self.R[cap]['owner'] = p.pid
            home = [r['name'] for r in self.R.values() if r['prov'] in (f'{seat} Farmland', f'{seat} Coal', f'{seat} Oil', f'{seat} Port', f'{seat} City', f'{seat} Cathedral', f'{seat} Spice') or (r['kind'] == 'lordship' and r['name'].startswith(seat + ' '))]
            for h in home[:2]:
                self.R[h]['owner'] = p.pid; self.R[h]['garrison'] = []
            for t in NATIONS[p.civ]['tags'][:1]:
                cands = [n for n in home[:2]]
                if cands:
                    r = self.R[cands[0]]
                    opts = [rt for rt, tg in TAG.items() if tg == t and rt != 'Residenz']
                    if opts: r['rtype'] = self.rng.choice(sorted(opts)); r['tag'] = t
            p.deck = ['R:' + n for n in self.owned_names(p.pid)] + ['S:' + NATIONS[p.civ]['sig'], 'C:Ministry', 'C:Ministry', 'C:Call-up']
            self.rng.shuffle(p.deck)
            self.armies.append(dict(owner=p.pid, reg=cap, units=[dict(t='Conscripts', hp=10.0), dict(t='Conscripts', hp=10.0), dict(t='Levy', hp=10.0)],
                                    morale=7, works=0, last=cap))
            for e in p.estates: p.est[e] = 0.5
            for k in self.minors: self.rel[(p.pid, k)] = 4

    # ------------------------------------------------------------------ helpers
    def owned(self, pid): return [r for r in self.R.values() if r['owner'] == pid]
    def owned_names(self, pid): return sorted(r['name'] for r in self.R.values() if r['owner'] == pid)
    def armies_of(self, pid):
        if self.q.get('territories'): self.t_sync()
        return [a for a in self.armies if a['owner'] == pid and a['units']]
    def key(self, a, b): return (min(a, b), max(a, b))
    def get_rel(self, a, b):
        return self.rel[self.key(a, b)] if isinstance(b, int) else self.rel[(a, b)]
    def set_rel(self, a, b, v):
        v = max(1, min(10, v))
        if isinstance(b, int): self.rel[self.key(a, b)] = v
        else: self.rel[(a, b)] = v
    def at_war(self, a, b): return self.key(a, b) in self.wars
    def wars_of(self, pid): return [k for k in self.wars if pid in k]
    def good(self, r): return GOOD.get(r['rtype'])
    def adj_owned(self, pid):
        mine = {r['name'] for r in self.owned(pid)}
        return {n for m in mine for n in self.R[m]['adj']} - mine

    def categories(self, p):
        cats = set(['Provisions'])        # the capital's farms
        for r in self.owned(p.pid):
            g = self.good(r)
            if g: cats |= set(CATEGORY[g])
            for fam, t in r['enh']:
                eff = ENH[fam][t] or {}
                if eff.get('second_cat'): cats |= {'Materiel', 'Luxuries'} if r['tag'] in ('Industrial', 'Mercantile') else {'Provisions', 'Luxuries'}
        cats |= self.imports(p)
        if "Philosopher's Foundry" in p.wonders: cats |= {'Materiel', 'Fuel', 'Provisions'}
        return cats

    def imports(self, p):
        c = set()
        for rn in p.routes:
            g = self.good(self.R[rn])
            if g: c |= set(CATEGORY[g])
        return c

    def security(self, pid, r=None):
        p = self.players[pid]
        s = 1 + (1 if 'Chancery' in p.estates else 0) + (2 if p.tier['Chancery'] >= 3 else 0) + (1 if p.security_until >= self.turn else 0)
        if r is not None:
            if any(a['reg'] == r['name'] for a in self.armies_of(pid)): s += 1
            if 'Fort' in r['imps'] or 'City' in r['imps']: s += 1
            if r['kind'] == 'capital': s += 2
        return s

    def spy_defence(self, pid, r=None):
        return self.players[pid].spies // 2 + self.security(pid, r)

    def vp(self, p, src, x):
        if x: p.vp += x; p.vp_src[src] += x; self.stats['vp_' + src] += x

    def est_add(self, p, e, x):
        if e in p.estates:
            p.est[e] += x
            if x > 0: p.stand[e] += x

    def add_issue(self, p, name, where=None):
        card = 'I:' + name + ('@' + where if where else '')
        p.discard.append(card); p.issue_log += 1
        self.stats['issue_' + name] += 1; self.stats['issues'] += 1

    def remove_issue(self, p, name_prefix=None, prefer=None):
        for pile in (p.hand, p.discard, p.deck):
            for c in list(pile):
                if c.startswith('I:') and (name_prefix is None or c[2:].startswith(name_prefix)):
                    pile.remove(c); self.stats['issue_cured'] += 1; return True
        return False

    # ------------------------------------------------------------------ deck
    def draw(self, p, k):
        for _ in range(k):
            if not p.deck:
                if not p.discard: return
                p.deck = p.discard; p.discard = []; self.rng.shuffle(p.deck); self.stats['shuffles'] += 1
            p.hand.append(p.deck.pop())

    def recall(self, p):
        p.deck += p.discard; p.discard = []; self.rng.shuffle(p.deck)

    def card_cost(self, p, c, mode):
        if c.startswith('R:'):
            r = self.R.get(c[2:])
            if r is None or r['owner'] != p.pid: return None
            cost = 0 if any((ENH[f][t] or {}).get('free') for f, t in r['enh']) else 1
            if r['restless']: cost += 1
            if any(h.startswith('I:Strike') for h in p.hand) and r['tag'] == 'Industrial': cost += 1
            if mode in ('envoy', 'invest', 'covert') and any(h.startswith('I:Scandal') for h in p.hand): cost += 1
            return cost
        if c.startswith('C:'): return CARDS[c[2:]][0]
        if c.startswith('S:'): return 1
        if c.startswith('I:'):
            nm = c[2:].split('@')[0]
            if nm == 'Debt Due': return 0 if p.gold >= 3 else None
            return None
        return None

    # ------------------------------------------------------------------ the round
    def run(self):
        while self.turn < self.q['rounds']:
            self.turn += 1
            order = list(range(self.n)); r0 = (self.turn - 1) % self.n
            order = order[r0:] + order[:r0]
            for pid in order: self.take_turn(self.players[pid])
            self.end_round()
        self.final_scoring()
        return self

    def energy_max(self, p):
        e = self.q['energy']
        if p.fourth: e += 1
        return min(self.q['max_energy'], e)

    def take_turn(self, p):
        if not self.owned(p.pid): self.stats['eliminated_turns'] += 1; return
        p.surged = False
        n = self.q['hand'] + p.prepare + (1 if p.tier['Academy'] >= (1 if 'scholars' in p.perks else 3) else 0) + (1 if 'Great Orrery' in p.wonders else 0)
        p.prepare = 0
        self.draw(p, max(0, n - len(p.hand)))
        energy = self.energy_max(p)
        if energy >= 4 and p.first_four is None: p.first_four = self.turn
        p.mages = self.mage_cap(p) + p.hedge; p.hedge = 0; p.wiz_discount = False; p.ballistics = False
        bw, p.bonus_works = p.bonus_works, 0
        self.cur = dict(works=self.passive_works(p) + bw, orders=[], conquered=False, plays=0, provisions_played=False, energy_peak=energy)
        if self.wars_of(p.pid): bots.magic_turn(self, p, phase='pre')
        energy -= bots.army_phase(self, p, energy)
        if self.q['navy']: energy -= bots.fleet_phase(self, p, energy)
        bots.play_hand(self, p, energy)
        bots.spend_works(self, p)
        bots.magic_turn(self, p)
        # end of turn: issues that bite, then discard (Retain stays)
        keep = []
        for c in p.hand:
            if c.startswith('I:'):
                nm = c[2:].split('@')[0]
                where = c.split('@')[1] if '@' in c else None
                if nm == 'Bread Riots' and (self.cur['provisions_played'] or 'Provisions' in self.imports(p)):
                    self.stats['issue_cured'] += 1; continue
                if nm == 'Bread Riots': self.est_add(p, 'Workers', -0.5)
                if nm == 'Mutiny':
                    for a in self.armies_of(p.pid): a['morale'] = max(3, a['morale'] - 1)
                if nm == 'Fey Debt': p.gold = max(0, p.gold - 1)
                if nm == 'Agitators' and where and self.R[where]['owner'] == p.pid: self.set_unrest(self.R[where], True)
                if nm == 'Magical Incident' and where and self.R[where]['owner'] == p.pid: self.R[where]['restless'] = True
                if nm == 'Demonic Breach' and where:
                    rr = self.R[where]
                    if rr['owner'] != p.pid: self.stats['issue_cured'] += 1; continue
                    if any(a['reg'] == where and len(a['units']) >= 3 for a in self.armies_of(p.pid)):   # an army banishes it
                        for a in self.armies_of(p.pid):
                            if a['reg'] == where and a['units']: a['units'].pop(); break
                        self.stats['breach_banished'] += 1; continue
                    self.set_unrest(rr, True)
                if ISSUES[nm]['retain']: keep.append(c); continue
            if c.startswith('C:') and c[2:] in CARDS and CARDS[c[2:]][1].get('retain'): keep.append(c); continue
            p.discard.append(c)
        p.hand = keep

    def passive_works(self, p):
        w = 0
        for r in self.owned(p.pid):
            if r['unrest'] or r.get('cut_off'): continue
            w += (0.5 * r['level'] + (0.5 if r.get('content') else 0)) * self.link(p, r['name'])
            if p.tier['Industrialists'] >= 3 and r['tag'] == 'Industrial': w += 1
        if p.tier['Workers'] >= 3: w += 2
        return int(w * self.efficiency(p))

    # ------------------------------------------------------------------ playing cards
    def play(self, p, c, mode, arg=None):
        """Resolve one card play. The bot has already checked the cost."""
        p.hand.remove(c)
        exhaust = False
        self.stats['play_' + mode] += 1; self.cur['plays'] += 1
        if c.startswith('R:'):
            r = self.R[c[2:]]
            self.apply_enh(p, r, mode)
            for e in TAG_ESTATES.get(r['tag'], ()):
                if e in p.estates: self.est_add(p, e, 0.4); break
            if mode == 'order':
                self.cur['works'] += r['level'] + 1 + (2 if 'ind_levelup' in p.perks and r['tag'] == 'Industrial' else 0); self.cur['orders'].append(r['name'])
                if 'Provisions' in CATEGORY.get(self.good(r) or '', ()): self.cur['provisions_played'] = True
            elif mode == 'sig': self.do_sig(p, r)
            elif mode == 'sell': self.do_sell(p, r)
            elif mode == 'covert': bots.covert(self, p, r)
            elif mode == 'muster': self.muster(p, r, arg[0], arg[1])
            elif mode == 'commission': self.commission(p, r, arg[0], arg[1])
            elif mode == 'expedition': self.expedition(p, free=any((ENH[f][t] or {}).get('expedition_free') for f, t in r['enh']))
            elif mode == 'envoy': self.envoy(p, arg)
            elif mode == 'invest': self.invest(p, arg)
            elif mode == 'patronage': self.patronage(p, r)
            elif mode == 'route': self.open_route(p)
            elif mode == 'expand': self.expand(p, r, arg)
            elif mode == 'voyage': self.launch_voyage(p, r, arg[0], arg[1])
        elif c.startswith('C:'):
            exhaust = self.do_effects(p, CARDS[c[2:]][1])
            if c[2:] == 'Call-up' or c[2:] == 'Forced March': pass
        elif c.startswith('S:'):
            self.do_effects(p, SIGNATURE[c[2:]])
        elif c.startswith('I:'):
            nm = c[2:].split('@')[0]
            if nm == 'Debt Due': p.gold -= 3; self.stats['issue_cured'] += 1
            return
        if not exhaust: p.discard.append(c)
        else: self.stats['exhausted'] += 1

    def dev_need(self, r):
        """The good the region's next development step needs (level 2, level 3, then City)."""
        if r['level'] < 2:
            if self.q.get('terrain') and self.q.get('territories') and self.heart_terrain(r) in ('mountains', 'hills') and r['rtype'] == 'Mountain Pass': return 'Steel'
            return None          # tier 2 needs only Works
        if r.get('druid_ward'): return 'Forbidden'      # the druids forbid it
        o = r['owner']
        if o is not None and o >= 0 and r['level'] == 2:
            pk = self.players[o].perks
            if 'ascetic' in pk and r['tag'] in ('Pious', 'Capital', 'Frontier'): return None
            if 'foundry_supply' in pk and r['tag'] in ('Industrial', 'Capital'): return None
        return r['want_order'][0 if r['level'] == 2 else 1]     # tier 3, then a City

    def dev_ok(self, p, r):
        if r['level'] < 3 and r['level'] >= self.level_cap(r): return False
        gd = self.dev_need(r)
        if gd == 'Forbidden': return False
        return gd is None or p.stock[gd] > 0 or p.subs > 0

    def wants(self, r):
        """Development wants (level 2, level 3, City take the region's list in order), improvement wants, enhancement inputs."""
        dev = []
        imp = [IMP_WANT[i] for i in sorted(r['imps']) if i in IMP_WANT] + (['Fuel'] if r['rail'] else [])
        enh, seen = [], {}
        for i, (f, t) in enumerate(r['enh']):
            gd = ENH_INPUT.get(f)
            if t >= 1 and gd:
                if gd in seen: seen[gd].append(i)     # one shipment feeds every enhancement in the region that uses it
                else: seen[gd] = [i]; enh.append((i, gd))
        r['_enh_groups'] = seen
        return dev + imp, enh

    def apply_enh(self, p, r, mode):
        for i, (fam, t) in enumerate(r['enh']):
            if i in r.get('dormant', ()): self.stats['enh_dormant_play'] += 1; continue
            if fam in ('arcane', 'free') and t >= 1:
                if p.mages <= 0: self.stats['enh_no_mage'] += 1; continue
                p.mages -= 1; self.stats['mages_spent'] += 1; self.stats['mages_enh'] += 1; self.magic_use(p, 'arcane', r['name'])
            eff = ENH[fam][t] or {}
            self.do_effects(p, {k: v for k, v in eff.items() if k in ('works', 'gold', 'draw', 'prepare', 'cycle', 'recall', 'spies', 'renown', 'calm', 'purge', 'energy', 'unit', 'war_unit', 'gold_per_route')}, region=r)
            if eff.get('entrench'):
                for a in self.armies_of(p.pid):
                    if a['reg'] == r['name']: a['works'] = min(2, a['works'] + eff['entrench'])
            if eff.get('free_callup') and self.wars_of(p.pid): self.callup(p, free=True)

    def do_effects(self, p, e, region=None):
        gc = self.q['gold_cap']; atwar = bool(self.wars_of(p.pid))
        if 'gold' in e: p.gold = max(0, min(gc, p.gold + e['gold']))
        if 'works' in e: self.cur['works'] += e['works']
        if 'gold_per_route' in e: p.gold = min(gc, p.gold + e['gold_per_route'] * min(4, len(p.routes)))
        if 'peace_gold' in e and not atwar: p.gold = min(gc, p.gold + e['peace_gold'])
        if 'war_unit' in e and atwar: self.add_unit(p, e['war_unit'])
        elif 'peace_unit' in e and not atwar: self.add_unit(p, e['peace_unit'])
        if 'unit' in e: self.add_unit(p, e['unit'], region)
        if 'unit2' in e: self.add_unit(p, e['unit2']); self.add_unit(p, e['unit2'])
        if 'draw' in e: self.draw(p, e['draw'])
        if 'prepare' in e: p.prepare += e['prepare']
        if 'cycle' in e: bots.cycle(self, p, e['cycle'])
        if 'recall' in e: self.recall(p)
        if 'spies' in e: p.spies = min(self.q['spy_cap'], p.spies + e['spies']); self.stats['spies_gained'] += e['spies']
        if 'renown' in e: p.renown = max(0, min(self.q['renown_cap'], p.renown + e['renown']))
        if 'calm' in e: self.calm(p, e['calm'])
        if 'purge' in e:
            for _ in range(e['purge']):
                if self.remove_issue(p): self.stats['purged'] += 1
        if 'cure' in e: self.remove_issue(p, e['cure'])
        if 'energy' in e and not p.surged:
            p.surged = True; self.cur['bonus_energy'] = self.cur.get('bonus_energy', 0) + e['energy']; self.stats['surge'] += 1
        if 'est' in e: self.est_add(p, e['est'][0], e['est'][1])
        if 'est_low' in e and p.estates:
            low = min(p.estates, key=lambda x: p.est[x]); self.est_add(p, low, 1.0)
        if 'envoy' in e: self.envoy(p, None, e['envoy'])
        if 'court' in e: bots.court_best(self, p, e['court'])
        if 'settle' in e: self.settle(p)
        if 'route_slot' in e: p.extra_slots = min(2, getattr(p, 'extra_slots', 0) + e['route_slot'])     # at most two royal charters
        if 'route' in e: self.open_route(p)
        if 'invest' in e: self.invest(p, None)
        if 'rail' in e: self.cur['rail_free'] = self.cur.get('rail_free', 0) + 1
        if 'pontoon' in e: p.pontoon_t = self.turn; self.stats['pontoons'] += 1
        if 'alpine' in e: p.alpine_t = self.turn; self.stats['alpine'] += 1
        if 'road' in e and self.q.get('terrain'):
            mine = [r for r in self.owned(p.pid) if 'Road' not in r['imps']]
            # roads go where armies march: holdings bordering other nations, rough ones first
            def need(r):
                border = sum(1 for n in r['adj'] if self.R[n]['owner'] not in (None, p.pid))
                return (border, sum(1 for t in r['terr'] if self.TT.get(t) in ('forest', 'hills', 'marsh', 'jungle')), r['name'])
            for r in sorted(mine, key=need, reverse=True)[:e['road']]:
                r['imps'].add('Road'); self.stats['roads'] += 1
        if 'expedition' in e: self.expedition(p, free=True)
        if 'college' in e: self.cur['college_disc'] = 2
        if 'drill' in e:
            for a in self.armies_of(p.pid):
                a['morale'] = max(a['morale'], 8)
                for u in a['units']: u['hp'] = min(10.0, u['hp'] + 2)
        if 'campaign' in e: bots.extra_campaign(self, p)
        if 'callup' in e: self.callup(p)
        if 'security' in e: p.security_until = self.turn + 2
        if 'levelup' in e: bots.free_levelup(self, p)
        if 'subs' in e: p.subs += e['subs']; self.stats['subs_gained'] += e['subs']
        if 'seek_circle' in e: self.seek_circle(p, 0.5); self.stats['seek_card'] += 1
        if 'mamluks' in e: self.add_unit(p, 'Mamluks'); self.add_unit(p, 'Mamluks'); self.stats['mamluks'] += 1
        if 'giant' in e: self.add_unit(p, 'Giant'); self.stats['giants'] += 1
        if 'policy' in e and e['policy'] not in p.policies: p.policies.add(e['policy']); self.stats['policies'] += 1
        if 'market' in e: p.export_bonus += e['market']
        if 'est2' in e: self.est_add(p, e['est2'][0], e['est2'][1])
        if 'bonds' in e: p.bonds.append(self.turn + 4); self.stats['bonds'] += 1
        if 'ration' in e: p.ration_until = self.turn
        if 'rally' in e:
            for a in self.armies_of(p.pid): a['morale'] = min(10, a['morale'] + e['rally'])
        if 'seize' in e:
            for gd in sorted(PRICE):
                if self.unmet_count(p, gd) > 0: p.stock[gd] += e['seize']
            self.stats['seized'] += 1
        if 'sullen' in e:
            rs = [r for r in self.owned(p.pid) if r['kind'] != 'capital' and not r['restless']]
            if rs: rs[0]['restless'] = True
        if 'stock' in e:
            for gd, k in e['stock'].items(): p.stock[gd] += k
        if 'sell_colony' in e:
            far = sorted((self.R[n] for n in self.overseas(p)), key=lambda r: (r['level'], r['name']))
            if far:
                r = far[0]; r['owner'] = None; r['garrison'] = [dict(t='Levy', hp=10.0)]
                for pile in (p.deck, p.hand, p.discard):
                    if 'R:' + r['name'] in pile: pile.remove('R:' + r['name'])
                p.gold = min(self.q['gold_cap'], p.gold + 8 + 2 * r['level']); self.stats['colonies_sold'] += 1
        if 'temp_store' in e: p.temp_store += e['temp_store']; self.stats['temp_store'] += 1
        if 'transmute' in e and False:      # one-way: Aether can stand in for anything, never the reverse
            p.subs += 1; self.stats['subs_gained'] += 1
        if 'requisition' in e and any(any(self.R[n]['owner'] == p.pid for n in w['occ'][p.pid]) for k, w in self.wars.items() if p.pid in k):
            p.subs += e['requisition']; self.stats['subs_gained'] += e['requisition']
        if 'sell_best' in e: p.export_bonus += e['sell_best']
        if 'calm' not in e and 'calm' in e: pass
        return bool(e.get('exhaust'))

    def add_unit(self, p, t, region=None):
        ar = self.armies_of(p.pid)
        a = None
        if region is not None:
            a = next((x for x in ar if x['reg'] == region['name']), None)
        if a is None and ar:
            a = min(ar, key=lambda x: len(x['units']))
            if len(a['units']) >= ARMY_CAP: a = None          # every army is full: raise a new one at home
        if a is None:
            a = dict(owner=p.pid, reg=p.capital if self.R[p.capital]['owner'] == p.pid else (self.owned_names(p.pid) or [None])[0], units=[], morale=7, works=0, last=None)
            if a['reg'] is None: return
            self.armies.append(a)
        if len(a['units']) < ARMY_CAP: a['units'].append(dict(t=t, hp=10.0)); self.stats['units_raised'] += 1

    def _unused_army_upkeep(self, p, n):
        """Gold upkeep grows with the square of the standing army: skirmish forces are cheap,
        continental hosts need an endgame economy. Mobilization multiplies it."""
        q = self.q
        base = q['up_lin'] * n + q['up_sq'] * n * n
        return base * q['mob_mult'][p.mob] * (0.5 if 'free_legends' in p.perks else 1)

    def calm(self, p, k):
        for r in sorted([r for r in self.owned(p.pid) if r['unrest'] or r['restless']], key=lambda r: (-r['level'], r['name']))[:k]:
            r['unrest'] = False; r['restless'] = False; self.stats['calmed'] += 1

    def set_unrest(self, r, on):
        if on and not r['unrest']:
            r['unrest'] = True; r['unrest_t'] = self.turn; self.stats['unrest_new'] += 1
            self.check_defection(r)
        elif not on: r['unrest'] = False

    def do_sig(self, p, r):
        kind, amt = SIG.get(r['rtype'], ('gold', 1))
        gc = self.q['gold_cap']
        if kind == 'gold': p.gold = min(gc, p.gold + amt + r['level'] - 1)
        elif kind == 'gold_rel':
            p.gold = min(gc, p.gold + amt)
            if self.minors:
                k = max(self.minors, key=lambda k: (self.get_rel(p.pid, k) if self.get_rel(p.pid, k) < 9 else -1, k)); self.set_rel(p.pid, k, self.get_rel(p.pid, k) + 1)
        elif kind == 'draw': self.draw(p, amt)
        elif kind == 'unit': self.add_unit(p, amt, r)
        elif kind == 'recall': self.recall(p)
        elif kind == 'sell': self.do_sell(p, r, mult=amt)
        elif kind == 'renown': p.renown = min(self.q['renown_cap'], p.renown + amt + (1 if r['level'] >= 3 else 0))
        elif kind == 'works': self.cur['works'] += amt + r['level']
        elif kind == 'calm': self.calm(p, amt)
        elif kind == 'settle': self.settle(p)
        elif kind == 'route': self.open_route(p)
        elif kind == 'purge':
            if self.remove_issue(p): self.stats['purged'] += 1
            self.est_add(p, 'Clergy', 0.5)

    def do_sell(self, p, r, mult=1):
        """Sell mode no longer conjures Gold: it opens extra export capacity this round (a market day)."""
        p.export_bonus += 1 + (r['level'] >= 3) + (mult >= 2)
        self.stats['sales'] += 1
        self.est_add(p, 'Merchants', 0.3)

    # ------------------------------------------------------------------ the world market (v0.7g)
    # Exports are capped by capacity: 1 home market + 1 per land route + 2 per sea route (+ market days).
    # Orders are placed blind: each good's clearing price depends on a hidden demand level that drifts,
    # on occasional shocks, and on how much every nation dumps on the market that round.
    def export_capacity(self, p):
        cap = int(sum(getattr(p, 'route_f', {}).get(rn, 1.0) for rn in p.routes) + 0.5) + p.export_bonus      # you sell along safe routes
        if p.tier['Merchants'] >= 3: cap += 2
        if 'silver' in p.perks: cap += 1
        return cap

    def market_clear(self):
        """Price per good = base x (world demand / goods offered). Each nation's demand is what its ledger drew
        (and went short of) last round, weighted by how much it trades (0.5 + 0.25 per route)."""
        offered = collections.Counter(); wanted = collections.Counter()
        for p in self.players:
            for gd, k in p.orders.items(): offered[gd] += k
            if p.ledger:
                wgt = 0.5 + 0.25 * len(p.routes)
                for gd, cats in p.ledger['demand'].items():
                    if gd in PRICE: wanted[gd] += wgt * sum(cats.values())
            for pt in p.petitions:
                if pt['kind'] == 'deliver': wanted[pt['good']] += 0.5 * pt['need']
        for gd in PRICE:
            ratio = (wanted[gd] / self.n + 1) / (offered[gd] / self.n + 1)
            self.clearing[gd] = max(0.5, round(self.q['export_factor'] * PRICE[gd] * min(2.0, max(0.4, ratio ** 0.5)), 1))
            self.stats['wanted_' + gd] += wanted[gd]
        for p in self.players:
            for gd, k in p.orders.items():
                if not k: continue
                gold = k * self.clearing[gd] + (k if 'silver' in p.perks and gd in ('Fuel', 'Steel') else 0)
                if p.foresee: gold *= 1.25
                p.gold = min(self.q['gold_cap'], p.gold + gold); p.stock[gd] -= k
                self.stats['export_' + gd] += k; self.stats['export_gold'] += gold; self.stats['exports'] += k
                self.est_add(p, 'Merchants', 0.1 * k)
            p.orders = collections.Counter(); p.export_bonus = 0; p.foresee = False
            p.seen_price = dict(self.clearing)

    # ------------------------------------------------------------------ warehousing
    def warehouse(self, p, gd):
        cap = self.q['stock_cap'] + p.temp_store
        for pol in p.policies:
            eff = POLICIES[pol]; cap += eff.get('all', 0) + eff.get(gd, 0)
        for r in self.owned(p.pid):
            for f, t in r['enh']:
                e = ENH[f][t] or {}
                if e.get('store_all'): cap += e['store_all']
                if e.get('store') and (self.good(r) or 'Grain') == gd: cap += e['store']
            if 'Port' in r['imps'] and self.good(r) == gd: cap += 1
        return cap

    # ------------------------------------------------------------------ magic circles
    def magic_use(self, p, kind, where=None):
        """Thin the Veil. Each use risks a rough card for the caster; the risk grows with world turbulence."""
        amt = MAGIC_COST.get(kind, 1)
        self.turb += amt; p.magic_round += amt; self.stats['turb_added'] += amt
        chance = min(0.6, self.turb / self.q['turb_scale']) * amt / 2
        if self.rng.random() < chance:
            rn = where or self.rng.choice(self.owned_names(p.pid) or [p.capital])
            if self.rng.random() < min(0.4, self.turb / 150): self.breach(p, rn, 'mishap')
            else: self.add_issue(p, 'Magical Incident', rn); self.stats['incidents'] += 1

    def breach(self, p, rn, how):
        r = self.R.get(rn)
        if not r or r['owner'] != p.pid: return
        self.add_issue(p, 'Demonic Breach', rn); self.set_unrest(r, True); self.stats['breaches'] += 1; self.stats['breach_' + how] += 1

    def veil_round(self):
        """Turbulence ebbs a little each round. Past 30, the Veil can tear where magic is used most."""
        self.turb_log.append(self.turb)
        if self.turb > self.q['breach_at']:
            heavy = max(self.players, key=lambda q: (q.magic_round, -q.pid))
            if heavy.magic_round > 0 and self.rng.random() < (self.turb - self.q['breach_at']) / 60:
                circ = self.circles_of(heavy)
                rn = max(circ, key=lambda r: r['circle']['size'])['name'] if circ else heavy.capital
                self.breach(heavy, rn, 'world')
        self.turb *= self.q['turb_decay']
        for q in self.players: q.magic_round = 0

    def circles_of(self, p, allied=True):
        return [r for r in self.owned(p.pid) if r.get('circle') and r['circle']['revealed'] and (r['circle']['favour'] >= 2 or not allied)]

    def init_circles(self):
        names = sorted(CIRCLES)
        for r in self.R.values():
            r['circle'] = None
            if r['kind'] in ('gp',): continue
            odds = 0.18 + (0.15 if r['rtype'] in ('University Town', 'Wild Moor', 'Old Castle', 'Monastery Valley', 'Cathedral City') else 0)
            if self.rng.random() < odds:
                fit = [n for n in names if r['tag'] in CIRCLES[n]['tags']] or names
                nm = self.rng.choice(fit)
                r['circle'] = dict(name=nm, favour=0, revealed=False, **CIRCLES[nm])
        hidden = sorted((r for r in self.R.values() if r['circle']), key=lambda r: r['name'])
        for r in self.rng.sample(hidden, min(len(hidden), self.n // 2 + 1)):
            r['circle']['revealed'] = True; self.stats['circles_public'] += 1
        self.stats['circles_total'] += len(hidden)

    def reveal(self, r, how):
        c = r.get('circle')
        if c and not c['revealed']:
            c['revealed'] = True; self.stats['circle_found_' + how] += 1; return True
        return False

    def seek_circle(self, p, chance, near=None):
        pool = [n for n in (near or self.owned_names(p.pid)) if self.R[n].get('circle') and not self.R[n]['circle']['revealed']]
        if pool and self.rng.random() < chance:
            return self.reveal(self.R[self.rng.choice(sorted(pool))], 'search')
        return False

    def court(self, p, r):
        """Meet a circle's demand once: +1 favour (allied at 2)."""
        c = r['circle']; d = c['demand']
        if p.pentagramaticon and c['favour'] == 0 and not getattr(p, 'penta_used', False):
            p.penta_used = True; c['favour'] = 1; self.stats['penta_bind'] += 1; return True
        if d == 'gold_renown':
            if p.gold < 4 or p.renown < 1: return False
            p.gold -= 4; p.renown -= 1
        elif d == 'morale':
            for a in self.armies_of(p.pid): a['morale'] = max(3, a['morale'] - 2)
        elif d == 'wild': r['druid_ward'] = True
        elif d == 'curse': self.add_issue(p, 'Hex')
        elif d == 'tithe':
            if p.gold < 3: return False
            p.gold -= 3
        elif d == 'luxury':
            if p.stock['Luxuries'] < 2: return False
            p.stock['Luxuries'] -= 2
        elif d == 'renown':
            if p.renown < 2: return False
            p.renown -= 2
        elif d == 'sacrifice':
            ar = [a for a in self.armies_of(p.pid) if len(a['units']) > 1]
            if not ar: return False
            ar[0]['units'].remove(min(ar[0]['units'], key=lambda u: UNITS.get(u['t'], 1)))
        elif d == 'fey': self.add_issue(p, 'Fey Debt')
        elif d == 'contract':
            if p.gold < 5: return False
            p.gold -= 5
        elif d == 'bribe':
            if p.gold < 2: return False
            p.gold -= 2; self.est_add(p, 'Merchants', -1.0)
        elif d == 'unrest':
            rs = [x for x in self.owned(p.pid) if not x['restless'] and x['kind'] != 'capital']
            if not rs: return False
            rs[0]['restless'] = True
        c['favour'] += 1; self.stats['court_' + d] += 1
        if c['favour'] == 2: self.stats['circles_allied'] += 1
        return True

    def mage_cap(self, p):
        return sum(r['circle']['size'] for r in self.circles_of(p))

    def rite(self, p, r):
        """Spend 2 of the circle's users on its rite."""
        if p.mages < 2: return False
        p.mages -= 2; self.stats['mages_spent'] += 2; self.stats['rites'] += 1
        k = r['circle']['rite']; self.stats['rite_' + k] += 1
        gc = self.q['gold_cap']
        if k == 'lecture': p.prepare += 2
        elif k == 'warcraft':
            for a in self.armies_of(p.pid): a['morale'] = min(10, a['morale'] + 1)
            p.wiz_discount = True
        elif k == 'harvest': p.stock['Grain'] += 3
        elif k == 'hex':
            tgts = [self.R[n] for n in self.adj_owned(p.pid) if self.R[n]['owner'] is not None and self.R[n]['owner'] >= 0]
            if tgts:
                t = max(tgts, key=lambda x: (x['level'], x['name'])); t['restless'] = True; self.disp[(t['name'], p.pid)] += 0.5
        elif k == 'cure':
            if not self.remove_issue(p, 'Demonic Breach'): self.remove_issue(p)
            self.turb = max(0, self.turb - 3)
        elif k == 'transmute':
            need = [gd for gd in PRICE if self.unmet_count(p, gd) > 0] or ['Steel']
            p.stock[need[0]] += 2
        elif k == 'storm': p.export_bonus += 2
        elif k == 'vision': self.expedition(p, free=True)
        elif k == 'foresee': p.foresee = True
        elif k == 'ward':
            self.turb = max(0, self.turb - 6); self.stats['veil_warded'] += 1
            for a in self.armies_of(p.pid): a['works'] = min(2, a['works'] + 1)
            p.security_until = self.turn + 1
        elif k == 'labour': p.bonus_works += 3
        elif k == 'glamour': self.calm(p, 2)
        elif k == 'raise': self.add_unit(p, 'Levy', r); self.add_unit(p, 'Levy', r)
        elif k == 'ballistics': p.ballistics = True
        elif k == 'blast': p.blast = True
        elif k == 'liminal': self.recall(p); p.prepare += 1
        elif k == 'assassinate':
            foes = [q for q in self.players if q.pid != p.pid and self.at_war(p.pid, q.pid)]
            atwar = bool(foes)
            foes = foes or sorted((q for q in self.players if q.pid != p.pid), key=lambda q: -q.vp)[:1]
            if foes:
                q = foes[0]
                if atwar:   # a general dies before the battle
                    for a in self.armies_of(q.pid): a['morale'] = max(3, a['morale'] - 2)
                top = max(q.estates, key=lambda e: q.est[e]); q.est[top] -= 1.0   # an estate leader is found in the river
                if self.rng.random() < 0.25: self.set_rel(p.pid, q.pid, self.get_rel(p.pid, q.pid) - 2); self.stats['assassin_caught'] += 1
        elif k == 'smuggle':
            p.export_bonus += 2
            need = [gd for gd in PRICE if self.unmet_count(p, gd) > 0]
            if need: p.stock[need[0]] += 1
        elif k == 'mindtake': p.spies = min(self.q['spy_cap'], p.spies + 2)
        elif k == 'skyscout':
            self.seek_circle(p, 1.0, near=sorted(self.adj_owned(p.pid) | set(self.owned_names(p.pid)))); p.discovery += 2
        elif k == 'scry':
            for q in self.players:
                if q.pid != p.pid and self.at_war(p.pid, q.pid): p.dossiers.add(q.pid)
            self.seek_circle(p, 0.6, near=sorted(self.adj_owned(p.pid)))
        self.magic_use(p, 'rite', r['name'])
        return True

    # ------------------------------------------------------------------ growth
    def settle(self, p):
        adj = self.adj_owned(p.pid)
        cands = [self.R[n] for n in adj if self.R[n]['owner'] is None and self.R[n]['kind'] == 'wild']
        if not cands: return False
        r = max(cands, key=lambda r: (r['level'], self.good(r) is not None, r['name']))
        self.take(p, r['name'], 'settle'); self.stats['settled'] += 1
        return True

    def _take_region(self, p, rname, how):
        r = self.R[rname]; old = r['owner']
        if old is not None and old >= 0:
            po = self.players[old]
            for pile in (po.deck, po.hand, po.discard):
                if 'R:' + rname in pile: pile.remove('R:' + rname)
            po.routes.pop(rname, None)
            if how in ('conquest', 'annex', 'defect'):
                po.claims[rname] = (p.pid, self.turn + 12)
                self.est_add(po, 'Nobility', -1.5)
            for a in self.armies:
                if a['owner'] == old and a['reg'] == rname:
                    home = self.owned_names(old)
                    a['reg'] = po.capital if self.R[po.capital]['owner'] == old else (home[0] if home else None)
            self.armies = [a for a in self.armies if a['reg'] is not None]
        if how == 'settle' and 'settlers' in p.perks: self.add_unit(p, 'Levy')
        if how == 'settle' and r['kind'] == 'wild' and self.rng.random() < 0.12:
            self.stats['beasts'] += 1
            ar = [a for a in self.armies_of(p.pid) if a['units']]
            if ar: ar[0]['units'].pop()                   # the beasts take a company
            else: p.renown = max(0, p.renown - 1)
            p.renown = min(self.q['renown_cap'], p.renown + 1)    # ...and the hunt makes a legend
        if r.get('circle'): r['circle']['favour'] = 0; r['druid_ward'] = False
        if r.get('landmark') == 'The Ruins of the Forgotten Empire' or r.get('landmark') == 'Ruins of the Forgotten Empire':
            if not r.get('legacy_given'):
                r['legacy_given'] = True; p.renown = min(self.q['renown_cap'], p.renown + 3); self.vp(p, 'Landmarks', 1)
            for n in r['adj']:
                o2 = self.R[n]['owner']
                if o2 is not None and o2 >= 0 and o2 != p.pid: p.claims[n] = (o2, self.turn + 12)
        r['owner'] = p.pid; r['garrison'] = []; r['prev'] = old; r['conq'] = self.turn if how == 'conquest' else None
        if how == 'conquest': r['restless'] = True
        if how in ('conquest', 'defect') and old is not None and old >= 0: r['lean'] = old
        elif how in ('conquest', 'defect') and r.get('npc'): r['lean'] = r['npc']
        elif how == 'settle':
            fo = sorted({self.R[n]['owner'] for n in r['adj']} - {None, p.pid}, key=str)
            r['lean'] = self.rng.choice(fo) if fo and self.rng.random() < 0.5 else None
        r['unmet'] = 0
        p.discard.append('R:' + rname)
        if rname in p.claims: del p.claims[rname]
        for q in self.players:
            if rname in q.routes and (q.pid == p.pid or self.at_war(q.pid, p.pid)): q.routes.pop(rname, None)
        self.disp[(rname, p.pid)] = 0

    def develop(self, p, r, what):
        """A development opens an enhancement slot (drafted later, one draft per turn)."""
        slots = (r['level'] >= 2) + (r['level'] >= 3) + ('City' in r['imps']) + ('Port' in r['imps']) + bool(r.get('circle') and r['circle']['favour'] >= 2) + ('Fort' in r['imps'])
        if not self.whole(r): slots = min(slots, self.q.get('partial_enh', 5))   # more enhancements need the whole region
        if len(r['enh']) < min(5, slots):
            p_q = getattr(p, 'draft_q', []); p_q.append(r['name']); p.draft_q = p_q
        self.stats['dev_' + what] += 1
        if self.rng.random() < 0.4: self.reveal(r, 'develop')

    def draft_enhancement(self, p, rname, rare_only=False):
        r = self.R[rname]
        if r['owner'] != p.pid: return
        fams = list(REGION_FAMILIES.get(r['tag'], ('works', 'gold')))
        if r.get('circle') and r['circle']['favour'] >= 2: fams += ['arcane', 'arcane']
        fams += list(p.favoured)
        if p.unique: fams += [p.unique]
        if r['level'] >= 3: fams.append('free')
        if 'City' in r['imps']: fams.append('surge')
        offers = []
        for _ in range(3):
            for _ in range(10):
                fam = self.rng.choice(fams)
                u = self.rng.random()
                t = 2 if (rare_only or u < RARITY[2]) else (1 if u < RARITY[2] + RARITY[1] else 0)
                if ENH[fam][t] is None: continue
                if fam in ('free', 'surge') and t != 2: continue
                if (fam, t) not in offers: offers.append((fam, t)); break
        if not offers: return
        pick = bots.pick_enhancement(self, p, r, offers)
        if self.rng.random() < 0.5: self.reveal(r, 'enhance')
        r['enh'].append(pick); self.stats['enh_drafted'] += 1; self.stats[f'enh_t{pick[1]}'] += 1; self.stats['enh_' + pick[0]] += 1
        n_enh = sum(len(x['enh']) for x in self.owned(p.pid))
        ms = min(self.q['enh_vp_cap'], n_enh // self.q['enh_vp_every'])
        if ms > p.enh_vp: self.vp(p, 'Enhancements', ms - p.enh_vp); p.enh_vp = ms

    # ------------------------------------------------------------------ trade and diplomacy
    def route_slots(self, p):
        s = 2 + (sum(1 for r in self.owned(p.pid) if 'Port' in r['imps']) + sum(1 for r in self.owned(p.pid) if r['tag'] in ('Mercantile', 'Maritime'))) // 3 + ('route_slot' in p.perks) + (p.tier['Merchants'] >= 2) + getattr(p, 'extra_slots', 0)
        s += 1 if p.tier['Admiralty'] >= 3 else 0
        s += 1 if 'Sky Lighthouse' in p.wonders else 0
        return min(7, s)

    def open_route(self, p):
        if len(p.routes) >= self.route_slots(p): return False
        mine = {r['name'] for r in self.owned(p.pid)}
        seas = set().union(*[self.R[m]['seas'] for m in mine]) if mine else set()
        reach = set()
        frontier = set(mine)
        for _ in range(3 + 2 * ('caravans' in p.perks) + sum(1 for x in self.owned(p.pid) if x['rail']) // 2):
            nxt = set()
            for x in frontier: nxt |= self.R[x]['adj']
            reach |= nxt; frontier = nxt
        cands = []
        for rn, r in self.R.items():
            o = r['owner']
            if rn in p.routes or rn in mine or not self.good(r): continue
            if o is not None and (o == p.pid or self.at_war(p.pid, o)): continue
            if o is None and r['kind'] not in ('kingdom', 'militarist', 'gp'): continue
            sea = bool(r['seas'] & seas)
            if rn in reach or sea:
                cats = set(CATEGORY[self.good(r)]) - self.categories(p)
                if 'Provisions' in CATEGORY[self.good(r)] and self.food(p)[0] < self.food(p)[1] + 1: cats = cats | {'food'}
                wanted = self.unmet_count(p, self.good(r))
                cands.append((len(cats) * 2 + min(3, wanted) * 1.5 + self.price[self.good(r)] / 3 + (1 if sea else 0) + self.rng.random() * 0.1, rn, 'sea' if sea and rn not in reach else 'land'))
        if not cands: return False
        _, rn, mode = max(cands)
        p.routes[rn] = mode; self.stats['routes_opened'] += 1
        if len(p.routes) in (3, 5, 7) and len(p.routes) not in p.trade_ms: p.trade_ms.add(len(p.routes)); self.vp(p, 'Trade network', 1)
        self.est_add(p, 'Merchants', 1); self.est_add(p, 'Admiralty', 0.5 if mode == 'sea' else 0)
        new = self.imports(p) - p.imports_seen
        if new:
            k = min(len(new), self.q['import_vp_cap'] - p.import_vp)
            if k > 0: self.vp(p, 'Imports', k); p.import_vp += k
            p.imports_seen |= new
        return True

    def envoy(self, p, target=None, amt=1):
        t = target if target is not None else bots.envoy_target(self, p)
        if t is None: return
        if not isinstance(t, int) and self.try_annex(p, t): return
        self.set_rel(p.pid, t, self.get_rel(p.pid, t) + amt + ('porte' in p.perks and not isinstance(t, int) and self.turn % 2 == 0)); self.stats['envoys'] += 1
        if not isinstance(t, int) and self.get_rel(p.pid, t) >= 6 and p.cs_cool.get(t, -9) <= self.turn - 4:
            p.cs_cool[t] = self.turn; self.cs_offer(p, t)
        if not isinstance(t, int) and self.get_rel(p.pid, t) >= 7 and (p.pid, t) not in getattr(self, 'cs_allied', set()):
            if not hasattr(self, 'cs_allied'): self.cs_allied = set()
            self.cs_allied.add((p.pid, t)); self.stats['cs_alliances'] += 1; self.cs_allied_t[(p.pid, t)] = self.turn
            best = max(self.owned(p.pid), key=lambda r: (r['level'], len(r['enh']) < 5, r['name']), default=None)
            if best and len(best['enh']) < 5: self.draft_enhancement(p, best['name'], rare_only=True); self.stats['cs_rare_drafts'] += 1

    def cs_offer(self, p, k):
        """A warm city-state offers one of: a trade deal, mercenaries, or a quest."""
        mr = [r for r in self.R.values() if r.get('npc') == k]
        kind = (self.world['minors'].get(k, {}) or {}).get('pers', 'kingdom') if isinstance(self.world.get('minors'), dict) else 'kingdom'
        kind = {'mercantile': 'mercantile', 'militarist': 'militarist'}.get(kind, 'kingdom')
        offer = bots.cs_pick(self, p, k, CS_OFFERS[kind])
        self.stats['cs_offer_' + offer] += 1
        if offer == 'trade_deal':
            src = next((r for r in mr if self.good(r) and r['name'] not in p.routes), None)
            if src and len(p.routes) < self.route_slots(p) + 1: p.routes[src['name']] = 'land'; self.stats['routes_opened'] += 1
            if src: p.stock[self.good(src)] += 2
        elif offer == 'mercenaries':
            if p.gold >= 4: p.gold -= 4; self.add_unit(p, 'Jager'); self.add_unit(p, 'Jager')
        elif offer == 'quest':
            p.cs_quests.append(dict(minor=k, due=self.turn + 4, base=p.bwins + p.discovery))

    def cs_quests_round(self, p):
        for qd in list(p.cs_quests):
            if p.bwins + p.discovery >= qd['base'] + 2:
                p.cs_quests.remove(qd); self.vp(p, 'City-state quests', 1); self.set_rel(p.pid, qd['minor'], self.get_rel(p.pid, qd['minor']) + 2)
                self.stats['cs_quest_done'] += 1
            elif self.turn >= qd['due']: p.cs_quests.remove(qd); self.set_rel(p.pid, qd['minor'], self.get_rel(p.pid, qd['minor']) - 1)

    def invest(self, p, target=None):
        if p.gold < 3: return
        t = target or bots.invest_target(self, p)
        if not t: return
        p.gold -= 3; p.concessions.append(t); p.conc_t = getattr(p, 'conc_t', {}); p.conc_t[t] = self.turn; self.disp[(t, p.pid)] += 1; self.stats['concessions'] += 1

    def patronage(self, p, r):
        if not self.wrow: return
        mult = 1 + sum((ENH[f][t] or {}).get('patronage', 0) for f, t in r['enh'])
        wd = bots.wonder_pick(self, p)
        if wd: self.fund_wonder(p, wd, r['level'] * mult)

    def fund_wonder(self, p, wd, amount):
        cats = self.categories(p)
        eff = (1.0 if self.circles_of(p) else 0.6) * (1.0 if wd[2] in cats else 0.75)
        self.wprog[wd[0]][p.pid] += amount * eff; self.stats['wonder_funding'] += amount
        need = wd[1] - (6 if wd[0] == 'Cloud Dreadnought' and 'Hyperbaric Calculus' in p.policies else 0)
        if self.wprog[wd[0]][p.pid] >= need:
            p.wonders.append(wd[0]); self.vp(p, 'Wonders', self.q['wonder_vp']); p.renown = min(self.q['renown_cap'], p.renown + 2)
            self.stats['wonders_built'] += 1
            for q, v in self.wprog[wd[0]].items():
                if q != p.pid: self.players[q].gold = min(self.q['gold_cap'], self.players[q].gold + int(v * 0.6))
            del self.wprog[wd[0]]; self.wrow.remove(wd)
            if self.wdeck: self.wrow.append(self.wdeck.pop())
            if wd[0] == 'Grand Difference Engine': p.fourth.add('engine')
            if wd[0] == 'Clockwork Legion': self.add_unit(p, 'Landship'); self.add_unit(p, 'Landship')

    # ------------------------------------------------------------------ exploration
    def expedition(self, p, free=False):
        if not free:
            if p.gold < 4: return
            p.gold -= 4
        p.discovery += 2; self.stats['expeditions'] += 1
        if any(r.get('landmark') == 'The Hole into the Dark' for r in self.owned(p.pid)):
            self.delve(p); return
        u0 = self.rng.random()
        if u0 < 0.06: p.hedge += 2; self.stats['enc_hedge_wizard'] += 1; return
        if u0 < 0.09: self.add_unit(p, 'Giant'); self.stats['enc_giant'] += 1; return
        u = self.rng.random()
        if u < 0.35:
            card = self.rng.choice(['Lost Library', "Alchemist's Gold", 'Old Map', 'Mercenary Band', 'Folded Hour', 'Cargo Hold'])
            p.discard.append('C:' + card); self.stats['enc_find'] += 1
        elif u < 0.42: p.spies = min(self.q['spy_cap'], p.spies + 1); self.stats['enc_spies'] += 1
        elif u < 0.5 and self.seek_circle(p, 1.0, near=sorted(set(self.owned_names(p.pid)) | self.adj_owned(p.pid))): pass
        elif u < 0.6:
            ar = self.armies_of(p.pid)
            if ar and p.legends < 2: ar[0]['units'].append(dict(t='Legend', hp=10.0)); p.legends += 1; self.stats['enc_legend'] += 1
        elif u < 0.66:
            self.vp(p, 'Relics', self.rng.choice(self.q['relic_vp'])); self.stats['enc_relic'] += 1
        elif u < 0.87: self.add_issue(p, 'Fey Debt'); self.stats['enc_burden'] += 1
        elif u < 0.93: p.gold = min(self.q['gold_cap'], p.gold + 3); self.stats['enc_gold'] += 1
        else:
            if not self.colony_encounter(p): p.gold = min(self.q['gold_cap'], p.gold + 3)

    # ------------------------------------------------------------------ unrest, disposition, defection
    def check_defection(self, r):
        o = r['owner']
        if o is None or o < 0 or r['kind'] == 'capital': return
        if any(a['reg'] == r['name'] for a in self.armies_of(o)): return
        best = None
        for q in range(self.n):
            if q == o or self.at_war(o, q): continue
            if not (r['adj'] & set(self.owned_names(q))): continue
            v = self.disp[(r['name'], q)] + (1.0 if r['name'] in self.players[q].claims else 0)
            if v >= self.q['defect_at'] and (best is None or v > best[0]): best = (v, q)
        if best:
            q = best[1]
            self.take(self.players[q], r['name'], 'defect'); r['unrest'] = False
            self.set_rel(o, q, min(self.get_rel(o, q) - 2, 2)); self.stats['defections'] += 1

    # ------------------------------------------------------------------ war
    def callup(self, p, free=False):
        if p.mob >= 3: return
        p.mob += 1; self.stats['callups'] += 1
        if not free: self.add_issue(p, 'Mobilization')

    def reason(self, p, q, rname):
        if rname in p.claims and p.claims[rname][0] == q: return 'claim'
        if self.get_rel(p.pid, q) <= 2: return 'grievance'
        if self.disp[(rname, p.pid)] >= 2: return 'liberation'
        for x in range(self.n):
            if x not in (p.pid, q) and self.at_war(x, q) and self.get_rel(p.pid, x) >= 7: return 'ally'
        return None

    def declare(self, p, q, rname):
        rs = self.reason(p, q, rname)
        self.stats['war_reason_' + (rs or 'none')] += 1
        half = 0.5 if rs else 1.0
        mine = set(self.owned_names(p.pid)); border = set().union(*[self.R[m]['adj'] for m in mine]) if mine else set()
        for x in range(self.n):
            if x in (p.pid, q): continue
            rxq = self.get_rel(x, q)
            d = 0 if (self.at_war(x, q) or rxq <= 3) else (-3 if rxq >= 7 else (-2 if set(self.owned_names(x)) & border else -1))
            d = int(round(d * half))
            if d: self.set_rel(x, p.pid, self.get_rel(x, p.pid) + d)
        self.wars[self.key(p.pid, q)] = dict(start=self.turn, score=collections.Counter(), taken=collections.Counter(), att=p.pid,
                                                  target=rname, occ=collections.defaultdict(set), last_score={p.pid: 0, q: 0})
        self.set_rel(p.pid, q, min(self.get_rel(p.pid, q), 2))
        self.est_add(p, 'Merchants', -1.5); self.est_add(p, 'Army', 1); self.est_add(p, 'Crown', 0.5 if rs else -0.5)
        if not rs: self.add_issue(self.players[q], 'Nationalist Surge') if self.rng.random() < 0.5 else None
        self.stats['wars_declared'] += 1; self.first('war')

    def garrison_of(self, r):
        o = r['owner']
        if o is None or o < 0: return r['garrison']
        a = next((a for a in self.armies_of(o) if a['reg'] == r['name']), None)
        if a: return None
        if not r['garrison']:
            r['garrison'] = [dict(t='Levy', hp=10.0) for _ in range(r['level'])] + ([dict(t='Conscripts', hp=10.0)] if 'Fort' in r['imps'] or r['kind'] == 'capital' else [])
        return r['garrison']

    def campaign(self, p, from_r, target):
        """Legacy entry (Forced March card): the strongest army next to target attacks."""
        if target is None: return
        tr = self.R[target]
        ar = [a for a in self.armies_of(p.pid) if a['reg'] == from_r['name'] or a['reg'] in tr['adj']]
        if not ar: return
        return self.attack(p, max(ar, key=lambda a: sum(u['hp'] for u in a['units'])), target)

    # ------------------------------------------------------------------ armies as units on the map (v0.7k)
    # Armies act every turn without cards: move 1 (free), attack an adjacent region (free, once each),
    # dig in (free, by holding still at war). Storming a fortified place skips the siege (1 Energy);
    # a forced march is a second step (1 Energy). Troops are raised by mustering from a region card.
    def dist(self, a, b, cap=8):
        if a == b: return 0
        seen = {a}; fr = [a]
        for d in range(1, cap + 1):
            nx = []
            for x in fr:
                for n in self.R[x]['adj']:
                    if n == b: return d
                    if n not in seen: seen.add(n); nx.append(n)
            fr = nx
        return cap + 1

    def muster(self, p, r, t, army=None):
        """Raise unit t at region r and send it to army (or start a new army there).
        Cost: the unit's Industry plus 1 per step it must travel, its goods, and magic users for mages."""
        d = 0 if army is None else self.dist(r['name'], army['reg'])
        if army is not None and d > 6: army = None; d = 0
        if SU.is_flag(t, 'rail_muster') and r['rail']: d = 0
        ind, goods, users = SU.build_cost(t)
        if 'Conscription Act' in p.policies and t in ('Levy', 'Conscripts', 'Veche Militia', 'Askari'): ind = ind / 2
        cost = ind + d
        if self.cur['works'] < cost or any(p.stock[gd] < k for gd, k in goods.items()) or p.mages < users: return False
        self.cur['works'] -= cost; p.mages -= users
        if users: self.magic_use(p, 'wizards', r['name'])
        for gd, k in goods.items(): p.stock[gd] -= k; self.stats['dev_' + gd] += k
        if army is None or len(army['units']) >= ARMY_CAP:
            army = dict(owner=p.pid, reg=r['name'], units=[], morale=7, works=0, last=None); self.armies.append(army)
        army['units'].append(dict(t=t, hp=10.0)); self.stats['units_raised'] += 1; self.stats['mustered'] += 1
        self.stats['muster_dist'] += d; self.stats['mustered_' + t] += 1
        return True

    def raid(self, p, a, target):
        """Small light forces live off the land; big complex armies get almost nothing."""
        tr = self.R[target]; o = tr['owner']
        n = len(a['units'])
        light = sum(1 for u in a['units'] if SU.is_flag(u['t'], 'light')) / max(1, n)
        raider = any(SU.is_flag(u['t'], 'raider') for u in a['units'])
        eff = 1.0 if (raider or (n <= 6 and light >= 0.5)) else max(0.05, min(1.0, 6 / n) * light * 0.6)
        grain = 0.3 * n * eff
        trickle = 0.025 * n * eff
        p.stock['Grain'] += grain; p.stock['Steel'] += trickle; p.stock['Fuel'] += trickle
        if o is not None and o >= 0:
            q = self.players[o]
            q.stock['Grain'] = max(0, q.stock['Grain'] - grain)
            self.set_rel(p.pid, o, self.get_rel(p.pid, o) - 1)
        tr['restless'] = True
        self.stats['raids'] += 1; self.stats['raid_grain'] += grain
        a['rest'] = self.turn

    def move_army(self, a, to):
        if self.q.get('terrain') and self.q.get('territories'):
            ok = self.terrain_move(a, to)
            if ok: self.stats['army_moves'] += 1
            return ok
        if self.q.get('territories'): self.army_step(a, to)
        else: a['reg'] = to
        self.stats['army_moves'] += 1
        return True

    def attack(self, p, a, target, storm=False, landing=False):
        tr = self.R[target]
        o = tr['owner']
        if o is not None and o >= 0 and not self.at_war(p.pid, o):
            if self.truces.get(self.key(p.pid, o), -1) >= self.turn: return
            self.declare(p, o, target)
        if o is None and tr['npc'] and tr['kind'] in ('kingdom', 'militarist'):
            for x in self.players:
                if x.pid != p.pid and self.get_rel(x.pid, tr['npc']) >= 7: self.set_rel(x.pid, p.pid, self.get_rel(x.pid, p.pid) - 2)
            self.set_rel(p.pid, tr['npc'], 1)
        if self.q.get('territories'): self._attack_tid = self.attack_tid(a, target)
        river = False
        if self.q.get('terrain') and self.q.get('territories') and not landing:
            reach = self.attack_reach(a, target)
            if reach is not None:
                self._attack_tid = reach
                e = frozenset((a.get('ter'), reach))
                river = e in self.rivers and not self.bridged(e, p)
            a['mp'] = 0; a['mp_t'] = (self.turn, a['owner']); a['moved'] = True
        darmy = next((d for d in self.armies_of(o) if d['reg'] == target), None) if (o is not None and o >= 0) else None
        dunits = darmy['units'] if darmy else self.garrison_of(tr)
        if dunits is None: dunits = []
        terr = B.terrain_of(tr)
        if self.q.get('terrain') and self.q.get('territories') and getattr(self, '_attack_tid', None) in self.T and terr not in ('fort', 'city'):
            terr = T_BATTLE[self.TT[self._attack_tid]]
        self.stats['battle_terr_' + terr] += 1
        siege = terr in ('fort', 'city') or 'Fort' in tr['imps'] or 'City' in tr['imps'] or tr['kind'] == 'capital'
        kw = {}
        saved = None
        if siege:
            tt = 'city' if ('City' in tr['imps'] or tr['kind'] == 'capital') else 'fort'
            terr = tt; kw['rounds'] = 8 if storm else 5
            if storm: self.stats['storms'] += 1
        lvl = darmy['works'] if darmy else 0
        if lvl and terr not in ('fort', 'city'):
            saved = dict(B.TERRAIN[terr]); T = B.TERRAIN[terr]
            T['cover'] = min(0.45, T['cover'] + 0.12 * lvl); T['cav'] *= (1 - 0.15 * lvl); T['art'] *= (1 + 0.1 * lvl)
        if p.fuel_short:
            benched = [u for u in a['units'] if SU.is_flag(u['t'], 'engine')]
            fighting = [u for u in a['units'] if not SU.is_flag(u['t'], 'engine')]
        else: benched, fighting = [], a['units']
        if not fighting: return None
        est = sum(u['hp'] for u in fighting) / max(1.0, sum(u['hp'] for u in dunits))
        stance = 'hold'
        if darmy:
            if est >= 1.8 and not siege: stance = 'delay'
            elif est >= 2.4 and siege: stance = 'delay'
            elif est <= 1.1 and darmy['morale'] >= 7: stance = 'counter'
        dm = (darmy['morale'] if darmy else 6) + (1 if siege and not storm else 0) + 0.5 * lvl + (1.5 if (o is not None and o >= 0 and 'fastness' in self.players[o].perks and terr != 'open') else 0)
        try:
            edge = (1 if p.mob >= 3 else 0) + (1 if p.ballistics else 0) + (1 if any(SU.unit_def(u['t']).get('edge') for u in fighting) else 0)
            if p.steel_short and any(SU.is_flag(u['t'], 'guns') for u in fighting): edge -= 1
            if self.q['navy'] and tr['seas']: dm -= self.bombard_bonus(p, tr)
            if landing and not all(SU.is_flag(u['t'], 'marine') for u in fighting): edge -= 1; self.stats['landings'] += 1
            if river: edge -= 1; dm += 1; self.stats['river_assaults'] += 1
            if 'The Mathematics of Artillery' in p.policies and any(u['t'] == 'Artillery' for u in a['units']): edge += 1
            if siege and p.blast: dm -= 2; p.blast = False; self.stats['blast_used'] += 1
            if tr.get('landmark') == 'The Ancient Wall': dm += 2; terr = 'fort'
            out = B.resolve(fighting, dunits, self.rng, terrain=terr, edge=edge, att_morale=a['morale'],
                            def_morale=dm, def_stance=stance, **kw)
        finally:
            if saved: B.TERRAIN[terr].clear(); B.TERRAIN[terr].update(saved)
        a['units'] = [u for u in fighting if u['hp'] > 1.0] + benched
        if darmy: darmy['units'] = [u for u in darmy['units'] if u['hp'] > 1.0]
        elif o is None or o < 0: tr['garrison'] = [u for u in dunits if u['hp'] > 1.0]
        self.stats['battles'] += 1; self.stats['battle_' + out['result']] += 1
        w = self.wars.get(self.key(p.pid, o)) if (o is not None and o >= 0) else None
        if out['result'] == 'att_win':
            p.bwins += 1
            if w: w['score'][p.pid] += 1
            if not (darmy and stance == 'delay' and False):
                loser = o
                self._take_whole = self.q.get('territories') and out.get('margin') == 'decisive' and self.q.get('decisive_whole', True)
                self._take_n = self.q.get('conquest_terr', 1) if self.q.get('territories') else 0
                self.take(p, target, 'conquest'); a['reg'] = target; self.cur['conquered'] = True; self._take_whole = False; self._take_n = 0
                if self.q.get('territories'): a['ter'] = self._attack_tid; a['reg'] = self.T[a['ter']]['h']
                gd = self.good(tr)
                if self.q['spoils'] and gd:
                    loot = 2 * tr['level']
                    if loser is not None and loser >= 0:
                        lp = self.players[loser]; k = min(2, lp.stock[gd]); lp.stock[gd] -= k; loot += k
                    p.stock[gd] += loot; self.stats['spoils'] += loot; self.stats['loot_' + gd] += loot
                if self.q['spoils']:
                    plunder = 2 * tr['level']; p.gold = min(self.q['gold_cap'], p.gold + plunder); self.stats['plunder'] += plunder
                self.stats['conquests'] += 1
                if w: w['score'][p.pid] += 3 + (4 if tr['kind'] == 'capital' else 0); w['taken'][p.pid] += 1; w['occ'][p.pid].add(target)
                if darmy:
                    home = self.owned_names(o)
                    darmy['reg'] = self.players[o].capital if self.R[self.players[o].capital]['owner'] == o else (home[0] if home else None)
                    if darmy['reg'] is None: darmy['units'] = []
                if self.remove_issue(p, 'Nationalist Surge'): self.stats['surge_cured_conquest'] += 1
        else:
            if w and o is not None: w['score'][o] += 1
            if o is not None and o >= 0: self.players[o].bwins += 1
        a['works'] = 0
        return out['result']

    # ------------------------------------------------------------------ end of round
    def war_cap(self, key):
        """VP caps on conquests held and war goals shrink on crowded maps (6 x 6 / nations)."""
        c = self.q[key]
        return int(c * 6.0 / self.n) if self.q.get('held_by_seats') else c

    def end_round(self):
        t = self.turn
        if self.q.get('terrain') and self.q.get('territories'): self.attrition_round()
        for p in self.players:
            if self.wars_of(p.pid): p.last_war = t
            # income: routes and concessions
            inc = 0.0
            for rn, mode in list(p.routes.items()):
                f_ = p.route_f.get(rn, 1.0)
                g = self.good(self.R[rn]); inc += f_ * (0.5 + self.price.get(g, 3) / 4 + (1 if mode == 'sea' and ('sea_yield' in p.perks or 'navy' in p.perks) else 0))
                o = self.R[rn]['owner']
                if o is not None and o >= 0 and o != p.pid:
                    self.players[o].gold = min(self.q['gold_cap'], self.players[o].gold + 0.5); self.disp[(rn, p.pid)] += 0.3
            yb = sum((ENH[f][tt] or {}).get('route_yield', 0) for r in self.owned(p.pid) for f, tt in r['enh'])
            inc += min(yb, 2 * len(p.routes))
            inc += len([c for c in p.concessions if self.R[c]['owner'] != p.pid])
            if p.tier['Merchants'] >= 3: inc += len(p.routes)
            if 'silver' in p.perks: inc += 2
            if 'neutrality' in p.perks and not self.wars_of(p.pid): inc += 1
            inc += 0.5 * sum(1 for r in self.owned(p.pid) if 'ind_levelup' in p.perks and r['tag'] == 'Industrial' and r['level'] >= 2)
            p.gold = min(self.q['gold_cap'], p.gold + inc)
            if p.mob >= 2:
                for a in self.armies_of(p.pid): a['morale'] = max(a['morale'], 4 + p.mob)
            if not self.wars_of(p.pid) and p.mob > 0:
                p.mob -= 1; self.remove_issue(p, 'Mobilization')
            self.army_claims(p)
            for a in self.armies_of(p.pid):
                if self.R[a['reg']]['owner'] in (p.pid, None):
                    for u in a['units']: u['hp'] = min(10.0, u['hp'] + (2 if p.mob >= 3 else 1))
                if a.get('last') == a['reg'] and self.wars_of(p.pid) and a['works'] < 2 and p.gold >= 1:
                    p.gold -= 1
                    a['works'] += 1; self.stats['fieldworks'] += 1
                elif a.get('last') != a['reg'] or not self.wars_of(p.pid): a['works'] = 0
                a['last'] = a['reg']
            # passive spies
            sp = (1 if 'Chancery' in p.estates and t % 3 == 0 else 0)
            if sp: p.spies = min(self.q['spy_cap'], p.spies + sp); self.stats['spies_gained'] += sp
            # estate trees: Nobility capstone renown
            if p.tier['Nobility'] >= 3 and t % 2 == 0: p.renown = min(self.q['renown_cap'], p.renown + 1)
            if p.tier['Clergy'] >= 3 and t % 3 == 0 and self.remove_issue(p): self.stats['purged'] += 1
            if 'Mirror of the Fey Court' in p.wonders:
                for e in p.estates: self.est_add(p, e, 0.3)
            # 4th energy routes that are conditions
            cities = sum(1 for r in self.owned(p.pid) if 'City' in r['imps'])
            if cities >= 4: p.fourth.add('bureaucracy')
            self.estates_round(p); self.concession_vp(p)
            self.upkeep(p); self.economy_round(p); self.organic_growth(p); self.landmarks_round(p); self.cs_quests_round(p)
            if 'festivals' in p.perks and t % 3 == 0 and 'Luxuries' in self.categories(p): p.renown = min(self.q['renown_cap'], p.renown + 1)
            self.petitions_round(p)
            bots.end_of_round(self, p)
        if self.q['market']:
            for p in self.players: bots.place_exports(self, p)
            self.market_clear()
        for p in self.players:
            p.overflow_last = 0
            for gd in list(p.stock):
                cap = self.warehouse(p, gd)
                if p.stock[gd] > cap:
                    x = p.stock[gd] - cap; p.stock[gd] = cap; p.overflow_last += x
                    self.stats['overflow'] += x; self.stats['spoil_' + gd] += x
            p.temp_store = 0
        self.voyages_round()
        self.contact_round()
        self.veil_round()
        if self.q['navy']: self.pirates_round()
        self.unrest_round()
        self.disposition_round()
        self.war_round()
        for g in self.price: self.price[g] = min(PRICE[g] + 2, self.price[g] + (1 if self.price[g] < PRICE[g] else 0))
        for r in self.R.values():
            if r['owner'] is None and r['kind'] in ('kingdom', 'militarist', 'gp') and t % 4 == 0 and len(r['garrison']) < 4:
                r['garrison'].append(dict(t='Conscripts', hp=10.0))
        if t % self.q['award_reveal'] == 0:
            for p in self.players:
                unk = [a for a in self.award_set if a not in p.known_awards]
                if unk:
                    others = [a for a in unk if any(a in q.known_awards for q in self.players if q is not p)]
                    p.known_awards.append(self.rng.choice(others or unk))
        # credit held conquests and tier-3 towns
        for p in self.players:
            for r in self.owned(p.pid):
                if r['conq'] is not None and t - r['conq'] >= 3 and (r['name'], r['conq']) not in p.held_credit and len(p.held_credit) < self.war_cap('held_cap'):
                    p.held_credit.add((r['name'], r['conq'])); self.vp(p, 'Conquests held', 1)
                if self.q['towns_track'] and r['level'] >= 3 and r['name'] not in p.towns_vp and len(p.towns_vp) < self.q['town_vp_cap']:
                    p.towns_vp.add(r['name']); self.vp(p, 'Tier-3 towns', 1)

    # ------------------------------------------------------------------ the goods ledger (v0.7f)
    # Every round: income goes into the stockpile, then passive demand is drawn from it in the nation's broad
    # priority order (army / people / regions / colonies). Developments and estate deliveries are active
    # spending on your turn, straight out of the stockpile. Leftovers keep up to stock_cap per good.
    def income(self, p):
        """Goods produced this round (internal units). Disrupted routes deliver less, or nothing."""
        inc = collections.Counter({'Grain': 3})          # the capital's home farms
        for r in self.owned(p.pid):
            if r['unrest'] or r.get('cut_off'): continue
            lf = self.link(p, r['name'])                 # overseas goods lose a share on the way home
            if lf <= 0: continue
            pre = collections.Counter(inc)
            gd = self.good(r)
            if gd and r['kind'] != 'capital':
                # food scales with the land; other goods with workshops: 1 at tier 1-2, 2 at tier 3, +1 with a City
                base = r['level'] if gd == 'Grain' else 1 + (r['level'] >= 3) + ('City' in r['imps'])
                if r['rtype'] == 'Oil Seep' and r['level'] < 2: base = 0       # oil needs drilling: nothing until tier 2
                inc[gd] += (base + (1 if 'foundry_supply' in p.perks and r['tag'] == 'Industrial' else 0) + (self.q['colonial_bonus'] if r['far'] else 0)) * self.yield_share(r)
                inc[gd] += sum((ENH[f][t] or {}).get('output', 0) for f, t in r['enh'] if i_ok(r, f, t))
                if self.q.get('terrain') and self.q.get('territories') and self.on_river(r): inc[gd] += self.q['river_goods'] * self.yield_share(r)
            if self.q.get('terrain') and self.q.get('territories') and self.on_river(r): inc['Grain'] += self.q['river_food'] * self.yield_share(r)
            if r['level'] >= 2:
                lux = sum((ENH[f][t] or {}).get('lux', 0) for f, t in r['enh'] if i_ok(r, f, t))
                if lux: inc['Luxuries'] += lux
            if 'Nationalized Foundries' in p.policies and r['tag'] == 'Industrial': inc['Steel'] += 0.5
            if lf < 1:
                for gd in inc:
                    if inc[gd] > pre[gd]: self._lost += (inc[gd] - pre[gd]) * (1 - lf); inc[gd] = pre[gd] + (inc[gd] - pre[gd]) * lf
        rf = getattr(p, 'route_f', {})
        for rn, mode in p.routes.items():
            gd = self.good(self.R[rn])
            if gd: inc[gd] += rf.get(rn, 1.0)
        if "Philosopher's Foundry" in p.wonders:
            for gd in ('Steel', 'Fuel'): inc[gd] += 2
        return inc

    def efficiency(self, p): return 1.0

    supply_of = income

    def demand(self, p):
        """Passive demand as (category, source, good, amount, ref). The front (armies and fleets) is one category."""
        own = self.owned(p.pid); items = []
        front, parts = SU.front_demand(self, p)
        for gd, k in sorted(front.items()):
            if k > 0: items.append(('front', 'Armies and fleets', gd, k, None))
        pop = math.ceil(sum(r['level'] * self.ship_mult(p, r['name']) for r in own) / self.q['food_per'] - 1e-9)
        if p.ration_until == self.turn: pop = -(-pop // 2)
        items.append(('people', 'Population', 'Grain', pop, None))
        suspend = 'Total War' in p.policies and self.wars_of(p.pid)
        for r in sorted(own, key=lambda r: (-r['level'], r['name'])):
            if suspend: break
            imp, enh = self.wants(r); sm = self.ship_mult(p, r['name'])
            for gd in imp: items.append(('regions', r['name'] + ' improvements', gd, sm, (r['name'], None)))
            for i, gd in enh: items.append(('regions', r['name'] + ' enhancements', gd, sm, (r['name'], i)))
            if 'City' in r['imps']: items.append(('regions', r['name'] + ' court', 'Luxuries', 0.5 * sm, (r['name'], None)))
        if self.q['colony_upkeep'] == 'goods':
            for r in own:
                if r['far']: items.append(('colonies', r['name'], 'Supplies', 1, (r['name'], None)))
        return items

    CLASS = {'Provisions': ('Grain',), 'Supplies': ('Grain', 'Steel')}

    def draw_goods(self, stock, key, n, log=None, cat=None, p=None):
        """Take n of a good (or class) from stock -- Gold from the treasury; returns how many were short."""
        if key == 'Gold':
            k = min(n, max(0.0, p.gold)); p.gold -= k; n -= k
            if log is not None:
                if k: log['Gold'][cat] += k
                if n > 1e-9: log['Gold'][cat + ' (short)'] += n
            return n if n > 1e-9 else 0
        for gd in self.CLASS.get(key, (key,)):
            k = min(n, stock[gd]); stock[gd] -= k; n -= k
            if log is not None and k: log[gd][cat] += k; self.stats['use_' + gd] += k
            if n <= 1e-9: n = 0; break
        if log is not None and n: log[self.CLASS.get(key, (key,))[0]][cat + ' (short)'] += n; self.stats['lack_' + self.CLASS.get(key, (key,))[0]] += n
        return n

    def priority(self, p):
        if p.focus == 'war' or self.wars_of(p.pid): return ('front', 'people', 'regions', 'colonies')
        if p.focus == 'explore': return ('people', 'colonies', 'regions', 'front')
        return ('people', 'regions', 'front', 'colonies')

    def landmarks_round(self, p):
        for r in self.owned(p.pid):
            lm = r.get('landmark')
            if not lm: continue
            if lm == 'The Ancient Wall' and self.turn % 3 == 0: p.renown = min(self.q['renown_cap'], p.renown + 1)
            elif lm == 'Kaleidoscopic Refractions':
                u = self.rng.random()
                if u < 0.6: p.stock[self.rng.choice(sorted(PRICE))] += 2
                elif u < 0.85: p.hedge += 1
                self.magic_use(p, 'kaleido', r['name'])
                self.stats['kaleido'] += 1
            elif lm == 'The Geometric Sealed Door' and not r.get('opened') and p.pentagramaticon:
                self.open_door(p, r)

    def open_door(self, p, r):
        self.magic_use(p, 'door', r['name'])
        r['opened'] = True; self.vp(p, 'Landmarks', 3); self.draft_enhancement(p, r['name'], rare_only=True)
        self.stats['door_opened'] += 1

    def door_cost(self, p):
        """Magic users needed to work the Door's geometry: 3, or 1 for a nation with a mathematical circle."""
        return 1 if any(x['circle']['name'] in MATH_CIRCLES for x in self.circles_of(p)) else 3

    def delve(self, p):
        """An expedition into the Hole into the Dark."""
        self.stats['delves'] += 1; u = self.rng.random()
        if u < 0.35: self.vp(p, 'Relics', 1)
        elif u < 0.55 and not self.pentagramaticon_taken:
            self.pentagramaticon_taken = True; p.pentagramaticon = True; self.stats['pentagramaticon'] += 1
        elif u < 0.85: self.add_issue(p, 'Hex'); self.magic_use(p, 'delve')
        else:
            hole = next((r for r in self.owned(p.pid) if r.get('landmark') == 'The Hole into the Dark'), None)
            if hole: self.reveal(hole, 'delve')

    def economy_round(self, p):
        own = self.owned(p.pid)
        self.refresh_routes(p)
        self._lost = 0.0
        inc = self.income(p)
        self.stats['overseas_lost'] += self._lost
        p.stock.update(inc)
        for gd, k in inc.items(): self.stats['in_' + gd] += k
        if self.q['colony_upkeep'] == 'goods':
            for r in own:
                if r['far']: r['cut_off'] = False        # re-tested below; a cut-off colony produces nothing next round
        items = self.demand(p)
        order = self.priority(p)
        items.sort(key=lambda it: order.index(it[0]))
        short = collections.Counter(); led = collections.defaultdict(collections.Counter)
        front_need = collections.Counter(); front_short = collections.Counter()
        for r in own: r['dormant'] = set(); r['content'] = True
        for cat, src, key, amt, ref in items:
            s = self.draw_goods(p.stock, key, amt, led, cat, p)
            if cat == 'front': front_need[key] += amt
            if s and p.subs > 0:
                u = min(s, p.subs); p.subs -= u; s -= u; self.stats['subs_used'] += u
            if not s: continue
            short[cat] += s; self.stats['short_' + cat] += s
            if cat == 'front': front_short[key] += s
            if cat == 'regions':
                rn, i = ref; r = self.R[rn]
                if i is None: r['content'] = False
                else: r['dormant'] |= set(r['_enh_groups'].get(key, [i])); self.stats['enh_dormant'] += 1
            elif cat == 'colonies':
                r = self.R[ref[0]]; r['cut_off'] = True; self.stats['colony_cut_off'] += 1
        if short['people']:
            self.stats['hungry'] += 1
            if short['people'] >= 2: self.add_issue(p, 'Bread Riots')
            if short['people'] >= 4:
                r = min((r for r in own if r['kind'] != 'capital' and not r['unrest']), key=lambda r: (r['level'], r['name']), default=None)
                if r: self.set_unrest(r, True); self.stats['famine_unrest'] += 1
        SU.apply_front_shortage(self, p, front_need, front_short)
        p.ledger = dict(income=inc, demand=led, short=short, stock=+p.stock, order=order, front_need=front_need, front_short=front_short)
        p.subs = 0
        p.surplus = p.stock
        n = len(own)
        if n: self.stats['content_share'] += sum(1 for r in own if r['content']) / n; self.stats['content_obs'] += 1
        # leanings
        for r in own:
            ln = r.get('lean')
            if ln is None: continue
            if isinstance(ln, int) and self.at_war(p.pid, ln):
                self.disp[(r['name'], ln)] += 0.4; self.stats['lean_strain'] += 1
                if not r['restless'] and self.rng.random() < 0.2: r['restless'] = True
            elif not isinstance(ln, int) and self.get_rel(p.pid, ln) <= 2 and not r['restless'] and self.rng.random() < 0.2:
                r['restless'] = True; self.stats['lean_strain'] += 1

    def ledger_table(self, p):
        """The player-facing goods table: stock, income this round, demand by source, net."""
        L = p.ledger; rows = []
        for gd in sorted(set(L['income']) | set(L['stock']) | set(L['demand'])):
            d = L['demand'].get(gd, {})
            rows.append((gd, L['income'].get(gd, 0), sum(v for c, v in d.items()), ', '.join(f'{c} {v}' for c, v in sorted(d.items())), L['stock'].get(gd, 0)))
        return rows

    def food(self, p):
        inc = self.income(p)
        sup = sum(inc[g] + p.stock[g] for g in self.CLASS['Provisions'])
        dem = sum(it[3] for it in self.demand(p) if it[2] == 'Provisions')
        return sup, dem

    def upkeep(self, p):
        """Administration Gold, and (gold variant) colonial upkeep."""
        own = self.owned(p.pid)
        cats = self.categories(p)
        x = max(0, len(own) - 4); admin = (self.q['admin'] * x + self.q['admin_sq'] * x * x) * (0.75 if 'Luxuries' in cats else 1.0)
        if p.gold >= admin: p.gold -= admin; self.stats['admin_paid'] += admin
        else:
            p.gold = 0; self.stats['admin_unpaid'] += 1
            r = max((r for r in own if r['kind'] != 'capital' and not r['unrest']), key=lambda r: (r['conq'] is not None, -r['level'], r['name']), default=None)
            if r: self.set_unrest(r, True)
        if self.q['colony_upkeep'] == 'gold': self.overseas_upkeep(p)

    def unmet_total(self, p):
        inc = self.income(p); need = collections.Counter()
        for it in self.demand(p):
            if it[0] == 'regions': need[it[2]] += it[3]
        return sum(max(0, v - inc[k] - p.stock[k]) for k, v in need.items())

    def unmet_count(self, p, gd):
        if not gd: return 0
        inc = self.income(p)
        need = sum(pt['need'] for pt in p.petitions if pt['kind'] == 'deliver' and pt['good'] == gd)
        need += sum(it[3] for it in self.demand(p) if it[2] == gd or gd in self.CLASS.get(it[2], ()))
        return max(0, need - inc[gd] - p.stock[gd])

    def concession_vp(self, p):
        ct = getattr(p, 'conc_t', {})
        for t, t0 in list(ct.items()):
            if self.turn - t0 >= 4 and self.R[t]['owner'] != p.pid and p.conc_vp < self.q['conc_cap']:
                self.vp(p, 'Concessions', 1); p.conc_vp += 1; del ct[t]

    def estates_round(self, p):
        atwar = bool(self.wars_of(p.pid))
        if atwar: self.est_add(p, 'Merchants', -0.5); self.est_add(p, 'Army', 0.3)
        else: self.est_add(p, 'Clergy', 0.3); self.est_add(p, 'Workers', 0.3)
        own = self.owned(p.pid)
        circ = self.circles_of(p)
        self.est_add(p, 'Academy', 0.3 * len(circ))
        self.est_add(p, 'Clergy', -0.15 * len(circ))
        self.est_add(p, 'Admiralty', 0.3 * sum(1 for m in p.routes.values() if m == 'sea'))
        self.est_add(p, 'Merchants', 0.2 * len(p.routes))
        self.est_add(p, 'Crown', -0.3 * sum(1 for r in own if r['unrest']))
        self.est_add(p, 'Industrialists', 0.2 * sum(1 for r in own if r['tag'] == 'Industrial' and r['level'] >= 2))
        for e in p.estates:
            p.est[e] *= 0.85
            if p.est[e] < -1.5:
                self.add_issue(p, ESTATE_ISSUE.get(e, 'Scandal')); p.est[e] += 2.0; self.stats['estate_crisis'] += 1
            th = self.q['tree_at']
            while p.tier[e] < 3 and p.stand[e] >= th[p.tier[e]]:
                p.tier[e] += 1; self.stats[f'tree_t{p.tier[e]}'] += 1
                if p.tier[e] == 1:
                    p.discard.append('C:' + bots.pick_card(self, p, ESTATE_CARDS.get(e, ['Ministry'])))
                elif p.tier[e] == 2:
                    best = bots.best_slot_region(self, p)
                    if best: self.draft_enhancement(p, best)
                else:
                    self.vp(p, 'Capstones', 1)
                    p.fourth.add('ministry')
                    self.stats['capstone_' + e] += 1
        if self.turn % self.q['offer_every'] == 0:
            pleased = [e for e in p.estates if p.est[e] >= 1.5]
            if pleased:
                e = max(pleased, key=lambda e: p.est[e])
                have = collections.Counter(c[2:] for c in p.deck + p.hand + p.discard if c.startswith('C:'))
                pool = [c for c in ESTATE_CARDS[e] if have[c] < 2 and not (c in POLICIES and c in p.policies) and not (c == 'Charter' and getattr(p, 'extra_slots', 0) >= 2)] or ESTATE_CARDS[e]
                opts = self.rng.sample(pool, min(3, len(pool)))
                p.discard.append('C:' + bots.pick_card(self, p, opts)); self.stats['estate_offers'] += 1
        # one queued enhancement draft
        dq = getattr(p, 'draft_q', [])
        if dq: self.draft_enhancement(p, dq.pop(0)); p.draft_q = dq

    def petitions_round(self, p):
        t = self.turn
        for pt in list(p.petitions):
            if self.petition_met(p, pt):
                p.petitions.remove(pt); self.vp(p, 'Petitions', pt['vp']); self.est_add(p, pt['est'], 1.5); self.stats['petition_met'] += 1; self.stats['deliver_met'] += pt['kind'] == 'deliver'
            elif t >= pt['due']:
                p.petitions.remove(pt); self.est_add(p, pt['est'], -1.0); self.stats['petition_lapsed'] += 1
        if t % 2 == 0 and len(p.petitions) < 2:
            e = self.rng.choice(p.estates)
            kind = 'deliver' if self.rng.random() < 0.4 else None
            kind = kind or {'Nobility': 'regions', 'Army': 'battle', 'Merchants': 'route', 'Industrialists': 'levelup', 'Workers': 'peace',
                    'Clergy': 'peace', 'Academy': 'expedition', 'Crown': 'calm', 'Admiralty': 'route', 'Chancery': 'covert'}[e]
            hard = self.rng.random() < 0.35
            base = dict(regions=len(self.owned(p.pid)), battle=p.bwins, route=len(p.routes), levelup=sum(r['level'] for r in self.owned(p.pid)),
                        expedition=self.stats_p(p, 'exp'), covert=p.covert_log['wins'], peace=t)
            need = {'deliver': 1, 'regions': 2 + hard, 'battle': 1 + hard, 'route': 1, 'levelup': 1 + hard, 'peace': 3 + hard, 'calm': 0, 'expedition': 2 + hard, 'covert': 1 + hard}[kind]
            pt = dict(est=e, kind=kind, base=base.get(kind, 0), need=need, due=t + 4, vp=2 if hard else 1, start=t)
            if kind == 'deliver': pt['good'] = self.rng.choice(ESTATE_WANTS[e]); pt['need'] = 1 + hard
            p.petitions.append(pt)

    def stats_p(self, p, k): return p.discovery
    def petition_met(self, p, pt):
        k = pt['kind']
        if k == 'deliver':
            if p.stock[pt['good']] >= pt['need']: p.stock[pt['good']] -= pt['need']; self.stats['deliver_' + pt['good']] += pt['need']; return True
            return False
        if k == 'regions': return len(self.owned(p.pid)) >= pt['base'] + pt['need']
        if k == 'battle': return p.bwins >= pt['base'] + pt['need']
        if k == 'route': return len(p.routes) >= pt['base'] + pt['need']
        if k == 'levelup': return sum(r['level'] for r in self.owned(p.pid)) >= pt['base'] + pt['need']
        if k == 'expedition': return p.discovery >= pt['base'] + 2 * pt['need']
        if k == 'covert': return p.covert_log['wins'] >= pt['base'] + pt['need']
        if k == 'peace': return self.turn >= pt['start'] + pt['need'] - 1 and self.turn - p.last_war >= pt['need']
        if k == 'calm': return self.turn >= pt['due'] - 1 and not any(r['unrest'] for r in self.owned(p.pid))
        return False

    def unrest_round(self):
        for r in self.R.values():
            o = r['owner']
            if o is None or o < 0 or not r['unrest']: continue
            if self.turn - r['unrest_t'] >= self.q['unrest_riot']:
                self.check_defection(r)
                if r['owner'] == o and r['unrest']:
                    if r['level'] > 1: r['level'] -= 1
                    r['unrest'] = False; self.stats['riots'] += 1

    def disposition_round(self):
        for k in list(self.disp):
            self.disp[k] *= 0.9
            if abs(self.disp[k]) < 0.05: del self.disp[k]
        for p in self.players:
            pull = 0.1 * (len(p.wonders) + sum(1 for r in self.owned(p.pid) if r['rtype'] in CULTURAL and r['level'] >= 2))
            if not pull: continue
            for n in self.adj_owned(p.pid):
                r = self.R[n]
                if r['owner'] is not None and r['owner'] >= 0 and not self.at_war(p.pid, r['owner']): self.disp[(n, p.pid)] += min(0.5, pull)

    def war_measures_round(self, p):
        wars = [w for k, w in self.wars.items() if p.pid in k]
        for t0 in [t for t in p.bonds if t <= self.turn]:
            p.bonds.remove(t0); self.add_issue(p, 'Debt Due')
        if 'Total War' in p.policies:
            if wars:
                for e in p.estates:
                    if e != 'Army': self.est_add(p, e, -0.4)
            else:                                   # demobilizing from total war is a hangover
                p.policies.discard('Total War'); self.add_issue(p, 'Debt Due'); self.add_issue(p, 'Debt Due'); self.stats['total_war_ended'] += 1
        if not wars: return
        dur = max(self.turn - w['start'] for w in wars)
        if dur < 3 or (self.turn - p.last_offer) < 2: return
        squeeze = sum(p.front_frac.values())
        tier = 3 if (dur >= 7 or squeeze >= 1.2) else (2 if (dur >= 5 or squeeze >= 0.5) else 1)
        pool = [c for t in range(1, tier + 1) for c in WAR_MEASURES[t]
                if not (c in CARDS and 'policy' in CARDS[c][1] and CARDS[c][1]['policy'] in p.policies)]
        if c_ := [c for c in pool if c != 'Sell the Colonies' or self.overseas(p)]: pool = c_
        offer = self.rng.sample(pool, min(3, len(pool)))
        p.last_offer = self.turn; self.stats['war_offers'] += 1
        pick = bots.pick_war_measure(self, p, offer)
        if pick:
            p.discard.append('C:' + pick); self.stats['wm_' + pick] += 1; self.stats['war_measures_taken'] += 1
        else: self.stats['war_measures_declined'] += 1

    def war_round(self):
        for p in self.players: self.war_measures_round(p)
        for k, w in list(self.wars.items()):
            a, b = k
            for x, y in ((a, b), (b, a)):
                px = self.players[x]
                gained = w['score'][x] - w['last_score'].get(x, 0)
                pass   # the cost of war is the front's basket in the ledger, plus the war-measure offers
                w['last_score'][x] = w['score'][x]
                if 'Cloud Dreadnought' in px.wonders: w['score'][x] += 1
                held = sum(1 for n in w['occ'][x] if self.R[n]['owner'] == x)
                w['score'][x] += 0.5 * min(3, held)
            bots.peace_talks(self, k, w)

    # ------------------------------------------------------------------ scoring
    def award_value(self, p, name):
        own = self.owned(p.pid)
        if name == 'Colonial Empire': return 2 * len(self.overseas(p)) + sum(1 for m in p.routes.values() if m == 'sea')
        if name == 'Greatest Dominion': return self.land(p.pid)
        if name == 'Grand Army': return round(sum(u['hp'] for a in self.armies_of(p.pid) for u in a['units']), 1)
        if name == 'Glory': return p.bwins
        if name == 'Conquests': return sum(1 for r in own if r['conq'] is not None)
        if name == 'Workshop of the World': return sum(r['level'] for r in own if r['tag'] == 'Industrial') + 2 * sum(1 for r in own if 'City' in r['imps'])
        if name == 'Grand Towns': return sum(1 for r in own if r['level'] >= 3)
        if name == 'Patron of the Arts': return 2 * len(p.wonders) + sum(r['level'] for r in own if r['rtype'] in CULTURAL)
        if name == 'Contented Realm': return sum(1 for r in own if r.get('content')) + round(sum(max(0, p.est[e]) for e in p.estates) / 2, 1)
        if name == 'Merchant Princes': return len(p.routes)
        if name == 'Long Peace': return 0 if self.wars_of(p.pid) else self.turn - p.last_war
        if name == 'Kingmaker': return sum(1 for k in self.minors if self.get_rel(p.pid, k) >= 6)
        if name == "Explorers' Society": return p.discovery
        if name == 'Curiosities': return p.legends + p.vp_src['Relics']
        if name == 'Arcane Patronage': return 2 * len(self.circles_of(p)) + sum(1 for r in own if r.get('circle') and r['circle']['revealed'])
        if name == 'Spymaster': return p.covert_log['wins']
        return 0

    def first(self, key):
        if key not in self.firsts: self.firsts[key] = self.turn

    def contact_round(self):
        """Who borders whom (by land, or across a shared sea), and economic friction."""
        t = self.turn; owner = {rn: r['owner'] for rn, r in self.R.items()}
        for p in self.players:
            own = self.owned(p.pid)
            land = any(isinstance(owner[n], int) and owner[n] >= 0 and owner[n] != p.pid for r in own for n in r['adj'])
            if land and p.contact_t is None: p.contact_t = t
            sea = land or any(isinstance(owner[n], int) and owner[n] >= 0 and owner[n] != p.pid for r in own for s in r['seas'] for n in self.seas[s]['regions'])
            if sea and p.sea_contact_t is None: p.sea_contact_t = t
            if land: self.stats['contact_land_nr'] += 1
            if t in (6, 12, 18): self.stats[f'contact_r{t}'] += land
            if t in (4, 8, 12, 16): self.stats[f'land_r{t}'] += self.land(p.pid)
            if any(isinstance(owner[rn], int) and owner[rn] >= 0 and owner[rn] != p.pid for rn in p.routes): self.first('route_into_rival')
            if any(self.R[rn]['far'] and owner[rn] != p.pid and isinstance(owner[rn], int) and owner[rn] >= 0 for r in own if r['far'] for rn in r['adj']):
                self.first('colonies_touch')
        if any(p.contact_t for p in self.players): self.first('land_contact')

    def dev_points(self, p):
        """Development: each tier above the first, plus each City."""
        return sum(r['level'] - 1 + ('City' in r['imps']) for r in self.owned(p.pid))

    def final_scoring(self):
        for p in self.players:          # land tracks, scored on what you hold at the end
            os_ = self.overseas(p); nr = int(sum((self.q['dom_overseas'] if r['name'] in os_ else 1) * ((len(r['terr']) / self.size_of(r) + (self.q.get('whole_dom', 0) if self.whole(r) else 0)) if self.q.get('territories') else 1) for r in self.owned(p.pid) if r['conq'] is None or self.turn - r['conq'] >= self.q['dom_hold'])); dv = self.dev_points(p)
            self.stats['end_regions_sum'] += nr; self.stats['end_dev_sum'] += dv
            d = sum(1 for m in self.q['dominion_ms'] if nr >= m)
            if d: self.vp(p, 'Dominion', d)
            d = sum(1 for m in self.q['dev_ms'] if dv >= m)
            if d: self.vp(p, 'Development', d)
        for a in self.award_set:
            c = list(AWARDS[a])
            if self.n <= 4 and len(c) > 2: c = c[:-1]
            if self.n >= 8 and len(c) >= 3: c = c + [1]
            vals = collections.defaultdict(list)
            for p in self.players: vals[self.award_value(p, a)].append(p)
            place = 0
            for v in sorted(vals, reverse=True):
                if place >= len(c) or v <= 0: break
                g = vals[v]; share = sum((c + [0] * 9)[place:place + len(g)]) / len(g)
                for p in g:
                    s = int(round(share))
                    if s: self.vp(p, 'Awards', s); p.vp_src['aw:' + a] += s
                place += len(g)
