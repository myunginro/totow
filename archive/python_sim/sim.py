"""Kleinstaaten v0.2 board-game simulator.

A deliberately simplified but faithful implementation of the v0.2 paper rules,
played by heuristic bots, to measure game length, balance and victory pacing.
"""
import random, math, collections, statistics, json, sys, copy

RES = ['I', 'F', 'N', 'G', 'S']  # Industry, Fuel, Influence, Gold, Supply
TRACKS = ['Dominion', 'Progress', 'Wealth', 'Prestige', 'Accord']

# ---------------------------------------------------------------- parameters
P = dict(
    hand=5, energy=3, energy_cap=6, base_cap=4,
    start_pool=dict(I=2, F=0, N=1, G=2, S=2), start_pop=3, start_popcap=4,
    gen_str=4, gen_rdy=3,
    vp_target=20, amb_trigger=4, amb_first=5, amb_second=2,
    lordship_str=3, annex_univ=4, annex_charter=2,
    kingdom_str=7, kingdom_annex=5, militarist_str=6, city_str=10, str_per_supply=4, tac_mode='got', final_all=True, extra_turns=1, aggr=None, map='small', seat_rot=0, rand_order=False, exhaust_dev=False, smart_sell=False, coalition=False, capital_garrison=0, vorland_bonus=2, market=False, contract_cost=2, surplus_div=3, salt_contract_cost=1, salt_start_contracts=True, salt_import_w=2, kingdom_contract_rel=7, partner_penalty=True, bread_riots=True, max_contracts=5, target_leader=False, starter_devplans=2, pop_per_supply=4, diet_every=0, amb_distinct=False, one_amb_per_cycle=False, gen_cap=10,
    develop_univ_E=2, develop_univ_I=4,
    drift_every=3, max_turns=40,
    imperial=False, emperor_vp=3,
)

FEATURE = {
    'City':      dict(pitch=dict(G=1, N=1), verb='recruit', path='General'),
    'Farmland':  dict(pitch=dict(S=2), verb='grow', path='General'),
    'Coal':      dict(pitch=dict(I=2), verb='produce', main='I', path='Engineering'),
    'Oil':       dict(pitch=dict(F=2, I=1), verb='produce', main='F', path='Engineering'),
    'Port':      dict(pitch=dict(G=1, S=1), verb='trade', path='Commerce'),
    'Cathedral': dict(pitch=dict(N=2), verb='sermon', path='Court'),
}
IMPROVEMENTS = {
    'Factory':  ['Coal', 'Oil', 'City'],
    'Exchange': ['Port', 'City'],
    'Chapel':   ['Cathedral', 'City'],
    'Granary':  None, 'RailDepot': None, 'Barracks': None,
    'Fortress': None, 'Housing': None,
}

# ---------------------------------------------------------------- map
SEATS = ['NW', 'NE', 'SE', 'SW']
HIGHLAND = {'NW': 'Coal', 'NE': 'Oil', 'SE': 'Cathedral', 'SW': 'Port'}
BORDERS = {  # name: feature, npc kind, adjacent (farmland of A, highlands of B)
    'North': ('Port', 'kingdom', 'NW', 'NE', 'Valdris'),
    'East':  ('Coal', 'militarist', 'NE', 'SE', 'Ostmark'),
    'South': ('Cathedral', 'kingdom', 'SE', 'SW', 'SanktAldo'),
    'West':  ('Oil', 'militarist', 'SW', 'NW', 'Westerwald'),
}


def build_map():
    if P.get('map') == 'big':
        return build_big_map()
    R = {}
    def add(name, feat, prov, slots, npc=None, npc_str=0, kind=None):
        R[name] = dict(name=name, feat=feat, prov=prov, slots=slots, imps=[], traits=[],
                       owner=None, npc=npc, npc_str=npc_str, npc_base=npc_str, kind=kind, adj=set())
    for s in SEATS:
        add(f'{s} Capital', 'City', s, 3)
        add(f'{s} Farmland', 'Farmland', s, 2, npc=f'{s}-lord1', npc_str=P['lordship_str'], kind='lordship')
        add(f'{s} Highlands', HIGHLAND[s], s, 2, npc=f'{s}-lord2', npc_str=P['lordship_str'], kind='lordship')
        for a, b in [('Capital', 'Farmland'), ('Capital', 'Highlands'), ('Farmland', 'Highlands')]:
            R[f'{s} {a}']['adj'].add(f'{s} {b}'); R[f'{s} {b}']['adj'].add(f'{s} {a}')
    for name, (feat, kind, a, b, npc) in BORDERS.items():
        st = P['kingdom_str'] if kind == 'kingdom' else P['militarist_str']
        add(name, feat, 'Marches', 3 if kind == 'kingdom' else 2, npc=npc, npc_str=st, kind=kind)
        for r in (f'{a} Farmland', f'{b} Highlands', 'Kronstadt'):
            if r == 'Kronstadt':
                continue
            R[name]['adj'].add(r); R[r]['adj'].add(name)
    add('Kronstadt', 'City', 'Marches', 3, npc='Kronstadt', npc_str=P['city_str'], kind='city')
    R['Kronstadt']['imps'].append('Exchange')
    for name in BORDERS:
        R[name]['adj'].add('Kronstadt'); R['Kronstadt']['adj'].add(name)
    return R


def build_big_map():
    R = {}
    def add(name, feat, prov, slots, npc=None, npc_str=0, kind=None):
        R[name] = dict(name=name, feat=feat, prov=prov, slots=slots, imps=[], traits=[],
                       owner=None, npc=npc, npc_str=npc_str, npc_base=npc_str, kind=kind, adj=set())
    def link(a, b):
        R[a]['adj'].add(b); R[b]['adj'].add(a)
    for s in SEATS:
        add(f'{s} Capital', 'City', s, 3)
        for i, f in enumerate(['Farmland', 'Coal', 'Port', 'Cathedral']):
            add(f'{s} {f}', f, s, 2, npc=f'{s}-lord{i}', npc_str=P['lordship_str'], kind='lordship')
            link(f'{s} Capital', f'{s} {f}')
        link(f'{s} Farmland', f'{s} Coal'); link(f'{s} Port', f'{s} Cathedral')
    add('Kronstadt', 'City', 'Marches', 3, npc='Kronstadt', npc_str=P['city_str'], kind='city')
    R['Kronstadt']['imps'].append('Exchange')
    for name, (feat, kind, a, b, npc) in BORDERS.items():
        st = P['kingdom_str'] if kind == 'kingdom' else P['militarist_str']
        add(name, feat, 'Marches', 3 if kind == 'kingdom' else 2, npc=npc, npc_str=st, kind=kind)
        link(name, f'{a} Coal'); link(name, f'{b} Cathedral'); link(name, 'Kronstadt')
        fr = f'{a}-{b} Oilfield'
        add(fr, 'Oil', 'Frontier', 2, npc=f'{fr}-lord', npc_str=P['lordship_str'] + 1, kind='lordship')
        link(fr, f'{a} Port'); link(fr, f'{b} Farmland'); link(fr, name)
    return R

# ---------------------------------------------------------------- cards
# Non-region cards: cost E + resources, effect key, value hint, path, price
CARDS = {
    # starters
    'Peasants':    dict(E=None, pitch=dict(S=2), kind='basic'),
    'Workshop':    dict(E=None, pitch=dict(I=2), kind='basic'),
    'Clerks':      dict(E=None, pitch=dict(G=1, N=1), kind='basic'),
    'DevPlan':     dict(E=1, cost=dict(I=2), eff='develop', pitch=dict(I=1, G=1), kind='dev'),
    'Levy':        dict(E=1, cost=dict(S=1), pop=1, eff=('str', 2), pitch=dict(S=1, G=1), kind='mil'),
    'Envoy':       dict(E=1, cost=dict(G=1), eff=('rel', 1), pitch=dict(G=2), kind='state'),
    'Charter':     dict(E=1, cost=dict(N=2), eff='charter', pitch=dict(N=1, G=1), kind='state'),
    # market: Engineering
    'SteamWorks':  dict(E=1, cost=dict(I=2), eff='develop_factory_draw', pitch=dict(I=2), price=4, path='Engineering'),
    'ArmoredCol':  dict(E=2, cost=dict(I=3, F=1), eff=('armor', 2), pitch=dict(I=1, F=1), price=4, path='Engineering'),
    'RailNetwork': dict(E=1, cost=dict(I=3), eff='rail2', pitch=dict(I=2), price=4, path='Engineering'),
    'ArtilleryPk': dict(E=2, cost=dict(I=3), eff=('tactic', 'Bombardment'), pitch=dict(I=2), price=4, path='Engineering'),
    'Landship':    dict(E=3, cost=dict(I=4, F=2), eff=('tactic', 'Landship'), pitch=dict(I=1, F=2), price=5, path='Engineering'),
    'Overtime':    dict(E=0, cost={}, eff='overtime', pitch=dict(I=2), price=3, path='Engineering'),
    # Commerce
    'BankingHouse': dict(E=1, cost=dict(G=2), eff='develop_exchange_gold', pitch=dict(G=2), price=4, path='Commerce'),
    'TradeCharter': dict(E=1, cost={}, eff='route', pitch=dict(G=1, N=1), price=3, path='Commerce'),
    'Mercenaries':  dict(E=1, cost=dict(G=3), eff=('tempstr', 3), pitch=dict(G=2), price=3, path='Commerce'),
    'Speculation':  dict(E=1, cost={}, eff=('gain', dict(G=3)), pitch=dict(G=1), price=3, path='Commerce'),
    'GrandFair':    dict(E=2, cost=dict(G=3), eff=('prestige', 2), pitch=dict(G=2), price=4, path='Commerce'),
    # Court
    'Marriage':     dict(E=1, cost=dict(N=2), eff=('rel', 2), pitch=dict(N=1, G=1), price=3, path='Court'),
    'ImperialFavor': dict(E=1, cost=dict(N=2), eff=('prestige', 1), pitch=dict(N=2), price=3, path='Court'),
    'AnnexTreaty':  dict(E=1, cost=dict(N=3), eff='treaty', pitch=dict(N=2), price=4, path='Court'),
    'CathedralWks': dict(E=1, cost=dict(I=2, N=1), eff='develop_chapel_prestige', pitch=dict(N=1, I=1), price=4, path='Court'),
    'Bureaucracy':  dict(E=1, cost={}, eff=('draw', 2), pitch=dict(N=1, G=1), price=3, path='Court'),
    # General
    'Commission':   dict(E=2, cost=dict(G=2), pop=2, eff='general', pitch=dict(S=1, G=1), price=4, path='General'),
    'Fortify':      dict(E=1, cost=dict(I=2), eff=('develop_kind', 'Fortress'), pitch=dict(I=2), price=3, path='General'),
    'GranaryPlan':  dict(E=1, cost=dict(I=1), eff=('develop_kind', 'Granary'), pitch=dict(S=2), price=3, path='General'),
    'HousingBlock': dict(E=1, cost=dict(I=1), eff=('develop_kind', 'Housing'), pitch=dict(I=1, S=1), price=3, path='General'),
    'FieldHosp':    dict(E=1, cost=dict(S=1), eff=('rdy', 2), pitch=dict(S=2), price=3, path='General'),
    # civ uniques
    'DieselFoundry': dict(E=1, cost=dict(I=2), eff='foundry', pitch=dict(I=2), civ='Eisenmark'),
    'LandshipCorps': dict(E=2, cost=dict(I=3, F=1), eff=('armor', 3), pitch=dict(I=1, F=1), civ='Eisenmark'),
    'RailBlitz':     dict(E=1, cost=dict(F=1), eff=('tempstr', 2), pitch=dict(F=1, I=1), civ='Eisenmark'),
    'SmokeSteel':    dict(E=0, cost={}, eff='overtime', pitch=dict(I=2), civ='Eisenmark'),
    'MerchPrinces':  dict(E=1, cost={}, eff='merchants', pitch=dict(G=2), civ='Saltmere'),
    'HiredComp':     dict(E=1, cost=dict(G=3), eff=('tempstr', 3), pitch=dict(G=2), civ='Saltmere'),
    'Credit':        dict(E=1, cost={}, eff='credit', pitch=dict(G=2), civ='Saltmere'),
    'Monopoly':      dict(E=1, cost=dict(G=2), eff='develop_exchange_prestige', pitch=dict(G=2), civ='Saltmere'),
    'PapalLegate':   dict(E=1, cost=dict(N=1), eff=('rel', 2), pitch=dict(N=2), civ='Aldenburg'),
    'Crusaders':     dict(E=2, cost=dict(N=2), eff=('str', 3), pitch=dict(N=2), civ='Aldenburg'),
    'Indulgences':   dict(E=1, cost={}, eff=('gain', dict(N=2, G=1)), pitch=dict(N=1, G=1), civ='Aldenburg'),
    'EcclAnnex':     dict(E=1, cost=dict(N=2), eff='eccl', pitch=dict(N=2), civ='Aldenburg'),
    'DrillSgt':      dict(E=1, cost={}, eff='drill', pitch=dict(S=2), civ='Vorland'),
    'GenStaff':      dict(E=1, cost=dict(S=1), eff=('tempstr', 2), pitch=dict(S=1, G=1), civ='Vorland'),
    'JunkerLevy':    dict(E=1, cost=dict(S=1), eff=('str', 2), pitch=dict(S=2), civ='Vorland'),
    'IronMarch':     dict(E=1, cost=dict(S=1), eff='ironmarch', pitch=dict(S=1, G=1), civ='Vorland'),
    # dead
    'Unrest': dict(E=None, pitch={}, kind='dead'),
    'Claim': dict(E=0, cost={}, eff=('tempstr', 2), pitch=dict(N=1), kind='claim'),
}
MARKET_LIST = [k for k, v in CARDS.items() if 'price' in v]
CIVS = {
    'Eisenmark': dict(path='Engineering', cards=['DieselFoundry', 'LandshipCorps', 'RailBlitz', 'SmokeSteel']),
    'Saltmere':  dict(path='Commerce', cards=['MerchPrinces', 'HiredComp', 'Credit', 'Monopoly']),
    'Aldenburg': dict(path='Court', cards=['PapalLegate', 'Crusaders', 'Indulgences', 'EcclAnnex']),
    'Vorland':   dict(path='Military', cards=['DrillSgt', 'GenStaff', 'JunkerLevy', 'IronMarch']),
}
TACTICS = {
    'SteadyLine': (2, 'hold2'), 'Flanking': (1, 'support2'), 'Volley': (3, None),
    'Entrench': (1, 'home2'), 'DesperateCharge': (5, 'extra_loss'), 'Feint': (0, 'cap_loss'),
    'Bombardment': (3, 'fort2'), 'Landship': (5, 'rdy2'), 'Ambush': (0, 'home3'), 'ForcedMarch': (2, None),
}
START_TACTICS = ['SteadyLine', 'Flanking', 'Volley', 'Entrench', 'DesperateCharge', 'Feint']
NPC_TACTICS = [0, 1, 2, 2, 3, 4]

# ---------------------------------------------------------------- state


class Player:
    def __init__(self, pid, seat, civ, rng):
        self.pid, self.seat, self.civ = pid, seat, civ
        self.pool = dict(P['start_pool'])
        self.cap = {r: P['base_cap'] for r in RES}
        self.pop, self.popcap = P['start_pop'], P['start_popcap']
        self.deck, self.hand, self.discard = [], [], []
        self.gens = []
        self.tactics = list(START_TACTICS)
        self.tac_used = []
        self.prestige = 0
        self.vp = 0
        self.bank = 0
        self.routes = set()
        self.civpile = [c for c in CIVS[civ]['cards'] for _ in range(2)]
        rng.shuffle(self.civpile)
        self.sold = 0
        self.vp_src = collections.Counter()
        self.tempstr = 0


class Game:
    def __init__(self, seed, civs=None, params=None, log=False):
        self.rng = random.Random(seed)
        if params:
            P.update(params)
        self.R = self.make_map()
        civs = civs or list(CIVS)
        order = list(civs)
        self.rng.shuffle(order)
        seats = self.seat_names()
        self.players = [Player(i, seats[(i + P['seat_rot']) % 4], order[i], self.rng) for i in range(4)]
        self.rel = {}
        self.npc_rel = {}
        for a in range(4):
            for b in range(a + 1, 4):
                self.rel[(a, b)] = 5
            for k in self.kingdom_names():
                self.npc_rel[(a, k)] = 5
        self.war = set()
        self.ambitions = []  # (pid, track)
        self.turn = 0
        self.logging = log
        self.logs = []
        self.market_deck = [c for c in MARKET_LIST for _ in range(2)]
        self.rng.shuffle(self.market_deck)
        self.market = [self.market_deck.pop() for _ in range(5)]
        self.stats = collections.Counter()
        self.battle_records = []
        self.first_pvp_war = None
        self.emperor = None
        self.amb_counts = collections.Counter()
        self.price = dict(I=2, F=2, S=2)
        self.demand = collections.Counter(); self.supply = collections.Counter()
        self.contracts = collections.defaultdict(list)  # region -> [buyer pids]
        self.price_moves = 0
        self.lead_history = []
        self._salt_init = True
        for p in self.players:
            cap = self.R[f'{p.seat} Capital']
            cap['owner'] = p.pid
            cap['imps'].append('Palace')
            if p.civ == 'Eisenmark': cap['imps'].append('Factory'); p.cap['I'] += 2
            if p.civ == 'Vorland': cap['imps'].append('Barracks')
            if p.civ == 'Saltmere': cap['imps'].append('Exchange'); p.cap['G'] += 2
            if p.civ == 'Aldenburg': cap['imps'].append('Chapel'); p.cap['N'] += 2
            p.gens.append(dict(reg=cap['name'], str=P['gen_str'] + (P['vorland_bonus'] if p.civ == 'Vorland' else 0), rdy=P['gen_rdy'], armor=0))
            basics = ['Peasants', 'Peasants', 'Workshop', 'Workshop', 'Clerks'] if P['map'] != 'big' else ['Peasants', 'Workshop', 'Clerks']
            p.deck = [('R', cap['name'])] + basics + ['DevPlan'] * P['starter_devplans'] + ['Levy', 'Envoy', 'Charter']
            self.rng.shuffle(p.deck)
            if p.civ == 'Aldenburg':
                for k in self.kingdom_names():
                    self.npc_rel[(p.pid, k)] = 6

    def tracks(self):
        return TRACKS

    def make_map(self):
        return build_map()

    def seat_names(self):
        return SEATS

    def kingdom_names(self):
        return ['Valdris', 'SanktAldo']

    def annex_res(self, npc):
        return 'G' if npc == 'Valdris' else 'N'

    def salt_start_regions(self):
        return ('North', 'South')

    def post_init(self):
        if P['market'] and P['salt_start_contracts']:
            for p in self.players:
                if p.civ == 'Saltmere':
                    for rn in self.salt_start_regions():
                        self.contracts[rn].append(p.pid); p.deck.append(('C', rn))
                    self.rng.shuffle(p.deck)

    # ---------------- helpers
    def log(self, s):
        if self.logging:
            self.logs.append(f'T{self.turn}: {s}')

    def key(self, a, b):
        return (a, b) if a < b else (b, a)

    def get_rel(self, a, b):
        if isinstance(b, str):
            return self.npc_rel.get((a, b), 5)
        return self.rel[self.key(a, b)]

    def set_rel(self, a, b, v):
        v = max(1, min(9, v))
        if isinstance(b, str):
            self.npc_rel[(a, b)] = v
        else:
            self.rel[self.key(a, b)] = v

    def owned(self, pid):
        return [r for r in self.R.values() if r['owner'] == pid]

    def trade_partners(self, a, b):
        for k, v in self.contracts.items():
            o = self.R[k]['owner']
            if (o == a and b in v) or (o == b and a in v):
                return True
        return False

    def adjacent_players(self, a, b):
        for r in self.owned(a):
            for n in r['adj']:
                if self.R[n]['owner'] == b:
                    return True
        return False

    def gain(self, p, res, sell=True):
        for k, v in res.items():
            room = p.cap[k] - p.pool[k]
            p.pool[k] = min(p.cap[k], p.pool[k] + v)
            if P['market'] and k in ('I', 'F', 'S'):
                self.supply[k] += v
            if P['market'] and sell and k in ('I', 'F', 'S') and v > room:
                over = v - max(room, 0)
                g = (over * self.price[k]) // P['surplus_div']
                p.pool['G'] = min(p.cap['G'], p.pool['G'] + g)
                self.stats['surplus_gold'] += g

    def can_pay(self, p, cost, pop=0):
        return all(p.pool.get(k, 0) >= v for k, v in cost.items()) and p.pop - pop >= 1

    def pay(self, p, cost, pop=0):
        for k, v in cost.items():
            p.pool[k] -= v
            if P['market'] and k in ('I', 'F', 'S'):
                self.demand[k] += v
        p.pop -= pop

    def draw(self, p, n):
        for _ in range(n):
            if not p.deck:
                p.deck, p.discard = p.discard, []
                self.rng.shuffle(p.deck)
                if not p.deck:
                    return
            p.hand.append(p.deck.pop())

    def occupied(self, reg, pid):
        for q in self.players:
            if q.pid != pid and any(g['reg'] == reg for g in q.gens):
                return True
        return False

    def region_pitch(self, p, rname):
        r = self.R[rname]
        if r['owner'] != p.pid or self.occupied(rname, p.pid):
            return {}
        out = dict(FEATURE[r['feat']]['pitch'])
        if 'Factory' in r['imps']:
            main = FEATURE[r['feat']].get('main', 'I')
            out[main] = out.get(main, 0) + 1
        if 'Exchange' in r['imps']:
            out['G'] = out.get('G', 0) + 1
        for t in r['traits']:
            if t == 'Industrious':
                main = max(out, key=out.get) if out else 'I'
                out[main] = out.get(main, 0) + 1
        return out

    def region_output(self, rname):
        r = self.R[rname]
        out = dict(FEATURE[r['feat']]['pitch'])
        if 'Factory' in r['imps']:
            main = FEATURE[r['feat']].get('main', 'I')
            out[main] = out.get(main, 0) + 1
        if 'Exchange' in r['imps']:
            out['G'] = out.get('G', 0) + 1
        return out

    def trade_res(self, out):
        for k in ('F', 'I', 'S'):
            if out.get(k):
                return k
        return None

    def contract_quote(self, p, rname):
        r = self.R[rname]
        owner = r['owner']
        if owner == p.pid:
            return None, 0
        if owner is not None and self.key(p.pid, owner) in self.war:
            return None, 0
        if owner is None and not r['npc']:
            return None, 0
        if self.occupied(rname, owner if owner is not None else -1) and owner is not None:
            return None, 0
        out = self.region_output(rname)
        k = self.trade_res(out)
        cost = max(0, (self.price[k] if k else 1) - 1)
        if p.civ == 'Saltmere':
            cost = max(0, cost - 1)
        near = any(n in r['adj'] for n in (x['name'] for x in self.owned(p.pid)))
        if not near and p.civ != 'Saltmere':
            cost += 1
        return out, cost

    def contract_pitch(self, p, rname):
        out, cost = self.contract_quote(p, rname)
        if out is None or p.pool['G'] < cost:
            return False
        if self.res_value(p, out) < 0.5 * cost:
            return False
        p.pool['G'] -= cost
        owner = self.R[rname]['owner']
        k = self.trade_res(out)
        if owner is not None:
            q = self.players[owner]
            earn = (self.price[k] if k else 1) + (1 if q.civ == 'Saltmere' else 0)
            q.pool['G'] = min(q.cap['G'], q.pool['G'] + earn)
            self.stats['export_gold'] += earn
        if k: self.demand[k] += 1
        self.gain(p, out, sell=False)
        self.stats['contract_uses'] += 1
        return True

    def slots(self, rname):
        r = self.R[rname]
        n = 1 + sum(1 for i in r['imps'] if i in ('Exchange', 'RailDepot', 'Factory'))
        if r['owner'] is not None and self.players[r['owner']].civ == 'Saltmere':
            n += 1
        return n

    def contract_target(self, p):
        if sum(1 for v in self.contracts.values() if p.pid in v) >= P['max_contracts']:
            return None
        best = None
        mine = {x['name'] for x in self.owned(p.pid)}
        for rname, r in self.R.items():
            if r['owner'] == p.pid or r['feat'] in ('City', 'Cathedral'):
                continue
            if r['owner'] is None:
                if r['kind'] not in ('kingdom', 'city'):
                    continue
                if r['kind'] == 'kingdom' and self.get_rel(p.pid, r['npc']) < P['kingdom_contract_rel']:
                    continue
            if p.pid in self.contracts[rname] or len(self.contracts[rname]) >= self.slots(rname):
                continue
            if not (r['adj'] & mine) and p.civ != 'Saltmere':
                # must be within 2 steps
                if not any(self.R[n]['adj'] & mine for n in r['adj']):
                    continue
            out, cost = self.contract_quote(p, rname)
            if out is None:
                continue
            v = self.res_value(p, out) - 0.5 * cost + self.rng.random() * 0.1
            if best is None or v > best[0]:
                best = (v, rname)
        return best[1] if best and best[0] > 0.3 else None

    def sign_contract(self, p, rname):
        self.contracts[rname].append(p.pid)
        p.discard.append(('C', rname))
        self.stats['contracts'] += 1
        owner = self.R[rname]['owner']
        self.log(f'P{p.pid} signs contract on {rname} (owner {owner})')

    def card_pitch(self, p, c):
        if isinstance(c, tuple) and c[0] == 'C':
            return {}
        if isinstance(c, tuple):
            return self.region_pitch(p, c[1])
        return CARDS[c]['pitch']

    def res_value(self, p, res):
        w = dict(I=0.5, F=0.35 + (0.3 if any(g['armor'] for g in p.gens) else 0), N=0.6, G=0.6, S=0.5)
        v = 0
        for k, n in res.items():
            room = p.cap[k] - p.pool[k]
            v += w[k] * min(n, max(room, 0)) + 0.1 * max(0, n - max(room, 0))
        return v

    # ---------------- track measures
    def track(self, pid, t):
        p = self.players[pid]
        if t == 'Dominion':
            return len(self.owned(pid))
        if t == 'Progress':
            return sum(len([i for i in r['imps'] if i != 'Palace']) for r in self.owned(pid))
        if t == 'Wealth':
            if P['market']:
                imports = sum(1 for v in self.contracts.values() if pid in v)
                return p.pool['G'] + (3 if p.civ == 'Saltmere' else 2) * self.exports(pid) + (P['salt_import_w'] * imports if p.civ == 'Saltmere' else 0)
            return p.pool['G'] + (3 if p.civ == 'Saltmere' else 2) * len(p.routes)
        if t == 'Prestige':
            return p.prestige
        if t == 'Accord':
            n = sum(1 for q in range(4) if q != pid and self.get_rel(pid, q) >= 7)
            n += sum(1 for k in self.kingdom_names() if self.get_rel(pid, k) >= 7 and self.npc_alive(k))
            return n

    def npc_alive(self, npc):
        return any(r['npc'] == npc for r in self.R.values())

    def rank(self, pid, t):
        vals = sorted(((self.track(q, t), q) for q in range(4)), reverse=True)
        mine = self.track(pid, t)
        better = sum(1 for v, q in vals if v > mine)
        gap_to_next = None
        others = [v for v, q in vals if q != pid]
        return better + 1, mine - max(others)

    def score_tracks(self, tracks, final=False):
        for t in tracks:
            vals = collections.defaultdict(list)
            for q in range(4):
                vals[self.track(q, t)].append(q)
            levels = sorted(vals, reverse=True)
            pts = [P['amb_first'], P['amb_second']]
            place = 0
            for lv in levels:
                if place >= 2 or lv <= 0:
                    break
                group = vals[lv]
                share = sum(pts[place:place + len(group)]) // len(group)
                for q in group:
                    self.players[q].vp += share
                    self.players[q].vp_src[t] += share
                place += len(group)
        if P['imperial']:
            self.election()

    def election(self):
        # 7 electors: 4 capitals, Kronstadt, Valdris(North), SanktAldo(South) regions
        votes = collections.Counter()
        for rname in [f'{s} Capital' for s in SEATS] + ['Kronstadt', 'North', 'South']:
            r = self.R[rname]
            if r['owner'] is not None:
                votes[r['owner']] += 1
            else:
                k = {'North': 'Valdris', 'South': 'SanktAldo'}.get(rname)
                if k:
                    best = max(range(4), key=lambda q: (self.get_rel(q, k), self.players[q].pool['N']))
                    if self.get_rel(best, k) >= 6:
                        votes[best] += 1
                else:
                    best = max(range(4), key=lambda q: (self.players[q].prestige, self.players[q].pool['G']))
                    votes[best] += 1
        if votes:
            top = votes.most_common()
            if len(top) == 1 or top[0][1] > top[1][1]:
                self.emperor = top[0][0]
                self.players[self.emperor].vp += P['emperor_vp']
                self.players[self.emperor].vp_src['Emperor'] += P['emperor_vp']
                self.log(f'Election: P{self.emperor} becomes Emperor')

    # ---------------- improvements
    def exports(self, pid):
        return sum(len(v) for k, v in self.contracts.items() if self.R[k]['owner'] == pid)

    def legal_imps(self, r):
        out = []
        free = r['slots'] - len([i for i in r['imps'] if i != 'Palace'])
        if free <= 0:
            return out
        for imp, feats in IMPROVEMENTS.items():
            if imp in r['imps']:
                continue
            if feats is None or r['feat'] in feats:
                out.append(imp)
        return out

    def imp_value(self, p, r, imp):
        path = CIVS[p.civ]['path']
        v = {'Factory': 4.5, 'Exchange': 4, 'Chapel': 3.5, 'Granary': 2.5, 'RailDepot': 3.5,
             'Barracks': 2.5, 'Fortress': 2.0, 'Housing': 2.0}[imp]
        if imp == 'Factory' and path == 'Engineering': v += 1.5
        if imp == 'Exchange' and path == 'Commerce': v += 1.5
        if imp == 'Chapel' and path == 'Court': v += 1.5
        if imp in ('Barracks', 'Fortress') and path == 'Military': v += 1.5
        if imp == 'Housing' and p.pop >= p.popcap - 1: v += 2
        if imp == 'Granary' and p.pool['S'] >= p.cap['S'] - 1: v += 1
        if imp == 'Fortress' and self.threat(p, r['name']) > 0: v += 2
        return v

    def best_develop(self, p, kind=None, feats=None):
        best = None
        for r in self.owned(p.pid):
            for imp in self.legal_imps(r):
                if kind and imp != kind:
                    continue
                v = self.imp_value(p, r, imp) + self.rng.random() * 0.05
                if best is None or v > best[0]:
                    best = (v, r['name'], imp)
        return best

    def build(self, p, rname, imp):
        r = self.R[rname]
        r['imps'].append(imp)
        if imp == 'Factory':
            p.cap[FEATURE[r['feat']].get('main', 'I')] += 2
        elif imp == 'Exchange':
            p.cap['G'] += 2
        elif imp == 'Chapel':
            p.cap['N'] += 2
        elif imp == 'Granary':
            p.cap['S'] += 2
        elif imp == 'Housing':
            p.popcap += 2
        self.stats['improvements'] += 1
        self.log(f'P{p.pid} builds {imp} in {rname}')

    # ---------------- threat / military estimates
    def gen_power(self, p, g):
        return g['str'] + (g['armor'] if p.pool['F'] >= 0 else 0)

    def defense_of(self, rname, vs_pid=None):
        r = self.R[rname]
        d = 0
        if r['owner'] is None and r['npc']:
            d = r['npc_str'] + (1 if r['kind'] in ('kingdom', 'city') else 0)
        elif r['owner'] is not None:
            q = self.players[r['owner']]
            gs = [g for g in q.gens if g['reg'] == rname]
            d = max([self.gen_power(q, g) + 1 for g in gs], default=1)
        if 'Fortress' in r['imps']:
            d += 2
        if r['owner'] is not None and r['feat'] == 'City' and 'Palace' in r['imps']:
            d += P['capital_garrison']
        return d

    def threat(self, p, rname):
        r = self.R[rname]
        t = 0
        for n in r['adj']:
            rn = self.R[n]
            if rn['owner'] is None and rn['kind'] == 'militarist':
                t = max(t, rn['npc_str'])
            for q in self.players:
                if q.pid == p.pid:
                    continue
                for g in q.gens:
                    if g['reg'] == n:
                        t = max(t, self.gen_power(q, g))
        return t - self.defense_of(rname)

    # ---------------- turn
    def play_turn(self):
        self.turn += 1
        order = [(self.turn - 1 + i) % 4 for i in range(4)]
        if P['rand_order']:
            order = list(range(4)); self.rng.shuffle(order)
        for p in self.players:
            p.tempstr = 0
            self.draw(p, P['hand'])
        for pid in order:
            self.plan_and_resolve_cards(self.players[pid])
        orders = {p.pid: self.plan_orders(p) for p in self.players}
        self.resolve_orders(orders)
        if self.turn % 3 == 0:
            self.npc_raids()
        for p in self.players:
            self.upkeep(p)
        shop_order = list(self.players)
        if P['rand_order']:
            self.rng.shuffle(shop_order)
        for p in shop_order:
            self.shop(p)
        for p in self.players:
            p.discard.extend(p.hand)
            p.hand = []
        if self.turn % P['drift_every'] == 0:
            for a in range(4):
                for b in range(a + 1, 4):
                    if self.adjacent_players(a, b):
                        if P['market'] and self.trade_partners(a, b):
                            continue
                        self.set_rel(a, b, self.get_rel(a, b) - 1)
        for (a, b) in list(self.war):
            pass
        # peace: wars older with no fighting
        for w in list(self.war):
            if self.rng.random() < 0.15:
                self.war.discard(w)
                self.set_rel(w[0], w[1], 3)
        if P['market']:
            for r in self.R.values():
                if r['owner'] is not None and self.occupied(r['name'], r['owner']):
                    k = self.trade_res(self.region_output(r['name']))
                    if k: self.demand[k] += 2
            for k in ('I', 'F', 'S'):
                old = self.price[k]
                if self.demand[k] > 1.15 * self.supply[k] + 1:
                    self.price[k] = min(5, self.price[k] + 1)
                elif self.supply[k] > 1.15 * self.demand[k] + 1:
                    self.price[k] = max(1, self.price[k] - 1)
                if self.price[k] != old: self.price_moves += 1
            self.demand.clear(); self.supply.clear()
            self.stats['price_sum'] += sum(self.price.values())
        # npc recovery
        for r in self.R.values():
            if r['owner'] is None and r['npc'] and r['npc_str'] < r['npc_base']:
                r['npc_str'] += 1
        trig = (self.turn % P['diet_every'] == 0) if P['diet_every'] else (len(set(t for _, t in self.ambitions)) >= P['amb_trigger'] if P['amb_distinct'] else len(self.ambitions) >= P['amb_trigger'])
        if trig and P['market']:
            k = self.rng.choice(['I', 'F', 'S'])
            self.price[k] = max(1, min(5, self.price[k] + self.rng.choice([-1, 1])))
            if P['bread_riots'] and self.price['S'] >= 4:
                for p in self.players:
                    if p.pop >= 6:
                        p.discard.append('Unrest'); self.stats['bread_riots'] += 1
        if trig and self.ambitions:
            tracks = sorted(set(t for _, t in self.ambitions))
            self.score_tracks(tracks)
            self.stats['scorings'] += 1
            self.log(f'Ambition scoring {tracks}: ' + ', '.join(f'P{p.pid}={p.vp}' for p in self.players))
            self.ambitions = []
        lead = max(self.players, key=lambda p: p.vp)
        self.lead_history.append((self.turn, [p.vp for p in self.players]))

    # ---------------- card phase
    def plan_and_resolve_cards(self, p):
        energy = P['energy'] + p.bank
        p.bank = 0
        hand = p.hand
        p.hand = []
        # decide region-card free plays and action candidates
        play_list, pitch_list = [], []
        cap_reg = f'{p.seat} Capital'
        prov_cards = [c for c in hand if isinstance(c, tuple) and c[0] == 'R' and self.R[c[1]]['prov'] == p.seat]
        options = []
        for c in hand:
            if c == 'Unrest':
                pitch_list.append(c)
                continue
            if isinstance(c, tuple) and c[0] == 'C':
                pitch_list.append(c)
                continue
            if isinstance(c, tuple):
                r = self.R[c[1]]
                if r['owner'] != p.pid:
                    pitch_list.append(c); continue
                cost_e = 0 if 'RailDepot' in r['imps'] else 1
                if 'Palace' in r['imps'] and len(prov_cards) >= 2:
                    cost_e = 0
                v_play, desc = self.region_play_value(p, c[1])
                v_pitch = self.res_value(p, self.region_pitch(p, c[1]))
                options.append(dict(card=c, E=cost_e, val=v_play - v_pitch, kind='region'))
                pitch_list.append(c)  # default pitch, may be promoted
            else:
                spec = CARDS[c]
                if spec.get('E') is None:
                    pitch_list.append(c); continue
                v = self.card_value(p, c)
                v_pitch = self.res_value(p, spec['pitch'])
                options.append(dict(card=c, E=spec['E'], val=v - v_pitch, kind='action'))
                pitch_list.append(c)
        # greedy choose plays by value per energy
        chosen = []
        options.sort(key=lambda o: -(o['val'] / max(o['E'], 0.5)))
        e_left = energy
        for o in options:
            if o['val'] <= 0.2:
                continue
            if o['E'] <= e_left:
                chosen.append(o)
                e_left -= o['E']
        for o in chosen:
            pitch_list.remove(o['card'])
        # pitch the rest
        for c in pitch_list:
            if isinstance(c, tuple) and c[0] == 'C':
                self.contract_pitch(p, c[1])
            else:
                self.gain(p, self.card_pitch(p, c))
        p.discard.extend(pitch_list)
        # resolve chosen (pay if possible)
        for o in sorted(chosen, key=lambda o: -o['val']):
            c = o['card']
            if o['kind'] == 'region':
                ok = self.region_play(p, c[1])
            else:
                spec = CARDS[c]
                if self.can_pay(p, spec.get('cost', {}), spec.get('pop', 0)):
                    self.pay(p, spec.get('cost', {}), spec.get('pop', 0))
                    ok = self.apply_effect(p, c)
                    if not ok:
                        self.gain(p, spec.get('cost', {}))
                        p.pop += spec.get('pop', 0)
                else:
                    ok = False
                    self.gain(p, spec['pitch'])
                if not ok:
                    e_left += o['E']
            if o['kind'] == 'action' and ok and P['exhaust_dev'] and self.exhausts(c):
                self.stats['exhausted'] += 1
                continue
            p.discard.append(c)
        # universal actions with leftover energy
        e_left = self.universal_actions(p, e_left)
        p.bank = min(1, e_left)

    def exhausts(self, c):
        eff = CARDS[c].get('eff')
        if c == 'Claim':
            return True
        if isinstance(eff, str) and (eff.startswith('develop') or eff in ('rail2', 'foundry', 'general', 'charter', 'treaty', 'eccl')):
            return True
        if isinstance(eff, tuple) and eff[0] in ('develop_kind', 'tactic', 'armor'):
            return True
        return False

    def region_play_value(self, p, rname):
        r = self.R[rname]
        verb = FEATURE[r['feat']]['verb']
        if self.occupied(rname, p.pid):
            return 0, None
        pitch = self.region_pitch(p, rname)
        if 'Barracks' in r['imps'] and p.pool['S'] >= 1 and p.pop >= 2:
            need = self.need_strength(p)
            return 1.5 * (3 if verb == 'recruit' else 2) * (1.5 if need else 0.8), 'recruit'
        if verb == 'produce':
            res = dict(pitch); main = FEATURE[r['feat']]['main']; res[main] = res.get(main, 0) + 1
            return self.res_value(p, res), 'produce'
        if verb == 'recruit':
            if p.pool['S'] >= 1 and p.pop >= 2:
                return 2 * 1.5 * (1.5 if self.need_strength(p) else 0.7), 'recruit'
            return 0, None
        if verb == 'grow':
            if p.pop < p.popcap and p.pool['S'] >= 1:
                return 1.8 + (0.8 if 'Granary' in r['imps'] else 0), 'grow'
            return self.res_value(p, pitch), 'pitch'
        if verb == 'trade':
            return self.res_value(p, dict(G=pitch.get('G', 0) + len(p.routes))) + 0.2, 'trade'
        if verb == 'sermon':
            return 2 * (2 if 'Chapel' in r['imps'] else 1), 'sermon'
        return 0, None

    def region_play(self, p, rname):
        r = self.R[rname]
        _, verb = self.region_play_value(p, rname)
        pitch = self.region_pitch(p, rname)
        if verb == 'recruit':
            if p.pool['S'] >= 1 and p.pop >= 2:
                p.pool['S'] -= 1; p.pop -= 1
                g = self.pick_gen(p)
                bonus = 3 if (r['feat'] == 'City' and 'Barracks' in r['imps']) else 2
                if 'Martial' in r['traits']: bonus += 1
                g['str'] = min(P['gen_cap'], g['str'] + bonus)
                return True
            return False
        if verb == 'produce':
            main = FEATURE[r['feat']]['main']
            res = dict(pitch); res[main] = res.get(main, 0) + 1
            self.gain(p, res); return True
        if verb == 'grow':
            p.pool['S'] -= 1
            p.pop = min(p.popcap, p.pop + 1 + (1 if 'Granary' in r['imps'] else 0)); return True
        if verb == 'trade':
            self.gain(p, dict(G=pitch.get('G', 0) + len(p.routes))); return True
        if verb == 'sermon':
            p.prestige += 2 if 'Chapel' in r['imps'] else 1; return True
        self.gain(p, pitch)
        return True

    def supply_margin(self, p):
        income = p.pool['S'] + 2 * sum(1 for r in self.owned(p.pid) if r['feat'] == 'Farmland') * 0.6
        upkeep = sum(math.ceil(g['str'] / P['str_per_supply']) for g in p.gens if self.R[g['reg']]['owner'] != p.pid) + math.ceil(p.pop / P['pop_per_supply'])
        return income - upkeep

    def need_strength(self, p):
        if self.supply_margin(p) < 1:
            return False
        for g in p.gens:
            if self.threat(p, g['reg']) > -2:
                return True
        return self.best_attack_target(p, p.gens[0], margin=-2) is not None if p.gens else True

    def pick_gen(self, p):
        if not p.gens:
            cap = f'{p.seat} Capital'
            if self.R[cap]['owner'] != p.pid:
                own = self.owned(p.pid)
                cap = own[0]['name'] if own else cap
            p.gens.append(dict(reg=cap, str=1, rdy=2, armor=0))
        return min(p.gens, key=lambda g: g['str'])

    def card_value(self, p, c):
        spec = CARDS[c]
        eff = spec.get('eff')
        if not self.can_pay_est(p, spec):
            return 0
        if eff == 'develop' or (isinstance(eff, str) and eff.startswith('develop')):
            kind = {'develop_factory_draw': 'Factory', 'develop_exchange_gold': 'Exchange',
                    'develop_chapel_prestige': 'Chapel', 'develop_exchange_prestige': 'Exchange'}.get(eff)
            b = self.best_develop(p, kind)
            extra = {'develop_factory_draw': 1.2, 'develop_exchange_gold': 1.5, 'develop_chapel_prestige': 2,
                     'develop_exchange_prestige': 2}.get(eff, 0)
            return (b[0] + extra) if b else 0
        if isinstance(eff, tuple):
            k, x = eff
            if k == 'develop_kind':
                b = self.best_develop(p, x)
                return b[0] if b else 0
            if k == 'str':
                if self.supply_margin(p) < 1: return 0.2
                return 1.5 * x * (1.5 if self.need_strength(p) else 0.7)
            if k == 'armor':
                return 1.4 * x * (1.4 if self.need_strength(p) else 0.7)
            if k == 'tempstr':
                tgt = self.best_attack_target(p, max(p.gens, key=lambda g: g['str']), margin=-x) if p.gens else None
                return 2.5 * x if tgt else 0.3
            if k == 'rel':
                return self.rel_gain_value(p, x)[0]
            if k == 'prestige':
                return 2.2 * x
            if k == 'gain':
                return self.res_value(p, x)
            if k == 'draw':
                return 1.2 * x
            if k == 'rdy':
                return 1.0 if any(g['rdy'] < 3 for g in p.gens) else 0.2
            if k == 'tactic':
                return 3.5 if len(p.tactics) < 10 else 1.5
        if eff == 'charter' or eff == 'treaty' or eff == 'eccl':
            t = self.annex_target(p, eff)
            return 7 if t else 0
        if eff == 'route':
            if P['market']:
                return 3.5 if self.contract_target(p) else 0
            return 3 if self.route_target(p) is not None else 0
        if eff == 'general':
            return 5 if len(p.gens) < 3 and len(self.owned(p.pid)) >= 3 else 0.5
        if eff == 'rail2':
            n = sum(1 for r in self.owned(p.pid) if 'RailDepot' in self.legal_imps(r))
            return 3.5 * min(2, n)
        if eff == 'overtime':
            return self.res_value(p, dict(I=3)) - 2
        if eff == 'merchants':
            return self.res_value(p, dict(G=1 + len(p.routes))) + 1.2
        if eff == 'credit':
            return self.res_value(p, dict(G=2)) + (0.8 if p.routes else 0)
        if eff == 'foundry':
            b = self.best_develop(p, 'Factory') or self.best_develop(p)
            return (b[0] + 0.5) if b else 0
        if eff == 'drill':
            return 2.0
        if eff == 'ironmarch':
            return 5 if len(p.gens) < 3 and len(self.owned(p.pid)) >= 3 else 3
        return 0.5

    def can_pay_est(self, p, spec):
        # optimistic: assume pitched cards could cover up to 2 extra
        cost = spec.get('cost', {})
        short = sum(max(0, v - p.pool.get(k, 0)) for k, v in cost.items())
        return short <= 2 and p.pop - spec.get('pop', 0) >= 1

    def apply_effect(self, p, c):
        spec = CARDS[c]
        eff = spec['eff']
        if isinstance(eff, str) and eff.startswith('develop'):
            kind = {'develop_factory_draw': 'Factory', 'develop_exchange_gold': 'Exchange',
                    'develop_chapel_prestige': 'Chapel', 'develop_exchange_prestige': 'Exchange'}.get(eff)
            b = self.best_develop(p, kind)
            if not b:
                return False
            self.build(p, b[1], b[2])
            if eff == 'develop_factory_draw': self.draw(p, 1); p.discard.extend(p.hand); p.hand = []
            if eff == 'develop_exchange_gold': self.gain(p, dict(G=2))
            if eff in ('develop_chapel_prestige', 'develop_exchange_prestige'): p.prestige += 1
            return True
        if isinstance(eff, tuple):
            k, x = eff
            if k == 'develop_kind':
                b = self.best_develop(p, x)
                if not b: return False
                self.build(p, b[1], b[2]); return True
            if k == 'str':
                g = self.pick_gen(p); g['str'] = min(P['gen_cap'], g['str'] + x); return True
            if k == 'armor':
                g = max(p.gens, key=lambda g: g['str']) if p.gens else self.pick_gen(p)
                g['armor'] += x; return True
            if k == 'tempstr':
                p.tempstr += x; return True
            if k == 'rel':
                _, tgt = self.rel_gain_value(p, x)
                if tgt is None: return False
                self.set_rel(p.pid, tgt, self.get_rel(p.pid, tgt) + x); return True
            if k == 'prestige':
                p.prestige += x; return True
            if k == 'gain':
                self.gain(p, x); return True
            if k == 'draw':
                return True  # approximated: drawn cards pitched next turn (value folded in)
            if k == 'rdy':
                for g in p.gens: g['rdy'] = min(5, g['rdy'] + x)
                return True
            if k == 'tactic':
                if len(p.tactics) >= 8:
                    p.tactics.remove(min(p.tactics, key=lambda t: TACTICS[t][0]))
                p.tactics.append(x); return True
        if eff in ('charter', 'treaty', 'eccl'):
            t = self.annex_target(p, eff)
            if not t: return False
            self.take_region(p, t, 'annex'); return True
        if eff == 'route' and P['market']:
            ct = self.contract_target(p)
            if not ct: return False
            self.sign_contract(p, ct); return True
        if eff == 'route':
            q = self.route_target(p)
            if q is None: return False
            self.open_route(p, q); self.set_rel(p.pid, q, self.get_rel(p.pid, q) + 1); return True
        if eff == 'general':
            if len(p.gens) >= 3: return False
            own = self.owned(p.pid)
            if not own: return False
            p.gens.append(dict(reg=own[0]['name'], str=3, rdy=2, armor=0)); return True
        if eff == 'rail2':
            n = 0
            for r in self.owned(p.pid):
                if n < 2 and 'RailDepot' in self.legal_imps(r):
                    self.build(p, r['name'], 'RailDepot'); n += 1
            return n > 0
        if eff == 'overtime':
            self.gain(p, dict(I=3)); p.discard.append('Unrest'); return True
        if eff == 'merchants':
            n_tr = (self.exports(p.pid) + sum(1 for v in self.contracts.values() if p.pid in v)) if P['market'] else len(p.routes)
            self.gain(p, dict(G=1 + n_tr)); return True
        if eff == 'credit':
            self.gain(p, dict(G=2))
            if p.routes:
                q = next(iter(p.routes)); self.set_rel(p.pid, q, self.get_rel(p.pid, q) + 1)
            return True
        if eff == 'foundry':
            b = self.best_develop(p, 'Factory') or self.best_develop(p)
            if not b: return False
            self.build(p, b[1], b[2]); self.gain(p, dict(F=1)); return True
        if eff == 'drill':
            for g in p.gens: g['rdy'] = min(5, g['rdy'] + 2)
            g = self.pick_gen(p); g['str'] += 1; return True
        if eff == 'ironmarch':
            if len(p.gens) < 3 and len(self.owned(p.pid)) >= 3:
                own = self.owned(p.pid); p.gens.append(dict(reg=own[0]['name'], str=2, rdy=2, armor=0))
            else:
                g = self.pick_gen(p); g['str'] += 2
            return True
        return False

    def rel_gain_value(self, p, x):
        best = (0.3, None)
        targets = [q for q in range(4) if q != p.pid] + [k for k in self.kingdom_names() if self.npc_alive(k)]
        for t in targets:
            cur = self.get_rel(p.pid, t)
            if not isinstance(t, str) and self.key(p.pid, t) in self.war:
                continue
            v = 0.6 * x
            if cur < 7 <= cur + x: v += 3
            if isinstance(t, str) and cur < 8 <= cur + x: v += 3  # annex threshold
            if isinstance(t, str) and cur >= 6: v += 1
            v += self.rng.random() * 0.01
            if v > best[0]:
                best = (v, t)
        return best

    def annex_target(self, p, mode):
        best = None
        for r in self.owned(p.pid):
            for n in r['adj']:
                rn = self.R[n]
                if rn['owner'] is not None or not rn['npc']:
                    continue
                if rn['kind'] == 'lordship':
                    if best is None or self.rng.random() < 0.5:
                        best = n
                if rn['kind'] == 'kingdom' and mode in ('treaty', 'eccl') and self.get_rel(p.pid, rn['npc']) >= 8:
                    best = n
        return best

    def route_target(self, p):
        cands = [q for q in range(4) if q != p.pid and q not in p.routes
                 and self.key(p.pid, q) not in self.war and self.get_rel(p.pid, q) >= 4]
        if not cands:
            return None
        return max(cands, key=lambda q: (self.get_rel(p.pid, q), self.rng.random()))

    def open_route(self, p, q):
        p.routes.add(q); self.players[q].routes.add(p.pid)
        self.stats['routes'] += 1

    def take_region(self, p, rname, how):
        r = self.R[rname]
        old = r['owner']
        r['owner'] = p.pid
        if r['npc']:
            npc = r['npc']
            r['npc'] = None; r['npc_str'] = 0
        if old is not None:
            q = self.players[old]
            card = ('R', rname)
            for pile in (q.deck, q.hand, q.discard):
                if card in pile:
                    pile.remove(card)
            q.discard.append('Claim')
            if q.routes and p.pid in q.routes:
                q.routes.discard(p.pid); p.routes.discard(q.pid)
            self.stats['pvp_captures'] += 1
            if 'Palace' in r['imps']:
                self.stats['capitals_lost'] += 1
            # one improvement may be damaged
            if [i for i in r['imps'] if i != 'Palace'] and self.rng.random() < 0.5:
                dmg = self.rng.choice([i for i in r['imps'] if i != 'Palace'])
                r['imps'].remove(dmg)
        if p.pid in self.contracts.get(rname, []):
            self.contracts[rname].remove(p.pid)
            for pile in (p.deck, p.hand, p.discard):
                if ('C', rname) in pile: pile.remove(('C', rname))
        p.discard.append(('R', rname))
        self.stats[f'take_{how}'] += 1
        self.log(f'P{p.pid} takes {rname} by {how}')
        self.pick(p, rname, how)

    def pick(self, p, rname, how):
        feat = self.R[rname]['feat']
        path = FEATURE[feat]['path']
        context = next((c for c in self.market_deck if CARDS[c].get('path') == path), None)
        opts = []
        if context: opts.append(('card', context))
        if p.civpile: opts.append(('civ', p.civpile[-1]))
        if self.market_deck: opts.append(('card', self.market_deck[-1]))
        opts.append(('trait', rname))
        best, bv = None, 1.0  # skip threshold
        for kind, x in opts:
            if kind == 'trait':
                v = 2.5
            else:
                v = self.card_value(p, x) * 0.6 + 1.0
            if v > bv:
                best, bv = (kind, x), v
        if best is None:
            self.gain(p, dict(G=1)); return
        kind, x = best
        if kind == 'card':
            self.market_deck.remove(x); p.discard.append(x)
        elif kind == 'civ':
            p.civpile.pop(); p.discard.append(x)
        else:
            self.R[x]['traits'].append(self.rng.choice(['Industrious', 'Martial']))

    def universal_actions(self, p, e):
        # Ambition
        if e >= 1 and p.hand == []:
            pass
        acts = []
        best_amb = None
        mine = sum(1 for q, _ in self.ambitions if q == p.pid)
        limit = 1 if P['one_amb_per_cycle'] else 2
        if mine < limit:
            for t in self.tracks():
                rk, gap = self.rank(p.pid, t)
                if self.track(p.pid, t) <= 0:
                    continue
                v = 4.5 if rk == 1 and gap >= 1 else (3 if rk == 1 else (1.5 if rk == 2 else 0))
                if any(t2 == t for _, t2 in self.ambitions):
                    v *= 0.6
                    if P['amb_distinct']: v = 0
                if best_amb is None or v > best_amb[0]:
                    best_amb = (v, t)
        if best_amb and best_amb[0] > 0:
            acts.append(('amb', 1, best_amb[0], best_amb[1]))
        t = self.annex_target(p, 'univ')
        acost = P['annex_univ'] - (1 if p.civ == 'Aldenburg' else 0)
        if t and p.pool['N'] >= acost:
            acts.append(('annex', 1, 7, t))
        b = self.best_develop(p)
        if b and p.pool['I'] >= P['develop_univ_I']:
            acts.append(('dev', P['develop_univ_E'], b[0], b))
        if P['market']:
            ct = self.contract_target(p)
            ccost = P['salt_contract_cost'] if p.civ == 'Saltmere' else P['contract_cost']
            if ct and p.pool['G'] >= ccost:
                acts.append(('contract', 1, 3.2, ct))
        q = self.route_target(p) if not P['market'] else None
        if q is not None:
            cost = 0 if self.get_rel(p.pid, q) >= 6 else 1
            if p.pool['G'] >= cost:
                acts.append(('route', 1, 3, q))
        # kingdoms annex at relation 8
        for r in self.owned(p.pid):
            for n in r['adj']:
                rn = self.R[n]
                if rn['owner'] is None and rn['kind'] == 'kingdom' and self.get_rel(p.pid, rn['npc']) >= 8:
                    res = self.annex_res(rn['npc'])
                    if p.pool[res] >= P['kingdom_annex']:
                        acts.append(('kannex', 1, 9, (n, res)))
        if p.pool['S'] >= 2 and p.pop >= 2 and self.need_strength(p):
            acts.append(('recruit', 1, 1.8, None))
        if 'Unrest' in p.discard + p.deck and (p.pool['N'] >= 2 or p.pool['G'] >= 2):
            acts.append(('calm', 1, 2.5, None))
        acts.sort(key=lambda a: -a[2] / a[1])
        did_amb = False
        for kind, cost, v, x in acts:
            if cost > e:
                continue
            if kind == 'amb' and not did_amb:
                self.ambitions.append((p.pid, x)); self.amb_counts[x] += 1; did_amb = True
                # discard a card: approximate by moving top deck card to discard
                if p.deck: p.discard.append(p.deck.pop())
                e -= 1
            elif kind == 'annex' and p.pool['N'] >= acost and self.R[x]['owner'] is None:
                p.pool['N'] -= acost; self.take_region(p, x, 'annex'); e -= 1
            elif kind == 'dev' and p.pool['I'] >= P['develop_univ_I']:
                b2 = self.best_develop(p)
                if b2:
                    p.pool['I'] -= P['develop_univ_I']; self.build(p, b2[1], b2[2]); e -= cost
                    if P['market']: self.demand['I'] += P['develop_univ_I']
            elif kind == 'route' and x not in p.routes:
                if self.get_rel(p.pid, x) < 6: p.pool['G'] -= 1
                self.open_route(p, x); self.set_rel(p.pid, x, self.get_rel(p.pid, x) + 1); e -= 1
            elif kind == 'contract' and p.pool['G'] >= ccost and len(self.contracts[x]) < self.slots(x):
                p.pool['G'] -= ccost; self.sign_contract(p, x); e -= 1
            elif kind == 'kannex' and self.R[x[0]]['owner'] is None:
                p.pool[x[1]] -= P['kingdom_annex']; self.take_region(p, x[0], 'annex'); e -= 1
            elif kind == 'recruit' and p.pool['S'] >= 2 and p.pop >= 2:
                gg=self.pick_gen(p); p.pool['S'] -= 2; p.pop -= 1; gg['str'] = min(P['gen_cap'], gg['str'] + 1); e -= 1
            elif kind == 'calm' and 'Unrest' in p.discard + p.deck:
                r = 'N' if p.pool['N'] >= 2 else 'G'
                if p.pool[r] >= 2:
                    p.pool[r] -= 2
                    (p.discard if 'Unrest' in p.discard else p.deck).remove('Unrest'); e -= 1
        return e

    # ---------------- orders
    def vp_leader(self):
        vps = [pl.vp for pl in self.players]
        top = max(vps)
        leaders = [i for i, v in enumerate(vps) if v == top]
        return leaders[0] if len(leaders) == 1 and top > 0 else None

    def war_cost_ok(self, p, q):
        if self.key(p.pid, q) in self.war:
            return True
        if P['coalition'] and q == self.vp_leader() and p.pid != q:
            return True
        rel = self.get_rel(p.pid, q)
        if rel >= 8:
            return CIVS[p.civ]['path'] == 'Military' and self.rng.random() < 0.3
        if rel >= 6:
            return p.prestige >= 2 and self.rng.random() < 0.5
        return True

    def declare_war(self, p, q):
        if self.key(p.pid, q) in self.war:
            return
        rel = self.get_rel(p.pid, q)
        if P['coalition'] and q == self.vp_leader():
            rel = 2  # declaring war on the leader is free
        if rel <= 2: p.prestige += 1
        elif rel == 3: p.pool['G'] = max(0, p.pool['G'] - 1)
        elif rel <= 5: p.prestige = max(0, p.prestige - 1)
        elif rel <= 7: p.prestige = max(0, p.prestige - 2); p.discard.append('Unrest')
        else:
            p.prestige = max(0, p.prestige - 3); p.discard.append('Unrest')
            for o in range(4):
                if o not in (p.pid, q): self.set_rel(p.pid, o, self.get_rel(p.pid, o) - 1)
        if P['market'] and self.trade_partners(p.pid, q):
            self.stats['wars_on_partners'] += 1
        self.war.add(self.key(p.pid, q))
        self.set_rel(p.pid, q, 2)
        self.stats['pvp_wars'] += 1
        if self.first_pvp_war is None:
            self.first_pvp_war = self.turn
        self.log(f'P{p.pid} declares war on P{q}')

    def best_attack_target(self, p, g, margin=1.0):
        best = None
        avg_tac = 2.0
        power = self.gen_power(p, g) + p.tempstr + avg_tac
        for n in self.R[g['reg']]['adj']:
            rn = self.R[n]
            if rn['owner'] == p.pid:
                continue
            if rn['owner'] is not None and not self.war_cost_ok(p, rn['owner']):
                continue
            if rn['owner'] is None and rn['kind'] in ('kingdom',) and self.get_rel(p.pid, rn['npc']) >= 7:
                continue  # prefer annexing friendly kingdoms
            d = self.defense_of(n) + 1.5
            adv = power - d
            if adv >= margin:
                val = adv + (6 if rn['kind'] == 'city' else 3) + (2 if rn['owner'] is not None else 0) + self.rng.random() * 0.3
                if P['target_leader'] and rn['owner'] is not None and rn['owner'] == self.vp_leader():
                    val += 4
                if P['market'] and P['partner_penalty'] and rn['owner'] is not None and self.trade_partners(p.pid, rn['owner']):
                    if adv < margin + 1.5:
                        continue
                    val -= 2
                if best is None or val > best[0]:
                    best = (val, n)
        return best

    def plan_orders(self, p):
        orders = []
        aggression = P['aggr'] if P['aggr'] is not None else {'Military': 0.5, 'Engineering': 1.0, 'Commerce': 1.8, 'Court': 1.5}[CIVS[p.civ]['path']]
        for g in p.gens:
            t = self.threat(p, g['reg'])
            tgt = self.best_attack_target(p, g, margin=aggression)
            if tgt and g['str'] >= 3:
                orders.append(('march', g, tgt[1]))
            elif g['rdy'] <= 1 or (t < -2 and g['str'] < 5):
                orders.append(('muster', g, None))
            else:
                orders.append(('hold', g, None))
        return orders

    def tac_avail(self, p):
        avail = [t for t in p.tactics if t not in p.tac_used or p.tac_used.count(t) < p.tactics.count(t)]
        if not avail:
            p.tac_used = []
            avail = list(p.tactics)
        return avail

    def tac_val(self, t, defending_home, fort):
        v, cond = TACTICS[t]
        if cond in ('hold2', 'home2') and defending_home: v += 2
        if cond == 'home3' and defending_home: v += 3
        if cond == 'fort2' and fort: v += 2
        return v

    def choose_tactic(self, p, g, mybase, oppbase, opp_vals, defending_home, fort):
        avail = self.tac_avail(p)
        est = statistics.mean(opp_vals) if opp_vals else 2
        vals = sorted(((self.tac_val(t, defending_home, fort), t) for t in avail))
        if P['tac_mode'] == 'best':
            return vals[-1][1], vals[-1][0]
        # cheapest card that wins vs the opponent's average; else the cheapest card
        need_tie_break = 1 if not defending_home else 0
        for v, t in vals:
            if mybase + v >= oppbase + est + need_tie_break:
                choice = (v, t)
                break
        else:
            # can't expect to win: sometimes gamble the top card, else dump the lowest
            choice = vals[-1] if self.rng.random() < 0.35 else vals[0]
        if choice[1] == 'Landship' and g['rdy'] < 2:
            choice = vals[0]
        return choice[1], choice[0]

    def resolve_orders(self, orders):
        marches = []
        for pid, ol in orders.items():
            p = self.players[pid]
            for kind, g, tgt in ol:
                if kind == 'muster':
                    if p.pool['S'] >= 1 and p.pop >= 2 and g['rdy'] >= 3:
                        p.pool['S'] -= 1; p.pop -= 1; g['str'] = min(P['gen_cap'], g['str'] + 2)
                    else:
                        g['rdy'] = min(5, g['rdy'] + 2)
                elif kind == 'march':
                    marches.append((p, g, tgt))
        # bounce: strongest march per target
        by_t = collections.defaultdict(list)
        for m in marches:
            by_t[m[2]].append(m)
        items = list(by_t.items())
        self.rng.shuffle(items)
        for tgt, ms in items:
            ms.sort(key=lambda m: -(m[1]['str'] + m[1]['armor']))
            if len(ms) > 1 and ms[0][1]['str'] == ms[1][1]['str']:
                continue
            p, g, _ = ms[0]
            if g not in p.gens:
                continue
            self.battle(p, g, tgt)

    def battle(self, p, g, tgt):
        r = self.R[tgt]
        defender = r['owner']
        fort = 'Fortress' in r['imps']
        if defender is not None:
            q = self.players[defender]
            if r['owner'] != p.pid:
                self.declare_war(p, defender)
            dgens = [x for x in q.gens if x['reg'] == tgt]
            # mutual: any defender gen also present?
            dg = max(dgens, key=lambda x: x['str'] + x['armor']) if dgens else None
            dbase = (dg['str'] + dg['armor'] + 1) if dg else 1
        else:
            q, dg = None, None
            dbase = r['npc_str'] + (1 if r['kind'] in ('kingdom', 'city') else 0)
            if r['kind'] == 'kingdom':
                self.set_rel(p.pid, r['npc'], 2)
        if fort: dbase += 2
        if defender is not None and 'Palace' in r['imps']:
            dbase += P['capital_garrison']
        abase = g['str'] + g['armor'] + p.tempstr
        # withdraw check
        if abase + 2 < dbase - 1:
            g['str'] = max(1, g['str'] - 1)
            self.stats['withdrawals'] += 1
            return
        if q is not None and dg is not None:
            dvals = [self.tac_val(t, True, False) for t in self.tac_avail(q)]
        else:
            dvals = NPC_TACTICS
        avals = [self.tac_val(t, False, fort) for t in self.tac_avail(p)]
        at, av = self.choose_tactic(p, g, abase, dbase, dvals, False, fort)
        p.tac_used.append(at)
        if at == 'Landship': g['rdy'] -= 2
        if q is not None and dg is not None:
            dt, dv = self.choose_tactic(q, dg, dbase, abase, avals, True, False)
            q.tac_used.append(dt)
        elif q is not None:
            dv = 0
        else:
            dv = self.rng.choice(NPC_TACTICS)
        atot, dtot = abase + av, dbase + dv
        weaker_attacker = abase < dbase
        win = atot > dtot
        margin = abs(atot - dtot)
        self.stats['battles'] += 1
        self.battle_records.append(dict(base_diff=abase - dbase, attacker_won=win, pvp=defender is not None))
        if at == 'DesperateCharge': g['str'] -= 1
        if win:
            if margin <= 2: g['str'] -= 1
            if dg is not None:
                loss = margin
                retreat = sorted(n for n in r['adj'] if self.R[n]['owner'] == defender)
                dg['str'] -= loss if retreat else 2 * loss
                if dg['str'] <= 0 or not retreat:
                    if dg['str'] <= 0: q.gens.remove(dg)
                    else: dg['reg'] = retreat[0] if retreat else dg['reg']
                    if dg in q.gens and not retreat: q.gens.remove(dg)
                else:
                    dg['reg'] = retreat[0]
            g['reg'] = tgt
            if defender is not None:
                self.take_region(p, tgt, 'conquest')
            else:
                if r['kind'] == 'city':
                    self.take_region(p, tgt, 'conquest')
                else:
                    self.take_region(p, tgt, 'conquest')
            if defender is not None:
                self.set_rel(p.pid, defender, self.get_rel(p.pid, defender) - 1)
        else:
            loss = max(1, margin)
            g['str'] -= loss
            if dg is not None and margin <= 2: dg['str'] -= 1
            if q is None and r['npc']:
                r['npc_str'] = max(1, r['npc_str'] - (1 if margin <= 2 else 0))
        if g['str'] <= 0 and g in p.gens:
            p.gens.remove(g)
        g['str'] = max(g['str'], 0)

    def npc_raids(self):
        for r in self.R.values():
            if r['owner'] is None and r['kind'] == 'militarist':
                targets = [n for n in r['adj'] if self.R[n]['owner'] is not None]
                if not targets:
                    continue
                n = min(sorted(targets), key=lambda x: self.defense_of(x) + self.rng.random() * 0.5)
                d = self.defense_of(n) + self.rng.choice([0, 1, 1, 2])
                a = r['npc_str'] + self.rng.choice(NPC_TACTICS)
                self.stats['npc_raids'] += 1
                owner = self.players[self.R[n]['owner']]
                if a > d:
                    imps = [i for i in self.R[n]['imps'] if i != 'Palace']
                    if imps:
                        self.R[n]['imps'].remove(self.rng.choice(imps))
                    else:
                        owner.discard.append('Unrest')
                    for gg in owner.gens:
                        if gg['reg'] == n: gg['str'] -= max(1, a - d)
                    owner.gens = [gg for gg in owner.gens if gg['str'] > 0]
                    self.stats['npc_raid_success'] += 1
                else:
                    r['npc_str'] = max(2, r['npc_str'] - 1)

    def upkeep(self, p):
        need = 0
        own = {r['name'] for r in self.owned(p.pid)}
        for g in p.gens:
            if g['reg'] not in own:
                need += math.ceil(g['str'] / P['str_per_supply'])
        need += math.ceil(p.pop / P['pop_per_supply'])
        paid = min(need, p.pool['S'])
        p.pool['S'] -= paid
        if P['market']:
            self.demand['S'] += paid
        for _ in range(need - paid):
            p.discard.append('Unrest')
            self.stats['famine'] += 1
        fuel = sum(g['armor'] for g in p.gens)
        if fuel:
            if p.pool['F'] >= fuel:
                p.pool['F'] -= fuel
            else:
                for g in p.gens:
                    if g['armor']:
                        g['armor'] -= 1
                        break
        for q in p.routes:
            self.gain(p, dict(G=1))

    def shop(self, p):
        # sell a basic card for thinning once regions >= 3
        allc = p.deck + p.discard
        nreg = sum(1 for c in allc if isinstance(c, tuple))
        sold = False
        for basic in ('Peasants', 'Workshop', 'Clerks'):
            if P.get('sell_basics', True) and nreg >= 3 and basic in p.discard:
                p.discard.remove(basic); self.gain(p, dict(G=1)); p.sold += 1; sold = True; break
        if not sold and P['smart_sell']:
            nonreg = [c for c in p.discard if not isinstance(c, tuple) and c not in ('Unrest',)]
            if len([c for c in allc if not isinstance(c, tuple)]) > nreg + 2 and nonreg:
                worst = min(nonreg, key=lambda c: self.card_value(p, c) if CARDS[c].get('E') is not None else -1)
                p.discard.remove(worst); self.gain(p, dict(G=1)); p.sold += 1
        # buy
        opts = [(self.card_value(p, c) + 1.5, c, CARDS[c]['price']) for c in self.market]
        if p.civpile:
            opts.append((self.card_value(p, p.civpile[-1]) + 2.5, ('civ',), 4))
        opts = [o for o in opts if o[2] <= p.pool['G']]
        if not opts:
            return
        v, c, price = max(opts, key=lambda o: o[0] - 0.3 * o[2])
        if v < 2.5:
            return
        # keep gold if Wealth is a declared ambition and we lead
        p.pool['G'] -= price
        if c == ('civ',):
            p.discard.append(p.civpile.pop())
        else:
            self.market.remove(c); p.discard.append(c)
            if self.market_deck:
                self.market.append(self.market_deck.pop())
        self.stats['buys'] += 1

    # ---------------- main loop
    def run(self):
        self.post_init()
        trigger_turn = None
        while self.turn < P['max_turns']:
            self.play_turn()
            if trigger_turn is None and max(p.vp for p in self.players) >= P['vp_target']:
                trigger_turn = self.turn
                self.log('Great War triggered')
            elif trigger_turn is not None and self.turn >= trigger_turn + P['extra_turns']:
                break
        pre = max(self.players, key=lambda p: (p.vp, len(self.owned(p.pid))))
        if P['final_all']:
            self.score_tracks(self.tracks(), final=True)
        post = max(self.players, key=lambda p: (p.vp, len(self.owned(p.pid))))
        self.stats['final_flip'] = int(pre is not post)
        if trigger_turn is None:
            self.stats['timeout'] += 1
        ranking = sorted(self.players, key=lambda p: (p.vp, len(self.owned(p.pid))), reverse=True)
        return ranking


def summarize(n, params=None, seed0=0):
    res = collections.defaultdict(list)
    wins_civ, wins_seat = collections.Counter(), collections.Counter()
    src = collections.Counter()
    amb = collections.Counter()
    battles = []
    lead_mid_wins = 0; lead_mid_n = 0
    for i in range(n):
        base = dict(PARAMS_BASE)
        if params: base.update(params)
        P.clear(); P.update(base)
        g = Game(seed0 + i)
        rank = g.run()
        w = rank[0]
        wins_civ[w.civ] += 1; wins_seat[w.seat] += 1; wins_seat['pid%d' % w.pid] += 1
        res['turns'].append(g.turn)
        res['win_vp'].append(w.vp)
        res['margin'].append(rank[0].vp - rank[1].vp)
        res['pvp_wars'].append(g.stats['pvp_wars'])
        res['pvp_captures'].append(g.stats['pvp_captures'])
        res['first_war'].append(g.first_pvp_war or 99)
        res['battles'].append(g.stats['battles'])
        res['scorings'].append(g.stats['scorings'])
        res['improvements'].append(g.stats['improvements'] / 4)
        res['regions_end'].extend(len(g.owned(p.pid)) for p in g.players)
        res['famine'].append(g.stats['famine'])
        res['timeout'].append(g.stats['timeout'])
        res['final_flip'].append(g.stats['final_flip'])
        res['capitals_lost'].append(g.stats['capitals_lost'])
        for key in ('contracts', 'contract_uses', 'export_gold', 'surplus_gold', 'wars_on_partners', 'bread_riots'):
            res[key].append(g.stats[key])
        res['price_moves'].append(g.price_moves)
        res['avg_price'].append(g.stats['price_sum'] / max(1, g.turn) / 3)
        res['withdrawals'].append(g.stats['withdrawals'])
        res['npc_raid_success'].append(g.stats['npc_raid_success'])
        for p in g.players:
            for k, v in p.vp_src.items():
                src[k] += v
            deck = p.deck + p.discard + p.hand
            res['deck_size'].append(len(deck))
            res['region_share'].append(sum(1 for c in deck if isinstance(c, tuple) or c in ('Peasants','Workshop','Clerks')) / max(1, len(deck)))
        amb.update(g.amb_counts)
        battles.extend(g.battle_records)
        mid = g.lead_history[len(g.lead_history) // 2][1] if g.lead_history else None
        if mid and max(mid) > 0:
            leaders = [i for i, v in enumerate(mid) if v == max(mid)]
            if len(leaders) == 1:
                lead_mid_n += 1
                if g.players[leaders[0]] is w:
                    lead_mid_wins += 1
    def m(x): return round(statistics.mean(x), 2)
    out = dict(
        games=n,
        turns_mean=m(res['turns']), turns_p10=sorted(res['turns'])[n // 10], turns_p90=sorted(res['turns'])[9 * n // 10],
        timeout_rate=m(res['timeout']),
        winner_vp=m(res['win_vp']), margin=m(res['margin']),
        close_games=round(sum(1 for x in res['margin'] if x <= 3) / n, 2),
        pvp_wars=m(res['pvp_wars']), pvp_captures=m(res['pvp_captures']),
        first_war_turn_median=statistics.median(res['first_war']),
        games_without_pvp_war=round(sum(1 for x in res['first_war'] if x == 99) / n, 2),
        battles=m(res['battles']), withdrawals=m(res['withdrawals']),
        scorings=m(res['scorings']), improvements_per_player=m(res['improvements']),
        regions_end_mean=m(res['regions_end']), famine_unrest=m(res['famine']),
        deck_size=m(res['deck_size']), region_share=m(res['region_share']),
        civ_winrate={k: round(v / n, 2) for k, v in sorted(wins_civ.items())},
        seat_winrate={k: round(v / n, 2) for k, v in sorted(wins_seat.items())},
        vp_sources={k: round(v / sum(src.values()), 2) for k, v in src.most_common()},
        ambitions_declared={k: round(v / sum(amb.values()), 2) for k, v in amb.most_common()},
        final_flip=m(res['final_flip']),
        capitals_lost=m(res['capitals_lost']),
        contracts=m(res['contracts']) if res['contracts'] else 0, contract_uses=m(res['contract_uses']) if res['contract_uses'] else 0,
        export_gold=m(res['export_gold']) if res['export_gold'] else 0, surplus_gold=m(res['surplus_gold']) if res['surplus_gold'] else 0,
        wars_on_partners=m(res['wars_on_partners']) if res['wars_on_partners'] else 0, bread_riots=m(res['bread_riots']) if res['bread_riots'] else 0,
        price_moves=m(res['price_moves']), avg_price=m(res['avg_price']),
        midgame_leader_wins=round(lead_mid_wins / max(1, lead_mid_n), 2),
    )
    close = [b for b in battles if -4 <= b['base_diff'] <= -1]
    out['weaker_side_win_rate'] = round(
        sum(1 for b in battles if (b['base_diff'] < 0 and b['attacker_won']) or (b['base_diff'] > 0 and not b['attacker_won'])) /
        max(1, sum(1 for b in battles if b['base_diff'] != 0)), 2)
    buckets = {}
    for lo, hi, name in [(-99, -3, 'attacker_weaker_3plus'), (-2, -1, 'attacker_weaker_1_2'), (0, 0, 'even'), (1, 2, 'attacker_stronger_1_2'), (3, 99, 'attacker_stronger_3plus')]:
        bb = [b for b in battles if lo <= b['base_diff'] <= hi]
        buckets[name] = (len(bb), round(sum(b['attacker_won'] for b in bb) / max(1, len(bb)), 2))
    out['battle_buckets'] = buckets
    out['attacker_win_rate'] = round(sum(1 for b in battles if b['attacker_won']) / max(1, len(battles)), 2)
    return out


PARAMS_BASE = dict(P)

if __name__ == '__main__':
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 200
    variant = json.loads(sys.argv[2]) if len(sys.argv) > 2 else {}
    print(json.dumps(summarize(n, variant), indent=1))
