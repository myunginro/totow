"""Kleinstaaten v0.7 full-game simulator.

Regions with identities and Works menus, start-small expansion, unit-based armies
resolved with battle.py, border disputes vs full wars, region happiness, improvement
picks with rarity, Imperial Diet scoring (5/3/1 + Imperial envy + Emperor).
Uses the world generator from sim3.py.
"""
import random, collections, math, statistics, json, sys
import sim, sim3, battle, world8

FOCI = ['war', 'trade', 'build', 'explore']
import pickle, os, copy


def load_world(seed, n, wp):
    key = f'worlds/{n}_{seed}_{abs(hash(json.dumps(wp, sort_keys=True))) % 10**8}.pkl'
    if os.path.exists(key):
        with open(key, 'rb') as f:
            return pickle.load(f)
    w = world8.gen_world8(random.Random(seed * 7919 + 13 + n), n, wp)
    with open(key, 'wb') as f:
        pickle.dump(w, f)
    return w
CIVS = ['Kesselmark', 'Vantaro', 'Ambara', 'Kaisen']
CIVS12 = CIVS + ['Qolla', 'Vellaine', 'Albis', 'Hanlin', 'Tavaru', 'Zaporova', 'Pashar', 'Novgara']
CIVS16 = CIVS12 + ['Morwen', 'Zanjar', 'Tarkhan', 'Columbra']
CIV_TAGS = {'Kesselmark': ('Industrial',), 'Qolla': ('Industrial', 'Frontier'), 'Vellaine': ('Rural',), 'Hanlin': ('Academic', 'Capital'),
            'Tavaru': ('Maritime',), 'Zaporova': ('Frontier',), 'Morwen': ('Maritime',)}
CIV_TAGS14 = {'Vantaro': ('Mercantile',), 'Ambara': ('Pious',), 'Novgara': ('Capital', 'Mercantile'), 'Zanjar': ('Maritime',)}
COUNTER = {'Hold': 'Envelop', 'Assault': 'Feigned Retreat', 'Skirmish': 'Assault', 'Envelop': 'Skirmish', 'Feigned Retreat': 'Envelop'}
ROLE = {'Levy': 'line', 'Conscripts': 'line', 'Grenadiers': 'line', 'Landship': 'line', 'Uhlans': 'cav', 'Cuirassiers': 'cav', 'Artillery': 'art', 'Jager': 'skirm'}
COMP = {'line': 0.55, 'cav': 0.15, 'art': 0.15, 'skirm': 0.15}
SHIPS = {'Merchantman': dict(cost=2, s=0.5, war=False), 'Frigate': dict(cost=3, s=3, war=True), 'Ironclad': dict(cost=6, s=7, war=True)}
GOOD_OF_TAG = {'Rural': 'Grain', 'Industrial': 'Steel', 'Mercantile': 'Cloth', 'Frontier': 'Timber'}
BASE_PRICE = {'Grain': 3, 'Steel': 3, 'Cloth': 3, 'Timber': 3, 'Spice': 6}
CRT_BANDS = [0.8, 1.0, 1.25, 1.5, 2.0, 3.0]
CRT = [  # rows d6 1..6, columns by ratio band
    ['Held', 'Held', 'Held', 'Held', 'Stalemate', 'Repulse', 'Rout'],
    ['Held', 'Held', 'Held', 'Stalemate', 'Repulse', 'Repulse', 'Collapse'],
    ['Held', 'Held', 'Stalemate', 'Repulse', 'Repulse', 'Rout', 'Collapse'],
    ['Held', 'Stalemate', 'Repulse', 'Repulse', 'Rout', 'Rout', 'Collapse'],
    ['Stalemate', 'Stalemate', 'Repulse', 'Rout', 'Rout', 'Collapse', 'Collapse'],
    ['Repulse', 'Repulse', 'Rout', 'Rout', 'Collapse', 'Collapse', 'Collapse']]
GOOD_VS = {'Assault': {'Skirmish'}, 'Hold': {'Assault'}, 'Envelop': {'Hold'}, 'Skirmish': {'Hold', 'Envelop'}, 'Feigned Retreat': {'Assault'}}
SIG = {'Coal Valley': ('sell2',), 'Oil Seep': ('gold', 2), 'Ironworks': ('unit', 'Artillery'), 'Railway Hub': ('lvl_disc', 2),
       'Market Town': ('gold', 2), 'Old Mint': ('gold_infl', 2), 'Canal Junction': ('contract',),
       'Hanseatic Harbor': ('ship', 'Merchantman'), 'Fishing Coast': ('calm', 2), 'Naval Base': ('ship', 'Frigate'), 'Spice Coast': ('sell2',),
       'Garrison Town': ('unit', 'Conscripts'), 'Fortress City': ('unit', 'Grenadiers'), 'Horse Plains': ('unit', 'Uhlans'), 'Arsenal Town': ('unit', 'Artillery'),
       'Breadbasket': ('sell2',), 'Noble Estates': ('infl_prest',), 'Vineyard Hills': ('prest_rel',), 'Poor Farm': ('manpower', 2), 'Spa Town': ('calm', 3), 'Tea Hills': ('sell2',),
       'Pilgrim Shrine': ('prestige', 1), 'Cathedral City': ('infl', 2), 'Monastery Valley': ('draw_infl', 1), 'University Town': ('draw', 2),
       'Forest March': ('unit', 'Jager'), 'Mountain Pass': ('unit', 'Jager'), 'Wild Moor': ('settle',), 'Old Castle': ('prestige', 2), 'Rubber Forest': ('sell2',),
       'Residenz': ('draw_infl', 2)}
HEADLINES = ['Railway Mania', 'Famine', 'Steel Boom', 'Spice Craze', 'Cloth Glut', 'Cholera', 'Bumper Harvest', 'Industrial Exhibition', 'Pilgrimage Year',
             'Gold Rush', 'War Scare', 'Peace Conference', 'Mercenary Glut', 'Trade Winds', 'Student Riots', 'Stock Crash', 'Royal Wedding']
QUEST_KINDS = ['regions', 'levelups', 'city', 'contracts', 'sell', 'mission', 'battle', 'conquer', 'settle', 'chart', 'prestige', 'gold', 'ships', 'loyal', 'army']
QUEST_AFFINITY = {'Kesselmark': ['levelups', 'city'], 'Vantaro': ['contracts', 'sell', 'gold'], 'Ambara': ['mission', 'prestige'], 'Kaisen': ['battle', 'army', 'conquer'],
                  'Qolla': ['levelups', 'city'], 'Vellaine': ['prestige', 'loyal'], 'Albis': ['army', 'gold'], 'Hanlin': ['levelups', 'prestige'],
                  'Tavaru': ['chart', 'ships', 'settle'], 'Zaporova': ['settle', 'regions'], 'Pashar': ['mission'], 'Novgara': ['loyal', 'regions'],
                  'Morwen': ['ships', 'chart'], 'Zanjar': ['sell', 'contracts', 'ships'], 'Tarkhan': ['battle', 'conquer', 'army'], 'Columbra': ['levelups', 'city']}
FOCUS_AFFINITY = {'war': ['battle', 'conquer', 'army'], 'trade': ['contracts', 'sell', 'gold'], 'build': ['levelups', 'city', 'loyal'], 'explore': ['settle', 'chart', 'regions']}
QUEST_TIERS = {'easy': (3, 2), 'medium': (5, 4), 'hard': (8, 7)}   # rounds to expire, VP
AGENDA = ['Railway Act', 'Naval Treaty', 'Free Trade Act', 'Concordat', 'Colonial Charter', 'Army Bill', 'Exhibition Act', 'Land Reform', 'Exploration Prize', 'Treasury Act', 'Protectorate Act']
AGENDA_KIND = {'Railway Act': 'city', 'Naval Treaty': 'ships', 'Free Trade Act': 'contracts', 'Concordat': 'prestige', 'Colonial Charter': 'settle', 'Army Bill': 'army',
               'Exhibition Act': 'levelups', 'Land Reform': 'loyal', 'Exploration Prize': 'chart', 'Treasury Act': 'gold', 'Protectorate Act': 'mission'}
FCARD = {'Kesselmark': ('Gun Foundry', 'unit', 'Artillery', 1), 'Vantaro': ('Bank of Vantaro', 'contract_gold', 5), 'Ambara': ('Highland Synod', 'prest_infl', 2, 1),
         'Kaisen': ("Daimyo's Call", 'unit', 'Conscripts', 1), 'Qolla': ('Silver Mountain', 'gold', 7), 'Vellaine': ('Grand Cru', 'sellgrain', 2),
         'Albis': ('Free Companies', 'gold', 3), 'Hanlin': ('Imperial Examination', 'draw', 3), 'Tavaru': ('Star Compass', 'voyage', 1),
         'Zaporova': ('Free Steppe', 'settle',), 'Pashar': ('Imperial Firman', 'firman', 1), 'Novgara': ('Veche Bell', 'calm_all', 1),
         'Morwen': ('Admiralty Order', 'ship', 'Ironclad'), 'Zanjar': ('Monsoon Fleet', 'ship_gold', 'Merchantman', 5), 'Tarkhan': ('Kurultai', 'unit', 'Uhlans', 1),
         'Columbra': ('Golden Spike', 'levelup',)}
PUBLIC_OBJ = ['Trading Empire', 'Merchant Marine', 'Grand Army', 'Humble a Great Power', 'Patron of Two', 'Industrial Heartland', 'Far Horizons', 'Navigator',
              'Topple the Leader', 'Market Maker', 'Sea Power', 'Twelve Provinces']
TRACKS = ['Dominion', 'Progress', 'Wealth', 'Prestige', 'Accord', 'Discovery']

Q = dict(hand=5, energy=3, works={1: 2, 2: 3, 3: 4}, diet_every=3, vp_target=45, max_turns=45,
         amb=(5, 3, 1), envy=2, emperor_vp=2, gold_cap=20, infl_cap=6,
         upkeep_rate=0.12, general_cost=(3, 2), general_upkeep=1, army_cap=8,
         mil_share=dict(war=0.5, trade=0.25, build=0.25, explore=0.25), mil_threat_bonus=0.25,
         dispute_aggr=dict(war=1.25, trade=1.35, build=1.3, explore=1.35), full_war_chance=0.15,
         peace_chance=0.2, dispute_turns=3, levelup_cost={1: 4, 2: 6}, settle_cost=(4, 2), mp_regen=0.25, buy_lordship=7, tax=0.4, war_damage=False, contracts=True, twelve=True, bergmark_garrison=False, units_any_region=True, composition=True, vorland_cost=0.9, alden_every=2, war_need_cut=0.05, wealth_trade_only=True, wealth_trade_lvl=2, contract_cost=3, contract_cost_trade=2, contract_cap=dict(trade=6, build=2, war=1, explore=2), contract_pay=1, export_earn=2, contract_wealth=3, export_wealth=3, levy_cap=1, integrate_turns=4, strong_npc=True, dispute_limited=True, garrisons=True, agreements=True, agree_cost=3, agree_income=1, agree_wealth=3, trade_focus_mult=1.8, mp_cap_base=4, trade_income=0.5, pick_cards=True, n_seats=4,
         v16=False, rail_cost=3, lane_len=5, cs_light=True, cb_needed=True, rail_screen=2, organic=False, war_rel=3, war_rel_chance=0.4, enc=False, enc2=False, v20=False, campaign_cost=2, weary_after=4, legend_fee=3, pass_gold=2, grudge_cap=4, need_add=0.0, wild_enc=0.6, v20f=False, v21=False, ws_base=0.40, ws_dur=0.04, ws_prog=0.08, ws_loss=0.03, laws=True, cabinet_cost=1, v22=False, land_reach=4, sea_reach=5, exchange_size=3, exchange_buys=1, sea_base=1, routes_per_ship=2, v3=False, passive_frac=0.4, route_frac=0.5, est_decay=0.7, griev_at=-2.0, adv_offer=2, v3b=False, drift_route=0.34, border_tension=0.1, ws_rel=0.06, crisis_chance=0.15, import_premium=2, v3c=False, city_upkeep=1.0, imp_upkeep=0.25, army_upkeep_all=1.0, works_to_gold=3, rally_gold=2, annex_gold=6, minor_annex_gold=8, expose_chance=0.3, tier_at=(4, 10), defect_at=3.0, trees=False, tree_at=(3, 8, 15), cities=False, city_works=6, city_bonus=2, city_per=4, warcost=False, finance=False, war_max=0, warmind=False, truce_full=5, truce_dispute=3, battle3=False, terms=False, gold_per_point=2, appetite_early=3, covert=False, renown_spend=False, renown_cap=12, agitate=False, fieldworks=False, renown=False, renown_rate=6, no_diet=False, siege=False, awards=False, award_reveal_every=4, cap_vp=2, city_vp=1, goal_vp=1, import_vp=1, wonder_vp=2, axes=False, axis_mult=2, ledgers=False, salad=False, tracks2=False, wealth_routes=False, packages=False, reactions=False, hybrid=False, v3m=False, aether=False, wonders=False, v3l=False, fog=False, infamy=True, kit=False, doctrines=False, integ=False, pos_score=False, supply_dist=False, pos_max=3, mobil=False, fuel=False, mob_rate=(0, 0.25, 0.4, 0.6), mob_cap=8, mob_works=(0, 0, 1, 2), field_grace=2, credit_base=0, interest=0.15, concession_cost=5, subsidy_gold=4, dispute_half=True, retinue_max=3, beast_chance=0.35, voyage_enc=0.5, visit_cost=2,
         v15=False, topple_vp=4, tribute=2, spoils_mult=2, ultimatum_ratio=2.2, pact_max=2, reserves=True,
         v14=False, pub_objectives=False, pub_vp=3, gp_strong=False, gp_size14=9, coalition_shift=1, factions3=False,
         sig=False, headlines=False, quests=False, agenda=False, agenda_vp=(3, 1), quest_gold=2,
         rules=False, reform=True, ruins_gold=2,
         fleets=True, market=True, fleet_cap=6, merchant_income=1, merchant_wealth=2, oversettle=(4, 2), voyage_len=3,
         sell_mult=dict(trade=0.85, build=1.0, war=1.0, explore=1.0), price_min=1, price_max=9, market_up=0.35, market_down=0.15,
         naval_share=dict(war=0.25, trade=0.1, build=0.1, explore=0.15), merchant_cap=dict(trade=4, build=1, war=0, explore=1),
         naval_battle_k=4, free_chart_dp=1,
         tokens=False, tok_income=3, tok_carry=2, army_cards=2, gen_tok=(1, 1, 2),
         tok_alloc=dict(war=(0.55, 0.3, 0.15), trade=(0.65, 0.15, 0.2), build=(0.7, 0.15, 0.15), explore=(0.7, 0.15, 0.15)), tok_war_shift=0.15,
         expedition_cost=3, festival_cost=2, rarity=(0.70, 0.25, 0.05), gp_every=2, gp_army=6,
         annex_infl=3, minor_annex_infl=5, mission_infl=2, reform_infl=3, coalition=True)

RTYPES = {
    'City': ['Market Town', 'University Town', 'Garrison Town', 'Old Mint', 'Railway Hub', 'Fortress City'],
    'Farmland': ['Breadbasket', 'Noble Estates', 'Vineyard Hills', 'Horse Plains', 'Poor Farm', 'Spa Town'],
    'Coal': ['Coal Valley', 'Ironworks', 'Arsenal Town'],
    'Oil': ['Oil Seep', 'Oil Seep', 'Forest March'],
    'Port': ['Hanseatic Harbor', 'Fishing Coast', 'Naval Base', 'Canal Junction'],
    'Cathedral': ['Pilgrim Shrine', 'Cathedral City', 'Monastery Valley'],
    'Spice': ['Spice Coast', 'Tea Hills', 'Rubber Forest'],
}
WILD_EXTRA = ['Forest March', 'Mountain Pass', 'Wild Moor', 'Old Castle']
TAG = {'Market Town': 'Mercantile', 'University Town': 'Academic', 'Garrison Town': 'Martial', 'Old Mint': 'Mercantile',
       'Railway Hub': 'Industrial', 'Fortress City': 'Martial', 'Breadbasket': 'Rural', 'Noble Estates': 'Rural',
       'Vineyard Hills': 'Rural', 'Horse Plains': 'Martial', 'Poor Farm': 'Rural', 'Spa Town': 'Rural',
       'Coal Valley': 'Industrial', 'Ironworks': 'Industrial', 'Arsenal Town': 'Martial', 'Oil Seep': 'Industrial',
       'Forest March': 'Frontier', 'Hanseatic Harbor': 'Maritime', 'Fishing Coast': 'Maritime', 'Naval Base': 'Maritime',
       'Canal Junction': 'Mercantile', 'Pilgrim Shrine': 'Pious', 'Cathedral City': 'Pious', 'Monastery Valley': 'Pious',
       'Mountain Pass': 'Frontier', 'Wild Moor': 'Frontier', 'Old Castle': 'Frontier', 'Residenz': 'Capital',
       'Spice Coast': 'Maritime', 'Tea Hills': 'Rural', 'Rubber Forest': 'Frontier'}
# units each region type can raise (Levy everywhere; Conscripts at Town+)
UNITS_AT = {'Garrison Town': ['Grenadiers'], 'Fortress City': ['Grenadiers', 'Artillery'], 'Noble Estates': ['Cuirassiers', 'Uhlans'],
            'Horse Plains': ['Uhlans', 'Cuirassiers'], 'Ironworks': ['Artillery'], 'Arsenal Town': ['Artillery', 'Grenadiers'],
            'Forest March': ['Jager'], 'Mountain Pass': ['Jager'], 'Wild Moor': ['Jager'], 'Railway Hub': ['Artillery'],
            'Residenz': ['Grenadiers']}
PICKS = {'Minister': dict(cat='society', w=3), 'Officer': dict(cat='military', w=4), 'Engineer': dict(cat='growth', w=4),
         'Merchant': dict(cat='wealth', w=4), 'Scholar': dict(cat='explore', w=3), 'Edict': dict(cat='any', w=2)}
UCOST = dict(Levy=0.5, Uhlans=1.5, Jager=2.5, Artillery=2.5, Conscripts=4, Cuirassiers=4, Grenadiers=6, Landship=15)


def unit_value(u):
    return 1.0  # costs are tuned so value per Works is roughly equal


class Pl:
    def __init__(self, pid, civ, focus, seat):
        self.pid, self.civ, self.focus, self.seat = pid, civ, focus, seat
        self.gold, self.infl, self.prestige, self.discovery = 4, 2, 0, 0
        self.manpower = 6
        self.deck, self.hand, self.discard = [], [], []
        self.vp = 0
        self.vp_src = collections.Counter()
        self.works_spent = collections.Counter()
        self.at_war_turns = 0
        self.agreements = set()
        self.tok = dict(C=0, G=0, D=0)
        self.tok_given = collections.Counter()
        self.retained = []
        self.charted = set()
        self.acts = set(); self.acts_hist = []; self.quests = {}; self.cnt = collections.Counter(); self.lvl_disc = 0; self.qflags = set()
        self.market_gold = 0
        self.ret = {}; self.relics = []


class Game8:
    def __init__(self, seed, params=None, log=False):
        self.rng = random.Random(seed)
        self.q = dict(Q)
        if params:
            self.q.update(params)
        base = dict(sim.PARAMS_BASE); base.update(sim3.GEN_DEFAULTS)
        sim.P.clear(); sim.P.update(base)
        self.n = self.q['n_seats']
        wp = dict(world8.W8_DEFAULTS); wp.update(self.q.get('world', {}))
        self.world = load_world(seed, self.n, wp)
        self.R = self.world['R']
        self.logging, self.logs = log, []
        self.stats = collections.Counter()
        self.turn = 0
        civs = self.rng.sample(CIVS16, self.n)
        self.rng.shuffle(civs)
        foci = list(FOCI) + self.rng.sample(FOCI * 2, self.n - 4)
        self.rng.shuffle(foci)
        self.players = [Pl(i, civs[i], foci[i], self.world['seats'][i]) for i in range(self.n)]
        self.rel = collections.defaultdict(lambda: 5)
        self.wars = {}  # key(a,b) -> dict(kind, target, start, last_battle)
        self.armies = []
        self.ambitions = []
        self.emperor = None
        self.battle_results = collections.Counter()
        self.lead_history = []
        self.init_regions()
        self.pacts = set(); self.vassal = {}; self._att = None; self.rails = collections.defaultdict(set); self.lanes = collections.defaultdict(list); self.cb = collections.Counter()
        self.pub = []; self.pub_claimed = collections.Counter(); self.gp_start = {}; self.gp_attackers = collections.defaultdict(set); self.gp_dead = set()
        if self.q['v14']:
            self.apply_v14_tables()
        self.headline = None; self.next_headline = None; self.agenda_now = []; self.agenda_hist = collections.Counter(); self.disc_mark = {}
        self.fleets = []
        self.price = dict(BASE_PRICE)
        self.charted_any = set()
        if self.q['fleets']:
            for p in self.players:
                home = [r for r in self.R.values() if r['prov'] == p.seat]
                zones = set().union(*[r['seas'] for r in home])
                port = [r for r in home if r['feat'] == 'Port']
                z0 = sorted(port[0]['seas'] if port and port[0]['seas'] else zones)[0] if zones else None
                p.charted = set(zones) | {a for z in zones for a in self.world['seas'][z]['adj']}
                self.charted_any |= p.charted
                if z0:
                    ships = [dict(t='Frigate', hp=10.0)] + ([dict(t='Frigate', hp=10.0)] if p.civ == 'Morwen' else []) + ([dict(t=('Frigate' if self.q.get('kit') else 'Merchantman'), hp=10.0)] if p.civ == 'Zanjar' else [])
                    self.fleets.append(dict(owner=p.pid, zone=z0, ships=ships, cards=[]))

    # ---------------- setup
    def init_regions(self):
        for name, r in self.R.items():
            r['level'] = 1; r['mood'] = 2; r['imps'] = []; r['played_last'] = False
            if r['kind'] == 'capital':
                r['rtype'] = 'Residenz'; r['level'] = 2
            elif r['kind'] == 'wild':
                r['rtype'] = self.rng.choice(RTYPES[r['feat']] + WILD_EXTRA)
            else:
                r['rtype'] = self.rng.choice(RTYPES[r['feat']])
            if r.get('seat') or (r['kind'] == 'gp' and r.get('npc_str', 0) >= 10):
                r['level'] = 2 if r['kind'] != 'gp' else 3
            r['tag'] = TAG[r['rtype']]
        for p in self.players:
            cap = f'{p.seat} Capital'
            self.R[cap]['owner'] = p.pid
            p.deck = [cap] + ['District'] * 4
            if self.q['factions3']:
                p.deck = [cap, 'F:' + p.civ] + ['District'] * 3
            self.rng.shuffle(p.deck)
            self.armies.append(dict(owner=p.pid, reg=cap, units=[dict(t='Conscripts', hp=10.0), dict(t='Conscripts', hp=10.0), dict(t='Levy', hp=10.0)],
                                    morale=7, gen=0, cards=[]))
            if p.civ == 'Ambara':
                for k, info in self.world['minors'].items():
                    if info['pers'] == 'pious':
                        self.rel[(p.pid, k)] = 6
            if p.civ == 'Pashar':
                cap = self.R[f'{p.seat} Capital']['cell']
                near = sorted(self.world['minors'], key=lambda k: abs(self.R[self.world['minors'][k]['seat']]['cell'][0] - cap[0]) + abs(self.R[self.world['minors'][k]['seat']]['cell'][1] - cap[1]))[:self.q.get('hohen_near', 3)]
                for k in near:
                    self.rel[(p.pid, k)] = max(self.rel[(p.pid, k)], 6)

    def log(self, s):
        if self.logging:
            self.logs.append(f'T{self.turn}: {s}')

    def key(self, a, b):
        return (a, b) if a < b else (b, a)

    def owned(self, pid):
        return [r for r in self.R.values() if r['owner'] == pid]

    def get_rel(self, a, b):
        if isinstance(b, int):
            return self.rel[self.key(a, b)]
        return self.rel[(a, b)]

    def set_rel(self, a, b, v):
        v = max(1, min(9, v))
        if self.q['v20'] and isinstance(b, str) and isinstance(a, int) and 0 <= a < self.n and b in self.world['minors'] and self.world['minors'][b]['pers'] in self.grudges(a):
            v = min(v, max(self.q['grudge_cap'], 1) if v > self.rel[(a, b)] else v)
        if isinstance(b, int):
            self.rel[self.key(a, b)] = v
        else:
            self.rel[(a, b)] = v

    def at_war(self, a, b):
        return self.key(a, b) in self.wars

    def kingdoms(self):
        return list(self.world['minors']) + list(self.world['gps'])

    def npc_alive(self, k):
        return any(r['npc'] == k and r['owner'] is None for r in self.R.values())

    def patron(self, k):
        vals = sorted(((self.get_rel(q, k), q) for q in range(self.n)), reverse=True)
        if vals[0][0] >= 7 and vals[0][0] > vals[1][0]:
            return vals[0][1]
        return None

    # ---------------- tracks and scoring
    def track(self, pid, t):
        p = self.players[pid]
        own = self.owned(pid)
        def wgt(r):
            ct = r.get('conq_turn')
            return 0.5 if (ct is not None and self.turn - ct < self.q['integrate_turns']) else 1.0
        if t == 'Dominion':
            return sum(wgt(r) for r in own)
        if t == 'Progress':
            return sum((r['level'] - 1 + len(r['imps'])) * wgt(r) for r in own) + (sum(1 for r in own if r['tag'] == 'Industrial') if p.civ == 'Kesselmark' else 0)
        if t == 'Wealth':
            trade = sum(r['level'] for r in own if r['tag'] in ('Mercantile', 'Maritime'))
            w = (p.gold // 2 if not self.q['wealth_trade_only'] else 0) + trade * (self.q['wealth_trade_lvl'] + (1 if p.civ == 'Vantaro' else 0)) + self.q['agree_wealth'] * len(p.agreements)
            if self.q['contracts']:
                w += self.q['contract_wealth'] * len(self.contracts_of(pid)) + self.q['export_wealth'] * self.exports_of(pid) * (1.5 if p.civ == 'Vantaro' else 1)
            if self.q['fleets']:
                w += self.q['merchant_wealth'] * self.n_ships(pid, 'Merchantman')
            return w
        if t == 'Prestige':
            return p.prestige
        if t == 'Accord':
            n = sum(1 for q in range(self.n) if q != pid and self.get_rel(pid, q) >= 7)
            return n + sum(1 for k in self.kingdoms() if self.npc_alive(k) and self.patron(k) == pid)
        if t == 'Discovery':
            return p.discovery

    def score(self, tracks, final=False):
        leader_vp = max(p.vp for p in self.players)
        leaders = [p.pid for p in self.players if p.vp == leader_vp]
        sole = leaders[0] if len(leaders) == 1 and leader_vp > 0 else None
        for t in tracks:
            vals = collections.defaultdict(list)
            for q in range(self.n):
                vals[self.track(q, t)].append(q)
            place = 0
            pts = list(self.q['amb']) + [0]
            for lv in sorted(vals, reverse=True):
                if place >= len(self.q['amb']) or lv <= 0:
                    break
                g = vals[lv]
                share = sum((pts + [0, 0, 0])[place:place + len(g)]) // len(g)
                for q in g:
                    s = share
                    if not final and q == sole and place == 0:
                        s = max(0, s - self.q['envy'])
                    self.players[q].vp += s; self.players[q].vp_src[t] += s
                place += len(g)
        self.election()

    def election(self):
        votes = collections.Counter()
        electors = [f'{s} Capital' for s in self.world['seats']] + [m['seat'] for m in self.world['minors'].values()]
        for rn in electors:
            r = self.R[rn]
            if r['owner'] is not None:
                votes[r['owner']] += 1
            elif r['npc'] in self.world['minors']:
                pt = self.patron(r['npc'])
                if pt is not None:
                    votes[pt] += 1
        if votes:
            top = votes.most_common()
            if len(top) == 1 or top[0][1] > top[1][1]:
                self.emperor = top[0][0]
                self.players[self.emperor].vp += self.q['emperor_vp']
                self.players[self.emperor].vp_src['Emperor'] += self.q['emperor_vp']

    def rank(self, pid, t):
        mine = self.track(pid, t)
        others = [self.track(q, t) for q in range(self.n) if q != pid]
        return 1 + sum(1 for o in others if o > mine), mine - max(others)

    # ---------------- armies
    def armies_of(self, pid):
        return [a for a in self.armies if a['owner'] == pid and (a['units'] or a.get('fresh'))]

    def army_strength(self, a):
        return sum(UCOST[u['t']] * u['hp'] / 10 for u in a['units']) * (0.8 + 0.04 * a['morale'])

    def defenders(self, rname):
        r = self.R[rname]
        if r['owner'] is not None:
            arm = [a for a in self.armies if a['reg'] == rname and a['owner'] == r['owner'] and a['units']]
            if arm:
                return arm[0], None
            scr = self.screen(rname, r['owner'])
            if scr:
                return scr, None
            militia = (['Conscripts'] * r['level'] + ['Levy'] * r['level'] if self.q['garrisons'] else ['Levy'] * r['level']) + (['Conscripts'] if 'Fortifications' in r['imps'] or r['kind'] == 'capital' else [])
            if self.q.get('warcost'):
                militia += ['Conscripts'] * (r['level'] - 1) + (['Conscripts', 'Artillery'] if 'City' in r['imps'] else [])
            if self.players[r['owner']].civ == 'Qolla' and self.q['bergmark_garrison']:
                militia += ['Conscripts']
            return None, militia
        if r['kind'] == 'lordship':
            return None, (['Conscripts', 'Conscripts', 'Levy', 'Levy'] if self.q['strong_npc'] else ['Levy', 'Levy', 'Conscripts'])
        if r['kind'] in ('kingdom', 'militarist') and self.q['v15']:
            k = r['npc']; pt = self.patron(k) if k in self.world['minors'] else None
            if pt is not None:
                scr = self.screen(rname, pt, own_only=False)
                if scr:
                    return scr, None
        if r['kind'] in ('kingdom', 'militarist'):
            base = ['Conscripts', 'Conscripts', 'Levy', 'Levy'] + (['Grenadiers'] if r['kind'] == 'militarist' else []) + (['Conscripts', 'Jager'] if self.q['strong_npc'] else [])
            if self.q['v16'] and self.q['cs_light']:
                base = ['Conscripts', 'Conscripts', 'Levy'] + (['Grenadiers'] if r['kind'] == 'militarist' else [])
            if r.get('seat'):
                base += ['Conscripts', 'Artillery']
            return None, self.umap(base)
        if r['kind'] == 'gp':
            base = ['Conscripts'] * 3 + ['Artillery', 'Cuirassiers', 'Levy', 'Levy']
            if r['level'] >= 3:
                base += ['Grenadiers', 'Grenadiers']
            if self.q['gp_strong'] and self.gp_state(r['npc']) == 'decline':
                base = base[:4]
            return None, self.umap(base)
        if r['kind'] == 'wild':
            return None, []
        return None, ['Levy']

    def def_strength(self, rname):
        a, militia = self.defenders(rname)
        if a:
            s = self.army_strength(a)
        else:
            s = sum(UCOST[u] for u in militia) * 1.0
        r = self.R[rname]
        if 'Fortifications' in r['imps'] or r['rtype'] in ('Fortress City', 'Mountain Pass'):
            s *= 1.25
        return s

    def stance(self, attacking):
        if self.q['v14']:
            return self.rng.choices(['Assault', 'Hold', 'Skirmish'], [0.45, 0.2, 0.35] if attacking else [0.25, 0.45, 0.3])[0]
        if attacking:
            return self.rng.choices(battle.STANCES, [0.3, 0.1, 0.25, 0.25, 0.1])[0]
        return self.rng.choices(battle.STANCES, [0.15, 0.35, 0.15, 0.2, 0.15])[0]

    def fight(self, att, rname):
        if self.q['rules']:
            return self.fight_table(att, rname)
        r = self.R[rname]
        darmy, militia = self.defenders(rname)
        oa = self.use_order(att, attacking=True)
        A = battle.Army([u['t'] for u in att['units']], morale=att['morale'] + oa['morale'], general=att['gen'] + oa['gen'])
        for bu, u in zip(A.units, att['units']):
            bu['hp'] = u['hp']
        if darmy:
            od = self.use_order(darmy, attacking=False)
            D = battle.Army([u['t'] for u in darmy['units']], morale=darmy['morale'] + od['morale'], general=darmy['gen'] + od['gen'],
                            entrenched=('Fortifications' in r['imps']) or od['entrench'])
            for bu, u in zip(D.units, darmy['units']):
                bu['hp'] = u['hp']
        else:
            if not militia:
                return 'Walkover'
            D = battle.Army(militia, morale=6, entrenched=('Fortifications' in r['imps'] or r['rtype'] in ('Fortress City', 'Mountain Pass')))
        terrain = {'Forest March': 'forest', 'Mountain Pass': 'hills', 'Wild Moor': 'forest', 'Fortress City': 'city',
                   'Residenz': 'city', 'Market Town': 'city', 'Old Mint': 'city', 'Cathedral City': 'city'}.get(r['rtype'], self.rng.choice(['plains', 'plains', 'river', 'hills']))
        sa, sd = self.stance(True), self.stance(False)
        if oa['counter']:
            sa = COUNTER[sd]
        res = battle.battle(A, D, sa, sd, terrain, self.rng)
        for bu, u in zip(A.units, att['units']):
            u['hp'] = bu['hp']
        att['units'] = [u for u in att['units'] if u['hp'] > 1.0]
        att['morale'] = max(1, A.morale)
        if darmy:
            for bu, u in zip(D.units, darmy['units']):
                u['hp'] = bu['hp']
            darmy['units'] = [u for u in darmy['units'] if u['hp'] > 1.0]
            darmy['morale'] = max(1, D.morale)
        self.battle_results[res['result']] += 1
        self.stats['battles'] += 1
        if r['owner'] is not None:
            self.stats['pvp_battles'] += 1
        return res['result'] if res['winner'] == 'att' else ('Stalemate' if res['winner'] == 'none' else 'Defeat')

    # ---------------- region cards and Works
    def works(self, p, rname):
        r = self.R[rname]
        if r['owner'] != p.pid or r['mood'] <= 0 or self.occupied(rname, p.pid):
            return 0
        w = self.q['works'][r['level']]
        w += sum(1 for i in r['imps'] if i in ('Rare', 'Uncommon')) + (self.q['city_bonus'] if 'City' in r['imps'] else 0)
        if r['mood'] >= 3 and not self.q['v14']:
            w += 1
        if r['tag'] in CIV_TAGS.get(p.civ, ()) or (self.q['factions3'] and r['tag'] in CIV_TAGS14.get(p.civ, ())):
            w += 1
        if (self.headline == 'Bumper Harvest' and r['tag'] == 'Rural') or (self.headline == 'Industrial Exhibition' and r['tag'] == 'Industrial'):
            w += 1
        if self.q['v16'] and r['tag'] == 'Industrial':
            w += self.rail_bonus(p, rname)
            if 'Cogwork Workshop' in p.ret: w += 1
        return w

    def occupied(self, rname, pid):
        return any(a['reg'] == rname and a['owner'] != pid and a['units'] for a in self.armies)

    def draw(self, p, n):
        for _ in range(n):
            if not p.deck:
                p.deck, p.discard = p.discard, []
                self.rng.shuffle(p.deck)
                if not p.deck:
                    return
            p.hand.append(p.deck.pop())

    def threat(self, p):
        """Strength of enemies next to our territory relative to our armies."""
        mine = {r['name'] for r in self.owned(p.pid)}
        enemy = 0
        for a in self.armies:
            if a['owner'] == p.pid or not a['units']:
                continue
            if self.R[a['reg']]['adj'] & mine and (self.at_war(p.pid, a['owner']) or self.get_rel(p.pid, a['owner']) <= 3):
                enemy = max(enemy, self.army_strength(a))
        for gname in self.world['gps']:
            if self.get_rel(p.pid, gname) <= 4 and any(self.R[n]['npc'] == gname and self.R[n]['owner'] is None for r in mine for n in self.R[r]['adj']):
                enemy = max(enemy, 14)
        own = sum(self.army_strength(a) for a in self.armies_of(p.pid))
        return enemy - own

    def play_cards(self, p):
        if self.q.get('v3'):
            return self.play_v3(p)
        if self.q['sig']:
            return self.play_cards_sig(p)
        p.hand_regions = [c for c in p.hand if c != 'District']
        played = []
        energy = p.tok['C'] if self.q['tokens'] else self.q['energy']
        e0 = energy
        def cval(c):
            if c == 'District': return 1.2
            if c.startswith('C:'): return self.contract_works(p, c[2:])
            if c in PICKS: return PICKS[c]['w'] + 0.5
            return self.works(p, c)
        cands = sorted(p.hand, key=lambda c: -cval(c))
        W = 0
        types = []
        bonus = collections.Counter()
        for c in cands:
            if energy <= 0:
                break
            if c == 'District':
                W += 1; energy -= 1; played.append(c); p.acts.add('use:district'); continue
            if c in PICKS:
                bonus[PICKS[c]['cat']] += PICKS[c]['w']; energy -= 1; played.append(c); p.acts.add('use:pick:' + c); continue
            if c.startswith('C:'):
                cw = self.contract_works(p, c[2:])
                if cw > 0 and p.gold >= self.q['contract_pay']:
                    W += cw; energy -= 1; played.append(c); self.pay_contract(p, c[2:]); p.acts.add('use:contract')
                continue
            w = self.works(p, c)
            if w <= 0:
                continue
            p.cmodes = getattr(p, 'cmodes', collections.defaultdict(collections.Counter))
            if self.try_sell(p, c, w):
                W += 0; p.acts.add('use:sell'); p.cmodes[c]['sell'] += 1
            else:
                W += w; p.acts.add('use:works:' + self.R[c]['tag']); p.cmodes[c]['works'] += 1
            energy -= 1; played.append(c); types.append(self.R[c]['rtype'])
            r = self.R[c]
            self.strain(p, r)
            r['played_last'] = True
        self.last_played = list(played)
        if self.q['tokens']:
            p.tok['C'] -= e0 - energy
            self.stats['council_used'] += e0 - energy
        self.spend(p, W, [c for c in played if c != 'District' and c not in PICKS and not c.startswith('C:')], bonus)

    def contract_works(self, p, rname):
        if self.q.get('v22'):
            return self.route_works(p, rname)
        r = self.R[rname]
        o = r['owner']
        if o == p.pid:
            return 0
        if o is not None and (self.at_war(p.pid, o) or r['mood'] <= 0):
            return 0
        if o is None and r['kind'] not in ('kingdom',):
            return 0
        if any(a['reg'] == rname and a['owner'] not in (o,) and a['units'] for a in self.armies):
            return 0
        return self.q['works'][r['level']]

    def pay_contract(self, p, rname):
        p.gold -= self.q['contract_pay']
        o = self.R[rname]['owner']
        if o is not None:
            q = self.players[o]
            g = self.good(self.R[rname])
            base = self.price[g] if (self.q['market'] and g) else self.q['export_earn']
            earn = base + ((2 if self.q['factions3'] else 1) if q.civ == 'Vantaro' else 0) + (1 if q.civ == 'Kesselmark' and self.R[rname]['tag'] == 'Industrial' else 0)
            q.gold = min(self.q['gold_cap'], q.gold + earn)
            self.stats['export_gold'] += earn
        self.stats['contract_plays'] += 1

    def contracts_of(self, pid):
        p = self.players[pid]
        return [c[2:] for pile in self.piles(p) for c in pile if c.startswith('C:')]

    def exports_of(self, pid):
        n = 0
        for p in self.players:
            if p.pid == pid:
                continue
            n += sum(1 for rn in self.contracts_of(p.pid) if self.R[rn]['owner'] == pid)
        return n

    def contract_holders(self, rname):
        return sum(1 for p in self.players for rn in self.contracts_of(p.pid) if rn == rname)

    def sign_contracts(self, p):
        if not self.q['contracts']:
            return
        if self.q.get('v22'):
            return self.sign_route(p)
        cap = self.q['contract_cap'][p.focus] + (1 if p.civ == 'Vantaro' else 0)
        if self.q.get('rule_contract_cap'):
            cap = min(cap, 2 + sum(1 for r in self.owned(p.pid) if r['tag'] in ('Mercantile', 'Maritime')) + (1 if p.civ == 'Vantaro' else 0) + (1 if self.q['factions3'] and p.civ == 'Novgara' else 0))
        have = self.contracts_of(p.pid)
        if len(have) >= cap:
            return
        cost = self.q['contract_cost_trade'] if (p.focus == 'trade' or p.civ == 'Vantaro') else self.q['contract_cost']
        if p.gold < cost + (0 if (p.focus == 'trade' or 'contracts' in p.qflags) else 4):
            return
        mine = {r['name'] for r in self.owned(p.pid)}
        fleet = any(self.R[m]['tag'] == 'Maritime' for m in mine)
        my_seas = set().union(*[self.R[m]['seas'] for m in mine]) if mine else set()
        best = None
        for rn, r in self.R.items():
            if rn in have or r['owner'] == p.pid or r['tag'] in ('Capital',):
                continue
            o = r['owner']
            if o is not None:
                if self.at_war(p.pid, o) or self.get_rel(p.pid, o) < 4:
                    continue
            elif not (r['kind'] == 'kingdom' and r['npc'] and self.get_rel(p.pid, r['npc']) >= 5):
                continue
            near = bool(r['adj'] & mine) or any(self.R[n]['adj'] & mine for n in r['adj'])
            sea = (fleet and bool(r['seas'] & my_seas)) or bool(r['seas'] & self.merchant_zones(p.pid)) or bool(self.q['v16'] and r['seas'] & self.lane_zones(p.pid))
            if not (near or sea):
                continue
            if self.contract_holders(rn) >= r['level']:
                continue
            v = r['level'] + self.rng.random()
            if best is None or v > best[0]:
                best = (v, rn)
        if best:
            rn = best[1]
            p.gold -= cost; p.discard.append('C:' + rn); self.stats['contracts'] += 1; p.acts.add('gold:contract')
            o = self.R[rn]['owner']
            if o is not None:
                self.set_rel(p.pid, o, self.get_rel(p.pid, o) + 1)
            elif self.R[rn]['npc']:
                self.set_rel(p.pid, self.R[rn]['npc'], self.get_rel(p.pid, self.R[rn]['npc']) + 1)

    def unit_options(self, p, regs):
        opts = {'Levy'}
        if any(r['level'] >= 2 for r in self.owned(p.pid)) and not self.q.get('v3'):
            opts.add('Conscripts')
        for rn in regs:
            r = self.R[rn]
            if r['level'] >= 2:
                opts.add('Conscripts')
            for u in (globals()['UNITS_AT']).get(r['rtype'], []):
                if u in ('Cuirassiers', 'Grenadiers') and r['level'] < 2:
                    continue
                opts.add(u)
            if p.civ == 'Kesselmark' and r['rtype'] in ('Ironworks', 'Arsenal Town') and r['level'] >= 3:
                opts.add('Landship')
            if p.civ == 'Columbra' and r['tag'] == 'Industrial' and r['level'] >= 3:
                opts.add('Landship')
        if p.civ == 'Tarkhan':
            opts |= ({'Uhlans'} if self.q['v14'] else {'Uhlans', 'Cuirassiers'})
        if self.q['v14']:
            opts = {u for u in opts if u in UCOST and u not in ('Jager', 'Cuirassiers')}
            if any(r['tag'] == 'Frontier' for r in self.owned(p.pid)): opts.add('Conscripts')
        return opts

    def spend(self, p, W, regs, bonus=None):
        bonus = bonus or collections.Counter()
        W += bonus['any']
        if W <= 0 and not bonus:
            return
        share = self.q['mil_share'][p.focus] + (0.1 if p.qflags & {'army', 'battle', 'conquer'} else 0)
        thr = self.threat(p)
        if thr > 0:
            share += self.q['mil_threat_bonus']
        # commit whole budgets: spend on the military this turn if cumulative military share is below target
        done = sum(p.works_spent.values())
        cur = p.works_spent['military'] / done if done else 0
        mil = (W if cur < share else 0) + bonus['military']
        upk = sum(UCOST[u['t']] * self.q['upkeep_rate'] for a in self.armies_of(p.pid) for u in a['units'])
        income = self.q['trade_income'] * sum(r['level'] for r in self.owned(p.pid) if r['tag'] in ('Mercantile', 'Maritime')) + self.q['tax'] * sum(r['level'] for r in self.owned(p.pid))
        if upk > income + p.gold / 4 and thr <= 0:
            mil = 0
            bonus['growth'] += bonus['military']; bonus['military'] = 0
        if thr > 3:
            mil = W + bonus['military']
        rest = W - (mil - bonus['military'])
        self.cat_bonus = bonus
        # ---- navy
        if self.q['fleets'] and mil > 0:
            mil = self.buy_warships(p, mil)
        # ---- military
        opts = self.unit_options(p, [r['name'] for r in self.owned(p.pid)] if (self.q['units_any_region'] and not self.q.get('v3')) else regs)
        armies = self.armies_of(p.pid)
        target_army = min(armies, key=lambda a: len(a['units'])) if armies else None
        spent_mil = 0
        quality = sorted(opts - {'Levy'}, key=lambda u: -UCOST[u])
        levies = 0
        while mil > 0.4:
            if target_army is None or len(target_army['units']) >= self.q['army_cap']:
                if self.q['tokens']:
                    break
                if p.gold >= self.q['general_cost'][0] and p.infl >= self.q['general_cost'][1]:
                    p.gold -= self.q['general_cost'][0]; p.infl -= self.q['general_cost'][1]
                    cap = f'{p.seat} Capital'
                    reg = cap if self.R[cap]['owner'] == p.pid else (self.owned(p.pid)[0]['name'] if self.owned(p.pid) else None)
                    if reg is None:
                        break
                    target_army = dict(owner=p.pid, reg=reg, units=[], morale=7, gen=0, cards=[])
                    self.armies.append(target_army); self.stats['generals'] += 1
                else:
                    break
            pick = None
            disc = self.q['vorland_cost'] if (p.civ == 'Kaisen' and not self.q.get('kit')) else 1.0
            afford = [u for u in quality if self.ucost(p, u) <= mil + 0.01]
            if afford and self.q['composition']:
                have = collections.Counter(ROLE[u['t']] for u in target_army['units'])
                tot = max(1, len(target_army['units']))
                roles = sorted({ROLE[u] for u in afford}, key=lambda ro: have[ro] / tot - COMP[ro])
                pick = max([u for u in afford if ROLE[u] == roles[0]], key=lambda u: UCOST[u])
            elif afford:
                pick = afford[0]
            if pick is None:
                if p.manpower >= 1 and levies < self.q['levy_cap']:
                    pick = 'Levy'; levies += 1
                else:
                    break
            if pick == 'Levy':
                if p.manpower < 1:
                    break
                p.manpower -= 1
                if regs and p.civ != 'Novgara' and not self.q['v14']:
                    self.R[self.rng.choice(regs)]['mood'] -= 1 if self.rng.random() < 0.5 else 0
            else:
                if p.manpower < 0.5:
                    break
                p.manpower -= 0.5
            target_army['units'].append(dict(t=pick, hp=10.0)); target_army['fresh'] = False; p.acts.add('spend:unit')
            c = self.ucost(p, pick)
            mil -= c; spent_mil += c
            self.stats['units_' + pick] += 1
        p.works_spent['military'] += spent_mil
        rest += max(0, mil)
        b = self.cat_bonus
        if b['growth']:
            for r in sorted([r for r in self.owned(p.pid) if r['level'] < 3], key=lambda r: -r['level']):
                if b['growth'] + rest >= self.q['levelup_cost'][r['level']]:
                    c = self.q['levelup_cost'][r['level']]; use = min(c, b['growth']); rest -= (c - use)
                    p.works_spent['growth'] += c; r['level'] += 1; self.stats['levelups'] += 1; self.improvement_pick(p, r); break
            else:
                rest += b['growth']
        if b['wealth']:
            p.gold = min(self.q['gold_cap'], p.gold + b['wealth']); p.works_spent['wealth'] += b['wealth']
        if b['society']:
            p.prestige += 1; p.infl = min(self.q['infl_cap'], p.infl + 1); p.works_spent['society'] += b['society']
        if b['explore']:
            p.discovery += 2; p.works_spent['explore'] += b['explore']
        # ---- non-military, by focus
        order = {'build': ['grow', 'festival', 'wealth', 'culture', 'explore'],
                 'trade': ['grow', 'wealth', 'culture', 'festival', 'explore'],
                 'explore': ['explore', 'grow', 'wealth', 'culture', 'festival'],
                 'war': ['grow', 'wealth', 'festival', 'culture', 'explore']}[p.focus]
        if self.q['v16']:
            order = order[:1] + ['rail'] + order[1:]
        if p.qflags:
            pri = {'settle': 'explore', 'chart': 'explore', 'regions': 'explore', 'prestige': 'culture', 'loyal': 'festival', 'gold': 'wealth', 'levelups': 'grow', 'city': 'grow'}
            front = [pri[k] for k in p.qflags if k in pri]
            order = sorted(order, key=lambda a: (a not in front, order.index(a)))
        for act in order:
            if rest < 1:
                break
            if act == 'grow':
                cands = sorted([r for r in self.owned(p.pid) if r['level'] < 3 and (not self.q.get('v3') or r['name'] in regs)],
                               key=lambda r: (not (p.focus == 'trade' and r['tag'] in ('Mercantile', 'Maritime')), r['name'] not in regs, -r['level']))
                for r in cands:
                    c = self.q['levelup_cost'][r['level']] - (1 if p.civ == 'Kesselmark' and r['tag'] == 'Industrial' else 0) - (1 if p.civ == 'Columbra' and (not self.q['factions3'] or r['tag'] in ('Industrial', 'Mercantile', 'Capital')) else 0) - (1 if self.headline == 'Railway Mania' else 0) - p.lvl_disc
                    c = max(1, c)
                    if rest >= c:
                        p.lvl_disc = 0; p.cnt['levelups'] += 1; p.acts.add('spend:level')
                        rest -= c; p.works_spent['growth'] += c
                        r['level'] += 1; self.stats['levelups'] += 1
                        self.improvement_pick(p, r)
                        break
            elif act == 'grow' and False:
                pass
            if act == 'grow' and self.q.get('cities') and rest >= self.q['city_works']:
                self.try_city(p, regs, rest) and None
                if getattr(p, '_city_spent', 0):
                    rest -= p._city_spent; p.works_spent['growth'] += p._city_spent; p._city_spent = 0
            if act == 'rail':
                rc = self.q['rail_cost'] - (1 if p.civ == 'Columbra' else 0) - (getattr(p, 'tb', {}).get(('rail_disc', None), 0) if self.q.get('trees') else 0)
                if rest >= rc and len(self.rails[p.pid]) < len(self.owned(p.pid)) - 1 and self.build_rail(p):
                    rest -= rc; p.works_spent['growth'] += rc
            elif act == 'festival':
                unhappy = [r for r in self.owned(p.pid) if r['mood'] <= 1]
                fc = 1 if p.civ == 'Vellaine' else self.q['festival_cost']
                if unhappy and rest >= fc:
                    rest -= fc; p.works_spent['society'] += fc; p.acts.add('spend:festival')
                    for r in sorted(unhappy, key=lambda r: r['mood'])[:2]:
                        r['mood'] = 2 if self.q['v14'] else r['mood'] + 1
            elif act == 'explore':
                coast = any(r['seas'] for r in self.owned(p.pid))
                wild = self.settle_target(p) if not self.q.get('v3') else self.settle_from(p, regs)
                sw, sg = ((3 if self.q['v20f'] else 2), 0) if p.civ == 'Zaporova' else self.q['settle_cost']
                if wild and self.q['fleets'] and not (self.R[wild]['adj'] & {r['name'] for r in self.owned(p.pid)}) and p.civ not in ('Tavaru', 'Zaporova'):
                    sw, sg = self.q['oversettle']
                if self.q['fleets'] and not (wild and rest >= sw and p.gold >= sg):
                    ec = 2 if p.civ == 'Tavaru' else self.q['expedition_cost']
                    if rest >= ec and self.voyage(p):
                        rest -= ec; p.works_spent['explore'] += ec; self.stats['expeditions'] += 1; p.acts.add('spend:voyage')
                        if self.rng.random() < (0.6 if p.civ == 'Tavaru' else 0.3):
                            p.gold += 2
                    continue
                ec = 2 if p.civ == 'Tavaru' else self.q['expedition_cost']
                if wild and rest >= sw and p.gold >= sg:
                    rest -= sw; p.gold -= sg
                    p.works_spent['explore'] += sw
                    self.take(p, wild, 'settle'); p.discovery += 1; self.ruins(p, wild); p.acts.add('spend:settle')
                elif coast and rest >= ec:
                    rest -= ec; p.works_spent['explore'] += ec
                    p.discovery += 3 if p.civ == 'Tavaru' else 2; self.stats['expeditions'] += 1
                    if self.rng.random() < (0.6 if p.civ == 'Tavaru' else 0.3):
                        p.gold += 2  # find
            elif act == 'wealth' and self.q['rules']:
                if self.q['fleets'] and self.n_ships(p.pid, 'Merchantman') < self.merchant_cap(p) and rest >= 2 and self.has_port(p) and self.fleets_of(p.pid):
                    f = self.fleets_of(p.pid)[0]
                    if len(f['ships']) < self.q['fleet_cap']:
                        f['ships'].append(dict(t='Merchantman', hp=10.0)); rest -= 2; p.works_spent['wealth'] += 2; self.stats['ships_Merchantman'] += 1; p.cnt['ships'] += 1; p.acts.add('spend:ship')
                n = int(rest); p.gold = min(self.q['gold_cap'], p.gold + n // (self.q['works_to_gold'] if self.q.get('v3c') else 2)); p.works_spent['wealth'] += n; rest -= n
            elif act == 'wealth':
                if self.q['fleets'] and self.n_ships(p.pid, 'Merchantman') < self.merchant_cap(p) and rest >= 2 and self.has_port(p) and self.fleets_of(p.pid):
                    f = self.fleets_of(p.pid)[0]
                    if len(f['ships']) < self.q['fleet_cap']:
                        f['ships'].append(dict(t='Merchantman', hp=10.0)); rest -= 2; p.works_spent['wealth'] += 2; self.stats['ships_Merchantman'] += 1
                rate = 1.0 + 0.5 * sum(1 for rn in regs if self.R[rn]['tag'] in ('Mercantile', 'Maritime'))
                if p.civ == 'Vantaro':
                    rate += 0.5
                n = int(rest)
                p.gold = min(self.q['gold_cap'], p.gold + int(n * rate * 0.6))
                p.works_spent['wealth'] += n; rest -= n
            elif act == 'culture' and not self.q['v14']:
                n = int(rest)
                pious = any(self.R[rn]['tag'] in ('Pious', 'Academic') for rn in regs); p.acts.add('spend:culture')
                p.prestige += n // (2 if pious else 3)
                p.infl = min(self.q['infl_cap'], p.infl + n // 3)
                p.works_spent['society'] += n; rest -= n
        if rest >= 1:
            n = int(rest)
            p.gold = min(self.q['gold_cap'], p.gold + n // 2)
            p.works_spent['wealth'] += n

    def card_pick(self, p, pool=None):
        if not self.q['pick_cards']:
            return
        pool = pool or list(PICKS)
        pref = {'war': 'Officer', 'trade': 'Merchant', 'build': 'Engineer', 'explore': 'Scholar'}[p.focus]
        opts = self.rng.sample(pool, min(3, len(pool)))
        c = pref if pref in opts else self.rng.choice(opts)
        p.discard.append(c); self.stats['pick_cards'] += 1

    def improvement_pick(self, p, r):
        if self.rng.random() < (self.q.get('hanlin_pick', 0.45) if p.civ == 'Hanlin' else 0.35):
            self.card_pick(p)
            return
        roll = self.rng.random()
        a, b, _ = self.q['rarity'] if p.civ != 'Hanlin' else (0.6, 0.32, 0.08)
        rar = 'Common' if roll < a else ('Uncommon' if roll < a + b else 'Rare')
        r['imps'].append(rar)
        self.stats['imp_' + rar] += 1
        if rar == 'Common' and self.rng.random() < 0.3:
            r['imps'][-1] = 'Fortifications'

    def settle_target(self, p):
        mine = {r['name'] for r in self.owned(p.pid)}
        best = None
        for rn, r in self.R.items():
            if r['owner'] is not None or r['kind'] != 'wild':
                continue
            near = bool(r['adj'] & mine)
            sea = bool(r['seas'] & self.fleet_zones(p.pid)) if self.q['fleets'] else (bool(r['seas']) and any(self.R[m]['seas'] & r['seas'] for m in mine) and (p.focus == 'explore' or p.civ == 'Tavaru'))
            if near or sea:
                v = self.rng.random() + (1 if near else 0) + (1 if p.focus == 'trade' and r['tag'] in ('Mercantile', 'Maritime') else 0) + (1 if r.get('far') and p.focus in ('explore', 'trade') else 0)
                if best is None or v > best[0]:
                    best = (v, rn)
        return best[1] if best else None

    def take(self, p, rname, how):
        r = self.R[rname]
        old = r['owner']
        if old is not None:
            q = self.players[old]
            for pile in self.piles(q):
                if rname in pile:
                    pile.remove(rname)
            self.stats['pvp_captures'] += 1
            for a in self.armies:
                if a['reg'] == rname and a['owner'] == old:
                    own = [x['name'] for x in self.owned(old) if x['name'] != rname]
                    if own:
                        a['reg'] = own[0]
                    else:
                        a['units'] = []
        for pile in self.piles(p):
            if 'C:' + rname in pile:
                pile.remove('C:' + rname)
        if self.q['v16'] and how == 'conquest' and old is None and r['npc'] in self.world['minors']:
            for q2 in range(self.n):
                if q2 != p.pid and self.get_rel(q2, r['npc']) >= 6:
                    if self.q['organic']:
                        self.set_rel(q2, p.pid, self.get_rel(q2, p.pid) - 1); self.stats['sour_citystate'] += 1
                    else:
                        self.give_cb(q2, p.pid, 'citystate')
            self.stats['cs_conquests'] += 1
        if self.q['v15'] and rname == f'{p.seat} Capital' and p.pid in self.vassal:
            del self.vassal[p.pid]; self.stats['vassal_freed'] += 1
        if self.q['organic'] and how == 'conquest' and old is not None and old >= 0:
            self.set_rel(p.pid, old, self.get_rel(p.pid, old) - 1); self.stats['sour_taken'] += 1
            for q2 in range(self.n):
                if q2 not in (p.pid, old) and self.get_rel(q2, old) >= 6:
                    self.set_rel(q2, p.pid, self.get_rel(q2, p.pid) - 1); self.stats['sour_sympathy'] += 1
        if self.q['v15'] and how == 'conquest' and old is not None:
            q0 = self.players[old]
            fullwar = self.wars.get(self.key(p.pid, old), {}).get('kind') == 'full'
            loot = min(q0.gold, self.q['spoils_mult'] * r['level']) if (fullwar or not self.q['v16']) else 0
            q0.gold -= loot; p.gold = min(self.q['gold_cap'], p.gold + loot); self.stats['spoils_gold'] += loot
            if r['kind'] == 'capital' and rname == f'{q0.seat} Capital':
                self.topple(p, old)
            if self.vassal.get(p.pid) == old and rname == f'{p.seat} Capital':
                del self.vassal[p.pid]; self.stats['vassal_freed'] += 1
        p.cnt['take_' + how] += 1
        if how == 'conquest' and r['kind'] == 'gp':
            p.cnt['gp_taken'] += 1; self.stats['player_took_gp'] += 1
            if self.q['gp_strong']:
                p.prestige += 1
        if how == 'conquest' and (old is not None or r['kind'] == 'gp'):
            p.cnt['conquer'] += 1
        r['owner'] = p.pid; r['npc'] = None
        r['mood'] = 0 if old is not None else (1 if how == 'conquest' and not self.q['v14'] else 2)
        r['conq_turn'] = self.turn if how == 'conquest' else None
        if how == 'conquest' and self.q['war_damage'] and r['level'] > 1:
            r['level'] -= 1
            if r['imps'] and self.rng.random() < 0.5:
                r['imps'].pop()
        p.discard.append(rname)
        self.stats['take_' + how] += 1
        self.improvement_pick(p, r) if how in ('conquest', 'annex', 'settle') and self.rng.random() < 0.5 else None
        self.log(f'P{p.pid} takes {rname} by {how}')

    # ---------------- diplomacy and influence
    def agreements(self, p):
        if not self.q['agreements']:
            return
        cap = 5 if (p.focus == 'trade' or p.civ == 'Vantaro') else 2
        if len(p.agreements) >= cap or p.gold < self.q['agree_cost'] + (0 if p.focus == 'trade' else 4):
            return
        mine = {r['name'] for r in self.owned(p.pid)}
        cands = []
        for q in range(self.n):
            if q != p.pid and q not in p.agreements and not self.at_war(p.pid, q) and self.get_rel(p.pid, q) >= 4:
                if any(self.R[n]['owner'] == q for rn in mine for n in self.R[rn]['adj']) or p.focus == 'trade':
                    cands.append(q)
        for k in self.world['minors']:
            if k not in p.agreements and self.npc_alive(k) and self.get_rel(p.pid, k) >= 5:
                if any(self.R[n]['npc'] == k for rn in mine for n in self.R[rn]['adj']):
                    cands.append(k)
        if cands:
            c = self.rng.choice(cands)
            p.gold -= self.q['agree_cost']; p.agreements.add(c)
            if isinstance(c, int):
                self.players[c].agreements.add(p.pid); self.set_rel(p.pid, c, self.get_rel(p.pid, c) + 1)
            else:
                self.set_rel(p.pid, c, self.get_rel(p.pid, c) + 1)
            self.stats['agreements'] += 1

    def gold_uses(self, p):
        self.agreements(p)
        self.sign_contracts(p)
        if self.q.get('v22'):
            self.reroute(p); self.exchange_buy(p)
        mine = {r['name'] for r in self.owned(p.pid)}
        buy = self.q['buy_lordship']
        if p.gold >= buy + (10 if p.focus == 'trade' else 2):
            cands = [rn for rn, r in sorted(self.R.items()) if r['owner'] is None and r['kind'] in ('lordship', 'wild') and r['adj'] & mine]
            if p.focus == 'trade':
                cands.sort(key=lambda rn: self.R[rn]['tag'] not in ('Mercantile', 'Maritime'))
            if cands:
                p.gold -= buy; self.take(p, cands[0], 'purchase'); self.stats['purchases'] += 1; p.acts.add('gold:buy')
        if p.gold >= 8 and p.infl < self.q['infl_cap'] - 1 and p.focus == 'build':
            p.gold -= 3; p.infl += 1; self.stats['bought_infl'] += 1
        if p.civ == 'Albis' and p.gold >= self.q.get('hessen_gold', 6) and self.armies_of(p.pid):
            a = min(self.armies_of(p.pid), key=lambda a: len(a['units']))
            if len(a['units']) < self.q['army_cap']:
                p.gold -= self.q.get('albis_merc', 3) - (2 if self.headline == 'Mercenary Glut' else 0); a['units'].append(dict(t='Conscripts', hp=10.0)); self.stats['mercenaries'] += 1; p.acts.add('gold:merc')
                p.works_spent['military'] += 4
        elif p.gold >= 10 and self.threat(p) > 0 and self.armies_of(p.pid):
            p.gold -= 6 - (2 if self.headline == 'Mercenary Glut' else 0); self.armies_of(p.pid)[0]['units'].append(dict(t='Conscripts', hp=10.0)); self.stats['mercenaries'] += 1; p.acts.add('gold:merc')

    def diplomacy(self, p):
        self.gold_uses(p)
        p.infl = min(self.q['infl_cap'], p.infl + (1 if p.civ == 'Ambara' and self.turn % self.q['alden_every'] == 0 else 0) + (1 if self.turn % 2 == 0 else 0) + (1 if p.civ == 'Pashar' and self.turn % 2 == 1 else 0))
        if self.q['tokens']:
            return
        mine = {r['name'] for r in self.owned(p.pid)}
        # annex adjacent lordships
        for rn, r in self.R.items():
            if r['owner'] is None and r['kind'] == 'lordship' and r['adj'] & mine and p.infl >= self.q['annex_infl']:
                p.infl -= self.q['annex_infl']; self.take(p, rn, 'annex'); mine.add(rn)
                break
        # annex a minor region at relation 8+
        for rn, r in self.R.items():
            if r['owner'] is None and r['kind'] == 'kingdom' and r['adj'] & mine and self.get_rel(p.pid, r['npc']) >= 8 and p.infl >= self.q['minor_annex_infl']:
                p.infl -= self.q['minor_annex_infl']; self.take(p, rn, 'annex'); break
        # missions toward patronage
        mcost = 1 if p.civ == 'Pashar' else self.q['mission_infl']
        if p.infl >= mcost:
            best = None
            for k in self.kingdoms():
                if not self.npc_alive(k):
                    continue
                near = any(self.R[n]['npc'] == k for rn in mine for n in self.R[rn]['adj'])
                if not near and k not in self.world['gps']:
                    continue
                cur = self.get_rel(p.pid, k)
                others = max(self.get_rel(q, k) for q in range(self.n) if q != p.pid)
                v = (3 if cur + 1 >= 7 and cur + 1 > others else 1) + self.rng.random()
                if k in self.world['gps'] and cur <= 4:
                    v += 2
                if best is None or v > best[0]:
                    best = (v, k)
            want = 2 if p.focus in ('trade', 'build') else 3
            if best and best[0] >= want:
                p.infl -= mcost; self.set_rel(p.pid, best[1], self.get_rel(p.pid, best[1]) + 1)
                self.stats['missions'] += 1

    # ---------------- war
    def vp_leader(self):
        vps = [p.vp for p in self.players]
        top = max(vps)
        ls = [i for i, v in enumerate(vps) if v == top]
        return ls[0] if len(ls) == 1 and top > 0 else None

    def can_attack(self, p, rname, ratio):
        r = self.R[rname]
        q = r['owner']
        if self.q['v15'] and q is not None and q != p.pid and (self.vassal.get(p.pid) == q or self.has_pact(p.pid, q)):
            return False
        if self.headline == 'Peace Conference' and q is not None and q != p.pid and not self.at_war(p.pid, q):
            return False
        if self.q.get('warmind') and q is not None and q >= 0 and q != p.pid and not self.at_war(p.pid, q) and getattr(self, 'truce', {}).get(self.key(p.pid, q), -1) >= self.turn:
            self.stats['truce_blocks'] += 1
            return False
        if q is None:
            if r['kind'] == 'wild':
                return False
            if r['kind'] in ('kingdom', 'gp') and self.get_rel(p.pid, r['npc']) >= 7:
                return False
            return True
        if q == p.pid:
            return False
        if self.at_war(p.pid, q):
            w = self.wars[self.key(p.pid, q)]
            if w['kind'] == 'dispute' and self.q['dispute_limited']:
                return rname == w['target']
            return True
        aggr = self.q['dispute_aggr'][p.focus] + (0.4 if q in p.agreements else 0)
        if self.q['contracts']:
            ties = sum(1 for rn in self.contracts_of(p.pid) if self.R[rn]['owner'] == q) + sum(1 for rn in self.contracts_of(q) if self.R[rn]['owner'] == p.pid)
            aggr += 0.15 * ties
        if self.q['coalition'] and q == self.vp_leader():
            aggr -= 0.3
        return ratio >= aggr and self.get_rel(p.pid, q) <= 7

    def break_contracts(self, a, b):
        for x, y in ((a, b), (b, a)):
            px = self.players[x]
            for pile in self.piles(px):
                for c in list(pile):
                    if c.startswith('C:') and self.R[c[2:]]['owner'] == y:
                        pile.remove(c); self.stats['contracts_broken'] += 1

    def start_war(self, p, q, rname):
        if self.q['contracts'] and not self.q['v16']:
            self.break_contracts(p.pid, q)
        if q in p.agreements:
            p.agreements.discard(q); self.players[q].agreements.discard(p.pid); self.stats['agreements_broken'] += 1
        full = self.rng.random() < self.q['full_war_chance'] or self.get_rel(p.pid, q) <= 2
        if self.q['organic']:
            r0 = self.get_rel(p.pid, q)
            full = r0 <= self.q['war_rel'] - 1 or (r0 <= self.q['war_rel'] and (p.focus == 'war' or self.rng.random() < self.q['war_rel_chance']))
            if self.q.get('v3b') and not full and r0 <= 4 and p.focus == 'war' and self.rng.random() < 0.25:
                full = True; self.stats['war_without_bad_blood'] += 1
        elif self.q['v16'] and self.q['cb_needed']:
            has_cb = self.cb[(p.pid, q)] > 0
            full = self.get_rel(p.pid, q) <= 2 or (has_cb and (p.focus == 'war' or self.get_rel(p.pid, q) <= 4 or self.rng.random() < 0.35))
            if full and has_cb:
                self.cb[(p.pid, q)] -= 1; self.stats['cb_used'] += 1; p.prestige += 1
            self.give_cb(q, p.pid, 'attacked')
        self.wars[self.key(p.pid, q)] = dict(kind='full' if full else 'dispute', target=rname, start=self.turn, last=self.turn)
        self.set_rel(p.pid, q, self.get_rel(p.pid, q) - (3 if full else 1))
        if self.q['v16'] and full and self.q['contracts']:
            self.break_contracts(p.pid, q)
        self.stats['full_wars' if full else 'disputes'] += 1
        if self.q.get('warmind'):
            if full: self.est_add(p, 'Merchants', -2); self.est_add(p, 'Workers', -1); self.est_add(p, 'Army', 1)
            else: self.est_add(p, 'Merchants', -0.5)
        self.log(f'P{p.pid} starts a {"full war" if full else "border dispute"} with P{q} over {rname}')
        if self.q['v15'] and full:
            for pr in list(self.pacts):
                if q in pr:
                    ally = next(iter(pr - {q}))
                    if ally != p.pid and not self.at_war(ally, p.pid):
                        self.wars[self.key(ally, p.pid)] = dict(kind='full', target=rname, start=self.turn, last=self.turn)
                        self.set_rel(ally, p.pid, self.get_rel(ally, p.pid) - 3); self.stats['pact_joins'] += 1
                        if self.q['contracts']: self.break_contracts(ally, p.pid)
                        self.log(f'P{ally} joins the war against P{p.pid} to defend P{q}')
                if p.pid in pr and q in pr:
                    self.pacts.discard(pr); self.stats['pacts_broken'] += 1

    def campaign(self, p):
        self._att = p.pid
        for a in self.armies_of(p.pid):
            if len(a['units']) == 0:
                continue
            mine_reg = self.R[a['reg']]
            best = None
            s = self.army_strength(a) * (1 + self.q.get('order_aware', 0) * min(2, len(a.get('cards', []))))
            origins = {a['reg']}
            if self.q['v16'] and self.R[a['reg']]['owner'] == p.pid:
                origins |= set(self.rail_net(p.pid, a['reg']))
            tset = set().union(*[self.R[o]['adj'] for o in origins]) - origins
            for n in sorted(tset | self.sea_targets(p, a)):
                ds = self.def_strength(n)
                if self.q.get('fog'): ds *= self.fog(p, a, n)
                ratio = s / max(0.5, ds)
                if not self.can_attack(p, n, ratio):
                    continue
                need = 1.25 if self.R[n]['owner'] is None else 1.3
                if self.q['v16']:
                    need -= 0.1 if (self.R[n]['owner'] is None and self.R[n]['kind'] in ('kingdom', 'militarist', 'lordship')) else 0.05
                if self.q['gp_strong'] and self.R[n]['kind'] == 'gp' and self.R[n]['owner'] is None:
                    others = self.gp_attackers[self.R[n]['npc']] - {p.pid}
                    if others: need -= 0.3
                    if self.gp_state(self.R[n]['npc']) == 'decline': need -= 0.2
                if p.focus == 'war':
                    need -= self.q['war_need_cut']
                if p.qflags & {'battle', 'conquer'}:
                    need -= 0.15
                if self.q['v20'] and self.R[n]['kind'] != 'wild' and True:
                    if p.gold < self.supply_cost(p) + (getattr(a, 'x', 0)): continue
                    need += 0.04 * self.q['campaign_cost'] + self.q['need_add']
                if self.q.get('warmind'):
                    need += self.war_cost(p, n) * self.q.get('warmind_scale', 1.0)
                if ratio >= need:
                    q0 = self.R[n]['owner']
                    val = ratio + ((1.5 if (not self.q.get('warmind') or self.at_war(p.pid, q0)) else 0.3) if q0 is not None else 0) + self.rng.random() * 0.3
                    if p.focus == 'trade' and self.R[n]['tag'] in ('Mercantile', 'Maritime'):
                        val += 1.5
                    if best is None or val > best[0]:
                        best = (val, n)
            if not best:
                # return home if outside territory
                if self.R[a['reg']]['owner'] != p.pid:
                    own = [x for x in mine_reg['adj'] if self.R[x]['owner'] == p.pid]
                    if own: a['reg'] = own[0]
                continue
            tgt = best[1]
            q = self.R[tgt]['owner']
            a['attacked'] = self.turn
            if self.q['v20'] and self.R[tgt]['kind'] != 'wild' and True:
                p.gold -= self.supply_cost(p); self.stats['campaign_gold'] += self.supply_cost(p)
            if q is not None and not self.at_war(p.pid, q):
                self.start_war(p, q, tgt)
                if getattr(self, '_conceded', False):
                    self._conceded = False; continue
            if self.q['v15'] and q is None and self.R[tgt]['kind'] in ('kingdom', 'militarist') and self.R[tgt]['npc'] in self.world['minors']:
                pt = self.patron(self.R[tgt]['npc'])
                if pt is not None and pt != p.pid and not self.at_war(p.pid, pt):
                    self.start_war(p, pt, tgt); self.stats['protectorate_wars'] += 1
            if q is None and self.R[tgt]['kind'] in ('kingdom', 'gp', 'militarist') and self.R[tgt]['npc']:
                self.set_rel(p.pid, self.R[tgt]['npc'], 2)
            if self.R[tgt]['kind'] == 'gp' and self.R[tgt]['owner'] is None:
                self.gp_attackers[self.R[tgt]['npc']].add(p.pid)
            lead0 = self.vp_leader()
            res = self.fight(a, tgt)
            if res in ('Repulse', 'Rout', 'Collapse'):
                p.cnt['battles'] += 1
                if q is not None and q == lead0:
                    p.cnt['beat_leader'] += 1
            p.acts.add('war:attack')
            if q is not None:
                self.wars[self.key(p.pid, q)]['last'] = self.turn
            if res in ('Repulse', 'Rout', 'Collapse', 'Walkover'):
                self.take(p, tgt, 'conquest'); a['reg'] = tgt
                p.prestige += 1 if res in ('Rout', 'Collapse') else 0
                if q is not None and self.rng.random() < 0.5:
                    self.card_pick(p, ['Officer', 'Edict', 'Minister'])
                if q is not None and self.wars.get(self.key(p.pid, q), {}).get('kind') == 'dispute' and self.wars[self.key(p.pid, q)]['target'] == tgt:
                    del self.wars[self.key(p.pid, q)]; self.stats['disputes_settled'] += 1
            elif res == 'Defeat':
                a['morale'] = max(1, a['morale'] - 1)

    def gp_turn(self):
        if self.q['gp_strong']:
            return self.gp_turn14()
        for g in self.world['gps']:
            terr = [r for r in self.R.values() if r['owner'] is None and r['npc'] == g]
            if not terr:
                continue
            cands = set()
            for r in terr:
                for n in r['adj']:
                    rn = self.R[n]
                    if rn['owner'] is not None and self.get_rel(rn['owner'], g) <= 4:
                        cands.add(n)
                    elif rn['owner'] is None and rn['npc'] != g and rn['kind'] in ('kingdom', 'militarist', 'wild', 'lordship'):
                        cands.add(n)
            if not cands:
                continue
            t = min(sorted(cands), key=lambda x: self.def_strength(x) + self.rng.random() * 3)
            army = dict(owner=-1, reg=t, units=[dict(t=u, hp=10.0) for u in ['Conscripts'] * 3 + ['Artillery', 'Cuirassiers', 'Levy'][:self.q['gp_army'] - 3]], morale=7, gen=1)
            res = self.fight(army, t)
            self.stats['gp_attacks'] += 1
            if res in ('Repulse', 'Rout', 'Collapse', 'Walkover'):
                rt = self.R[t]
                old = rt['owner']
                if old is not None:
                    q = self.players[old]
                    for pile in self.piles(q):
                        if t in pile: pile.remove(t)
                    self.stats['gp_took_player'] += 1
                    for a in self.armies:
                        if a['reg'] == t and a['owner'] == old:
                            own = [x['name'] for x in self.owned(old) if x['name'] != t]
                            if own: a['reg'] = own[0]
                            else: a['units'] = []
                    self.log(f'{g} takes {t} from P{old}')
                rt['owner'] = None; rt['npc'] = g; rt['kind'] = 'gp'

    # ---------------- upkeep
    def upkeep(self, p):
        if self.q['enc']:
            self.retinue_round(p)
        if self.q['v15'] and p.pid in self.vassal:
            lord = self.players[self.vassal[p.pid]]
            t = min(p.gold, self.q['tribute']); p.gold -= t; lord.gold = min(self.q['gold_cap'], lord.gold + t); self.stats['tribute_gold'] += t
        cost = sum(UCOST[u['t']] * self.q['upkeep_rate'] for a in self.armies_of(p.pid) for u in a['units'])
        cost += self.q['general_upkeep'] * max(0, len(self.armies_of(p.pid)) - 1)
        if self.q['fleets']:
            cost += 0 if p.civ == 'Morwen' else sum(SHIPS[s['t']]['cost'] * self.q['upkeep_rate'] for f in self.fleets_of(p.pid) for s in f['ships'])
            blk = self.blockaded(p.pid)
            nl = self.lane_income(p) if self.q['v16'] else 0
            for f in self.fleets_of(p.pid):
                if f['zone'] not in blk:
                    idle = max(0, sum(1 for s in f['ships'] if s['t'] == 'Merchantman') - nl); nl = max(0, nl - sum(1 for s in f['ships'] if s['t'] == 'Merchantman'))
                    p.gold = min(self.q['gold_cap'], p.gold + (self.q['merchant_income'] + (1 if self.headline == 'Trade Winds' else 0)) * idle)
            self.stats['blockade_turns'] += 1 if blk & {z for r in self.owned(p.pid) for z in r['seas']} else 0
        p.gold -= cost
        if self.q.get('finance'):
            cl = self.credit(p)
            if p.gold < 0 and -p.gold <= cl:
                self.stats['borrow_rounds'] += 1
                cost = 0
            elif cl > 0 and p.gold < -cl:
                self.default(p)
        if self.q.get('warcost') and p.gold < 0 and not (self.q.get('finance') and -p.gold <= self.credit(p)):
            units = [(a, u) for a in self.armies_of(p.pid) for u in a['units']]
            if units:
                a, u = min(units, key=lambda x: UCOST[x[1]['t']]); a['units'].remove(u); self.stats['desertions'] += 1
            for a in self.armies_of(p.pid): a['morale'] = max(1, a['morale'] - 2)
            p.gold = 0
        while p.gold < 0 and not (self.q.get('finance') and -p.gold <= self.credit(p)):
            units = [(a, u) for a in self.armies_of(p.pid) for u in a['units']]
            if not units:
                p.gold = 0; break
            a, u = min(units, key=lambda x: UCOST[x[1]['t']])
            a['units'].remove(u); p.gold += UCOST[u['t']] * self.q['upkeep_rate'] * 3
            self.stats['desertions'] += 1
        p.manpower = min(self.q['mp_cap_base'] + len(self.owned(p.pid)), p.manpower + self.q['mp_regen'] * (1.5 if p.civ == 'Novgara' else 1) * sum(r['level'] for r in self.owned(p.pid)))
        p.gold = min(self.q['gold_cap'], p.gold + self.q['tax'] * sum(r['level'] for r in self.owned(p.pid) if r['mood'] > 0))
        p.gold = min(self.q['gold_cap'], p.gold + self.q['agree_income'] * len(p.agreements) * (1.5 if p.focus == 'trade' else 1))
        # trade network income
        blk = self.blockaded(p.pid) if self.q['fleets'] else set()
        trade = sum(r['level'] for r in self.owned(p.pid) if r['tag'] in ('Mercantile', 'Maritime') and not (r['seas'] and r['seas'] <= blk))
        p.gold = min(self.q['gold_cap'], p.gold + self.q['trade_income'] * trade * (1.5 if p.civ == 'Vantaro' else 1) * (self.q['trade_focus_mult'] if p.focus == 'trade' else 1))
        for r in self.owned(p.pid):
            if not r['played_last'] and r['mood'] < 2:
                r['mood'] = 2 if self.q['v14'] else r['mood'] + 1
            r['played_prev'] = r['played_last']
            r['played_last'] = False
            if r['mood'] < 0:
                self.stats['revolts'] += 1
                for pile in self.piles(p):
                    if r['name'] in pile: pile.remove(r['name'])
                r['owner'] = None; r['kind'] = 'kingdom'; r['npc'] = f'Free {r["name"]}'; r['mood'] = 2
                self.log(f'{r["name"]} revolts against P{p.pid}')
        if self.q['rules'] and self.q['fleets']:
            ports = {z for r in self.owned(p.pid) if r['tag'] == 'Maritime' for z in r['seas']}
            for f in self.fleets_of(p.pid):
                if f['zone'] in ports:
                    for s in [s for s in f['ships'] if s['hp'] < 9.9][:1]:
                        s['hp'] = 10.0
        for a in self.armies_of(p.pid):
            if a['morale'] < (8 if (p.civ == 'Kaisen' and not self.q.get('kit')) else 7):
                a['morale'] += 1
            if self.q['rules']:
                self.heal(a['units'], 1)
            else:
                for u in a['units']:
                    u['hp'] = min(10.0, u['hp'] + 1.0)
            if self.R[a['reg']]['owner'] != p.pid:
                p.gold -= len(a['units']) * 0.1  # campaign supply

    # ---------- v0.11: fleets, market, factions
    def ucost(self, p, u):
        c = self.ucost14(p, u) if self.q['v14'] else UCOST[u]
        if self.q.get('v3b'):
            need = {'Artillery': 'Steel', 'Landship': 'Steel', 'Uhlans': 'Grain', 'Cuirassiers': 'Grain'}.get(u)
            if self.q.get('v3c'):
                need = {'Artillery': 'Materiel', 'Landship': ('Fuel' if self.q.get('fuel') else 'Materiel'), 'Uhlans': 'Provisions', 'Cuirassiers': 'Provisions', 'Grenadiers': 'Luxuries'}.get(u)
                if need and need not in self.categories(p): c += self.q['import_premium']; self.stats['import_premium'] += 1
            elif need and need not in self.access(p): c += self.q['import_premium']; self.stats['import_premium'] += 1
        if u == 'Landship' and p.civ == 'Columbra':
            c = 10
        if p.civ == 'Kaisen':
            c *= self.q['vorland_cost']
        if p.civ == 'Tarkhan' and u in ('Uhlans', 'Cuirassiers'):
            c *= self.q.get('tarkhan_disc', 0.75)
        if self.headline == 'War Scare':
            c *= 0.75
        return c

    def good(self, r):
        if r.get('far') and r['kind'] in ('wild', 'kingdom', 'militarist') or r.get('rtype') in ('Spice Coast', 'Tea Hills', 'Rubber Forest'):
            return 'Spice'
        return GOOD_OF_TAG.get(r.get('tag'))

    def try_sell(self, p, c, w):
        if not self.q['market']:
            return False
        r = self.R[c]; g = self.good(r)
        if not g:
            return False
        gold = self.price[g] + r['level'] - 1 + self.sale_bonus(p, g)
        mult = self.q['sell_mult'][p.focus] * (0.75 if p.gold < 3 else 1.0) * (0.7 if 'sell' in p.qflags else 1.0)
        if gold < 1.5 * w * mult:
            return False
        p.gold = min(self.q['gold_cap'], p.gold + gold); p.market_gold += gold
        if not (self.q['factions3'] and p.civ == 'Zanjar'):
            self.price[g] = max(self.q['price_min'], self.price[g] - 1)
        p.works_spent['wealth'] += w
        self.stats['sales'] += 1; self.stats['sale_gold'] += gold; p.cnt['sells'] += 1
        return True

    def market_tick(self):
        for g, b in BASE_PRICE.items():
            if self.price[g] < b: self.price[g] += 1
            elif self.price[g] > b: self.price[g] -= 1
        x = self.rng.random()
        if x < self.q['market_up']:
            g = self.rng.choice(list(BASE_PRICE)); self.price[g] = min(self.q['price_max'], self.price[g] + 2)
        elif x < self.q['market_up'] + self.q['market_down']:
            g = self.rng.choice(list(BASE_PRICE)); self.price[g] = max(self.q['price_min'], self.price[g] - 2)
        if any(w['kind'] == 'full' for w in self.wars.values()):
            self.price['Steel'] = min(self.q['price_max'], self.price['Steel'] + 1)
        for g in BASE_PRICE:
            self.stats['price_' + g] += self.price[g]

    def fleets_of(self, pid):
        return [f for f in self.fleets if f['owner'] == pid and f['ships']]

    def n_ships(self, pid, t):
        return sum(1 for f in self.fleets_of(pid) for s in f['ships'] if s['t'] == t)

    def fleet_zones(self, pid):
        return {f['zone'] for f in self.fleets_of(pid)}

    def merchant_zones(self, pid):
        return {f['zone'] for f in self.fleets_of(pid) if any(s['t'] == 'Merchantman' for s in f['ships'])} if self.q['fleets'] else set()

    def has_port(self, p):
        return any(r['tag'] == 'Maritime' and r['seas'] for r in self.owned(p.pid))

    def merchant_cap(self, p):
        if self.q.get('v22'): return 0
        cap = self.q['merchant_cap'][p.focus] + (1 if p.civ in ('Vantaro', 'Zanjar') else 0) + (1 if 'ships' in p.qflags else 0)
        return min(cap, sum(1 for r in self.owned(p.pid) if r['tag'] in ('Maritime', 'Mercantile')) + 1)

    def fstr(self, f, war_only=True):
        s = sum(SHIPS[x['t']]['s'] * x['hp'] / 10 for x in f['ships'] if SHIPS[x['t']]['war'] or not war_only)
        return s * (1.25 if self.players[f['owner']].civ == 'Morwen' else 1.0)

    def enemy_fleets(self, pid, zone):
        return [f for f in self.fleets if f['ships'] and f['zone'] == zone and f['owner'] != pid and self.at_war(pid, f['owner'])]

    def blockaded(self, pid):
        out = set()
        for f in self.fleets:
            if f['ships'] and f['owner'] != pid and self.at_war(pid, f['owner']) and self.fstr(f) > 0:
                mine = sum(self.fstr(g) for g in self.fleets_of(pid) if g['zone'] == f['zone'])
                if self.fstr(f) > mine:
                    out.add(f['zone'])
        return out

    def sea_targets(self, p, a):
        if not self.q['fleets']:
            return set()
        out = set()
        for f in self.fleets_of(p.pid):
            if self.fstr(f) <= 0 or f['zone'] not in self.R[a['reg']]['seas']:
                continue
            if sum(self.fstr(e) for e in self.enemy_fleets(p.pid, f['zone'])) >= self.fstr(f):
                continue
            out |= {rn for rn in self.world['seas'][f['zone']]['regions'] if rn != a['reg']}
        return out

    def buy_warships(self, p, mil):
        if not self.has_port(p):
            return mil
        fl = self.fleets_of(p.pid)
        if not fl:
            return mil
        f = fl[0]
        share = self.q['naval_share'][p.focus] + (0.2 if p.civ == 'Morwen' else 0) + (0.2 if 'ships' in p.qflags else 0)
        threat = any(self.enemy_fleets(p.pid, z) for z in {z for r in self.owned(p.pid) for z in r['seas']} | self.fleet_zones(p.pid))
        if threat:
            share += 0.3
        want_frig = 2 if (p.focus == 'explore' or p.civ in ('Tavaru', 'Morwen')) else 1
        p.naval_bank = getattr(p, 'naval_bank', 0) + mil * share
        budget = p.naval_bank
        spent = 0
        while len(f['ships']) < self.q['fleet_cap']:
            frig = sum(1 for s in f['ships'] if s['t'] == 'Frigate')
            disc = 0.75 if p.civ == 'Morwen' else (0.67 if (self.q['factions3'] and p.civ == 'Tavaru') else 1.0)
            if frig < want_frig and 3 * disc <= budget - spent + 0.01 and 3 * disc <= mil - spent + 0.01:
                t = 'Frigate'
            elif (threat or p.focus == 'war' or p.civ == 'Morwen' or self.coastal_rivals(p)) and 6 * disc <= budget - spent + 0.01 and 6 * disc <= mil - spent + 0.01:
                t = 'Ironclad'
            else:
                break
            f['ships'].append(dict(t=t, hp=10.0)); spent += SHIPS[t]['cost'] * disc
            self.stats['ships_' + t] += 1; p.cnt['ships'] += 1; p.acts.add('spend:ship')
        p.naval_bank = max(0, p.naval_bank - spent)
        p.works_spent['military'] += spent
        return mil - spent

    def coastal_rivals(self, p):
        mine = {z for r in self.owned(p.pid) for z in r['seas']}
        return any(self.at_war(p.pid, q) and mine & {z for r in self.owned(q) for z in r['seas']} for q in range(self.n) if q != p.pid)

    def bfs_sea(self, start, goal):
        prev = {start: None}; q = collections.deque([start])
        while q:
            z = q.popleft()
            if goal(z):
                path = []
                while z != start:
                    path.append(z); z = prev[z]
                return path[::-1]
            for a in sorted(self.world['seas'][z]['adj']):
                if a not in prev:
                    prev[a] = z; q.append(a)
        return None

    def chart(self, p, z):
        dp = 0
        if z not in p.charted:
            p.charted.add(z)
            if z not in self.charted_any:
                self.charted_any.add(z); dp += self.q['free_chart_dp'] + (1 if self.world['seas'][z]['far'] else 0)
                self.stats['first_charts'] += 1
                if self.q['enc'] and (self.rng.random() < self.q['voyage_enc'] * (2 if self.world['seas'][z]['far'] else 1) or (self.q['v20f'] and p.civ == 'Tavaru')):
                    self.encounter(p, 'voyage', None)
        return dp

    def voyage(self, p):
        fl = [f for f in self.fleets_of(p.pid) if any(s['t'] == 'Frigate' for s in f['ships'])]
        if not fl:
            return False
        f = fl[0]
        path = self.bfs_sea(f['zone'], lambda z: z not in p.charted)
        if not path:
            p.discovery += 1
            return True
        dp = 0
        for z in path[:self.q['voyage_len'] + (1 if self.headline == 'Trade Winds' else 0)]:
            f['zone'] = z
            new = z not in p.charted
            dp += self.chart(p, z) + (1 if new else 0)
        p.discovery += dp + (1 if p.civ == 'Tavaru' else 0)
        return True

    def naval(self, p):
        for f in self.fleets_of(p.pid):
            enemies = [q for q in range(self.n) if q != p.pid and self.at_war(p.pid, q)]
            if enemies and self.fstr(f) > 0:
                tz = set()
                for q in enemies:
                    tz |= {z for r in self.owned(q) if r['tag'] in ('Maritime', 'Mercantile') for z in r['seas']}
                    tz |= self.fleet_zones(q)
                path = self.bfs_sea(f['zone'], lambda z: z in tz)
                if path:
                    f['zone'] = path[0]
            elif p.focus == 'explore' or p.civ in ('Tavaru', 'Morwen'):
                path = self.bfs_sea(f['zone'], lambda z: z not in p.charted)
                if path:
                    f['zone'] = path[0]; p.discovery += self.chart(p, path[0])
            else:
                home = {z for r in self.owned(p.pid) if r['tag'] == 'Maritime' for z in r['seas']}
                if home and f['zone'] not in home:
                    path = self.bfs_sea(f['zone'], lambda z: z in home)
                    if path: f['zone'] = path[0]
            p.charted.add(f['zone'])
            for e in self.enemy_fleets(p.pid, f['zone']):
                if f['ships'] and e['ships']:
                    (self.sea_battle_table if self.q['rules'] else self.sea_battle)(f, e)

    def sea_battle(self, a, d):
        sa, sd = self.fstr(a, False), self.fstr(d, False)
        if sa <= 0 and sd <= 0:
            return
        ratio = sa / max(0.1, sd)
        pa = 1 / (1 + ratio ** -self.q['naval_battle_k'])
        win, lose = (a, d) if self.rng.random() < pa else (d, a)
        for s in win['ships']:
            s['hp'] -= 1.5 * self.rng.uniform(0.5, 1.5)
        for s in lose['ships']:
            s['hp'] -= 4.5 * self.rng.uniform(0.5, 1.5)
            if s['t'] == 'Merchantman' and self.rng.random() < 0.5:
                s['hp'] = 0
        for f in (win, lose):
            f['ships'] = [s for s in f['ships'] if s['hp'] > 1.0]
        back = sorted(self.world['seas'][lose['zone']]['adj'])
        if back and lose['ships']:
            lose['zone'] = self.rng.choice(back)
        self.stats['sea_battles'] += 1
        self.players[win['owner']].prestige += 1
        self.log(f"Sea battle in {lose['zone']}: P{win['owner']} beats P{lose['owner']}")

    # ---------- v0.12: rules as written
    def crt(self, ratio, shift):
        col = sum(1 for b in CRT_BANDS if ratio >= b) + shift
        col = max(0, min(6, col))
        return CRT[self.rng.randint(0, 5)][col]

    def ustr(self, units, owner=None):
        elite = 'Grenadiers' if self.q['v14'] else None
        vals = sorted((2 * UCOST[u['t']] * self.unit_mult(owner, u['t']) * (0.5 if (u['hp'] < 9.9 and u['t'] != elite) else 1.0) for u in units), reverse=True)
        return sum(vals[:6]) + 0.5 * sum(vals[6:])

    def damage(self, units, n, remove=0):
        units.sort(key=lambda u: UCOST[u['t']])
        for _ in range(remove):
            if units: units.pop(0)
        for _ in range(n):
            full = [u for u in units if u['hp'] >= 9.9]
            if full:
                full[0]['hp'] = 5.0
            elif units:
                units.pop(0)

    def heal(self, units, n):
        for u in sorted([u for u in units if u['hp'] < 9.9], key=lambda u: -UCOST[u['t']])[:n]:
            u['hp'] = 10.0

    def fight_table(self, att, rname):
        r = self.R[rname]
        darmy, militia = self.defenders(rname)
        if not darmy and not militia:
            return 'Walkover'
        oa = self.use_order(att, attacking=True)
        dunits = darmy['units'] if darmy else [dict(t=u, hp=10.0) for u in militia]
        od = self.use_order(darmy, attacking=False) if darmy else dict(morale=0, gen=0, counter=False, entrench=False)
        fort = 'Fortifications' in r['imps'] or r['rtype'] in ('Fortress City', 'Mountain Pass') or od['entrench']
        am = att['morale'] + oa['morale']; dm = (darmy['morale'] if darmy else 6) + od['morale']
        ag = att['gen'] + oa['gen']; dg = darmy['gen'] if darmy else 0
        sd = self.stance(False)
        sa = (({'Assault': 'Hold', 'Hold': 'Skirmish', 'Skirmish': 'Assault'}[sd] if self.q['v14'] else COUNTER[sd]) if oa['counter'] else self.stance(True))
        if sa == 'Feigned Retreat' and sd != 'Assault': am -= 1
        if sd == 'Feigned Retreat' and sa != 'Assault': dm -= 1
        gv = {'Assault': {'Skirmish'}, 'Skirmish': {'Hold'}, 'Hold': {'Assault'}} if self.q['v14'] else GOOD_VS
        shift = (1 if sd in gv[sa] else 0) - (1 if sa in gv[sd] else 0) - (1 if fort else 0)
        shift += (1 if ag - dg >= 2 else 0) - (1 if dg - ag >= 2 else 0) + (1 if am - dm >= 3 else 0) - (1 if dm - am >= 3 else 0)
        if self.q['v14']:
            nart = sum(1 for u in att['units'] if u['t'] in ('Artillery', 'Landship'))
            if fort and nart >= 2: shift += 1
            if self.q['gp_strong'] and r['kind'] == 'gp' and r['owner'] is None and len(self.gp_attackers[r['npc']] | ({att['owner']} if att['owner'] >= 0 else set())) >= 2 and att['owner'] >= 0:
                shift += self.q['coalition_shift']; self.stats['coalition_battles'] += 1
        ratio = self.ustr(att['units'], att['owner']) / max(0.5, self.ustr(dunits, darmy['owner'] if darmy else None))
        if self.q['enc2']:
            shift += self.legend_shift(att, darmy, r)
        elif self.q['enc']:
            shift += self.ret_shift(att['owner'], r['owner'])
        if self.q['v15']:
            shift += self.reserve(att['owner'], shift, ratio, True)
            shift += self.reserve(darmy['owner'] if darmy else None, shift, ratio, False)
        if self.q.get('battle3'):
            res = self.run_battle3(att, darmy, dunits, r, shift + (1 if fort else 0), fort, ag, dg, am, dm)
        else:
            res = self.crt(ratio, shift)
        if self.q.get('battle3'):
            pass
        elif self.q['v14'] and res == 'Repulse' and sum(1 for u in att['units'] if u['t'] == 'Uhlans') >= 2:
            res = 'Rout'; self.stats['pursuits'] += 1
        if self.q.get('battle3'):
            pass
        elif res == 'Held':
            self.damage(att['units'], 2); att['morale'] = max(1, att['morale'] - 2); self.damage(dunits, 1)
        elif res == 'Stalemate':
            self.damage(att['units'], 1); att['morale'] = max(1, att['morale'] - 1); self.damage(dunits, 1)
            if darmy: darmy['morale'] = max(1, darmy['morale'] - 1)
        elif res == 'Repulse':
            self.damage(dunits, 2); self.damage(att['units'], 1)
            if darmy: darmy['morale'] = max(1, darmy['morale'] - 2)
        elif res == 'Rout':
            self.damage(dunits, 2, remove=1); self.damage(att['units'], 1)
            if darmy: darmy['morale'] = max(1, darmy['morale'] - 3)
        else:
            k = math.ceil(len(dunits) * 2 / 3)
            self.damage(dunits, len(dunits), remove=k)
            if darmy: darmy['morale'] = 1
            if self.q.get('warcost'): self.damage(att['units'], max(1, len(dunits) // 3))
        if self.q.get('warcost') and res in ('Rout', 'Repulse') and not self.q.get('battle3'):
            self.damage(att['units'], 1)
        att['units'] = [u for u in att['units'] if u['hp'] > 1.0]
        if darmy:
            darmy['units'] = [u for u in darmy['units'] if u['hp'] > 1.0]
        self.battle_results['Repulse' if res == 'Held' else res] += 1
        self.stats['battles'] += 1
        if r['owner'] is not None:
            self.stats['pvp_battles'] += 1
        return 'Defeat' if res == 'Held' else res

    def sea_battle_table(self, a, d):
        def order(f):
            if not f.get('cards'):
                return 0
            c = f['cards'].pop(0); self.players[f['owner']].discard.append(c)
            k = self.order_kind(c); self.stats['sea_orders'] += 1
            if k == 'supply':
                for s in sorted([s for s in f['ships'] if s['hp'] < 9.9], key=lambda s: -SHIPS[s['t']]['cost'])[:2]:
                    s['hp'] = 10.0
                return 0
            return 1.0 if k in ('drill', 'counter') else 0
        ba, bd = order(a), order(d)
        sa = self.fstr(a, False) + ba; sd = self.fstr(d, False) + bd
        if sa <= 0 and sd <= 0:
            return
        res = self.crt(sa / max(0.25, sd), 0)
        def dmg(f, n):
            for _ in range(n):
                full = sorted([s for s in f['ships'] if s['hp'] >= 9.9], key=lambda s: SHIPS[s['t']]['cost'])
                if full: full[0]['hp'] = 5.0
                elif f['ships']: f['ships'].sort(key=lambda s: SHIPS[s['t']]['cost']); f['ships'].pop(0)
        if res in ('Held', 'Stalemate'):
            dmg(a, 1); dmg(d, 1)
            win = lose = None
            if res == 'Held':
                win, lose = d, a
        else:
            win, lose = a, d
        if win is not None and res != 'Stalemate':
            if res != 'Held':
                dmg(lose, 2); dmg(win, 1)
            m = [s for s in lose['ships'] if s['t'] == 'Merchantman']
            for s in m[:math.ceil(len(m) / 2)]:
                lose['ships'].remove(s)
            back = sorted(self.world['seas'][lose['zone']]['adj'])
            if back and lose['ships']:
                lose['zone'] = self.rng.choice(back)
            self.players[win['owner']].prestige += 1
            self.log(f"Sea battle in {lose['zone']}: P{win['owner']} beats P{lose['owner']} ({res})")
        for f in (a, d):
            f['ships'] = [s for s in f['ships'] if s['hp'] > 1.0]
        self.stats['sea_battles'] += 1

    def ruins(self, p, rn):
        r = self.R[rn]
        if self.q['enc'] and (r.get('ruins') or not self.q['v20'] or self.rng.random() < self.q['wild_enc']):
            self.encounter(p, 'ruins' if r.get('ruins') else 'wild', rn)
        if self.q['rules'] and r.get('ruins'):
            r['ruins'] = False
            p.discovery += 1; p.gold = min(self.q['gold_cap'], p.gold + self.q['ruins_gold']); self.stats['ruins'] += 1

    def do_reform(self, p):
        if not (self.q['rules'] and self.q['reform']) or p.infl < self.q['reform_infl'] or p.tok['C'] < 1:
            return
        junk = [c for pile in (p.deck, p.discard) for c in pile if c == 'District']
        if not junk or sum(len(x) for x in self.piles(p)) < 12:
            return
        for pile in (p.discard, p.deck):
            if 'District' in pile:
                pile.remove('District'); break
        p.infl -= self.q['reform_infl']; p.tok['C'] -= 1; self.stats['reforms'] += 1

    # ---------- v0.13: signature effects, headlines, quests, agenda
    def sig_of(self, c):
        return SIG.get(self.R[c]['rtype']) if c in self.R else None

    def sig_value(self, p, c, left):
        """Gold-equivalent value of a region's signature effect; None if unusable."""
        sg = self.sig_of(c)
        if not sg:
            return None
        r = self.R[c]; L = r['level']; w = self.works(p, c); k = sg[0]
        prest_w = 2.5 + (1.5 if p.qflags & {'prestige'} else 0)
        if k == 'gold': return sg[1] + L + (1 if 'gold' in p.qflags else 0)
        if k == 'gold_infl': return sg[1] + L + (2 if p.infl < self.q['infl_cap'] else 0)
        if k == 'sell2':
            g = self.good(r)
            if not g: return None
            return 2 * self.price[g] + L - 1 + (1 if p.civ == 'Zanjar' else 0) + (2 if 'sell' in p.qflags else 0)
        if k == 'unit':
            u = sg[1]
            if u == 'Grenadiers' and L < 3: u = 'Conscripts'
            n = int((w + 2) // UCOST[u])
            if n < 1 or p.manpower < 0.5 * n or not self.armies_of(p.pid): return None
            want = self.in_conflict(p) or p.focus == 'war' or (p.qflags & {'army', 'battle', 'conquer'})
            return n * UCOST[u] * (1.5 if want else self.q.get('unit_sig_idle', 0.6))
        if k == 'ship':
            if not self.fleets_of(p.pid) or len(self.fleets_of(p.pid)[0]['ships']) >= self.q['fleet_cap']: return None
            t = sg[1] if not (sg[1] == 'Frigate' and L >= 3) else 'Ironclad'
            want = (t == 'Merchantman' and self.n_ships(p.pid, 'Merchantman') < self.merchant_cap(p) + 1) or (t != 'Merchantman' and (self.coastal_rivals(p) or p.civ in ('Morwen', 'Tavaru') or 'ships' in p.qflags))
            return SHIPS[t]['cost'] * (1.5 if want else 0.4) + (2 if 'ships' in p.qflags else 0)
        if k == 'lvl_disc':
            if self.q['v16']:
                return 4.5 if len(self.owned(p.pid)) >= 3 else None
            return 3.5 if any(rr['level'] < 3 for rr in self.owned(p.pid)) else None
        if k == 'contract':
            return 4.5 if len(self.contracts_of(p.pid)) < 2 + sum(1 for rr in self.owned(p.pid) if rr['tag'] in ('Mercantile', 'Maritime')) + 1 else None
        if k == 'calm':
            n = sum(1 for rr in self.owned(p.pid) if rr['mood'] <= 1)
            return 1.5 * min(n, sg[1] + L - 1) + (2 if 'loyal' in p.qflags else 0) if n else None
        if k == 'manpower': return 1.0 + L * 0.5
        if k == 'infl' and self.q.get('renown'): return 2.0 + 1.5 * sum(1 for rr in self.owned(p.pid) if rr['mood'] <= 0) + prest_w
        if k == 'infl_prest' and self.q.get('renown'): return prest_w * L + 1.0
        if k == 'infl': return 2.0 * min(sg[1] + L - 1, self.q['infl_cap'] - p.infl) + (1.5 if 'mission' in p.qflags else 0) if p.infl < self.q['infl_cap'] else None
        if k == 'infl_prest': return prest_w * L + (2 if p.infl < self.q['infl_cap'] else 0)
        if k == 'prest_rel': return prest_w + 2.5
        if k == 'prestige': return prest_w * (sg[1] + L - 1)
        if k in ('draw', 'draw_infl'):
            n = sg[1] + (1 if self.headline == 'Student Riots' else 0)
            v = (1.8 * min(n, left)) if left > 0 else 0.3
            return v + ((1.0 if self.q.get('renown') else 2) if k == 'draw_infl' and (self.q.get('renown') or p.infl < self.q['infl_cap']) else 0)
        if k == 'settle':
            return 6.0 + (3 if p.qflags & {'settle', 'regions'} else 0) if self.settle_target(p) and (self.R[self.settle_target(p)]['adj'] & {rr['name'] for rr in self.owned(p.pid)}) else None
        return None

    def do_sig(self, p, c):
        sg = self.sig_of(c); r = self.R[c]; L = r['level']; w = self.works(p, c); k = sg[0]
        p.acts.add('sig:' + k); self.stats['sig_' + k] += 1; self.stats['sig_uses'] += 1
        if k == 'gold': p.gold = min(self.q['gold_cap'], p.gold + sg[1] + L)
        elif k == 'gold_infl': p.gold = min(self.q['gold_cap'], p.gold + sg[1] + L); p.infl = min(self.q['infl_cap'], p.infl + 1)
        elif k == 'sell2':
            g = self.good(r); gold = 2 * self.price[g] + L - 1 + (1 if p.civ == 'Zanjar' else 0)
            p.gold = min(self.q['gold_cap'], p.gold + gold); p.market_gold += gold
            self.price[g] = max(self.q['price_min'], self.price[g] - 2); p.cnt['sells'] += 2; self.stats['sales'] += 2; self.stats['sale_gold'] += gold
        elif k == 'unit':
            u = sg[1] if not (sg[1] == 'Grenadiers' and L < 3) else 'Conscripts'
            a = min(self.armies_of(p.pid), key=lambda a: len(a['units']))
            for _ in range(int((w + 2) // UCOST[u])):
                if len(a['units']) < self.q['army_cap'] and p.manpower >= 0.5:
                    a['units'].append(dict(t=u, hp=10.0)); p.manpower -= 0.5; a['fresh'] = False; self.stats['units_' + u] += 1
            p.works_spent['military'] += w
        elif k == 'ship':
            t = sg[1] if not (sg[1] == 'Frigate' and L >= 3) else 'Ironclad'
            self.fleets_of(p.pid)[0]['ships'].append(dict(t=t, hp=10.0)); self.stats['ships_' + t] += 1; p.cnt['ships'] += 1
            p.works_spent['military' if t != 'Merchantman' else 'wealth'] += w
        elif k == 'lvl_disc':
            if self.q['v16']:
                self.build_rail(p, free=True); self.build_rail(p, free=True)
            else:
                p.lvl_disc = sg[1]
        elif k == 'contract':
            g0 = p.gold; p.gold += self.q['contract_cost']; self.sign_contracts(p)
            if p.gold > g0: p.gold = g0
        elif k == 'calm':
            for rr in sorted([rr for rr in self.owned(p.pid) if rr['mood'] <= 1], key=lambda rr: rr['mood'])[:sg[1] + L - 1]:
                rr['mood'] = 2 if self.q['v14'] else rr['mood'] + 1
        elif k == 'manpower': p.manpower += sg[1] + L - 1
        elif k == 'infl' and self.q.get('renown'):      # Cathedral City: the bishops' favour calms the faithful
            if 'Clergy' in self.est_set(p): self.est_add(p, 'Clergy', 0.5 * (sg[1] + L - 1))
            for rr in sorted([rr for rr in self.owned(p.pid) if rr['mood'] <= 0], key=lambda rr: rr['name'])[:1]: rr['mood'] = 1
            p.prestige += 1
        elif k == 'infl_prest' and self.q.get('renown'):   # Noble Estates: the gentry's season
            p.prestige += L
            if 'Nobility' in self.est_set(p): self.est_add(p, 'Nobility', 0.5)
        elif k == 'infl': p.infl = min(self.q['infl_cap'], p.infl + sg[1] + L - 1)
        elif k == 'infl_prest': p.infl = min(self.q['infl_cap'], p.infl + 1); p.prestige += L
        elif k == 'prest_rel':
            p.prestige += 1
            ks = [kk for kk in self.world['minors'] if self.npc_alive(kk)]
            if ks:
                kk = max(ks, key=lambda kk: (self.get_rel(p.pid, kk) if self.get_rel(p.pid, kk) < 9 else -1, kk)); self.set_rel(p.pid, kk, min(9, self.get_rel(p.pid, kk) + 1))
        elif k == 'prestige': p.prestige += sg[1] + L - 1
        elif k in ('draw', 'draw_infl'):
            self.draw(p, sg[1] + (1 if self.headline == 'Student Riots' else 0))
            if k == 'draw_infl' and self.q.get('renown'):   # Residenz / Monastery: the court and the cloister advise
                e = 'Crown' if r.get('rtype') == 'Residenz' else 'Clergy'
                if e in self.est_set(p): self.est_add(p, e, 0.5)
            elif k == 'draw_infl': p.infl = min(self.q['infl_cap'], p.infl + 1)
        elif k == 'settle':
            wild = self.settle_target(p)
            if wild: self.take(p, wild, 'settle'); p.discovery += 1; self.ruins(p, wild)

    def strain(self, p, r):
        if self.q['v21']:
            self.war_support(p, r)
        if self.q['v14']:
            if r.get('played_prev') and not self.q.get('v3') and not (p.civ == 'Novgara' and (self.q['factions3'] or self.rng.random() < 0.5)):
                r['mood'] = 0; self.stats['unrest_from_overwork'] += 1
            return
        if p.civ != 'Novgara' or self.rng.random() < 0.5:
            r['mood'] -= 1 if r['mood'] >= 2 else 0

    def card_bonus(self, p, c):
        if c not in self.R: return
        t = self.R[c]['tag']
        if self.headline == 'Pilgrimage Year' and t == 'Pious': p.prestige += 1
        if self.headline == 'Gold Rush' and t == 'Frontier': p.gold = min(self.q['gold_cap'], p.gold + 2)

    def play_cards_sig(self, p):
        played = []; W = 0; bonus = collections.Counter()
        energy = p.tok['C'] if self.q['tokens'] else self.q['energy']; e0 = energy
        used = []
        while energy > 0:
            best = None
            for c in p.hand:
                if c in used: continue
                if c.startswith('F:'): opts = [(self.fcard_value(p, c, energy - 1), 'fcard')]
                elif c == 'District': opts = [(1.5, 'works')]
                elif c in PICKS: opts = [(PICKS[c]['w'] * 1.5 + 0.5, 'pick')]
                elif c.startswith('C:'):
                    cw = self.contract_works(p, c[2:])
                    opts = [(cw * 1.5 - 1, 'contract')] if cw > 0 and p.gold >= self.q['contract_pay'] else []
                else:
                    w = self.works(p, c)
                    if w <= 0: continue
                    opts = [(w * 1.5, 'works')]
                    g = self.good(self.R[c])
                    if self.q['market'] and g:
                        gold = self.price[g] + self.R[c]['level'] - 1 + self.sale_bonus(p, g)
                        mult = self.q['sell_mult'][p.focus] * (0.75 if p.gold < 3 else 1.0) * (0.7 if 'sell' in p.qflags else 1.0)
                        opts.append((gold / mult, 'sell'))
                    sv = self.sig_value(p, c, energy - 1)
                    if sv is not None: opts.append((sv, 'sig'))
                for v, m in opts:
                    if best is None or v > best[0]:
                        best = (v, m, c)
            if best is None:
                break
            v, m, c = best
            used.append(c); energy -= 1; played.append(c)
            if m == 'works' and c == 'District':
                W += 1; p.acts.add('use:district')
            elif m == 'pick':
                bonus[PICKS[c]['cat']] += PICKS[c]['w']; p.acts.add('use:pick:' + c)
            elif m == 'fcard':
                self.do_fcard(p, c)
            elif m == 'contract':
                W += self.contract_works(p, c[2:]); self.pay_contract(p, c[2:]); p.acts.add('use:contract')
            else:
                r = self.R[c]
                p.cmodes = getattr(p, 'cmodes', collections.defaultdict(collections.Counter)); p.cmodes[c][m] += 1
                if m == 'works':
                    W += self.works(p, c); p.acts.add('use:works:' + r['tag'])
                elif m == 'sell':
                    g = self.good(r); gold = self.price[g] + r['level'] - 1 + self.sale_bonus(p, g)
                    p.gold = min(self.q['gold_cap'], p.gold + gold); p.market_gold += gold
                    if not (self.q['factions3'] and p.civ == 'Zanjar'):
                        self.price[g] = max(self.q['price_min'], self.price[g] - 1)
                    p.works_spent['wealth'] += self.works(p, c); self.stats['sales'] += 1; self.stats['sale_gold'] += gold; p.cnt['sells'] += 1
                    p.acts.add('use:sell')
                else:
                    self.do_sig(p, c)
                self.card_bonus(p, c)
                self.strain(p, r)
                r['played_last'] = True
        self.last_played = list(played)
        if self.q['tokens']:
            p.tok['C'] -= e0 - energy
            self.stats['council_used'] += e0 - energy
        self.spend(p, W, [c for c in played if c in self.R], bonus)

    # ----- headlines
    def new_round_headline(self):
        if not self.q['headlines']:
            return
        self.headline = self.next_headline or self.rng.choice(HEADLINES)
        self.next_headline = self.rng.choice(HEADLINES)
        h = self.headline; self.stats['hl_' + h] += 1
        if h == 'Famine': self.price['Grain'] = min(self.q['price_max'], self.price['Grain'] + 3)
        elif h == 'Steel Boom': self.price['Steel'] = min(self.q['price_max'], self.price['Steel'] + 3)
        elif h == 'Spice Craze': self.price['Spice'] = min(self.q['price_max'], self.price['Spice'] + 3)
        elif h == 'Cloth Glut': self.price['Cloth'] = max(self.q['price_min'], self.price['Cloth'] - 2)
        elif h == 'Cholera':
            for p in self.players:
                own = self.owned(p.pid)
                if own: max(own, key=lambda r: (r['level'], r['name']))['mood'] = 0 if self.q['v14'] else max(own, key=lambda r: (r['level'], r['name']))['mood'] - 1
        elif h == 'Student Riots':
            for r in self.R.values():
                if r['owner'] is not None and r['tag'] == 'Academic': r['mood'] = 0 if self.q['v14'] else r['mood'] - 1
        elif h == 'Stock Crash':
            for p in self.players:
                if p.gold > 10: p.gold -= (p.gold - 10) / 3
        elif h == 'Royal Wedding' and self.emperor is not None:
            self.players[self.emperor].prestige += 2

    # ----- quests
    def qmeasure(self, p, kind):
        own = self.owned(p.pid)
        if kind == 'regions': return len(own)
        if kind == 'levelups': return p.cnt['levelups']
        if kind == 'city': return sum(1 for r in own if ('City' in r['imps'] if self.q.get('cities') else r['level'] >= 3))
        if kind == 'contracts': return len(self.contracts_of(p.pid))
        if kind == 'sell': return p.cnt['sells']
        if kind == 'mission': return sum(1 for k in self.world['minors'] if self.get_rel(p.pid, k) >= 7)
        if kind == 'battle': return p.cnt['battles']
        if kind == 'conquer': return p.cnt['conquer']
        if kind == 'settle': return p.cnt['take_settle']
        if kind == 'chart': return p.discovery
        if kind == 'prestige': return p.prestige
        if kind == 'gold': return p.gold
        if kind == 'ships': return p.cnt['ships']
        if kind == 'loyal': return sum(1 for r in own if r['mood'] >= 3)
        if kind == 'army': return max([len(a['units']) for a in self.armies_of(p.pid)] or [0])
        return 0

    QSTEP = {'regions': (1, 3, 5), 'levelups': (1, 3, 6), 'city': (1, 1, 2), 'contracts': (1, 2, 3), 'sell': (1, 3, 5), 'mission': (1, 1, 2),
             'battle': (1, 2, 4), 'conquer': (1, 1, 2), 'settle': (1, 2, 3), 'chart': (2, 5, 9), 'prestige': (2, 4, 7), 'gold': (10, 16, 22),
             'ships': (1, 2, 4), 'loyal': (1, 2, 4), 'army': (4, 6, 8)}
    ABSOLUTE = {'gold', 'army', 'loyal'}

    def issue_quest(self, p, tier):
        ti = ['easy', 'medium', 'hard'].index(tier)
        pool = []
        for k in QUEST_KINDS:
            if k in ('city', 'conquer') and tier == 'easy': continue
            if k in ('ships', 'chart') and not self.fleets_of(p.pid) and not self.has_port(p): continue
            if k == 'sell' and not any(self.good(r) for r in self.owned(p.pid)): continue
            w = 1 + 3 * (k in QUEST_AFFINITY.get(p.civ, [])) + 2 * (k in FOCUS_AFFINITY[p.focus])
            if any(q['kind'] == k for q in p.quests.values()): w = 0
            pool += [k] * w
        if not pool: return
        k = self.rng.choice(pool)
        step = self.QSTEP[k][ti]
        base = 0 if k in self.ABSOLUTE else self.qmeasure(p, k)
        target = step if k in self.ABSOLUTE else base + step
        if k in self.ABSOLUTE and self.qmeasure(p, k) >= target:
            target = self.qmeasure(p, k) + (2 if k == 'gold' else 1)
        p.quests[tier] = dict(kind=k, target=target, expires=self.turn + QUEST_TIERS[tier][0], tier=tier)
        self.stats['quests_issued'] += 1

    def refresh_flags(self, p):
        p.qflags = {q['kind'] for q in p.quests.values()} | ({AGENDA_KIND[a] for a in self.agenda_now} if self.q['agenda'] else set())

    def check_quests(self, p, end_of_round=False):
        if not self.q['quests']:
            return
        for tier in ('easy', 'medium', 'hard'):
            q = p.quests.get(tier)
            if q is None:
                self.issue_quest(p, tier); continue
            if self.qmeasure(p, q['kind']) >= q['target']:
                vp = self.q.get('quest_vp', (2, 4, 7))[['easy', 'medium', 'hard'].index(tier)]
                p.vp += vp; p.vp_src['Quests'] += vp; p.gold = min(self.q['gold_cap'], p.gold + self.q['quest_gold'])
                if tier != 'easy': self.card_pick(p)
                self.stats['quests_done_' + tier] += 1; p.acts.add('quest:' + tier)
                self.log(f'P{p.pid} completes a {tier} quest ({q["kind"]})')
                del p.quests[tier]; self.issue_quest(p, tier)
            elif end_of_round and self.turn >= q['expires']:
                self.stats['quests_failed_' + tier] += 1
                del p.quests[tier]; self.issue_quest(p, tier)
        self.refresh_flags(p)

    # ----- Diet agenda
    def ameasure(self, q, a):
        p = self.players[q]; own = self.owned(q)
        k = AGENDA_KIND[a]
        if a == 'Naval Treaty': return sum(self.fstr(f) for f in self.fleets_of(q))
        if a == 'Railway Act' and self.q['v16']: return len(self.rails[q])
        if a == 'Exploration Prize': return p.discovery - self.disc_mark.get(q, 0)
        if a == 'Concordat': return sum(1 for r in own if r['tag'] == 'Pious') * 2 + p.prestige / 5
        if a == 'Colonial Charter': return sum(1 for r in own if r.get('far') or r.get('island'))
        if a == 'Exhibition Act': return sum(len(r['imps']) for r in own)
        if a == 'Free Trade Act': return len(self.contracts_of(q)) + self.exports_of(q)
        return self.qmeasure(p, k)

    def score_agenda(self):
        if not (self.q['agenda'] and self.agenda_now):
            return
        for a in self.agenda_now:
            vals = sorted(((self.ameasure(q, a), q) for q in range(self.n)), reverse=True)
            if vals[0][0] <= 0: continue
            first = [q for v, q in vals if v == vals[0][0]]
            for q in first:
                pts = self.q['agenda_vp'][0] if len(first) == 1 else (self.q['agenda_vp'][0] + self.q['agenda_vp'][1]) // 2
                self.players[q].vp += pts; self.players[q].vp_src['Agenda'] += pts
            if len(first) == 1:
                rest = [(v, q) for v, q in vals if q not in first]
                if rest and rest[0][0] > 0:
                    second = [q for v, q in rest if v == rest[0][0]]
                    for q in second:
                        pts = self.q['agenda_vp'][1] if len(second) == 1 else 0
                        self.players[q].vp += pts; self.players[q].vp_src['Agenda'] += pts
            self.stats['agenda_scored'] += 1

    def new_agenda(self):
        if not self.q['agenda']:
            return
        self.agenda_now = self.rng.sample(AGENDA, 2)
        for a in self.agenda_now: self.agenda_hist[a] += 1
        self.disc_mark = {q: self.players[q].discovery for q in range(self.n)}
        for p in self.players: self.refresh_flags(p)

    # ---------- v0.14: simplification, deeper factions, public objectives, strong great powers
    def apply_v14_tables(self):
        global UNITS_AT, BASE_PRICE, GOOD_OF_TAG, HEADLINES, QUEST_KINDS, AGENDA, COMP
        UCOST.update(Uhlans=3.0, Landship=10)
        UNITS_AT = {'Garrison Town': ['Grenadiers'], 'Fortress City': ['Grenadiers', 'Artillery'], 'Noble Estates': ['Uhlans'], 'Horse Plains': ['Uhlans'],
                    'Ironworks': ['Artillery'], 'Arsenal Town': ['Artillery', 'Grenadiers'], 'Forest March': ['Conscripts'], 'Mountain Pass': ['Conscripts'],
                    'Wild Moor': ['Conscripts'], 'Railway Hub': ['Artillery'], 'Residenz': ['Grenadiers']}
        GOOD_OF_TAG = {'Rural': 'Grain', 'Frontier': 'Grain', 'Industrial': 'Steel', 'Mercantile': 'Cloth'}
        BASE_PRICE = {'Grain': 3, 'Steel': 3, 'Cloth': 3, 'Spice': 6}
        self.price = dict(BASE_PRICE)
        HEADLINES = list(HEADLINES)
        QUEST_KINDS = [k for k in QUEST_KINDS if k != 'loyal']
        AGENDA = [a for a in AGENDA if a != 'Land Reform']
        COMP = {'line': 0.6, 'cav': 0.2, 'art': 0.2, 'skirm': 0.0}
        SIG['Horse Plains'] = ('unit', 'Uhlans'); SIG['Forest March'] = ('unit', 'Conscripts'); SIG['Mountain Pass'] = ('unit', 'Conscripts')
        if self.q['gp_strong']:
            for r in self.R.values():
                if r['kind'] == 'gp':
                    r['level'] = max(r['level'], 2)
            for g in self.world['gps']:
                self.gp_start[g] = sum(1 for r in self.R.values() if r['npc'] == g and r['owner'] is None)

    def umap(self, units):
        if not self.q['v14']:
            return units
        return [{'Jager': 'Uhlans', 'Cuirassiers': 'Uhlans'}.get(u, u) for u in units]

    def ucost14(self, p, u):
        c = UCOST[u]
        if self.q['factions3']:
            if p.civ == 'Ambara' and u == 'Grenadiers': c = 5
            if p.civ == 'Zaporova' and u == 'Uhlans': c = 2
            if p.civ == 'Albis' and u == 'Conscripts': c = self.q.get('alpine_cost', 3.5)
            if p.civ == 'Qolla' and u == 'Conscripts': c = 3
        return c

    def unit_mult(self, owner, u):
        if not self.q['factions3'] or owner is None or owner < 0:
            return 1.0
        civ = self.players[owner].civ
        if civ == 'Kaisen' and u == 'Grenadiers':
            return self.q.get('unique_mult', 1.15)
        if u == 'Landship':
            return self.q.get('landship_mult', 1.0)
        return 1.0

    # ----- faction cards
    def fcard_value(self, p, c, left):
        f = FCARD[c[2:]]; k = f[1]
        if k == 'enc': return self.ecard_value(p, f[0], left)
        if k == 'gold': return f[2]
        if k == 'prest_infl': return 2.5 * f[2] + 2 * f[3]
        if k == 'unit':
            if not self.armies_of(p.pid) or p.manpower < 0.5 * f[3]: return 2.0
            return UCOST[f[2]] * f[3] * (1.4 if self.in_conflict(p) or p.focus == 'war' else 0.8)
        if k == 'unit_gold': return UCOST[f[2]] * f[3] + f[4]
        if k == 'sellgrain': return 2 * self.price['Grain'] + f[2] - (1 if self.q['v20f'] else 0)
        if k == 'draw': return 1.8 * min(f[2], left) if left > 0 else 0.5
        if k == 'voyage': return 5 if self.fleets_of(p.pid) else 1
        if k == 'settle': return 7 if self.settle_target(p) else 1
        if k == 'infl': return 2 * min(f[2], self.q['infl_cap'] - p.infl)
        if k == 'calm_all': return 2.5 + 2 * sum(1 for r in self.owned(p.pid) if r['mood'] <= 1)
        if k in ('ship', 'ship_gold'): return (SHIPS[f[2]]['cost'] * 1.5 + (f[3] if k == 'ship_gold' else 0)) if self.fleets_of(p.pid) else 2
        if k == 'levelup': return 6 if any(r['level'] == 1 for r in self.owned(p.pid)) else (4.5 if any(r['level'] < 3 for r in self.owned(p.pid)) else 1)
        if k == 'contract_gold': return f[2] + (4.5 if len(self.contracts_of(p.pid)) < 6 else 0)
        if k == 'firman': return 2 * f[2] + 4
        return 1

    def do_fcard(self, p, c):
        f = FCARD[c[2:]]; k = f[1]
        if k == 'enc': return self.ecard_play(p, c)
        p.acts.add('use:faction'); self.stats['fcard_uses'] += 1
        if k == 'gold': p.gold = min(self.q['gold_cap'], p.gold + f[2])
        elif k == 'prest_infl': p.prestige += f[2]; p.infl = min(self.q['infl_cap'], p.infl + f[3])
        elif k in ('unit', 'unit_gold'):
            if self.armies_of(p.pid):
                a = min(self.armies_of(p.pid), key=lambda a: len(a['units']))
                for _ in range(f[3]):
                    if len(a['units']) < self.q['army_cap'] and p.manpower >= 0.5:
                        a['units'].append(dict(t=f[2], hp=10.0)); p.manpower -= 0.5; a['fresh'] = False
                p.works_spent['military'] += 3
            if k == 'unit_gold': p.gold = min(self.q['gold_cap'], p.gold + f[4])
        elif k == 'sellgrain':
            gold = 2 * self.price['Grain'] + f[2] - (1 if self.q['v20f'] else 0); p.gold = min(self.q['gold_cap'], p.gold + gold); self.price['Grain'] = max(1, self.price['Grain'] - 2); p.cnt['sells'] += 2
        elif k == 'draw': self.draw(p, f[2])
        elif k == 'voyage':
            if self.fleets_of(p.pid): self.voyage(p)
            p.discovery += f[2]
        elif k == 'settle':
            w = self.settle_target(p)
            if w: self.take(p, w, 'settle'); p.discovery += 1; self.ruins(p, w)
        elif k == 'infl': p.infl = min(self.q['infl_cap'], p.infl + f[2])
        elif k == 'calm_all':
            for r in self.owned(p.pid): r['mood'] = 2
            p.prestige += f[2]
        elif k in ('ship', 'ship_gold'):
            fl = self.fleets_of(p.pid)
            if fl and len(fl[0]['ships']) < self.q['fleet_cap']:
                fl[0]['ships'].append(dict(t=f[2], hp=10.0)); p.cnt['ships'] += 1
            if k == 'ship_gold': p.gold = min(self.q['gold_cap'], p.gold + f[3])
        elif k == 'levelup':
            vill = [r for r in self.owned(p.pid) if r['level'] == 1]
            if vill:
                r = max(vill, key=lambda r: r['name']); r['level'] = 2; p.cnt['levelups'] += 1; self.improvement_pick(p, r)
            else:
                p.lvl_disc = 3
        elif k == 'contract_gold':
            p.gold = min(self.q['gold_cap'], p.gold + f[2]); g0 = p.gold; p.gold += self.q['contract_cost']; self.sign_contracts(p)
            if p.gold > g0: p.gold = g0
        elif k == 'firman':
            p.infl = min(self.q['infl_cap'], p.infl + f[2])
            ks = [kk for kk in self.world['minors'] if self.npc_alive(kk) and self.get_rel(p.pid, kk) < 9]
            if ks:
                kk = max(ks, key=lambda kk: (self.get_rel(p.pid, kk), kk)); self.set_rel(p.pid, kk, min(9, self.get_rel(p.pid, kk) + 1))

    def landmark_income(self, p):
        if not self.q['factions3']:
            return
        if p.civ == 'Qolla': p.gold = min(self.q['gold_cap'], p.gold + 2)
        if p.civ == 'Hanlin': p.discovery += 1
        if p.civ == 'Vellaine' and self.turn % (4 if self.q['v20f'] else 3) == 0 and not any(self.at_war(p.pid, q) for q in range(self.n) if q != p.pid): p.prestige += 1
        if p.civ == 'Morwen': p.gold = min(self.q['gold_cap'], p.gold + sum(1 for f in self.fleets_of(p.pid) for x in f['ships'] if SHIPS[x['t']]['war']))

    def sale_bonus(self, p, g):
        b = 1 if p.civ == 'Zanjar' else 0
        if self.q.get('v21'):
            L = getattr(p, 'laws', [])
            b += ('Free Trade Act' in L) + ('Gold Standard' in L) + ('Ledger of the Grand Exchange' in p.relics)
        if self.q['factions3'] and p.civ in ('Vantaro', 'Pashar', 'Zanjar'): b += 1
        return b

    # ----- public objectives
    def pub_check(self, p, o):
        own = self.owned(p.pid)
        if o == 'Trading Empire': return len({self.R[c]['owner'] if self.R[c]['owner'] is not None else self.R[c]['npc'] for c in self.contracts_of(p.pid)}) >= 3
        if o == 'Merchant Marine': return self.n_ships(p.pid, 'Merchantman') >= 3
        if o == 'Grand Army': return any(len(a['units']) >= 8 for a in self.armies_of(p.pid))
        if o == 'Humble a Great Power': return p.cnt['gp_taken'] >= 1
        if o == 'Patron of Two': return sum(1 for k in self.world['minors'] if self.npc_alive(k) and self.patron(k) == p.pid) >= 2
        if o == 'Industrial Heartland': return sum(1 for r in own if r['level'] >= 3) >= 3
        if o == 'Far Horizons': return sum(1 for r in own if r.get('far')) >= 2
        if o == 'Navigator': return p.discovery >= 12
        if o == 'Topple the Leader': return p.cnt['beat_leader'] >= 1
        if o == 'Market Maker': return p.cnt['sells'] >= 5
        if o == 'Sea Power': return sum(self.fstr(f) for f in self.fleets_of(p.pid)) >= 12
        if o == 'Twelve Provinces': return len(own) >= 12
        return False

    def pub_refresh(self):
        if not self.q['pub_objectives']:
            return
        while len(self.pub) < 3:
            pool = [o for o in PUBLIC_OBJ if o not in self.pub and self.pub_claimed[o] == 0]
            if not pool: break
            self.pub.append(self.rng.choice(pool))

    def pub_claims(self, p):
        if not self.q['pub_objectives']:
            return
        for o in list(self.pub):
            if self.pub_check(p, o):
                p.vp += self.q['pub_vp']; p.vp_src['Public'] += self.q['pub_vp']; self.pub_claimed[o] += 1
                self.pub.remove(o); self.stats['pub_claims'] += 1; p.acts.add('pub')
                self.log(f'P{p.pid} claims public objective {o}')
        self.pub_refresh()

    # ----- strong great powers
    def gp_regions(self, g):
        return [r for r in self.R.values() if r['owner'] is None and r['npc'] == g]

    def gp_state(self, g):
        n = len(self.gp_regions(g)); s0 = max(1, self.gp_start.get(g, n))
        return 'dead' if g in self.gp_dead else ('strong' if n >= self.q.get('gp_decline', 0.5) * s0 else 'decline')

    def gp_turn14(self):
        self._att = -1
        leader = self.vp_leader()
        for g in self.world['gps']:
            if g in self.gp_dead:
                continue
            terr = self.gp_regions(g)
            cap = self.world['gps'][g]
            if not terr or self.R[cap]['npc'] != g or self.R[cap]['owner'] is not None or len(terr) < self.q.get('gp_collapse', 0.35) * self.gp_start.get(g, 1):
                self.gp_collapse(g); continue
            st = self.gp_state(g)
            if self.turn % self.q.get('gp_every14', 2) and not (st == 'strong' and self.turn <= self.q.get('gp_fast_rounds', 0)):
                continue
            if st == 'decline' and self.turn % 4:
                continue
            cands = set()
            for r in terr:
                for nn in r['adj']:
                    rn = self.R[nn]
                    if rn['owner'] is not None and self.get_rel(rn['owner'], g) <= 4:
                        cands.add(nn)
                    elif rn['owner'] is None and rn['npc'] != g and rn['kind'] in ('kingdom', 'militarist', 'wild', 'lordship'):
                        cands.add(nn)
            if not cands:
                continue
            t = min(sorted(cands), key=lambda x: self.def_strength(x) - (6 if leader is not None and self.R[x]['owner'] == leader else 0) + self.rng.random() * 3)
            size = min(self.q.get('gp_army_cap', 12), 3 + len(terr) // self.q.get('gp_army_div', 2)) if st == 'strong' else 4
            base = ['Conscripts', 'Artillery', 'Conscripts', 'Uhlans', 'Grenadiers', 'Conscripts', 'Levy', 'Artillery', 'Conscripts', 'Grenadiers', 'Uhlans', 'Levy']
            army = dict(owner=-1, reg=t, units=[dict(t=u, hp=10.0) for u in base[:size]], morale=7, gen=1)
            res = self.fight(army, t)
            self.stats['gp_attacks'] += 1
            if res in ('Repulse', 'Rout', 'Collapse', 'Walkover'):
                rt = self.R[t]; old = rt['owner']
                if old is not None:
                    q = self.players[old]
                    for pile in self.piles(q):
                        if t in pile: pile.remove(t)
                    self.stats['gp_took_player'] += 1
                    for a in self.armies:
                        if a['reg'] == t and a['owner'] == old:
                            own = [x['name'] for x in self.owned(old) if x['name'] != t]
                            if own: a['reg'] = own[0]
                            else: a['units'] = []
                    self.log(f'{g} takes {t} from P{old}')
                else:
                    self.stats['gp_took_npc'] += 1
                rt['owner'] = None; rt['npc'] = g; rt['kind'] = 'gp'
        self.gp_attackers = collections.defaultdict(set)

    def gp_collapse(self, g):
        self.gp_dead.add(g); self.stats['gp_collapses'] += 1
        for r in self.gp_regions(g):
            r['kind'] = 'lordship'; r['npc'] = f'Free {r["name"]}'
        self.log(f'{g} collapses; its remaining regions break away')

    # ---------- v0.15: costly, decisive war
    def screen(self, rname, owner, own_only=True):
        """A guarding army next to rname defends it (owner's, or a pact partner's)."""
        if not self.q['v15']:
            return None
        if self.q['v16'] and self._att is not None and self._att >= 0:
            k = self.key(self._att, owner) if self._att != owner else None
            if not (k in self.wars and self.wars[k]['kind'] == 'full'):
                return None
        friends = {owner} | {q for pr in self.pacts if owner in pr for q in pr}
        reach = set(self.R[rname]['adj'])
        if self.q['v16'] and self.R[rname]['owner'] == owner:
            reach |= {x for x, d in self.rail_net(owner, rname).items() if 0 < d <= self.q['rail_screen']}
        best = None
        for a in self.armies:
            if a['owner'] in friends and a['units'] and a['reg'] in reach and a.get('attacked') != self.turn:
                if self.R[a['reg']]['owner'] not in friends and own_only:
                    continue
                s = self.army_strength(a)
                if best is None or s > best[0]:
                    best = (s, a)
        if best:
            self.stats['screen_checks'] += 1
        return best[1] if best else None

    def has_pact(self, a, b):
        return frozenset((a, b)) in self.pacts

    def reserve(self, owner, shift, ratio, attacker_side):
        """Spend a saved General Staff token for +1 column when the battle is close."""
        if not (self.q['v15'] and self.q['reserves']) or owner is None or owner < 0:
            return 0
        p = self.players[owner]
        if p.tok['G'] < 1:
            return 0
        col = sum(1 for b in CRT_BANDS if ratio >= b) + shift
        if 1 <= col <= 4:
            p.tok['G'] -= 1; self.stats['reserves_used'] += 1
            return 1 if attacker_side else -1
        return 0

    def win_odds(self, ratio, shift):
        col = max(0, min(6, sum(1 for b in CRT_BANDS if ratio >= b) + shift))
        return sum(1 for row in CRT if row[col] in ('Repulse', 'Rout', 'Collapse')) / 6

    def topple(self, p, q):
        p.vp += self.q['topple_vp']; p.vp_src['Topple'] += self.q['topple_vp']
        self.vassal[q] = p.pid; self.stats['topples'] += 1
        self.log(f'P{p.pid} topples P{q}: P{q} becomes a vassal')

    def offer_pacts(self, p):
        if not self.q['v15'] or sum(1 for pr in self.pacts if p.pid in pr) >= self.q['pact_max']:
            return
        mine = {r['name'] for r in self.owned(p.pid)}
        threat = self.threat(p) > 0 or any(self.at_war(p.pid, q) for q in range(self.n) if q != p.pid)
        for q in range(self.n):
            if q == p.pid or self.has_pact(p.pid, q) or self.at_war(p.pid, q): continue
            if sum(1 for pr in self.pacts if q in pr) >= self.q['pact_max']: continue
            if self.get_rel(p.pid, q) >= 6 and (threat or p.focus in ('build', 'trade')):
                near = any(self.R[n]['owner'] == q for rn in mine for n in self.R[rn]['adj'])
                if near or threat:
                    self.pacts.add(frozenset((p.pid, q))); self.stats['pacts'] += 1; p.acts.add('ch:pact')
                    self.log(f'P{p.pid} and P{q} sign a defensive pact')
                    return True
        return False

    # ---------- v0.16: rail, lanes, skirmishes and casus belli
    def rail_net(self, pid, start):
        """Regions of pid reachable from start by rail, with link distance."""
        dist = {start: 0}; q = collections.deque([start])
        while q:
            x = q.popleft()
            for y in self.R[x]['adj']:
                if y not in dist and self.R[y]['owner'] == pid and frozenset((x, y)) in self.rails[pid]:
                    dist[y] = dist[x] + 1; q.append(y)
        return dist

    def prune_rails(self, pid):
        self.rails[pid] = {l for l in self.rails[pid] if all(self.R[x]['owner'] == pid for x in l)}

    def build_rail(self, p, free=False):
        self.prune_rails(p.pid)
        own = {r['name'] for r in self.owned(p.pid)}
        cap = f'{p.seat} Capital'
        net = self.rail_net(p.pid, cap) if cap in own else {}
        best = None
        for x in sorted(own):
            for y in sorted(self.R[x]['adj']):
                if y in own and frozenset((x, y)) not in self.rails[p.pid]:
                    v = (x in net or y in net) * 2 + (self.R[x]['tag'] == 'Industrial' or self.R[y]['tag'] == 'Industrial') + any(self.R[n]['owner'] not in (p.pid,) for n in self.R[y]['adj'])
                    if best is None or v > best[0]:
                        best = (v, x, y)
        if not best:
            return False
        self.rails[p.pid].add(frozenset((best[1], best[2]))); self.stats['rails'] += 1; p.cnt['rails'] += 1; p.acts.add('spend:rail')
        return True

    def rail_bonus(self, p, rname):
        if not self.q['v16']: return 0
        r = self.R[rname]
        if r['tag'] != 'Industrial': return 0
        cap = f'{p.seat} Capital'
        return 1 if self.R[cap]['owner'] == p.pid and rname in self.rail_net(p.pid, cap) and rname != cap else 0

    def assign_lanes(self, p):
        if not (self.q['v16'] and self.q['fleets']):
            return
        merch = self.n_ships(p.pid, 'Merchantman')
        self.lanes[p.pid] = [l for l in self.lanes[p.pid] if self.lane_ok(p, l)]
        ports = {z for r in self.owned(p.pid) if r['tag'] == 'Maritime' for z in r['seas']}
        if not ports: return
        while len(self.lanes[p.pid]) < merch:
            used = {l['target'] for l in self.lanes[p.pid]}
            best = None
            for rn, r in self.R.items():
                if rn in used or not r['seas'] or r['owner'] == p.pid: continue
                if r['tag'] not in ('Maritime', 'Mercantile') and r['kind'] != 'capital': continue
                o = r['owner']
                if o is not None:
                    if self.at_war(p.pid, o) or self.get_rel(p.pid, o) < 4: continue
                elif not (r['kind'] in ('kingdom', 'militarist') and r['npc'] in self.world['minors'] and self.get_rel(p.pid, r['npc']) >= 5): continue
                path = None
                for z0 in sorted(ports):
                    pth = [z0] + (self.bfs_sea(z0, lambda z: z in r['seas']) or [None])
                    if None in pth or not all(z in p.charted for z in pth): continue
                    if len(pth) <= self.q['lane_len'] and (path is None or len(pth) < len(path)): path = pth
                if path is None: continue
                v = r['level'] * 2 - len(path) + (2 if o is not None else 0)
                if best is None or v > best[0]: best = (v, rn, o, path)
            if not best: break
            self.lanes[p.pid].append(dict(target=best[1], partner=best[2], path=best[3])); self.stats['lanes'] += 1; p.acts.add('lane')

    def lane_ok(self, p, l):
        r = self.R[l['target']]
        if r['owner'] == p.pid: return False
        if r['owner'] is not None and self.at_war(p.pid, r['owner']): return False
        return True

    def lane_cut(self, p, l):
        for z in l['path']:
            for f in self.fleets:
                if f['ships'] and f['zone'] == z and f['owner'] != p.pid and (f['owner'] < 0 or self.at_war(p.pid, f['owner'])) and self.fstr(f) > 0:
                    return True
        return False

    def lane_income(self, p):
        if self.q.get('v22'):
            return self.sea_route_income(p)
        if not (self.q['v16'] and self.q['fleets']):
            return 0
        self.assign_lanes(p)
        n = 0
        for l in self.lanes[p.pid]:
            if self.lane_cut(p, l):
                self.stats['lanes_cut'] += 1; continue
            p.gold = min(self.q['gold_cap'], p.gold + 2 + (1 if self.headline == 'Trade Winds' else 0)); n += 1
            if l['partner'] is not None:
                q = self.players[l['partner']]; q.gold = min(self.q['gold_cap'], q.gold + 1)
            else:
                k = self.R[l['target']]['npc']
                if k and self.turn % 3 == 0: self.set_rel(p.pid, k, min(9, self.get_rel(p.pid, k) + 1))
        self.stats['lane_rounds'] += n
        return n

    def lane_zones(self, pid):
        return {z for l in self.lanes[pid] for z in l['path']}

    def give_cb(self, victim, aggressor, why):
        if not self.q['v16'] or victim is None or aggressor is None or victim < 0 or aggressor < 0 or victim == aggressor:
            return
        self.cb[(victim, aggressor)] += 1; self.stats['cb_' + why] += 1

    # ---------------- command tokens
    def piles(self, p):
        return [p.deck, p.hand, p.discard, p.retained] + [a.setdefault('cards', []) for a in self.armies + self.fleets if a['owner'] == p.pid]

    def card_works(self, p, c):
        if c == 'District': return 1
        if c.startswith('F:'): return 3
        if c in PICKS: return PICKS[c]['w']
        if c.startswith('C:'): return self.contract_works(p, c[2:])
        return self.works(p, c)

    def order_kind(self, c):
        if c == 'Officer': return 'drill'
        if c == 'District' or c in PICKS: return 'rally'
        tag = self.R[c]['tag'] if c in self.R else 'Rural'
        return {'Industrial': 'drill', 'Martial': 'drill', 'Capital': 'drill', 'Frontier': 'counter', 'Academic': 'counter',
                'Rural': 'rally', 'Pious': 'rally', 'Maritime': 'supply', 'Mercantile': 'supply'}.get(tag, 'rally')

    def use_order(self, a, attacking):
        o = dict(morale=0, gen=0, counter=False, entrench=False)
        if not self.q['tokens'] or not a.get('cards') or a['owner'] < 0:
            return o
        c = a['cards'].pop(0)
        p = self.players[a['owner']]
        p.discard.append(c)
        k = self.order_kind(c)
        if not attacking and k in ('drill', 'counter'):
            o['entrench'] = True
        elif k == 'drill':
            o['gen'] = 2
        elif k == 'counter':
            o['counter'] = True
        elif k == 'rally':
            o['morale'] = 2
        else:
            o['morale'] = 1
            if self.q['rules']:
                self.heal(a['units'], 2)
            else:
                for u in a['units']:
                    u['hp'] = min(10.0, u['hp'] + 3)
        self.stats['orders'] += 1; self.stats['order_' + k] += 1
        return o

    def in_conflict(self, p):
        return any(self.at_war(p.pid, q) for q in range(self.n) if q != p.pid) or self.threat(p) > 0

    def gs_need(self, p):
        """What a General Staff token would do now: ('general', cost) / ('commit', army) / None."""
        armies = self.armies_of(p.pid)
        conflict = self.in_conflict(p)
        full = all(len(a['units']) >= self.q['army_cap'] - 1 for a in armies)
        done = sum(p.works_spent.values()); cur = p.works_spent['military'] / done if done else 0
        want_mil = conflict or p.focus == 'war' or cur < self.q['mil_share'][p.focus]
        if (not armies or full) and want_mil:
            n = len(armies)
            gt = self.q['gen_tok']
            c = gt[min(n, len(gt) - 1)] + max(0, n - len(gt) + 1)
            if p.civ == 'Kaisen' and self.q.get('vorland_gen') and not getattr(p, 'free_gen_used', False):
                c = 0
            return ('general', c)
        if self.q['fleets'] and not self.fleets_of(p.pid) and self.has_port(p) and (conflict or p.focus in ('explore', 'trade') or p.civ in ('Morwen', 'Tavaru', 'Zanjar')):
            return ('admiral', 1)
        cand = [a for a in armies if len(a.get('cards', [])) < self.q['army_cards']]
        cand = [a for a in cand if a['units'] and (self.threat(p) > 0 or self.has_target(p, a))]
        if self.q['rules'] and self.q['fleets'] and not cand:
            fl = [f for f in self.fleets_of(p.pid) if len(f.get('cards', [])) < 1 and self.fstr(f) > 0 and any(self.at_war(p.pid, q) and self.fleets_of(q) for q in range(self.n) if q != p.pid)]
            if fl:
                return ('commit', fl[0])
        if cand:
            return ('commit', max(cand, key=lambda a: len(a['units']) - 3 * len(a['cards'])))
        return None

    def has_target(self, p, a):
        s = self.army_strength(a) * 1.15
        for n in self.R[a['reg']]['adj']:
            ratio = s / max(0.5, self.def_strength(n))
            if ratio >= 1.1 and self.can_attack(p, n, ratio):
                return True
        return False

    def ch_targets(self, p):
        mine = {r['name'] for r in self.owned(p.pid)}
        acts = []
        for rn, r in sorted(self.R.items()):
            v3c = self.q.get('v3c')
            if r['owner'] is None and r['kind'] == 'kingdom' and r['adj'] & mine and self.get_rel(p.pid, r['npc']) >= 8 and ((p.gold >= self.q['minor_annex_gold'] + 2) if v3c else p.infl >= self.q['minor_annex_infl']):
                acts.append((5, 'annex_minor', rn))
            if r['owner'] is None and r['kind'] == 'lordship' and r['adj'] & mine and ((p.gold >= self.q['annex_gold'] + 2) if v3c else p.infl >= self.q['annex_infl']):
                acts.append((4, 'annex', rn))
        for k in self.kingdoms():
            if not self.npc_alive(k):
                continue
            near = any(self.R[n]['npc'] == k for rn in mine for n in self.R[rn]['adj'])
            if not near and self.q['rules'] and self.q['fleets'] and self.world['minors'].get(k, {}).get('far'):
                fz = self.fleet_zones(p.pid)
                near = any(r['npc'] == k and r['seas'] & fz for r in self.R.values())
            if not near and k not in self.world['gps']:
                continue
            cur = self.get_rel(p.pid, k)
            if cur >= 9:
                continue
            others = max(self.get_rel(q, k) for q in range(self.n) if q != p.pid)
            v = (3 if cur + 1 >= 7 and cur + 1 > others else 1) + self.rng.random()
            if k in self.world['gps'] and cur <= 4:
                v += 2
            want = 2 if p.focus in ('trade', 'build') else 3
            if p.infl < self.mission_infl(p) or self.q.get('v3b'):
                continue
            if v >= want - 0.5:
                acts.append((v, 'mission', k))
        if self.q['v15']:
            for a in self.armies_of(p.pid):
                s = self.army_strength(a)
                for n in sorted(self.R[a['reg']]['adj']):
                    q = self.R[n]['owner']
                    if q is None or q == p.pid or self.at_war(p.pid, q) or self.has_pact(p.pid, q) or self.vassal.get(p.pid) == q: continue
                    if self.R[n]['kind'] == 'capital': continue
                    ratio = s / max(0.5, self.def_strength(n))
                    if ratio >= self.q['ultimatum_ratio'] and (p.focus == 'war' or 'conquer' in p.qflags or ratio >= 3) and not self.q.get('v3m'):
                        acts.append((5.5, 'ultimatum', (n, round(ratio, 2))))
            if sum(1 for pr in self.pacts if p.pid in pr) < self.q['pact_max'] and (self.threat(p) > 0 or p.focus in ('build', 'trade')):
                if any(q != p.pid and self.get_rel(p.pid, q) >= 6 and not self.has_pact(p.pid, q) and not self.at_war(p.pid, q) for q in range(self.n)):
                    acts.append((4.2, 'pact', None))
        if self.q.get('v21') and self.q['laws'] and not self.q.get('v3') and p.infl >= self.q['cabinet_cost'] and self.turn - getattr(p, 'last_cabinet', -9) >= 3:
            war = any(self.at_war(p.pid, q) for q in range(self.n) if q != p.pid)
            tense = war or any(self.get_rel(p.pid, q) <= 3 for q in range(self.n) if q != p.pid)
            hf_have = any(x in HOMEFRONT for x in getattr(p, 'laws', [])) or any(c[2:] in HOMEFRONT for c in self.all_cards(p) if c.startswith('F:'))
            pr = 4.0 if (tense and not hf_have) else (2.0 if len(getattr(p, 'laws', [])) < 2 else 0.8)
            acts.append((pr + self.rng.random(), 'cabinet', None))
        if self.q['enc'] and p.gold >= self.q['visit_cost'] + 2 and len(p.ret) < self.q['retinue_max'] and self.turn >= 2 and self.turn - getattr(p, 'last_visit', -9) >= 3:
            cs = [k for k in self.world['minors'] if self.npc_alive(k) and self.get_rel(p.pid, k) >= 5 and k in self.near_cs(p)]
            if cs:
                acts.append((3.2 + self.rng.random(), 'visit', self.rng.choice(sorted(cs))))
        if self.q['rules']:
            for q in range(self.n):
                k = self.key(p.pid, q) if q != p.pid else None
                if k in self.wars and self.wars[k]['kind'] == 'full' and self.turn - self.wars[k]['last'] >= 2 and not self.q.get('terms'):
                    mine_n, theirs = len(self.owned(p.pid)), len(self.owned(q))
                    if p.focus != 'war' or mine_n <= theirs:
                        acts.append((6, 'peace', q))
        acts.sort(key=lambda x: -x[0])
        return acts

    def mission_infl(self, p):
        return self.q.get('tok_mission_infl', 0)

    def fit(self, p, c, k):
        if c == 'District' or c in PICKS or c.startswith('F:'):
            return 0
        if p.civ == 'Pashar' and self.q.get('pashar_fit') and not c.startswith('C:'):
            return 1
        if c.startswith('C:'):
            return self.q.get('contract_fit', 2) if self.R[c[2:]]['npc'] == k else 0
        r = self.R[c]
        if k in self.world['gps']:
            return 1 if r['level'] >= 3 or r['tag'] == 'Capital' else 0
        pers = self.world['minors'].get(k, {}).get('pers')
        want = {'pious': ('Pious',), 'mercantile': ('Mercantile', 'Maritime'), 'industrial': ('Industrial',), 'militarist': ('Martial',)}.get(pers, ())
        return (1 + (1 if r['level'] >= 3 else 0)) if r['tag'] in want else 0

    def token_phase(self, p):
        inc = self.q['tok_income'] + (1 if self.emperor == p.pid else 0) + (1 if p.civ == 'Pashar' and self.turn % self.q.get('hohen_every', 2) == 1 else 0) + (1 if p.civ == 'Novgara' and self.turn % 3 == 0 and self.q.get('altstadt_tok') else 0)
        base = self.q['tok_alloc'][p.focus]
        conflict = self.in_conflict(p)
        frac = dict(C=base[0] - (self.q['tok_war_shift'] if conflict else 0), G=base[1] + (self.q['tok_war_shift'] if conflict else 0), D=base[2] + (0.15 if 'mission' in p.qflags else 0))
        ch = self.ch_targets(p)
        if self.q['v15'] and any(self.at_war(p.pid, q) and self.wars[self.key(p.pid, q)]['kind'] == 'full' for q in range(self.n) if q != p.pid):
            inc -= 1; p.tok['G'] += 1; p.tok_given['G'] += 1; self.stats['war_footing'] += 1
        for _ in range(inc):
            need_g = self.gs_need(p)
            tot = sum(p.tok_given.values()) + 1
            order = sorted('CGD', key=lambda k: -(frac[k] * tot - p.tok_given[k]))
            for k in order:
                if k == 'G' and not need_g: continue
                if k == 'D' and not ch: continue
                p.tok[k] += 1; p.tok_given[k] += 1; break
        # ---- General Staff actions
        while p.tok['G'] > 0 or (p.civ == 'Kaisen' and self.q.get('vorland_gen') and not getattr(p, 'free_gen_used', False)):
            need = self.gs_need(p)
            if need and need[0] == 'commit' and p.tok['G'] <= 0: break
            if not need: break
            commitable = [c for c in p.hand if not c.startswith(('C:', 'F:')) and c not in ('Minister', 'Engineer', 'Merchant', 'Scholar', 'Edict')]
            if not commitable: break
            card = min(commitable, key=lambda c: (self.card_works(p, c) - (2 if c == 'Officer' else 0), c))
            if need[0] == 'admiral':
                p.tok['G'] -= 1; self.stats['gs_used'] += 1
                ports = [r for r in self.owned(p.pid) if r['tag'] == 'Maritime' and r['seas']]
                self.fleets.append(dict(owner=p.pid, zone=sorted(ports[0]['seas'])[0], ships=[dict(t='Frigate', hp=10.0)], cards=[card]))
                p.hand.remove(card); self.stats['admirals'] += 1; self.stats['commits'] += 1
                continue
            if need[0] == 'general':
                if p.tok['G'] < need[1] or not self.owned(p.pid): break
                p.tok['G'] -= need[1]; self.stats['gs_used'] += need[1]
                if need[1] == 0: p.free_gen_used = True
                home = card if card in self.R else f'{p.seat} Capital'
                reg = home if self.R.get(home, {}).get('owner') == p.pid else (f'{p.seat} Capital' if self.R[f'{p.seat} Capital']['owner'] == p.pid else self.owned(p.pid)[0]['name'])
                gen = 1 if card == 'Officer' or (card in self.R and self.R[card]['tag'] in ('Martial', 'Academic', 'Capital')) else 0
                a = dict(owner=p.pid, reg=reg, units=[], morale=7, gen=gen, cards=[card], fresh=True)
                self.armies.append(a); self.stats['generals'] += 1
            else:
                p.tok['G'] -= 1; self.stats['gs_used'] += 1
                need[1]['cards'].append(card)
            p.hand.remove(card); self.stats['commits'] += 1
            p.works_spent['military'] += self.card_works(p, card) if card != 'Officer' else 1
        # ---- Chancellery actions
        for v, act, tgt in ch:
            if p.tok['D'] <= 0: break
            if act == 'annex_minor':
                if self.R[tgt]['owner'] is not None: continue
                if self.q.get('v3c'):
                    if p.gold < self.q['minor_annex_gold']: continue
                    p.gold -= self.q['minor_annex_gold']
                else:
                    if p.infl < self.q['minor_annex_infl']: continue
                    p.infl -= self.q['minor_annex_infl']
                self.take(p, tgt, 'annex'); self.stats['annex_tok'] += 1
            elif act == 'pact':
                if not self.offer_pacts(p): continue
            elif act == 'cabinet':
                if p.infl < self.q['cabinet_cost'] or not self.cabinet(p): continue
                p.infl -= self.q['cabinet_cost']
            elif act == 'visit':
                if p.gold < self.q['visit_cost']: continue
                p.gold -= self.q['visit_cost']; self.stats['enc_visits'] += 1; p.last_visit = self.turn
                self.encounter(p, 'visit', tgt)
            elif act == 'ultimatum':
                n, ratio = tgt
                q = self.R[n]['owner']
                if q is None or q == p.pid or self.at_war(p.pid, q): continue
                self.stats['ultimatums'] += 1; p.acts.add('ch:ultimatum')
                qp = self.players[q]
                accept = ratio >= self.q['ultimatum_ratio'] + (0.6 if qp.focus == 'war' else 0) and not any(q in pr for pr in self.pacts)
                if self.q.get('v3l'):
                    accept = self.concedes(p, qp, ratio)
                    if accept:
                        p.infamy = getattr(p, 'infamy', 0.0) + 1.0; self.set_truce(self.key(p.pid, q), 3)
                        if not hasattr(qp, 'claims'): qp.claims = {}
                        qp.claims[n] = (p.pid, self.turn + 12)
                        if 'Crown' in self.est_set(qp): self.est_add(qp, 'Crown', -1)
                    else:
                        p.prestige = max(0, p.prestige - 1); self.stats['ultimatum_backdown'] += 1
                if accept:
                    self.take(p, n, 'conquest'); self.set_rel(p.pid, q, self.get_rel(p.pid, q) - 2); self.stats['ultimatums_accepted'] += 1
                    self.log(f'P{q} cedes {n} to P{p.pid} under ultimatum')
                elif self.q['organic']:
                    self.set_rel(p.pid, q, self.get_rel(p.pid, q) - 2); self.stats['ultimatums_refused'] += 1
                    self.log(f'P{q} refuses P{p.pid}\'s ultimatum')
                elif self.q['v16']:
                    self.give_cb(p.pid, q, 'refused'); self.set_rel(p.pid, q, self.get_rel(p.pid, q) - 1); self.stats['ultimatums_refused'] += 1
                    self.log(f'P{q} refuses P{p.pid}\'s ultimatum: a casus belli')
                else:
                    self.wars[self.key(p.pid, q)] = dict(kind='full', target=n, start=self.turn, last=self.turn)
                    self.set_rel(p.pid, q, self.get_rel(p.pid, q) - 3); self.stats['full_wars'] += 1; self.stats['ultimatums_refused'] += 1
                    if self.q['contracts']: self.break_contracts(p.pid, q)
                    self.log(f'P{q} refuses P{p.pid}\'s ultimatum: full war')
            elif act == 'peace':
                k = self.key(p.pid, tgt)
                if k not in self.wars: continue
                del self.wars[k]; self.set_rel(p.pid, tgt, 3); self.stats['full_peace'] += 1; self.set_truce(k, self.q['truce_full'])
                self.log(f'P{p.pid} sues P{tgt} for peace')
            elif act == 'annex':
                if self.R[tgt]['owner'] is not None: continue
                if self.q.get('v3c'):
                    if p.gold < self.q['annex_gold']: continue
                    p.gold -= self.q['annex_gold']
                else:
                    if p.infl < self.q['annex_infl']: continue
                    p.infl -= self.q['annex_infl']
                self.take(p, tgt, 'annex'); self.stats['annex_tok'] += 1
            else:
                best = max(p.hand, key=lambda c: (self.fit(p, c, tgt), -self.card_works(p, c)), default=None)
                f = self.fit(p, best, tgt) if best else 0
                gain = 1 + min(f, self.q.get('fit_cap', 2))
                if f > 0:
                    p.hand.remove(best); p.retained.append(best); self.stats['shows'] += 1; self.stats['show_fit'] += f
                if p.infl < self.mission_infl(p): continue
                p.infl -= self.mission_infl(p)
                gain += 1 if self.headline == 'Peace Conference' else 0
                gain += 1 if (self.q['factions3'] and p.civ == 'Pashar') else 0
                self.set_rel(p.pid, tgt, min(9, self.get_rel(p.pid, tgt) + gain)); self.stats['missions'] += 1; p.acts.add('ch:mission'); p.cnt['missions'] += 1
            p.tok['D'] -= 1; self.stats['ch_used'] += 1

    def stand_down(self, p):
        if self.in_conflict(p):
            return
        for a in self.armies:
            if a['owner'] == p.pid and a.get('cards') and (self.R[a['reg']]['owner'] == p.pid or not a['units']):
                p.discard.extend(a['cards']); self.stats['recalls'] += len(a['cards']); a['cards'] = []
        for a in self.armies:
            if a['owner'] == p.pid and not a['units'] and a.get('cards'):
                p.discard.extend(a['cards']); a['cards'] = []

    # ---------------- turn
    def play_turn(self):
        self.turn += 1
        if self.turn == 1:
            self.pub_refresh()
            self.new_agenda()
            for p in self.players:
                self.check_quests(p)
        self.new_round_headline()
        for p in self.players:
            p.acts = set()
        order = list(range(self.n)); self.rng.shuffle(order)
        for i in order:
            p = self.players[i]
            self.draw(p, self.q['hand'] + (1 if 'Arithmagician' in p.ret else 0))
            if self.q['tokens']:
                p.hand += p.retained; p.retained = []
                self.token_phase(p)
            self.play_cards(p)
            self.diplomacy(p)
            if self.turn % 3 == 0:
                self.affairs(p)
            self.declare_ambition(p)
            if self.q['quests']:
                self.check_quests(p)
            self.pub_claims(p)
            p.acts.add('tok:' + ''.join(f'{k}{p.tok_given[k] - getattr(p, "_tg", collections.Counter())[k]}' for k in 'CGD'))
            p._tg = collections.Counter(p.tok_given)
        if self.q['fleets']:
            for i in order:
                self.naval(self.players[i])
        for i in order:
            self.campaign(self.players[i])
        self._att = None
        if self.q.get('terms'):
            self.peace_round()
        if self.q['gp_strong'] or self.turn % self.q['gp_every'] == 0:
            self.gp_turn()
        for p in self.players:
            self.upkeep(p)
            p.discard.extend(p.hand); p.hand = []
            if self.q['tokens']:
                self.stand_down(p)
                carry = self.q['tok_carry']
                for k in ('C', 'G', 'D'):
                    keep = min(p.tok[k], carry); carry -= keep; p.tok[k] = keep
            if any(self.at_war(p.pid, q) for q in range(self.n) if q != p.pid):
                p.at_war_turns += 1
                p.war_streak = getattr(p, 'war_streak', 0) + 1
                if self.q['v20'] and not self.q['v21'] and p.war_streak > self.q['weary_after']:
                    ok = [r for r in self.owned(p.pid) if r['mood'] > 0 and r['kind'] != 'capital']
                    if ok: self.rng.choice(ok)['mood'] = 0; self.stats['weariness'] += 1
            else:
                p.war_streak = 0; p.ws = 0
        # war endings
        for k, w in list(self.wars.items()):
            if w['kind'] == 'dispute' and self.turn - w['start'] >= self.q['dispute_turns']:
                del self.wars[k]; self.stats['disputes_expired'] += 1; self.set_truce(k, self.q['truce_dispute'])
            elif w['kind'] == 'full' and self.q.get('war_max') and self.turn - w['start'] >= self.q['war_max']:
                del self.wars[k]; self.set_rel(k[0], k[1], 3); self.stats['exhaustion_peace'] += 1; self.set_truce(k, self.q['truce_full'])
            elif w['kind'] == 'full' and not self.q['rules'] and self.turn - w['last'] >= 2 and self.rng.random() < self.q['peace_chance'] * 2:
                del self.wars[k]; self.set_rel(k[0], k[1], 3); self.stats['full_peace'] += 1; self.set_truce(k, self.q['truce_full'])
        if self.turn % 3 == 0:
            for a in range(self.n):
                for b in range(a + 1, 4):
                    if self.get_rel(a, b) > 3 and not self.at_war(a, b):
                        mine = {r['name'] for r in self.owned(a)}
                        if any(self.R[n]['owner'] == b for rn in mine for n in self.R[rn]['adj']):
                            self.set_rel(a, b, self.get_rel(a, b) - 1)
            for (q, k), v in list(self.rel.items()):
                if isinstance(k, str) and k in self.world['minors'] and v > 6:
                    self.rel[(q, k)] = v - 1
        if self.q['market']:
            self.market_tick()
        if self.turn % self.q['diet_every'] == 0:
            for p in self.players:
                if p.civ == 'Vellaine':
                    p.prestige += 1
        if self.turn % self.q['diet_every'] == 0:
            for p in self.players:
                self.do_reform(p)
        for p in self.players:
            self.landmark_income(p)
            self.pub_claims(p)
            if self.q['quests']:
                self.check_quests(p, end_of_round=True)
            p.acts_hist.append(frozenset(a for a in p.acts if not a.startswith('quest:')))
            coarse = frozenset(('use:works' if a.startswith('use:works') else ('use:pick' if a.startswith('use:pick') else a)) for a in p.acts
                               if a.startswith(('tok:', 'use:', 'sig:', 'spend:', 'gold:')))
            p.coarse_hist = getattr(p, 'coarse_hist', []) + [coarse]
            p.plays = getattr(p, 'plays', collections.Counter())
            for a in p.acts:
                if a.startswith(('use:', 'sig:')): p.plays['plain' if a.startswith(('use:works', 'use:district', 'use:contract')) else 'varied'] += 1
        if self.turn % self.q['diet_every'] == 0 and self.q['agenda']:
            self.score_agenda(); self.new_agenda()
        if self.turn % self.q['diet_every'] == 0 and self.ambitions:
            tr = sorted(set(t for _, t in self.ambitions))
            self.score(tr)
            self.log(f"DIET scores {', '.join(tr)}; Emperor P{self.emperor}; VP " + ' '.join(f'P{p.pid}:{p.vp}' for p in self.players))
            self.ambitions = []
            self.stats['diets'] += 1
        self.lead_history.append([p.vp for p in self.players])

    def affairs(self, p):
        if self.q['pick_cards'] and self.rng.random() < 0.6:
            self.card_pick(p); return
        opts = [('gold', 3), ('prestige', 2), ('mood', 1), ('infl', 2), ('unit', 1)]
        picks = self.rng.sample(opts, 3)
        kind, x = max(picks, key=lambda o: {'gold': 1.0, 'prestige': 1.5, 'mood': 1.2, 'infl': 1.1, 'unit': 1.3 if p.focus == 'war' else 0.8}[o[0]] * self.rng.uniform(0.8, 1.2))
        if kind == 'gold': p.gold = min(self.q['gold_cap'], p.gold + x)
        elif kind == 'prestige': p.prestige += x
        elif kind == 'mood':
            for r in self.owned(p.pid): r['mood'] = min(2 if self.q['v14'] else 3, r['mood'] + 1)
        elif kind == 'infl': p.infl = min(self.q['infl_cap'], p.infl + x)
        elif kind == 'unit' and self.armies_of(p.pid):
            self.armies_of(p.pid)[0]['units'].append(dict(t='Conscripts', hp=10.0))

    def declare_ambition(self, p):
        if any(q == p.pid for q, _ in self.ambitions):
            return
        best = None
        for t in TRACKS:
            if self.track(p.pid, t) <= 0:
                continue
            rk, gap = self.rank(p.pid, t)
            v = {1: 3, 2: 2, 3: 1}.get(rk, 0) + (0.5 if gap >= 1 else 0)
            if best is None or v > best[0]:
                best = (v, t)
        if best and best[0] >= 1:
            self.ambitions.append((p.pid, best[1]))

    def run(self):
        trig = None
        while self.turn < self.q['max_turns']:
            self.play_turn()
            if trig is None and max(p.vp for p in self.players) >= self.q['vp_target']:
                trig = self.turn
            elif trig is not None and self.turn >= trig + 1:
                break
        pre = max(self.players, key=lambda p: (p.vp, len(self.owned(p.pid))))
        self.score(TRACKS, final=True)
        rank = sorted(self.players, key=lambda p: (p.vp, len(self.owned(p.pid))), reverse=True)
        self.stats['final_flip'] = int(rank[0] is not pre)
        if trig is None:
            self.stats['timeout'] += 1
        return rank


def summarize(n, params=None, seed0=0):
    res = collections.defaultdict(list)
    wins = collections.defaultdict(collections.Counter)
    src = collections.Counter(); spent = collections.Counter(); spent_focus = collections.defaultdict(collections.Counter)
    outcomes = collections.Counter(); units = collections.Counter()
    lead_n = lead_w = 0
    appear = collections.Counter(); fappear = collections.Counter(); prices = collections.Counter()
    for i in range(n):
        g = Game8(seed0 + i, params)
        for pl in g.players: appear[pl.civ] += 1; fappear[pl.focus] += 1
        rank = g.run()
        w = rank[0]
        wins['focus'][w.focus] += 1; wins['civ'][w.civ] += 1; wins['seat'][w.seat] += 1
        res['turns'].append(g.turn)
        res['margin'].append(rank[0].vp - rank[1].vp)
        res['final_flip'].append(g.stats['final_flip'])
        res['timeout'].append(g.stats['timeout'])
        for k in ('contracts', 'contract_plays', 'export_gold', 'contracts_broken', 'agreements', 'agreements_broken', 'purchases', 'mercenaries', 'pick_cards', 'battles', 'pvp_battles', 'pvp_captures', 'disputes', 'full_wars', 'disputes_settled', 'disputes_expired', 'full_peace',
                  'gp_attacks', 'gp_took_player', 'take_conquest', 'take_annex', 'take_settle', 'levelups', 'missions', 'generals',
                  'desertions', 'revolts', 'expeditions', 'imp_Rare', 'council_used', 'gs_used', 'ch_used', 'tok_banked', 'commits', 'orders', 'shows', 'show_fit', 'recalls', 'annex_tok', 'sales', 'sale_gold', 'ships_Merchantman', 'ships_Frigate', 'ships_Ironclad', 'sea_battles', 'blockade_turns', 'first_charts', 'admirals', 'units_Landship', 'ruins', 'reforms', 'sea_orders', 'sig_uses', 'quests_issued', 'quests_done_easy', 'quests_done_medium', 'quests_done_hard', 'quests_failed_easy', 'quests_failed_medium', 'quests_failed_hard', 'agenda_scored', 'fcard_uses', 'pub_claims', 'player_took_gp', 'gp_took_npc', 'gp_collapses', 'coalition_battles', 'pursuits', 'unrest_from_overwork', 'screen_checks', 'reserves_used', 'topples', 'tribute_gold', 'spoils_gold', 'vassal_freed', 'pacts', 'pact_joins', 'pacts_broken', 'protectorate_wars', 'ultimatums', 'ultimatums_accepted', 'ultimatums_refused', 'war_footing', 'rails', 'lanes', 'lanes_cut', 'lane_rounds', 'cb_attacked', 'cb_citystate', 'cb_refused', 'cb_used', 'cs_conquests', 'sour_citystate', 'sour_taken', 'sour_sympathy', 'enc_total', 'enc_taken', 'enc_passed', 'enc_visits', 'enc_hired', 'enc_relics', 'enc_events', 'beasts_hunted', 'beasts_won', 'beasts_tamed', 'ret_dismissed', 'ret_unpaid', 'fey_debt_vp', 'enc_rel_loss', 'enc_rel_gain'):
            res[k].append(g.stats[k])
        outcomes.update(g.battle_results)
        for k, v in g.stats.items():
            if k.startswith('price_'): prices[k[6:]] += v / g.turn
        units.update({k[6:]: v for k, v in g.stats.items() if k.startswith('units_')})
        for p in g.players:
            for k, v in p.vp_src.items(): src[k] += v
            for k, v in p.works_spent.items():
                spent[k] += v; spent_focus[p.focus][k] += v
            res['at_war_frac'].append(p.at_war_turns / g.turn)
            res['regions_end'].append(len(g.owned(p.pid)))
            res['deck'].append(sum(len(x) for x in g.piles(p)))
            res['army_units'].append(sum(len(a['units']) for a in g.armies_of(p.pid)))
            res['armies'].append(len(g.armies_of(p.pid)))
        for p in g.players:
            h = getattr(p, 'coarse_hist', [])
            if len(h) > 1:
                res['coarse_repeat'].append(sum(1 for a, b in zip(h, h[1:]) if a == b) / (len(h) - 1))
                res['round_similarity'].append(statistics.mean(len(a & b) / max(1, len(a | b)) for a, b in zip(h, h[1:])))
                res['new_actions'].append(statistics.mean(len(b - a) for a, b in zip(h, h[1:])))
                mh2 = h[9:15]
                if len(mh2) > 1: res['similarity_mid'].append(statistics.mean(len(a & b) / max(1, len(a | b)) for a, b in zip(mh2, mh2[1:])))
                mh = h[9:15]
                if len(mh) > 1: res['coarse_repeat_mid'].append(sum(1 for a, b in zip(mh, mh[1:]) if a == b) / (len(mh) - 1))
                cm = [v for v in getattr(p, 'cmodes', {}).values() if sum(v.values()) >= 2]
                if cm: res['multi_mode_cards'].append(sum(1 for v in cm if len(v) > 1) / len(cm))
                pl = getattr(p, 'plays', collections.Counter())
                if sum(pl.values()): res['varied_play_share'].append(pl['varied'] / sum(pl.values()))
            h = p.acts_hist
            if len(h) > 1:
                res['repeat_rate'].append(sum(1 for a, b in zip(h, h[1:]) if a == b) / (len(h) - 1))
                res['distinct_profiles'].append(len(set(h)) / len(h))
                kinds = set().union(*h)
                res['action_kinds'].append(len(kinds))
                res['use_kinds_per_round'].append(statistics.mean(len([a for a in x if a.startswith(('use:', 'sig:'))]) for x in h))
                mid10 = h[9:15]
                if len(mid10) > 1:
                    res['repeat_mid'].append(sum(1 for a, b in zip(mid10, mid10[1:]) if a == b) / (len(mid10) - 1))
        mid = g.lead_history[len(g.lead_history) // 2]
        if max(mid) > 0:
            ls = [j for j, v in enumerate(mid) if v == max(mid)]
            if len(ls) == 1:
                lead_n += 1; lead_w += int(g.players[ls[0]] is w)
    m = lambda x: round(statistics.mean(x), 2)
    tot = sum(src.values()); ts = sum(spent.values()); to = sum(outcomes.values())
    out = dict(games=n, turns_mean=m(res['turns']), turns_p10=sorted(res['turns'])[n // 10], turns_p90=sorted(res['turns'])[9 * n // 10],
               timeout=m(res['timeout']), margin=m(res['margin']), close_games=round(sum(1 for x in res['margin'] if x <= 3) / n, 2),
               final_flip=m(res['final_flip']), midgame_leader_wins=round(lead_w / max(1, lead_n), 2),
               win_by_focus={k: round(wins['focus'][k] / fappear[k] * g.n / 4, 2) for k in sorted(fappear)},
               win_by_civ={k: round(wins['civ'][k] / appear[k] * g.n / 4, 2) for k in sorted(appear)},
               civ_games={k: appear[k] for k in sorted(appear)},
               win_by_seat={k: round(v / n, 2) for k, v in sorted(wins['seat'].items())},
               vp_sources={k: round(v / tot, 2) for k, v in src.most_common()},
               works_share={k: round(v / ts, 2) for k, v in spent.most_common()},
               military_share_by_focus={f: round(c['military'] / max(1, sum(c.values())), 2) for f, c in spent_focus.items()},
               at_war_frac=m(res['at_war_frac']), battle_outcomes={k: round(v / to, 2) for k, v in outcomes.most_common()},
               units_raised={k: round(v / n, 1) for k, v in units.most_common()},
               regions_end=m(res['regions_end']), deck=m(res['deck']), army_units=m(res['army_units']), armies=m(res['armies']))
    for k in ('contracts', 'contract_plays', 'export_gold', 'contracts_broken', 'agreements', 'agreements_broken', 'purchases', 'mercenaries', 'pick_cards', 'battles', 'pvp_battles', 'pvp_captures', 'disputes', 'full_wars', 'disputes_settled', 'disputes_expired', 'full_peace',
              'gp_attacks', 'gp_took_player', 'take_conquest', 'take_annex', 'take_settle', 'levelups', 'missions', 'generals',
              'desertions', 'revolts', 'expeditions', 'imp_Rare', 'council_used', 'gs_used', 'ch_used', 'tok_banked', 'commits', 'orders', 'shows', 'show_fit', 'recalls', 'annex_tok', 'sales', 'sale_gold', 'ships_Merchantman', 'ships_Frigate', 'ships_Ironclad', 'sea_battles', 'blockade_turns', 'first_charts', 'admirals', 'units_Landship', 'ruins', 'reforms', 'sea_orders', 'sig_uses', 'quests_issued', 'quests_done_easy', 'quests_done_medium', 'quests_done_hard', 'quests_failed_easy', 'quests_failed_medium', 'quests_failed_hard', 'agenda_scored', 'fcard_uses', 'pub_claims', 'player_took_gp', 'gp_took_npc', 'gp_collapses', 'coalition_battles', 'pursuits', 'unrest_from_overwork', 'screen_checks', 'reserves_used', 'topples', 'tribute_gold', 'spoils_gold', 'vassal_freed', 'pacts', 'pact_joins', 'pacts_broken', 'protectorate_wars', 'ultimatums', 'ultimatums_accepted', 'ultimatums_refused', 'war_footing', 'rails', 'lanes', 'lanes_cut', 'lane_rounds', 'cb_attacked', 'cb_citystate', 'cb_refused', 'cb_used', 'cs_conquests', 'sour_citystate', 'sour_taken', 'sour_sympathy', 'enc_total', 'enc_taken', 'enc_passed', 'enc_visits', 'enc_hired', 'enc_relics', 'enc_events', 'beasts_hunted', 'beasts_won', 'beasts_tamed', 'ret_dismissed', 'ret_unpaid', 'fey_debt_vp', 'enc_rel_loss', 'enc_rel_gain'):
        out[k] = m(res[k])
    out['prices'] = {k: round(v / n, 2) for k, v in prices.items()}
    for k in ('repeat_rate', 'distinct_profiles', 'action_kinds', 'use_kinds_per_round', 'repeat_mid', 'coarse_repeat', 'coarse_repeat_mid', 'varied_play_share', 'round_similarity', 'new_actions', 'similarity_mid', 'multi_mode_cards'):
        if res[k]: out[k] = m(res[k])
    out['n_seats'] = g.n
    return out


if __name__ == '__main__':
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 50
    params = json.loads(sys.argv[2]) if len(sys.argv) > 2 else {}
    print(json.dumps(summarize(n, params, seed0=int(params.pop('seed0', 1000)) if 'seed0' in params else 1000), indent=1))


# ============ v0.18 encounters, retinue and relics
CREEDS = ('mercantile', 'pious', 'industrial', 'militarist')
RETAINERS = {
    # name: upkeep, creed effects on hire, conflicts, quarter (which city-states offer it)
    'Battle Wizard':     dict(up=1, rel={'pious': -2}, quarter=('industrial', 'militarist')),
    'Arithmagician':     dict(up=1, rel={'pious': -1}, quarter=('industrial', 'mercantile')),
    'Freelance Witch':   dict(up=1, rel={'industrial': -2}, quarter=('wild', 'mercantile', 'militarist')),
    'Cardinal Knights':  dict(up=1, rel={'pious': 1}, quarter=('pious', 'militarist'), bans=('Battle Wizard', 'Freelance Witch', 'Fey Diplomat')),
    'Mercenary Company': dict(up=3, rel={'militarist': -1}, quarter=('mercantile', 'militarist')),
    'Fey Diplomat':      dict(up=0, rel={'pious': -1}, quarter=('wild', 'mercantile', 'pious')),
    'Cogwork Workshop':  dict(up=1, rel={'industrial': 1}, quarter=('industrial',)),
    'Memetic Engine':    dict(up=1, rel={}, quarter=('mercantile', 'industrial')),
    'Gunpowder Mage':    dict(up=1, rel={'militarist': 1, 'pious': -1}, quarter=('militarist',)),
    'Mystic':            dict(up=1, rel={'industrial': -1, 'pious': 1}, quarter=('pious', 'wild')),
    'Walker Engineer':   dict(up=2, rel={'industrial': 1}, quarter=('industrial',)),
}
RELICS = ('Concordant Regalia', 'Orrery of the Old Empire', 'Cursed Idol', 'Sunken Ledger', "Saint's Reliquary", 'Star Chart')
EVENTS = ('Refugee Caravan', "Smugglers' Cove", 'Lost Survey', 'Stranded Garrison')


def _near_cs(self, p):
    mine = [r for r in self.owned(p.pid)]
    if not mine: return set()
    cap = self.R.get(f'{p.seat} Capital', mine[0])['cell']
    out = set()
    adj = {n for r in mine for n in r['adj']}
    for r in self.R.values():
        k = r['npc']
        if r['owner'] is None and k in self.world['minors'] and (r['name'] in adj or abs(r['cell'][0] - cap[0]) + abs(r['cell'][1] - cap[1]) <= 6):
            out.add(k)
    return out


def _creed_shift(self, p, rel, apply=True):
    """Relation changes with nearby city-states of given creeds. Returns weighted cost for bots."""
    cost = 0
    for k in self.near_cs(p):
        d = rel.get(self.world['minors'][k]['pers'], 0)
        if not d: continue
        cur = self.get_rel(p.pid, k)
        cost += (-d) * (0.5 if cur >= 5 else 0.15)
        if apply:
            self.set_rel(p.pid, k, cur + d); self.stats['enc_rel_loss' if d < 0 else 'enc_rel_gain'] += abs(d)
    return cost


def _ret_shift(self, att_owner, def_owner):
    sh = 0
    if att_owner is not None and att_owner >= 0 and 'Battle Wizard' in self.players[att_owner].ret: sh += 1
    if def_owner is not None and def_owner >= 0 and 'Gunpowder Mage' in self.players[def_owner].ret: sh -= 1
    return sh


def _left(self):
    return max(3, 19 - self.turn)


def _option_value(self, p, kind, name):
    """Bot heuristic value (rough VP-equivalents) of taking an option."""
    f = p.focus; L = self.rounds_left(); v = 0.0; rel = {}
    if kind == 'ret':
        R = RETAINERS[name]; rel = R['rel']
        v -= R['up'] * L * 0.12
        if any(b in p.ret for b in R.get('bans', ())): v -= 2
        if any(name in RETAINERS[x].get('bans', ()) for x in p.ret): return -9
        v += {'Battle Wizard': 3.5 if f == 'war' else 2.0, 'Arithmagician': 0.3 * L, 'Freelance Witch': 0.15 * L + 0.8 * sum(1 for r in self.owned(p.pid) if r['mood'] <= 0) + (1 if f == 'build' else 0),
              'Cardinal Knights': 3.0 + (1 if f == 'war' else 0), 'Mercenary Company': 4.0 if f == 'war' else 2.5,
              'Fey Diplomat': 2.0 + (1 if f in ('trade', 'build') else 0), 'Cogwork Workshop': 0.12 * L * sum(1 for r in self.owned(p.pid) if r['tag'] == 'Industrial'),
              'Memetic Engine': 0.5 * L / 2 * 0.6, 'Gunpowder Mage': 2.0 + 0.6 * self.threat(p), 'Mystic': 0.1 * L + (1 if f == 'trade' else 0),
              'Walker Engineer': 3.0 if f == 'war' else 1.5}[name]
        if name == 'Memetic Engine': v -= 0.3 * (self.n - 1) * 0.5
        if len(p.ret) >= self.q['retinue_max']: v -= 1.5
    elif kind == 'relic':
        v += {'Concordant Regalia': 3 - 1.0 * len(self.world['gps']) * 0.5, 'Orrery of the Old Empire': L / 3 * 0.5 + (1 if f == 'explore' else 0),
              'Cursed Idol': 0.2 * L - L / 4 * 0.6, 'Sunken Ledger': 1.5, "Saint's Reliquary": 1.5, 'Star Chart': 1.5 + (1 if f == 'explore' else 0)}[name]
        if name == "Saint's Reliquary": rel = {'pious': 2, 'industrial': -1}
    elif kind == 'event':
        v += {'Refugee Caravan': 1.2 if p.gold >= 4 else -1, "Smugglers' Cove": 1.5, 'Lost Survey': 1.4, 'Stranded Garrison': 1.5 + (1 if f == 'war' else 0)}[name]
        if name == "Smugglers' Cove": rel = {'mercantile': -1}
    elif kind == 'beast':
        a = self.best_army(p)
        if name == 'Hunt': v = (2.8 if a and self.army_strength(a) >= 6 else -1.5)
        if name == 'Tame': v = 3.5 if 'Freelance Witch' in p.ret else -9
    v -= self.creed_shift(p, rel, apply=False)
    return v + self.rng.random() * 0.8


def _best_army(self, p):
    arms = [a for a in self.armies_of(p.pid) if a['units']]
    return max(arms, key=self.army_strength) if arms else None


def _encounter(self, p, ctx, where):
    self.stats['enc_total'] += 1
    pool = []
    if ctx == 'wild' and self.rng.random() < self.q['beast_chance']:
        opts = [('beast', 'Hunt'), ('beast', 'Tame')]
    else:
        if ctx == 'ruins':
            pool = [('relic', x) for x in RELICS]
        elif ctx == 'visit':
            creed = self.world['minors'][where]['pers']
            pool = [('ret', x) for x, R in RETAINERS.items() if creed in R['quarter']] * 2 + [('ret', x) for x in RETAINERS]
        elif ctx == 'voyage':
            pool = [('relic', x) for x in RELICS] + [('event', x) for x in EVENTS] + [('ret', 'Fey Diplomat'), ('ret', 'Arithmagician'), ('ret', 'Mercenary Company')]
        else:
            pool = [('ret', x) for x, R in RETAINERS.items() if 'wild' in R['quarter']] * 2 + [('event', x) for x in EVENTS] + [('relic', x) for x in RELICS[:3]]
        pool = [o for o in pool if not (o[0] == 'ret' and o[1] in p.ret) and not (o[0] == 'relic' and o[1] in p.relics)]
        opts = []
        while pool and len(opts) < 3:
            o = self.rng.choice(pool); pool = [x for x in pool if x != o]; opts.append(o)
    best = max(opts, key=lambda o: self.option_value(p, *o)) if opts else None
    if best is None or self.option_value(p, *best) < 0.6:
        self.stats['enc_passed'] += 1; return
    self.stats['enc_taken'] += 1
    self.take_option(p, *best)


def _take_option(self, p, kind, name):
    cap = f'{p.seat} Capital'
    if kind == 'ret':
        R = RETAINERS[name]
        for b in R.get('bans', ()):
            if b in p.ret: del p.ret[b]; self.stats['ret_dismissed'] += 1
        for x in list(p.ret):
            if name in RETAINERS[x].get('bans', ()): del p.ret[x]; self.stats['ret_dismissed'] += 1
        if len(p.ret) >= self.q['retinue_max']:
            worst = min(p.ret, key=lambda x: self.option_value(p, 'ret', x)); del p.ret[worst]; self.stats['ret_dismissed'] += 1
        p.ret[name] = self.turn; self.stats['enc_hired'] += 1; self.stats['hire_' + name] += 1
        self.creed_shift(p, R['rel'])
        if name == 'Memetic Engine':
            for q in range(self.n):
                if q != p.pid: self.set_rel(p.pid, q, self.get_rel(p.pid, q) - 1)
        if name == 'Cogwork Workshop':
            rural = [r for r in self.owned(p.pid) if r['tag'] == 'Rural' and r['mood'] > 0]
            if rural: self.rng.choice(rural)['mood'] = 0
        a = self.best_army(p)
        home = cap if self.R[cap]['owner'] == p.pid else (self.owned(p.pid)[0]['name'] if self.owned(p.pid) else None)
        if name == 'Cardinal Knights':
            if a: a['units'] += [dict(t='Grenadiers', hp=10.0)] * 1 + [dict(t='Grenadiers', hp=10.0)]
            elif home: self.armies.append(dict(owner=p.pid, reg=home, units=[dict(t='Grenadiers', hp=10.0), dict(t='Grenadiers', hp=10.0)], morale=8, gen=0, cards=[], fresh=True))
        if name == 'Walker Engineer':
            if a: a['units'].append(dict(t='Landship', hp=10.0))
            elif home: self.armies.append(dict(owner=p.pid, reg=home, units=[dict(t='Landship', hp=10.0)], morale=7, gen=0, cards=[], fresh=True))
        if name == 'Mercenary Company' and home:
            self.armies.append(dict(owner=p.pid, reg=home, units=[dict(t='Conscripts', hp=10.0)] * 0 + [dict(t='Conscripts', hp=10.0) for _ in range(3)] + [dict(t='Uhlans', hp=10.0), dict(t='Artillery', hp=10.0)], morale=7, gen=1, cards=[], fresh=True, merc=True))
    elif kind == 'relic':
        p.relics.append(name); self.stats['enc_relics'] += 1; self.stats['relic_' + name] += 1
        if name == 'Concordant Regalia':
            _rv = 2 if self.q.get('renown') else 3; p.vp += _rv; p.vp_src['Relics'] += _rv
            for g in self.world['gps']: self.set_rel(p.pid, g, self.get_rel(p.pid, g) - 2)
        if name == 'Sunken Ledger': p.gold = min(self.q['gold_cap'], p.gold + 6)
        if name == "Saint's Reliquary": self.creed_shift(p, {'pious': 2, 'industrial': -1})
        if name == 'Star Chart':
            p.discovery += 2
    elif kind == 'event':
        self.stats['enc_events'] += 1
        if name == 'Refugee Caravan': p.gold -= 2; p.manpower += 3
        if name == "Smugglers' Cove": p.gold = min(self.q['gold_cap'], p.gold + 5); self.creed_shift(p, {'mercantile': -1})
        if name == 'Lost Survey': p.discovery += 2
        if name == 'Stranded Garrison':
            a = self.best_army(p)
            if a: a['units'] += [dict(t='Conscripts', hp=10.0), dict(t='Conscripts', hp=10.0)]
    elif kind == 'beast':
        if name == 'Hunt':
            self.stats['beasts_hunted'] += 1
            a = self.best_army(p)
            s = self.army_strength(a) * (1.25 if 'Battle Wizard' in p.ret else 1)
            if self.rng.random() < min(0.9, s / (s + 6)):
                self.stats['beasts_won'] += 1; p.prestige += 2; p.relics.append('Beast Trophy'); p.vp += 1; p.vp_src['Relics'] += 1
                self.damage(a['units'], 1)
            else:
                self.damage(a['units'], 2); a['morale'] = max(1, a['morale'] - 2)
        if name == 'Tame':
            self.stats['beasts_tamed'] += 1
            a = self.best_army(p)
            if a: a['units'].append(dict(t='Grenadiers', hp=10.0)); a['units'].append(dict(t='Grenadiers', hp=10.0))
            self.creed_shift(p, {'pious': -1, 'industrial': -1})


def _retinue_round(self, p):
    for name in list(p.ret):
        up = RETAINERS[name]['up']
        if p.gold >= up:
            p.gold -= up
        else:
            del p.ret[name]; self.stats['ret_unpaid'] += 1
            if name == 'Mercenary Company':
                for a in [a for a in self.armies_of(p.pid) if a.get('merc')]: a['units'] = []
                p.prestige = max(0, p.prestige - 2)
            continue
        if name == 'Freelance Witch':
            un = [r for r in self.owned(p.pid) if r['mood'] <= 0]
            if un: un[0]['mood'] = 2
        if name == 'Mystic': p.infl = min(self.q['infl_cap'], p.infl + 1)
        if name == 'Memetic Engine' and self.turn % 2 == 0: p.prestige += 1
        if name == 'Fey Diplomat':
            cs = [k for k in self.near_cs(p) if self.get_rel(p.pid, k) < 9]
            if cs:
                k = max(sorted(cs), key=lambda k: self.get_rel(p.pid, k)); self.set_rel(p.pid, k, self.get_rel(p.pid, k) + 1)
            if self.turn - p.ret[name] >= 6:
                del p.ret[name]
                if p.gold >= 5: p.gold -= 5
                else:
                    _rv = 2 if self.q.get('renown') else 3; p.vp -= _rv; p.vp_src['Relics'] -= _rv; self.stats['fey_debt_vp'] += _rv
    for rl in p.relics:
        if rl == 'Orrery of the Old Empire' and self.turn % 3 == 0: p.discovery += 1
        if rl == 'Cursed Idol':
            p.gold = min(self.q['gold_cap'], p.gold + 2)
            if self.turn % 4 == 0:
                ok = [r for r in self.owned(p.pid) if r['mood'] > 0]
                if ok: self.rng.choice(ok)['mood'] = 0


Game8.near_cs = _near_cs; Game8.creed_shift = _creed_shift; Game8.ret_shift = _ret_shift; Game8.rounds_left = _left
Game8.option_value = _option_value; Game8.best_army = _best_army; Game8.encounter = _encounter; Game8.take_option = _take_option
Game8.retinue_round = _retinue_round


# ============ v0.19 legends (special units), encounter cards, burdens and story encounters
LEGENDS = {
    # name: base unit type, extra gold upkeep, creed reaction on gain, sources
    'Immortal Sharpshooter': dict(t='Jager', up=2, rel={}, src=('voyage', 'militarist')),
    'The Seven': dict(t='Grenadiers', up=0, rel={}, src=()),
    'Haywire Automaton': dict(t='Landship', up=0, rel={'industrial': 1, 'pious': -1}, src=('industrial',)),
    'Battle Wizards': dict(t='Grenadiers', up=1, rel={'pious': -2}, src=('industrial', 'militarist')),
    'Gunpowder Mage': dict(t='Artillery', up=1, rel={'militarist': 1, 'pious': -1}, src=('militarist',)),
    'Cardinal Knights': dict(t='Grenadiers', up=0, rel={'pious': 1}, src=('pious',), extra=1),
    'Free Company': dict(t='Conscripts', up=3, rel={'militarist': -1}, src=('mercantile', 'militarist'), extra=4),
    'Great Beast': dict(t='Grenadiers', up=0, rel={'pious': -1, 'industrial': -1}, src=()),
    'Walker Prototype': dict(t='Landship', up=0, rel={'industrial': 1}, src=('industrial',)),
    'Golem of the Old Quarter': dict(t=None, up=0, rel={'pious': 1}, src=('pious',)),
    'Wild Hunt': dict(t='Cuirassiers', up=0, rel={'pious': -2}, src=('wild',)),
    'Valkyrie Wing': dict(t='Uhlans', up=0, rel={'pious': -1}, src=('wild', 'ruins')),
    'Lost Legion': dict(t='Conscripts', up=0, rel={'pious': -1}, src=('ruins',), extra=3),
    'Cloud Dreadnought': dict(t='Artillery', up=2, rel={'industrial': 1}, src=('industrial',)),
    'Maid of the Marches': dict(t='Conscripts', up=0, rel={'pious': 2}, src=('pious',)),
}
ECARDS = {
    # name: creed reaction on gain, sources
    'Alchemist Coven': dict(rel={'pious': -1}, src=('mercantile', 'industrial')),
    'Fey Ambassador': dict(rel={'pious': -1}, src=('wild', 'voyage', 'mercantile')),
    'Opera Craze': dict(rel={}, src=('mercantile',)),
    "Stonemasons' Lodge": dict(rel={'pious': -1}, src=('pious', 'militarist', 'industrial')),
    'Folded Hour': dict(rel={'pious': -1}, src=('industrial', 'mercantile')),
    'Hedge Witch': dict(rel={'industrial': -2}, src=('wild', 'mercantile')),
    "Mystic's Vision": dict(rel={'pious': 1, 'industrial': -1}, src=('pious', 'wild')),
    'Broadsheet Engine': dict(rel={}, src=('mercantile', 'industrial')),
    'Faustian Bargain': dict(rel={'pious': -2}, src=('mercantile', 'wild')),
    'The Black Chamber': dict(rel={'mercantile': -1}, src=('mercantile', 'militarist', 'wild')),
    'Lost Library': dict(rel={}, src=('ruins', 'pious')),
    'Grand Exposition': dict(rel={'industrial': 1}, src=('industrial', 'mercantile')),
    'Cogwork Workshop': dict(rel={'industrial': 1}, src=('industrial',)),
    'Old World Schematics': dict(rel={}, src=()),
}
BURDENS = ('Changeling', 'Debt Due')
STORIES = ('The Seven', 'Old World Engine', 'Great Beast', 'Flying Dutchman', 'The Pretender')
RELICS19 = ('Concordant Regalia', 'Orrery of the Old Empire', 'Cursed Idol', 'Sunken Ledger', "Saint's Reliquary", 'Star Chart')
for _n in list(ECARDS) + list(BURDENS):
    FCARD[_n] = (_n, 'enc')


def _legend_army(self, p, name=None):
    arms = [a for a in self.armies_of(p.pid) if a['units']]
    free = [a for a in arms if not any(u.get('sp') for u in a['units'])]
    if free: return max(free, key=self.army_strength)
    cap = f'{p.seat} Capital'
    home = cap if self.R[cap]['owner'] == p.pid else (self.owned(p.pid)[0]['name'] if self.owned(p.pid) else None)
    if not home: return None
    a = dict(owner=p.pid, reg=home, units=[], morale=7, gen=0, cards=[], fresh=True); self.armies.append(a)
    return a


def _gain_legend(self, p, name, army=None):
    L = LEGENDS[name]
    self.creed_shift(p, L['rel']); self.stats['leg_' + name] += 1; self.stats['enc_legends'] += 1
    if name == 'Golem of the Old Quarter':
        cities = [r for r in self.owned(p.pid) if r['level'] >= 2 or r['kind'] == 'capital']
        if cities: max(cities, key=lambda r: r['level'])['golem'] = True
        return
    a = army or self.legend_army(p)
    if a is None: return
    a['units'].append(dict(t=L['t'], hp=10.0, sp=name))
    for _ in range(L.get('extra', 0)):
        a['units'].append(dict(t=L['t'], hp=10.0))
    if name == 'Maid of the Marches': a['morale'] = min(10, a['morale'] + 2)


def _legends_of(self, a):
    return {u['sp'] for u in a['units'] if u.get('sp')} if a else set()


def _legend_shift(self, att, darmy, r):
    A = self.legends_of(att); D = self.legends_of(darmy); sh = 0
    fort = 'Fortifications' in r['imps'] or r['rtype'] in ('Fortress City', 'Mountain Pass')
    if 'Battle Wizards' in A: sh += 1
    if 'Immortal Sharpshooter' in A: sh += 1
    if 'Great Beast' in A: sh += 1 + (1 if darmy is None else 0)
    if 'Wild Hunt' in A: sh += 1
    if 'Cloud Dreadnought' in A and fort: sh += 1
    if 'Gunpowder Mage' in D: sh -= 1
    if 'Immortal Sharpshooter' in D: sh -= 1
    if 'The Seven' in D: sh -= 1 + (1 if len(darmy['units']) < len(att['units']) else 0)
    if 'Lost Legion' in D: sh -= 1
    if r.get('golem') and r['owner'] is not None: sh -= 1
    if A or D: self.stats['legend_battles'] += 1
    return sh


def _legends_round(self, p):
    for a in self.armies_of(p.pid):
        for u in list(a['units']):
            n = u.get('sp')
            if not n: continue
            up = LEGENDS[n]['up']
            if up:
                if p.gold >= up: p.gold -= up
                else:
                    a['units'].remove(u); self.stats['leg_unpaid'] += 1
                    if n == 'Free Company':
                        a['units'] = [x for x in a['units'] if x['t'] != 'Conscripts'][:]
                        p.prestige = max(0, p.prestige - 2)
                    continue
            if n == 'Haywire Automaton' and self.rng.random() < 1 / 8:
                a['units'].remove(u); self.stats['haywire'] += 1
                if self.R[a['reg']]['owner'] == p.pid: self.R[a['reg']]['mood'] = 0
            if n == 'Wild Hunt' and self.turn % 4 == 0:
                ok = [r for r in self.owned(p.pid) if r['mood'] > 0]
                if ok: self.rng.choice(ok)['mood'] = 0
            if n == 'Valkyrie Wing': self.heal(a['units'], 2)
            if n == 'Maid of the Marches': a['morale'] = max(a['morale'], 7)
    if getattr(p, 'immortal_out', False):
        a = self.legend_army(p)
        if a: a['units'].append(dict(t='Jager', hp=10.0, sp='Immortal Sharpshooter')); p.immortal_out = False; self.stats['immortal_returns'] += 1
    for rl in p.relics:
        if rl == 'Old World Engine':
            p.gold = min(self.q['gold_cap'], p.gold + 2)
            if self.turn % 3 == 0: p.prestige += 1
            if self.rng.random() < 1 / 12:
                p.relics.remove(rl); self.stats['engine_meltdown'] += 1
                cap = self.R.get(f'{p.seat} Capital')
                if cap and cap['owner'] == p.pid: cap['mood'] = 0
                break


def _check_lost_legends(self):
    """Called after campaigns: legends whose unit vanished from armies."""
    for p in self.players:
        have = {u['sp'] for a in self.armies_of(p.pid) for u in a['units'] if u.get('sp')}
        prev = getattr(p, '_legs', set())
        for n in prev - have:
            self.stats['leg_lost'] += 1
            if n == 'Immortal Sharpshooter': p.immortal_out = True
            if n == 'Maid of the Marches':
                self.creed_shift(p, {'pious': 2}); p.prestige += 2; self.stats['martyrs'] += 1
        p._legs = have | ({'Immortal Sharpshooter'} if getattr(p, 'immortal_out', False) else set())


def _all_cards(self, p):
    return [c for pile in self.piles(p) for c in pile]


def _ecard_value(self, p, name, left):
    f = p.focus
    if name in BURDENS: return 1.2 if p.gold >= 7 else -1
    v = {'Alchemist Coven': 4 - 1.0, 'Fey Ambassador': 3.0 + (1 if f in ('trade', 'build') else 0), 'Opera Craze': 2.5 + 2 * sum(1 for r in self.owned(p.pid) if r['mood'] <= 0),
         "Stonemasons' Lodge": 2.5 + 1.5 * self.threat(p) if any('Fortifications' not in r['imps'] for r in self.owned(p.pid)) else 0.5,
         'Folded Hour': 1.8 * min(3, left) if left > 0 else 0.5, 'Hedge Witch': 2 + 2 * sum(1 for r in self.owned(p.pid) if r['mood'] <= 0),
         "Mystic's Vision": 2 * min(2, self.q['infl_cap'] - p.infl) + 0.5, 'Broadsheet Engine': 4.5, 'The Black Chamber': 3.5,
         'Lost Library': 4 + (1 if f == 'explore' else 0), 'Grand Exposition': (2.2 * len({self.good(r) for r in self.owned(p.pid) if self.good(r)}) + 1.0 if p.gold >= 3 else 0), 'Cogwork Workshop': 5 if any(r['tag'] == 'Industrial' and 'Rare' not in r['imps'] for r in self.owned(p.pid)) else 1,
         'Old World Schematics': 4.5}.get(name, 1)
    return v


def _ecard_play(self, p, c):
    name = c[2:]; self.stats['ecard_plays'] += 1; self.stats['play_' + name] += 1; p.acts.add('use:encounter')
    gc = self.q['gold_cap']
    if name in BURDENS:
        p.gold -= 4
        for pile in self.piles(p):
            pass
        p.banish = c; self.stats['burdens_banished'] += 1
        return
    if name == 'Alchemist Coven':
        p.gold = min(gc, p.gold + 4)
        if self.rng.random() < 1 / 3:
            ok = [r for r in self.owned(p.pid) if r['mood'] > 0]
            if ok: self.rng.choice(ok)['mood'] = 0; self.stats['alchemy_fumes'] += 1
    elif name == 'Fey Ambassador':
        ks = [k for k in self.near_cs(p) | set(self.world['gps']) if self.npc_alive(k) and self.get_rel(p.pid, k) < 9]
        if ks:
            k = max(sorted(ks), key=lambda k: self.get_rel(p.pid, k)); self.set_rel(p.pid, k, self.get_rel(p.pid, k) + 2)
    elif name == 'Opera Craze':
        for r in self.owned(p.pid):
            if r['mood'] <= 0: r['mood'] = 2
        p.prestige += 1
        n = sum(1 for x in self.all_cards(p) if x == c)
        if n < 3: p.discard.append(c); self.stats['opera_encore'] += 1
        else: p.banish_all = c; self.stats['opera_fades'] += 1
    elif name == "Stonemasons' Lodge":
        rs = [r for r in self.owned(p.pid) if 'Fortifications' not in r['imps']]
        if rs: max(rs, key=lambda r: (r['kind'] == 'capital', r['level']))['imps'].append('Fortifications')
    elif name == 'Folded Hour': self.draw(p, 3)
    elif name == 'Hedge Witch':
        un = [r for r in self.owned(p.pid) if r['mood'] <= 0]
        if un: un[0]['mood'] = 2
        p.manpower += 2; self.creed_shift(p, {'industrial': -1})
    elif name == "Mystic's Vision": p.infl = min(self.q['infl_cap'], p.infl + 2)
    elif name == 'Broadsheet Engine':
        p.prestige += 2
        q = self.rng.choice([q for q in range(self.n) if q != p.pid]); self.set_rel(p.pid, q, self.get_rel(p.pid, q) - 1)
    elif name == 'The Black Chamber':
        lead = max((q for q in self.players if q.pid != p.pid), key=lambda q: (q.vp, q.gold))
        t = min(3, max(0, lead.gold)); lead.gold -= t; p.gold = min(gc, p.gold + t)
        if lead.quests and self.rng.random() < 0.5:
            k = self.rng.choice(sorted(lead.quests)); self.stats['chamber_exposed'] += 1
        if self.rng.random() < 1 / 3:
            self.set_rel(p.pid, lead.pid, self.get_rel(p.pid, lead.pid) - 2); self.stats['chamber_caught'] += 1
    elif name == 'Lost Library': p.discovery += 1; p.infl = min(self.q['infl_cap'], p.infl + 1)
    elif name == 'Grand Exposition':
        if p.gold >= 3:
            p.gold -= 3
            p.prestige += len({self.good(r) for r in self.owned(p.pid) if self.good(r)})
            for q in range(self.n):
                if q != p.pid: self.set_rel(p.pid, q, self.get_rel(p.pid, q) + 1)
    elif name == 'Cogwork Workshop':
        rs = [r for r in self.owned(p.pid) if r['tag'] == 'Industrial' and 'Rare' not in r['imps']]
        if rs: rs[0]['imps'].append('Rare')
        rural = [r for r in self.owned(p.pid) if r['tag'] == 'Rural' and r['mood'] > 0]
        if rural and self.rng.random() < 0.5: self.rng.choice(rural)['mood'] = 0
        p.banish = c
    elif name == 'Old World Schematics': p.discovery += 1; p.gold = min(gc, p.gold + 3)


def _purge(self, p):
    for attr in ('banish', 'banish_all'):
        c = getattr(p, attr, None)
        if not c: continue
        for pile in self.piles(p):
            if attr == 'banish':
                if c in pile: pile.remove(c); break
            else:
                while c in pile: pile.remove(c)
        setattr(p, attr, None)


def _opt19_value(self, p, kind, name, ctx=None):
    f = p.focus; L = self.rounds_left(); v = 0.0; rel = {}
    plays = L / 6.0
    if kind == 'legend':
        Lg = LEGENDS[name]; rel = Lg['rel']
        v = {'Immortal Sharpshooter': 4.0, 'The Seven': 4.0, 'Haywire Automaton': 3.5, 'Battle Wizards': 3.5, 'Gunpowder Mage': 2.5 + 0.6 * self.threat(p),
             'Cardinal Knights': 3.5, 'Free Company': 4.5, 'Great Beast': 3.5, 'Walker Prototype': 3.5, 'Golem of the Old Quarter': 2.5 + 0.6 * self.threat(p),
             'Wild Hunt': 3.0, 'Valkyrie Wing': 2.8, 'Lost Legion': 3.5, 'Cloud Dreadnought': 3.0, 'Maid of the Marches': 3.2}[name]
        v *= 1.3 if f == 'war' else 0.8
        v -= Lg['up'] * L * 0.12
    elif kind == 'card':
        rel = ECARDS[name]['rel']
        v = 0.45 * plays * self.ecard_value(p, name, 2) - 0.8
        if name == 'Fey Ambassador': v -= 1.2
        if name == 'Faustian Bargain': v = 4.0 - 0.5 * plays * 2
    elif kind == 'relic':
        v = {'Concordant Regalia': 3 - 0.5 * len(self.world['gps']), 'Orrery of the Old Empire': L / 3 * 0.5 + (1 if f == 'explore' else 0),
             'Cursed Idol': 0.2 * L - L / 4 * 0.6, 'Sunken Ledger': 1.5, "Saint's Reliquary": 1.5, 'Star Chart': 1.5 + (1 if f == 'explore' else 0)}[name]
        if name == "Saint's Reliquary": rel = {'pious': 2, 'industrial': -1}
    elif kind == 'story':
        v = ctx
    v -= self.creed_shift(p, rel, apply=False)
    return v + self.rng.random() * 0.8


def _story(self, p, name):
    """Resolve a story encounter: returns list of (label, value, fn)."""
    opts = []
    gc = self.q['gold_cap']
    if name == 'The Seven':
        mine = {r['name'] for r in self.owned(p.pid)}
        vil = [rn for rn, r in sorted(self.R.items()) if r['owner'] is None and r['kind'] in ('lordship', 'wild') and r['adj'] & mine]
        a = self.best_army(p)
        if vil and a:
            def defend(v=vil[0], a=a):
                self.stats['seven_defended'] += 1
                if self.rng.random() < 0.75:
                    self.take(p, v, 'annex'); a['reg'] = v; self.gain_legend(p, 'The Seven', army=a if not self.legends_of(a) else None); self.stats['seven_won'] += 1
                else:
                    self.damage(a['units'], 2)
            opts.append(('defend', 4.5 * (1.2 if p.focus == 'war' else 1), defend))
        def sell():
            p.gold = min(gc, p.gold + 4); self.creed_shift(p, {'pious': -1, 'mercantile': -1, 'industrial': -1, 'militarist': -1}); self.stats['seven_sold'] += 1
        opts.append(('sell', 1.6 - self.creed_shift(p, {'pious': -1, 'mercantile': -1, 'industrial': -1, 'militarist': -1}, apply=False), sell))
    elif name == 'Old World Engine':
        def dismantle(): p.gold = min(gc, p.gold + 8); self.stats['engine_dismantled'] += 1
        def study(): p.discard.append('F:Old World Schematics'); self.stats['engine_studied'] += 1
        def react(): p.relics.append('Old World Engine'); self.stats['engine_reactivated'] += 1
        L = self.rounds_left()
        opts += [('dismantle', 2.5, dismantle), ('study', 0.45 * L / 6 * 4.5, study), ('reactivate', 0.3 * L + L / 3 * 0.5 - 2.6, react)]
    elif name == 'Great Beast':
        a = self.best_army(p)
        if a:
            def hunt(a=a):
                self.stats['beasts_hunted'] += 1
                s = self.army_strength(a) * (1.25 if 'Battle Wizards' in self.legends_of(a) else 1)
                if self.rng.random() < min(0.9, s / (s + 6)):
                    self.stats['beasts_won'] += 1; p.prestige += 2; p.relics.append('Beast Trophy'); p.vp += 1; p.vp_src['Relics'] += 1; self.damage(a['units'], 1)
                else:
                    self.damage(a['units'], 2); a['morale'] = max(1, a['morale'] - 2)
            opts.append(('hunt', 2.8 if self.army_strength(a) >= 6 else -1.5, hunt))
        if any(c == 'F:Hedge Witch' for c in self.all_cards(p)):
            def tame(): self.stats['beasts_tamed'] += 1; self.gain_legend(p, 'Great Beast')
            opts.append(('tame', 4.0 * (1.2 if p.focus == 'war' else 1), tame))
    elif name == 'Flying Dutchman':
        fl = self.fleets_of(p.pid)
        if fl:
            def board(): fl[0]['ships'].append(dict(t='Frigate', hp=10.0)); p.discovery += 1; self.creed_shift(p, {'pious': -1}); self.stats['dutchman_boarded'] += 1
            opts.append(('board', 2.5, board))
    elif name == 'The Pretender':
        lead = max((q for q in self.players if q.pid != p.pid), key=lambda q: q.vp)
        def back(q=lead):
            self.set_rel(p.pid, q.pid, self.get_rel(p.pid, q.pid) - 2); p.prestige += 1; self.stats['pretender_backed'] += 1
            cap = self.R.get(f'{q.seat} Capital')
            if cap and cap['owner'] == q.pid and self.rng.random() < 0.6: cap['mood'] = 0
            ok = [r for r in self.owned(q.pid) if r['mood'] > 0]
            if ok and self.rng.random() < 0.6: self.rng.choice(ok)['mood'] = 0
        def betray(q=lead):
            self.set_rel(p.pid, q.pid, self.get_rel(p.pid, q.pid) + 2); p.gold = min(gc, p.gold + 3); self.stats['pretender_betrayed'] += 1
        gap = lead.vp - p.vp
        opts += [('back', 1.5 + 0.15 * gap - (1 if self.get_rel(p.pid, lead.pid) >= 6 else 0), back), ('betray', 1.8 - 0.1 * gap, betray)]
    return opts


def _encounter19(self, p, ctx, where):
    if not self.q['enc2']:
        return _encounter(self, p, ctx, where)
    self.stats['enc_total'] += 1
    rng = self.rng
    story = None
    if ctx == 'wild':
        x = rng.random()
        story = 'Great Beast' if x < 0.3 else ('The Seven' if x < 0.42 else ('The Pretender' if x < 0.5 else None))
    elif ctx == 'ruins' and rng.random() < 0.4: story = 'Old World Engine'
    elif ctx == 'voyage' and rng.random() < 0.15: story = 'Flying Dutchman'
    if story:
        self.stats['story_' + story] += 1
        opts = self.story(p, story)
        best = max(opts, key=lambda o: o[1] + rng.random() * 0.8) if opts else None
        if best is None or best[1] < 0.6:
            self.stats['enc_passed'] += 1; return
        self.stats['enc_taken'] += 1; best[2](); return
    creed = self.world['minors'][where]['pers'] if ctx == 'visit' else ctx
    pool = [('legend', n) for n, L in LEGENDS.items() if creed in L['src']] + [('card', n) for n, C in ECARDS.items() if creed in C['src']]
    if ctx in ('ruins', 'voyage'): pool += [('relic', x) for x in RELICS19 if x not in p.relics]
    if ctx == 'visit': pool = pool * 2 + [('legend', n) for n, L in LEGENDS.items() if L['src']] + [('card', n) for n, C in ECARDS.items() if C['src']]
    have = self.all_cards(p)
    pool = [o for o in pool if not (o[0] == 'card' and 'F:' + o[1] in have)]
    opts = []
    while pool and len(opts) < 3:
        o = rng.choice(pool); pool = [x for x in pool if x != o]; opts.append(o)
    if not opts: self.stats['enc_passed'] += 1; return
    vals = {o: self.opt19_value(p, *o) for o in opts}
    best = max(opts, key=lambda o: vals[o])
    if vals[best] < 0.6:
        self.stats['enc_passed'] += 1; return
    self.stats['enc_taken'] += 1
    kind, name = best
    if kind == 'legend': self.gain_legend(p, name)
    elif kind == 'card':
        self.creed_shift(p, ECARDS[name]['rel']); self.stats['enc_cards'] += 1; self.stats['card_' + name] += 1
        if name == 'Faustian Bargain':
            _rv = 3 if self.q.get('renown') else 5; p.vp += _rv; p.vp_src['Relics'] += _rv; p.discard += ['F:Debt Due', 'F:Debt Due']; self.stats['faust'] += 1
        else:
            p.discard.append('F:' + name)
            if name == 'Fey Ambassador': p.discard.append('F:Changeling')
    elif kind == 'relic':
        _take_option(self, p, 'relic', name)


Game8.legend_army = _legend_army; Game8.gain_legend = _gain_legend; Game8.legends_of = _legends_of; Game8.legend_shift = _legend_shift
Game8.legends_round = _legends_round; Game8.check_lost_legends = _check_lost_legends; Game8.all_cards = _all_cards
Game8.ecard_value = _ecard_value; Game8.ecard_play = _ecard_play; Game8.purge = _purge; Game8.opt19_value = _opt19_value
Game8.story = _story; Game8.encounter = _encounter19
_old_upkeep = Game8.upkeep
def _upkeep19(self, p):
    if self.q['enc2']:
        self.legends_round(p); self.purge(p)
    return _old_upkeep(self, p)
Game8.upkeep = _upkeep19
_old_gp = Game8.gp_turn
def _gp19(self):
    if self.q['enc2']: self.check_lost_legends()
    return _old_gp(self)
Game8.gp_turn = _gp19


# ============ v0.20: grudges, legend fee, pass reward
def _grudges(self, pid):
    p = self.players[pid]; out = set()
    for a in self.armies_of(pid):
        for u in a['units']:
            n = u.get('sp')
            if n: out |= {c for c, d in LEGENDS[n]['rel'].items() if d < 0}
    for c in set(self.all_cards(p)):
        if c.startswith('F:') and c[2:] in ECARDS: out |= {k for k, d in ECARDS[c[2:]]['rel'].items() if d < 0}
    if any(r.get('golem') for r in self.owned(pid)): pass
    return out
Game8.grudges = _grudges

_old_opt19 = Game8.opt19_value
def _opt20(self, p, kind, name, ctx=None):
    v = _old_opt19(self, p, kind, name, ctx)
    if not self.q['v20']: return v
    rel = LEGENDS[name]['rel'] if kind == 'legend' else (ECARDS[name]['rel'] if kind == 'card' else {})
    new = {c for c, d in rel.items() if d < 0} - self.grudges(p.pid)
    for k in self.near_cs(p):
        cr = self.world['minors'][k]['pers']
        if cr in new:
            cur = self.get_rel(p.pid, k)
            v -= 1.2 if cur >= 5 else 0.5
    if kind == 'legend' and not (self.q['v20f'] and p.civ == 'Albis'):
        v -= 0.35 * self.q['legend_fee'] + (3 if p.gold < self.q['legend_fee'] else 0)
    return v - 0.35 * self.q['pass_gold']
Game8.opt19_value = _opt20

_old_gain = Game8.gain_legend
def _gain20(self, p, name, army=None):
    if self.q['v20'] and name not in ('The Seven', 'Great Beast') and not (self.q['v20f'] and p.civ == 'Albis'):
        p.gold -= self.q['legend_fee'] + (2 if (self.q.get('aether') and 'Aether' not in self.categories(p)) else 0)
    return _old_gain(self, p, name, army)
Game8.gain_legend = _gain20

_old_enc19 = Game8.encounter
def _enc20(self, p, ctx, where):
    before = self.stats['enc_passed']
    _old_enc19(self, p, ctx, where)
    if self.q['v20'] and self.stats['enc_passed'] > before:
        p.gold = min(self.q['gold_cap'], p.gold + self.q['pass_gold'])
Game8.encounter = _enc20


def _supply_cost(self, p):
    return 1 if (self.q['v20f'] and p.civ == 'Tarkhan') else self.q['campaign_cost']
Game8.supply_cost = _supply_cost
_old_init = Game8.__init__
def _init20(self, seed, params=None, log=False):
    _old_init(self, seed, params, log)
    if self.q.get('v20f'):
        FCARD['Kesselmark'] = ('Gun Foundry', 'unit', 'Artillery', 2); FCARD['Tavaru'] = ('Star Compass', 'voyage', 3)
Game8.__init__ = _init20


# ============ v0.21: war support (will, material, friction) and home-front policies
POLICIES = ('Propaganda Ministry', 'Police State', 'Autocracy', 'Nationalism')


def _wars_of(self, p):
    return [w for k, w in self.wars.items() if p.pid in k] if False else [self.wars[self.key(p.pid, q)] for q in range(self.n) if q != p.pid and self.at_war(p.pid, q)]


def _support_chance(self, p):
    ws = self.wars_of(p)
    if not ws: return 0.0
    full = any(w['kind'] == 'full' for w in ws)
    c = self.q['ws_base'] + self.q['ws_dur'] * min(8, max(0, getattr(p, 'war_streak', 0) - 1))
    c += self.q['ws_prog'] * max(-2, min(3, -getattr(p, 'ws', 0)))
    recent = sum(n for t, n in getattr(p, 'losses', []) if self.turn - t <= 2)
    c += min(0.10, self.q['ws_loss'] * recent)
    if self.q.get('v3b'):
        foes = [q for q in range(self.n) if q != p.pid and self.at_war(p.pid, q)]
        if foes: c += self.q['ws_rel'] * (sum(self.get_rel(p.pid, q) for q in foes) / len(foes) - 3)
    if not full and self.q['dispute_half']: c *= 0.5
    L = set(getattr(p, 'laws', []))
    if 'Conscription Act' in L: c += 0.05
    if 'Propaganda Ministry' in L: c -= 0.15
    elif 'Police State' in L: c *= 0.5
    elif 'Martial Law' in L: c = 0
    elif 'Nationalism' in L: c -= 0.12
    elif 'War Bonds' in L: c -= 0.10
    return max(0.0, min(0.5, c))


def _war_support(self, p, r):
    c = self.support_chance(p)
    if c <= 0 or self.rng.random() >= c or r['mood'] <= 0: return
    self.stats['ws_strain'] += 1
    if self.q.get('v3c'):
        if p.gold >= self.q['rally_gold'] + 2 and (r['level'] >= 2 or r['kind'] == 'capital' or p.gold >= 8):
            p.gold -= self.q['rally_gold']; self.stats['ws_rallied'] += 1; return
        r['mood'] = 0; self.stats['ws_unrest'] += 1; r['war_unrest'] = True; return
    if p.infl >= 1 and (p.infl >= 2 or r['level'] >= 2 or r['kind'] == 'capital'):
        p.infl -= 1; self.stats['ws_rallied'] += 1
    else:
        r['mood'] = 0; self.stats['ws_unrest'] += 1
        r['war_unrest'] = True


def _choose_policy(self, p):
    at_war = bool(self.wars_of(p))
    pol = getattr(p, 'policy', None)
    if not at_war:
        p.peace_rounds = getattr(p, 'peace_rounds', 0) + 1
        if pol and p.peace_rounds >= 2: p.policy = None
        return
    p.peace_rounds = 0
    if self.turn - getattr(p, 'policy_turn', -9) < 3 and pol: return
    full = any(w['kind'] == 'full' for w in self.wars_of(p))
    if not full and getattr(p, 'war_streak', 0) < 2 and not pol: return
    losing = getattr(p, 'ws', 0) <= -2
    if losing and p.war_streak >= 3: new = 'Autocracy'
    elif p.focus == 'war': new = 'Nationalism'
    elif p.infl >= 3: new = 'Propaganda Ministry'
    else: new = 'Police State'
    if new != pol:
        p.policy = new; p.policy_turn = self.turn; self.stats['policy_' + new] += 1
        if new == 'Nationalism':
            for q in range(self.n):
                if q != p.pid: self.set_rel(p.pid, q, self.get_rel(p.pid, q) - 1)


def _policy_round(self, p):
    if self.q['laws']: return self.laws_round(p)
    self.choose_policy(p)
    pol = getattr(p, 'policy', None)
    if not pol or not self.wars_of(p): return
    self.stats['policy_rounds'] += 1
    if pol == 'Propaganda Ministry':
        if p.infl >= 1: p.infl -= 1
        else: p.policy = None; self.stats['policy_lapsed'] += 1
    elif pol == 'Autocracy' and self.turn % 3 == 0:
        p.prestige = max(0, p.prestige - 1)
    elif pol == 'Nationalism':
        for a in self.armies_of(p.pid): a['morale'] = min(10, a['morale'] + 1)


_old_works21 = Game8.works
def _works21(self, p, rname):
    w = _old_works21(self, p, rname)
    if self.q['v21'] and getattr(p, 'laws', None):
        L = p.laws; t = self.R[rname]['tag']; war = bool(self.wars_of(p))
        if war and ('Martial Law' in L or ('Police State' in L and t in ('Industrial', 'Academic'))):
            w = max(0, w - 1)
        if 'Free Trade Act' in L and t == 'Industrial': w = max(0, w - 1)
    return w
Game8.works = _works21

_old_damage = Game8.damage
def _damage21(self, units, n, remove=0):
    before = len(units)
    _old_damage(self, units, n, remove)
    lost = before - len(units)
    if lost > 0 and self.q.get('v21'):
        for a in self.armies:
            if a['units'] is units and a['owner'] is not None and a['owner'] >= 0:
                p = self.players[a['owner']]
                if not hasattr(p, 'losses'): p.losses = []
                p.losses.append((self.turn, lost)); break
    return None
Game8.damage = _damage21

_old_take21 = Game8.take
def _take21(self, p, rname, how, *a, **k):
    old = self.R[rname]['owner']
    res = _old_take21(self, p, rname, how, *a, **k)
    if self.q.get('v21') and how == 'conquest' and old is not None and old >= 0 and old != p.pid:
        p.ws = getattr(p, 'ws', 0) + 1
        q = self.players[old]; q.ws = getattr(q, 'ws', 0) - 1
    return res
Game8.take = _take21

_old_upkeep21 = Game8.upkeep
def _upkeep21(self, p):
    if self.q['v21']: self.policy_round(p)
    return _old_upkeep21(self, p)
Game8.upkeep = _upkeep21

Game8.wars_of = _wars_of; Game8.support_chance = _support_chance; Game8.war_support = _war_support
Game8.choose_policy = _choose_policy; Game8.policy_round = _policy_round


# ---- political cards (laws)
HOMEFRONT = ('Propaganda Ministry', 'Police State', 'Martial Law', 'Nationalism', 'War Bonds')
LAWS = HOMEFRONT + ('Conscription Act', 'Concordat', 'Secular Charter', 'Free Trade Act', 'Reform Act', 'Arcane Licensing Act')
for _n in LAWS: FCARD[_n] = (_n, 'law')

_old_fv = Game8.fcard_value
def _fv21(self, p, c, left):
    f = FCARD.get(c[2:])
    if f and f[1] == 'law': return self.law_value(p, f[0], in_hand=True)
    return _old_fv(self, p, c, left)
Game8.fcard_value = _fv21
_old_do = Game8.do_fcard
def _do21(self, p, c):
    f = FCARD.get(c[2:])
    if f and f[1] == 'law': return self.enact(p, c)
    return _old_do(self, p, c)
Game8.do_fcard = _do21


def _law_value(self, p, name, in_hand=False):
    L = getattr(p, 'laws', [])
    if name in L: return -5
    war = bool(self.wars_of(p)); tense = war or any(self.get_rel(p.pid, q) <= 3 for q in range(self.n) if q != p.pid)
    hf = [x for x in L if x in HOMEFRONT]
    if name in HOMEFRONT:
        base = {'Propaganda Ministry': (4 if self.wars_of(p) else 2) if self.q.get('renown') else (4 if p.infl >= 3 else 2), 'Police State': 4, 'Martial Law': 3 + (2 if getattr(p, 'ws', 0) <= -2 else 0),
                'Nationalism': 4.5 if p.focus == 'war' else 3, 'War Bonds': 4}[name]
        v = base * (1.3 if war else (0.6 if tense else 0.25))
        if hf: v -= 2.5
        if name in ('Police State', 'Martial Law') and 'Reform Act' in L: return -5
        return v
    v = {'Conscription Act': 3.5 if p.focus == 'war' else 1.5, 'Concordat': 1 + 0.8 * sum(1 for k in self.near_cs(p) if self.world['minors'][k]['pers'] == 'pious'),
         'Secular Charter': 1 + 0.8 * sum(1 for k in self.near_cs(p) if self.world['minors'][k]['pers'] == 'industrial'),
         'Free Trade Act': 1 + (2.5 if p.focus == 'trade' else 0.8) - 0.5 * sum(1 for r in self.owned(p.pid) if r['tag'] == 'Industrial'),
         'Reform Act': 3.5 - (2 if hf and hf[0] in ('Police State', 'Martial Law') else 0), 'Arcane Licensing Act': 1 + 1.5 * len(self.grudges(p.pid))}[name]
    if len(L) >= 2: v -= 1.0
    return v


def _enact(self, p, c):
    name = c[2:]
    if not hasattr(p, 'laws'): p.laws = []
    L = p.laws
    self.stats['enact_' + name] += 1; self.stats['laws_enacted'] += 1; p.acts.add('use:law')
    out = []
    if name in HOMEFRONT: out += [x for x in L if x in HOMEFRONT]
    if name == 'Reform Act': out += [x for x in L if x in ('Police State', 'Martial Law')]
    for x in out:
        if x in L: L.remove(x); p.discard.append('F:' + x)
    while len(L) >= 2:
        x = L.pop(0); p.discard.append('F:' + x)
    L.append(name)
    p.banish = c  # card leaves deck into the cabinet
    if name == 'Nationalism':
        for q in range(self.n):
            if q != p.pid: self.set_rel(p.pid, q, self.get_rel(p.pid, q) - 1)
    if name == 'Concordat': self.creed_shift(p, {'pious': 2, 'industrial': -1})
    if name == 'Secular Charter': self.creed_shift(p, {'industrial': 2, 'pious': -1})


def _laws_round(self, p):
    L = getattr(p, 'laws', [])
    war = bool(self.wars_of(p))
    if war: self.stats['war_rounds_with_hf' if any(x in HOMEFRONT for x in L) else 'war_rounds_no_hf'] += 1
    for x in list(L):
        if x == 'Propaganda Ministry' and war and self.q.get('v3c'):
            if p.gold >= 1: p.gold -= 1
            else: L.remove(x); p.discard.append('F:' + x); self.stats['law_lapsed'] += 1
        elif x == 'Propaganda Ministry' and war:
            if p.infl >= 1: p.infl -= 1
            else: L.remove(x); p.discard.append('F:' + x); self.stats['law_lapsed'] += 1
        if x == 'Martial Law' and war and self.turn % 3 == 0: p.prestige = max(0, p.prestige - 1)
        if x == 'Nationalism' and war:
            for a in self.armies_of(p.pid): a['morale'] = min(10, a['morale'] + 1)
        if x == 'War Bonds':
            if war: p.gold = min(self.q['gold_cap'], p.gold + 2); p.bond_debt = getattr(p, 'bond_debt', 0) + 3
            elif getattr(p, 'bond_debt', 0) > 0:
                pay = min(2, p.bond_debt)
                if p.gold >= pay: p.gold -= pay; p.bond_debt -= pay
                else:
                    ok = [r for r in self.owned(p.pid) if r['mood'] > 0]
                    if ok: self.rng.choice(ok)['mood'] = 0; self.stats['bond_default'] += 1
                    p.bond_debt -= pay
        if x == 'Conscription Act' and war: p.manpower += 2
        if x == 'Reform Act':
            p.infl = min(self.q['infl_cap'], p.infl + 1)
            if self.q.get('v3c'): self.est_add(p, 'Workers', 1); self.est_add(p, 'Academy', 0.5)
        if x == 'Arcane Licensing Act': p.gold = max(0, p.gold - 1)
    if not war and getattr(p, 'bond_debt', 0) > 0 and 'War Bonds' not in L:
        pay = min(2, p.bond_debt)
        if p.gold >= pay: p.gold -= pay
        p.bond_debt -= pay


_old_grudges = Game8.grudges
def _grudges21(self, pid):
    p = self.players[pid]
    if 'Arcane Licensing Act' in getattr(p, 'laws', []): return set()
    g = _old_grudges(self, pid)
    if 'Concordat' in getattr(p, 'laws', []): g.discard('pious')
    if 'Secular Charter' in getattr(p, 'laws', []): g.discard('industrial')
    return g
Game8.grudges = _grudges21


def _cabinet(self, p):
    """Chancellery: draw 3 political cards, add one to discard."""
    have = set(getattr(p, 'laws', [])) | {c[2:] for c in self.all_cards(p) if c.startswith('F:')}
    pool = [x for x in LAWS if x not in have]
    if not pool: return False
    opts = self.rng.sample(pool, min(3, len(pool)))
    best = max(opts, key=lambda x: self.law_value(p, x) + self.rng.random() * 0.5)
    p.discard.append('F:' + best); self.stats['cabinet'] += 1; self.stats['law_' + best] += 1
    p.last_cabinet = self.turn
    return True


Game8.law_value = _law_value; Game8.enact = _enact; Game8.laws_round = _laws_round; Game8.cabinet = _cabinet


# ============ v0.22: trade routes (contracts + shipping merged) and the Exchange
def _land_path(self, p, target, avoid_hostile=True):
    """Shortest land path (list of intermediate regions) from p's land to target; None if no route within reach."""
    mine = {r['name'] for r in self.owned(p.pid)}
    tgt_owner = self.R[target]['owner']
    def blocked(rn):
        r = self.R[rn]; o = r['owner']
        if o is not None and o != p.pid:
            if o >= 0 and (self.at_war(p.pid, o) and self.wars[self.key(p.pid, o)]['kind'] == 'full'): return True
            if o >= 0 and tgt_owner is not None and tgt_owner >= 0 and o != tgt_owner and self.at_war(o, tgt_owner) and self.wars[self.key(o, tgt_owner)]['kind'] == 'full': return True
        if any(a['reg'] == rn and a['units'] and a['owner'] is not None and a['owner'] >= 0 and a['owner'] != p.pid and self.at_war(p.pid, a['owner']) for a in self.armies): return True
        if r['npc'] in self.world.get('gps', {}) and self.get_rel(p.pid, r['npc']) <= 2: return True
        return False
    start = [m for m in mine]
    prev = {m: None for m in start}; dq = collections.deque((m, 0) for m in start)
    while dq:
        x, d = dq.popleft()
        if target in self.R[x]['adj']:
            path = []
            while x is not None and x not in mine:
                path.append(x); x = prev[x]
            return path[::-1]
        if d >= self.q['land_reach'] - 1: continue
        for n in sorted(self.R[x]['adj']):
            if n in prev or n == target or not self.R[n].get('adj') is not None: continue
            if self.R[n]['kind'] == 'wild' and self.R[n]['owner'] is None: pass
            if blocked(n): continue
            prev[n] = x; dq.append((n, d + 1))
    return None


def _hostile_zone(self, p, z):
    for f in self.fleets:
        if f['ships'] and f['zone'] == z and f['owner'] != p.pid and self.fstr(f) > 0:
            if f['owner'] < 0 or self.at_war(p.pid, f['owner']): return True
    return False


def _sea_path(self, p, target):
    r = self.R[target]
    if not r['seas']: return None
    ports = sorted({z for m in self.owned(p.pid) if m['tag'] == 'Maritime' for z in m['seas']})
    best = None
    for z0 in ports:
        if self.hostile_zone(p, z0): continue
        prev = {z0: None}; dq = collections.deque([z0]); found = None
        while dq:
            z = dq.popleft()
            if z in r['seas']: found = z; break
            for a in sorted(self.world['seas'][z]['adj']):
                if a not in prev and a in p.charted and not self.hostile_zone(p, a):
                    prev[a] = z; dq.append(a)
        if found is None: continue
        path = []; z = found
        while z is not None: path.append(z); z = prev[z]
        if len(path) <= self.q['sea_reach'] and (best is None or len(path) < len(best)): best = path[::-1]
    return best


def _route_mod(self, p, rname, mode):
    """(open, modifier) for a route."""
    if mode == 'land':
        path = self.land_path(p, rname)
        if path is None: return False, 0
        m = 0
        if len(path) >= 2: m -= 1
        haz = sum(1 for x in path if self.R[x]['owner'] is not None and self.R[x]['owner'] >= 0 and any(self.R[x]['owner'] in k for k in self.wars))
        m -= min(2, haz)
        cap = f'{p.seat} Capital'
        if self.q['v16'] and self.R[cap]['owner'] == p.pid:
            net = self.rail_net(p.pid, cap)
            if len(net) > 1 and any(rname in self.R[x]['adj'] or (path and path[0] in self.R[x]['adj']) for x in net): m += 1
        return True, m
    else:
        path = self.sea_path(p, rname)
        if path is None: return False, 0
        m = self.q['sea_base'] + (1 if len(path) <= 2 else 0)
        r = self.R[rname]; o = r['owner']
        hinter = sum(self.R[n]['level'] for n in r['adj'] if self.R[n]['owner'] == o and o is not None and self.R[n]['kind'] != 'wild') if o is not None else sum(self.R[n]['level'] for n in r['adj'] if self.R[n]['npc'] == r['npc'] and r['npc'])
        m += 2 if hinter >= 7 else (1 if hinter >= 4 else 0)
        if self.headline == 'Trade Winds': m += 1
        return True, m


def _route_works(self, p, rname):
    r = self.R[rname]; o = r['owner']
    if o == p.pid: return 0
    if o is not None and o >= 0 and (self.at_war(p.pid, o) or r['mood'] <= 0): return 0
    if o is None and r['kind'] not in ('kingdom',): return 0
    rt = getattr(p, 'routes', {}).get(rname, {'mode': 'land'})
    ok, m = self.route_mod(p, rname, rt['mode'])
    if not ok:
        self.stats['route_blocked'] += 1; return 0
    if "Merchant Prince's Seal" in p.relics: m += 1
    if rt['mode'] == 'sea' and 'Chartered Company' in getattr(p, 'laws', []): m += 1
    if self.q.get('kit') and p.civ in ('Vantaro', 'Novgara', 'Zanjar'): m += 1   # merchant nations: every route pays a little more
    if self.q.get('kit2') and p.civ == 'Zanjar' and rt['mode'] == 'sea': m += 1    # Monsoon: the sea lanes are Zanjar's
    return max(1, self.q['works'][r['level']] + m)


def _sea_slots(self, p):
    used = sum(1 for rt in getattr(p, 'routes', {}).values() if rt['mode'] == 'sea')
    used = sum(1 for rt in getattr(p, 'routes', {}).values() if rt['mode'] == 'sea')
    return sum(r['level'] for r in self.owned(p.pid) if r['tag'] == 'Maritime' and r['seas']) - used


def _sign_route(self, p):
    if not hasattr(p, 'routes'): p.routes = {}
    if self.q.get('v3'):
        if not hasattr(p, 'routes_v3'): p.routes_v3 = {}
        orders = getattr(p, 'orders', [])
        if not any(self.R[o]['tag'] in ('Mercantile', 'Maritime', 'Capital') or any(self.R[n]['owner'] != p.pid for n in self.R[o]['adj']) for o in orders): return
        have = set(p.routes_v3)
    else:
        have = set(self.contracts_of(p.pid))
    for k in list(p.routes):
        if k not in have: del p.routes[k]
    if self.q.get('v3'):
        for k in list(p.routes_v3):
            r = self.R[k]
            if r['owner'] == p.pid or (r['owner'] is not None and r['owner'] >= 0 and self.at_war(p.pid, r['owner']) and self.wars[self.key(p.pid, r['owner'])]['kind'] == 'full'):
                del p.routes_v3[k]; p.routes.pop(k, None); self.stats['contracts_broken'] += 1
        have = set(p.routes_v3)
    cap = min(self.q['contract_cap'][p.focus] + (1 if p.civ == 'Vantaro' else 0),
              2 + sum(1 for r in self.owned(p.pid) if r['tag'] in ('Mercantile', 'Maritime')) + (1 if p.civ == 'Vantaro' else 0) + (1 if self.q['factions3'] and p.civ == 'Novgara' else 0))
    if len(have) >= cap: return
    cost = self.q['contract_cost_trade'] if (p.focus == 'trade' or p.civ == 'Vantaro') else self.q['contract_cost']
    if p.gold < cost + (0 if (p.focus == 'trade' or 'contracts' in p.qflags) else 4): return
    slots = self.sea_slots(p)
    best = None
    for rn, r in sorted(self.R.items()):
        if rn in have or r['owner'] == p.pid: continue
        is_cap = r['tag'] == 'Capital'
        if is_cap and (r['owner'] is None or r['owner'] < 0): continue
        o = r['owner']
        if o is not None:
            if o < 0 or self.at_war(p.pid, o) or self.get_rel(p.pid, o) < 4: continue
        elif not (r['kind'] == 'kingdom' and r['npc'] and self.get_rel(p.pid, r['npc']) >= 5): continue
        if self.contract_holders(rn) >= r['level']: continue
        opts = []
        if not is_cap:
            ok, m = self.route_mod(p, rn, 'land')
            if ok: opts.append((m, 'land'))
        if slots > 0:
            ok, m = self.route_mod(p, rn, 'sea')
            if ok: opts.append((m + 0.8, 'sea'))
        if not opts: continue
        m, mode = max(opts)
        v = r['level'] + m + self.rng.random()
        if self.q.get('v3c'):
            g = self.good(r); mine_g = set(self.main_goods(p))
            v += (2.0 if g and g not in mine_g else (-1.0 if g else 0))
        if best is None or v > best[0]: best = (v, rn, mode)
    if best:
        _, rn, mode = best
        p.gold -= cost
        if self.q.get('v3'): p.routes_v3[rn] = {'mode': mode}; self.est_add(p, 'Merchants', 1)
        else: p.discard.append('C:' + rn)
        p.routes[rn] = {'mode': mode}
        self.stats['contracts'] += 1; self.stats['route_' + mode] += 1; p.acts.add('gold:contract')
        o = self.R[rn]['owner']
        if o is not None: self.set_rel(p.pid, o, self.get_rel(p.pid, o) + 1)
        elif self.R[rn]['npc']: self.set_rel(p.pid, self.R[rn]['npc'], self.get_rel(p.pid, self.R[rn]['npc']) + 1)


def _reroute(self, p):
    """Gold action: switch a blocked route to the other mode for 1 Gold."""
    for rn, rt in sorted(getattr(p, 'routes', {}).items()):
        if p.gold < 1: return
        ok, _ = self.route_mod(p, rn, rt['mode'])
        if ok: continue
        other = 'sea' if rt['mode'] == 'land' else 'land'
        if other == 'sea' and self.sea_slots(p) <= 0: continue
        ok2, _ = self.route_mod(p, rn, other)
        if ok2:
            rt['mode'] = other; p.gold -= 1; self.stats['reroutes'] += 1


def _sea_route_income(self, p):
    n = 0
    for rn, rt in sorted(getattr(p, 'routes', {}).items()):
        if rt['mode'] != 'sea': continue
        ok, _ = self.route_mod(p, rn, 'sea')
        if not ok: self.stats['lanes_cut'] += 1; continue
        n += 1
        p.gold = min(self.q['gold_cap'], p.gold + 1)
        o = self.R[rn]['owner']
        if o is not None and o >= 0: q = self.players[o]; q.gold = min(self.q['gold_cap'], q.gold + 1)
    self.stats['lane_rounds'] += n
    return n


# ---- the Exchange
MARKET = {
    # name: (kind, base price)
    'Free Company Contract': ('card', 5), 'Government Stimulus': ('card', 6), 'Land Rights': ('card', 5), 'Foreign Loan': ('card', 1),
    'Arms Dealer': ('card', 4), 'Lobbyists': ('card', 3), 'Speculation': ('card', 3),
    'Gold Standard': ('law', 5), 'Central Bank': ('law', 6), 'Chartered Company': ('law', 5), 'Public Works Act': ('law', 5),
    'Ledger of the Grand Exchange': ('relic', 7), "Merchant Prince's Seal": ('relic', 8), 'Clockwork Ticker': ('relic', 6),
}
for _n, (_k, _c) in MARKET.items():
    if _k == 'card': FCARD[_n] = (_n, 'enc'); ECARDS[_n] = dict(rel={}, src=())
    if _k == 'law': FCARD[_n] = (_n, 'law')
LAWS = LAWS + ('Gold Standard', 'Central Bank', 'Chartered Company', 'Public Works Act')


def _exchange_refill(self):
    if not hasattr(self, 'exchange'): self.exchange = []
    for it in self.exchange: it['price'] = max(1 if MARKET[it['name']][1] <= 1 else 2, it['price'] - 1)
    names = [it['name'] for it in self.exchange]
    pool = [n for n in MARKET if n not in names]
    while len(self.exchange) < self.q['exchange_size'] and pool:
        n = self.rng.choice(pool); pool.remove(n)
        self.exchange.append(dict(name=n, price=MARKET[n][1]))


def _market_value(self, p, name):
    k = MARKET[name][0]; L = self.rounds_left(); f = p.focus
    if k == 'relic':
        if name in p.relics: return -9
        return {'Ledger of the Grand Exchange': 0.5 * p.cnt['sells'] / max(1, self.turn) * L, "Merchant Prince's Seal": 0.12 * L * len(getattr(p, 'routes', {})),
                'Clockwork Ticker': 0.35 * L}[name]
    if k == 'law':
        have = set(getattr(p, 'laws', [])) | {c[2:] for c in self.all_cards(p) if c.startswith('F:')}
        if name in have: return -9
        return self.law_value(p, name)
    if any(c == 'F:' + name for c in self.all_cards(p)): return -9
    plays = max(1.0, L / 6.0)
    v = {'Free Company Contract': 4.5 if f == 'war' else 2.5, 'Government Stimulus': 4.0, 'Land Rights': 4.0, 'Foreign Loan': 2.0 - 0.5 * plays,
         'Arms Dealer': 3.5 if f == 'war' else 2.0, 'Lobbyists': 2.5, 'Speculation': 1.0}[name]
    return v * min(2.5, plays) * 0.6 if name != 'Foreign Loan' else v


def _exchange_buy(self, p):
    if not self.q.get('v22'): return
    if self.turn != getattr(self, '_ex_turn', -1):
        self._ex_turn = self.turn; self.exchange_refill()
    bought = 0
    for it in sorted(self.exchange, key=lambda it: -(self.market_value(p, it['name']) - 0.4 * it['price'])):
        if bought >= self.q['exchange_buys']: break
        v = self.market_value(p, it['name']) - 0.4 * it['price']
        if v <= 0.3 or p.gold < it['price'] + 2: continue
        p.gold -= it['price']; bought += 1; self.exchange.remove(it)
        self.stats['ex_buys'] += 1; self.stats['ex_gold'] += it['price']; self.stats['buy_' + it['name']] += 1
        k = MARKET[it['name']][0]
        if k == 'relic': p.relics.append(it['name'])
        else: p.discard.append('F:' + it['name'])
        if it['name'] == 'Foreign Loan': pass


_old_ecard_value = Game8.ecard_value
def _ecv22(self, p, name, left):
    if name in MARKET:
        return {'Free Company Contract': 4.5, 'Government Stimulus': 4.5 if any(r['level'] < 3 for r in self.owned(p.pid)) else 0.5,
                'Land Rights': 4.0 if self.settle_target(p) else 0.3, 'Foreign Loan': 4.0, 'Arms Dealer': 3.5, 'Lobbyists': 3.0,
                'Speculation': 2.0 if p.gold >= 4 else 0}.get(name, 1)
    return _old_ecard_value(self, p, name, left)
Game8.ecard_value = _ecv22

_old_ecard_play = Game8.ecard_play
def _ecp22(self, p, c):
    name = c[2:]
    if name not in MARKET: return _old_ecard_play(self, p, c)
    self.stats['ecard_plays'] += 1; self.stats['play_' + name] += 1; p.acts.add('use:market'); gc = self.q['gold_cap']
    if name == 'Free Company Contract':
        a = self.legend_army(p)
        if a: a['units'] += [dict(t='Conscripts', hp=10.0) for _ in range(3)]
        p.banish = c
    elif name == 'Government Stimulus':
        rs = [r for r in self.owned(p.pid) if r['level'] < 3]
        if rs: max(rs, key=lambda r: (r['tag'] in ('Industrial', 'Mercantile'), -r['level']))['level'] += 1
        p.banish = c
    elif name == 'Land Rights':
        t = self.settle_target(p)
        if t: self.take(p, t, 'annex'); p.discovery += 0
        p.banish = c
    elif name == 'Foreign Loan':
        p.gold = min(gc, p.gold + 8); p.discard += ['F:Debt Due']; p.banish = c
    elif name == 'Arms Dealer':
        a = self.best_army(p) or self.legend_army(p)
        if a: a['units'] += [dict(t='Artillery', hp=10.0), dict(t='Uhlans', hp=10.0)]
    elif name == 'Lobbyists':
        ks = [k for k in self.near_cs(p) | set(self.world['gps']) if self.npc_alive(k) and self.get_rel(p.pid, k) < 9]
        if ks: k = max(sorted(ks), key=lambda k: self.get_rel(p.pid, k)); self.set_rel(p.pid, k, self.get_rel(p.pid, k) + 2)
        p.infl = min(self.q['infl_cap'], p.infl + 1)
    elif name == 'Speculation':
        stake = min(4, p.gold); p.gold -= stake
        if self.rng.random() < 0.5: p.gold = min(gc, p.gold + 2 * stake + 2); self.stats['spec_win'] += 1
Game8.ecard_play = _ecp22

_old_law_value = Game8.law_value
def _lv22(self, p, name, in_hand=False):
    if name in ('Gold Standard', 'Central Bank', 'Chartered Company', 'Public Works Act'):
        L = getattr(p, 'laws', [])
        if name in L: return -5
        v = {'Gold Standard': 1 + 0.4 * p.cnt['sells'], 'Central Bank': 3.0, 'Chartered Company': 1 + 1.2 * sum(1 for rt in getattr(p, 'routes', {}).values() if rt['mode'] == 'sea'),
             'Public Works Act': 2.5 if p.focus == 'build' else 1.5}[name]
        return v - (1.0 if len(L) >= 2 else 0)
    return _old_law_value(self, p, name, in_hand)
Game8.law_value = _lv22

_old_laws_round = Game8.laws_round
def _lr22(self, p):
    _old_laws_round(self, p)
    L = getattr(p, 'laws', [])
    if 'Central Bank' in L: p.gold = min(self.q['gold_cap'] + 5, p.gold + 1); p.infl = max(0, p.infl - (1 if self.turn % 2 == 0 else 0))
    if 'Gold Standard' in L and self.turn % 3 == 0: p.infl = max(0, p.infl - 1)
    if 'Public Works Act' in L: p.lvl_disc = max(p.lvl_disc, 1); p.gold = max(0, p.gold - 1)
    if 'Chartered Company' in L and self.turn % 3 == 0:
        ks = [self.R[rn]['npc'] for rn, rt in getattr(p, 'routes', {}).items() if rt['mode'] == 'sea' and self.R[rn]['npc'] in self.world['minors']]
        for k in set(ks): self.set_rel(p.pid, k, self.get_rel(p.pid, k) - 1)
    if 'Clockwork Ticker' in p.relics: p.gold = min(self.q['gold_cap'], p.gold + 1)
Game8.laws_round = _lr22

Game8.land_path = _land_path; Game8.hostile_zone = _hostile_zone; Game8.sea_path = _sea_path; Game8.route_mod = _route_mod
Game8.route_works = _route_works; Game8.sea_slots = _sea_slots; Game8.sign_route = _sign_route; Game8.reroute = _reroute
Game8.sea_route_income = _sea_route_income; Game8.exchange_refill = _exchange_refill; Game8.market_value = _market_value; Game8.exchange_buy = _exchange_buy


# ============ v0.3 test: action-point pool, passive regions, region orders, estates
ESTATES = {'Clergy': ('Pious',), 'Industry': ('Industrial',), 'Nobility': ('Rural',), 'Merchants': ('Mercantile', 'Maritime'),
           'Academy': ('Academic',), 'Army': ('Frontier', 'Martial'), 'Crown': ('Capital',)}
EST_OF_TAG = {t: e for e, ts in ESTATES.items() for t in ts}
EST_CARDS = {
    'Clergy': ['Concordat', "Mystic's Vision", 'Lost Library', 'Fey Ambassador'],
    'Industry': ['Government Stimulus', 'Cogwork Workshop', 'Public Works Act', 'Secular Charter'],
    'Nobility': ['Land Rights', 'Martial Law', 'Police State', 'War Bonds'],
    'Merchants': ['Gold Standard', 'Free Trade Act', 'Lobbyists', 'Central Bank', 'Chartered Company'],
    'Academy': ['Folded Hour', 'Reform Act', 'Arcane Licensing Act', 'Lost Library'],
    'Army': ['Conscription Act', 'Nationalism', 'Arms Dealer', 'Free Company Contract'],
    'Crown': ['Opera Craze', 'Propaganda Ministry', 'Grand Exposition', 'Broadsheet Engine'],
}
FCARD['Grievance'] = ('Grievance', 'enc'); ECARDS['Grievance'] = dict(rel={}, src=())


def _est_add(self, p, e, v):
    if not hasattr(p, 'est_round'): p.est_round = collections.Counter(); p.est = collections.Counter()
    p.est_round[e] += v


def _settle_from(self, p, regs):
    best = None
    for o in regs:
        for n in sorted(self.R[o]['adj']):
            r = self.R[n]
            if r['owner'] is None and r['kind'] == 'wild':
                v = self.rng.random() + (1 if r.get('far') else 0)
                if best is None or v > best[0]: best = (v, n)
    if best: return best[1]
    if self.q['fleets'] and any(self.R[o]['tag'] == 'Maritime' for o in regs):
        t = self.settle_target(p)
        if t and not (self.R[t]['adj'] & {r['name'] for r in self.owned(p.pid)}): return t
    return None


def _passive_works(self, p):
    W = sum(self.works(p, r['name']) for r in self.owned(p.pid) if r['mood'] > 0) * self.q['passive_frac']
    rw = 0
    for rn, rt in sorted(getattr(p, 'routes_v3', {}).items()):
        w = self.route_works(p, rn)
        if w > 0:
            rw += w; self.stats['route_rounds'] += 1
            o = self.R[rn]['owner']
            if o is not None and o >= 0:
                q = self.players[o]; g = self.good(self.R[rn])
                q.gold = min(self.q['gold_cap'], q.gold + (self.price[g] if g else 2) * self.q['route_frac'])
    return W + rw * self.q['route_frac'] * 2


def _order_value(self, p, c, W):
    r = self.R[c]; v = 1.5 + W / 5.0
    if r['level'] < 3 and W >= self.q['levelup_cost'][r['level']] - p.lvl_disc: v += 2.5
    if any(self.R[n]['owner'] is None and self.R[n]['kind'] == 'wild' for n in r['adj']): v += 2.0 if p.focus in ('explore', 'build') else 1.2
    if (globals()['UNITS_AT']).get(r['rtype']) and (self.in_conflict(p) or p.focus == 'war'): v += 1.5
    if r['tag'] in ('Mercantile', 'Maritime') and p.gold >= 5: v += 1.2
    if self.threat(p) > 0 and 'Fortifications' not in r['imps']: v += 0.8
    return v


def _play_v3(self, p):
    if not hasattr(p, 'est'): p.est = collections.Counter(); p.est_round = collections.Counter()
    W = self.passive_works(p); bonus = collections.Counter()
    pool = p.tok['C'] + p.tok['G'] + p.tok['D']
    reserve = min(pool, 1 if self.ch_targets(p) else 0)
    energy = pool - reserve; e0 = energy
    p.tok['C'] = 0; p.tok['G'] = 0; p.tok['D'] = reserve
    used = []; orders = []
    while energy > 0:
        best = None
        for c in p.hand:
            if c in used: continue
            if c.startswith('F:'): opts = [(self.fcard_value(p, c, energy - 1), 'fcard')]
            elif c == 'District': opts = [(1.5, 'works')]
            elif c in PICKS: opts = [(PICKS[c]['w'] * 1.5 + 0.5, 'pick')]
            elif c.startswith('C:'): opts = []
            elif c in self.R and self.R[c]['owner'] == p.pid:
                opts = [(self.order_value(p, c, W), 'order')]
                g = self.good(self.R[c])
                if self.q['market'] and g:
                    gold = self.price[g] + self.R[c]['level'] - 1 + self.sale_bonus(p, g)
                    opts.append((gold / (self.q['sell_mult'][p.focus] * (0.75 if p.gold < 3 else 1.0)), 'sell'))
                sv = self.sig_value(p, c, energy - 1)
                if sv is not None: opts.append((sv, 'sig'))
            else: opts = []
            for v, m in opts:
                if best is None or v > best[0]: best = (v, m, c)
        if best is None or best[0] < 0.5: break
        v, m, c = best
        used.append(c); energy -= 1
        self.stats['v3_' + m] += 1
        if m == 'works': W += 1
        elif m == 'pick': bonus[PICKS[c]['cat']] += PICKS[c]['w']
        elif m == 'fcard': self.do_fcard(p, c)
        else:
            r = self.R[c]
            e = self.est_of(p, r['tag']) if self.q.get('v3c') else EST_OF_TAG.get(r['tag'])
            if e: self.est_add(p, e, 1)
            if m == 'order':
                orders.append(c)
            elif m == 'sell':
                g = self.good(r); gold = self.price[g] + r['level'] - 1 + self.sale_bonus(p, g)
                p.gold = min(self.q['gold_cap'], p.gold + gold); p.market_gold += gold
                if not (self.q['factions3'] and p.civ == 'Zanjar'): self.price[g] = max(self.q['price_min'], self.price[g] - 1)
                self.stats['sales'] += 1; self.stats['sale_gold'] += gold; p.cnt['sells'] += 1; p.acts.add('use:sell')
            else:
                self.do_sig(p, c)
            self.card_bonus(p, c)
            self.strain(p, r)
    p.orders = orders
    p.tok['D'] += energy
    self.stats['council_used'] += e0 - energy
    # fortify ordered regions under threat
    if self.threat(p) > 0:
        for o in orders:
            r = self.R[o]
            if 'Fortifications' not in r['imps'] and W >= 3:
                r['imps'].append('Fortifications'); W -= 3; self.stats['v3_fortify'] += 1; break
    self.spend(p, W, orders, bonus)


def _est_round_end(self, p):
    if not hasattr(p, 'est'): p.est = collections.Counter(); p.est_round = collections.Counter()
    present = {EST_OF_TAG.get(r['tag']) for r in self.owned(p.pid)} - {None}
    full = any(self.at_war(p.pid, q) and self.wars[self.key(p.pid, q)]['kind'] == 'full' for q in range(self.n) if q != p.pid)
    war = any(self.at_war(p.pid, q) for q in range(self.n) if q != p.pid)
    if war: self.est_add(p, 'Army', 0.0)
    if full: self.est_add(p, 'Merchants', -1)
    if 'pious' in self.grudges(p.pid): self.est_add(p, 'Clergy', -1)
    rnd = p.est_round
    for e in present:
        if rnd[e] <= 0: rnd[e] -= 0.5
    for e in ESTATES:
        p.est[e] = p.est[e] * self.q['est_decay'] + rnd[e]
    # offer from the estate pleased most this round
    pos = [e for e in ESTATES if rnd[e] > 0]
    if pos:
        top = max(pos, key=lambda e: (rnd[e], self.rng.random()))
        have = set(getattr(p, 'laws', [])) | {c[2:] for c in self.all_cards(p) if c.startswith('F:')}
        pool = [x for x in EST_CARDS[top] if x not in have]
        if pool:
            offer = self.rng.sample(pool, min(self.q['adv_offer'], len(pool)))
            def val(x):
                if x in LAWS: return self.law_value(p, x)
                if x in MARKET: return self.market_value(p, x)
                return self.ecard_value(p, x, 2)
            pick = max(offer, key=val)
            if val(pick) > 0.3:
                p.discard.append('F:' + pick); self.stats['est_cards'] += 1; self.stats['est_from_' + top] += 1
                if not hasattr(p, 'adv'): p.adv = collections.Counter()
                if pick not in LAWS: p.adv[pick] += 1
    # grievance from the most aggrieved estate
    if not hasattr(p, 'griev'): p.griev = []
    low = [e for e in present if p.est[e] <= self.q['griev_at'] and e not in p.griev]
    if low:
        e = min(low, key=lambda e: p.est[e]); p.griev.append(e); p.discard.append('F:Grievance'); self.stats['grievances'] += 1; self.stats['griev_' + e] += 1
    p.est_round = collections.Counter()


_old_ecv3 = Game8.ecard_value
def _ecv3(self, p, name, left):
    if name == 'Grievance': return 4.5
    return _old_ecv3(self, p, name, left)
Game8.ecard_value = _ecv3

_old_ecp3 = Game8.ecard_play
def _ecp3(self, p, c):
    name = c[2:]
    if name == 'Grievance':
        p.banish = c; self.stats['grievances_resolved'] += 1
        if getattr(p, 'griev', []):
            e = p.griev.pop(0); p.est[e] += 3
        return
    r = _old_ecp3(self, p, c)
    if self.q.get('v3') and getattr(p, 'adv', None) and p.adv[name] > 0 and not getattr(p, 'banish', None):
        p.adv[name] -= 1; p.banish = c; self.stats['adv_used'] += 1
    return r
Game8.ecard_play = _ecp3

_old_upk3 = Game8.upkeep
def _upk3(self, p):
    r = _old_upk3(self, p)
    if self.q.get('v3'):
        self.est_round_end(p)
        self.stats['deck_size_sum'] += len(self.all_cards(p)); self.stats['deck_size_n'] += 1
    return r
Game8.upkeep = _upk3

Game8.est_add = _est_add; Game8.settle_from = _settle_from; Game8.passive_works = _passive_works; Game8.order_value = _order_value
Game8.play_v3 = _play_v3; Game8.est_round_end = _est_round_end


# ============ v0.3 test, part 2: abolishable estates, regional grievances, comparative advantage, organic diplomacy
ABOLISH = {'Disestablishment': ('Clergy',), 'Land Expropriation': ('Nobility',), 'Nationalization': ('Merchants', 'Industry')}
DIPLO = ('Press Campaign', 'Sow Discord', 'Trade Treaty', 'Embargo', 'Border Incident', 'Missionaries')
for _n in list(ABOLISH) + list(DIPLO):
    FCARD[_n] = (_n, 'enc'); ECARDS[_n] = dict(rel={}, src=())
EST_CARDS_B = {
    'Clergy': ['Concordat', "Mystic's Vision", 'Missionaries', 'Lost Library'],
    'Industry': ['Government Stimulus', 'Cogwork Workshop', 'Public Works Act', 'Land Expropriation'],
    'Nobility': ['Land Rights', 'Martial Law', 'Police State', 'War Bonds'],
    'Merchants': ['Trade Treaty', 'Embargo', 'Free Trade Act', 'Gold Standard', 'Central Bank'],
    'Academy': ['Folded Hour', 'Reform Act', 'Disestablishment', 'Sow Discord'],
    'Army': ['Conscription Act', 'Nationalism', 'Border Incident', 'Free Company Contract', 'Nationalization'],
    'Crown': ['Press Campaign', 'Propaganda Ministry', 'Grand Exposition', 'Disestablishment', 'Sow Discord'],
}


def _access(self, p):
    acc = {self.good(r) for r in self.owned(p.pid) if self.good(r)}
    for rn in getattr(p, 'routes_v3', {}):
        g = self.good(self.R[rn])
        if g and self.route_works(p, rn) > 0: acc.add(g)
    return acc


def _nudge(self, a, b, d):
    """Fractional drift of relation a<->b (sentiment)."""
    if not hasattr(self, 'sent'): self.sent = collections.Counter()
    k = (a, b) if str(a) < str(b) else (b, a)
    self.sent[k] += d
    while self.sent[k] >= 1: self.sent[k] -= 1; self.set_rel(a, b, self.get_rel(a, b) + 1); self.stats['drift_up'] += 1
    while self.sent[k] <= -1: self.sent[k] += 1; self.set_rel(a, b, self.get_rel(a, b) - 1); self.stats['drift_down'] += 1


def _main_goods(self, p):
    return collections.Counter(self.good(r) for r in self.owned(p.pid) if self.good(r))


def _passive_works_b(self, p):
    if not self.q.get('v3b'): return _passive_works(self, p)
    rmult = {}
    if 'Nobility' in getattr(p, 'abolished', set()): rmult['Rural'] = 1
    if 'Industry' in getattr(p, 'abolished', set()): rmult['Industrial'] = 1
    tb = getattr(p, 'tb', None)
    if tb:
        for (kind, tag), x in tb.items():
            if kind == 'tag_out': rmult[tag] = rmult.get(tag, 0) + x
    W = sum(self.works(p, r['name']) + rmult.get(r['tag'], 0) for r in self.owned(p.pid) if r['mood'] > 0) * self.q['passive_frac'] * self.q.get('fac_mult', {}).get(p.civ, 1.0) * (1 + (tb[('works_mult', None)] if tb else 0))
    if getattr(p, 'strike', -1) == self.turn: W *= 0.5
    mine = set(self.main_goods(p)); rw = 0
    my_export = self.main_goods(p).most_common(1)[0][0] if mine else None
    for rn in sorted(getattr(p, 'routes_v3', {})):
        w = self.route_works(p, rn)
        if w <= 0: continue
        r = self.R[rn]; g = self.good(r); o = r['owner']
        adv = 1 if (g and g not in mine) else (-1 if g else 0)
        if 'Merchants' in getattr(p, 'abolished', set()): adv -= 1
        emb = getattr(self, 'embargo', {}).get(o)
        if emb and emb[1] >= self.turn and emb[0] != p.pid: adv -= 1
        w = max(0, w + adv); rw += w; self.stats['route_rounds'] += 1; self.stats['route_adv_' + str(adv)] += 1
        if o is not None and o >= 0:
            q = self.players[o]
            theirs = set(self.main_goods(q))
            share = 1.0 if (my_export and my_export not in theirs) else 0.5
            q.gold = min(self.q['gold_cap'], q.gold + (self.price[g] if g else 2) * self.q['route_frac'] * share)
            self.nudge(p.pid, o, self.q['drift_route'] * (1.0 if share == 1.0 and adv >= 0 else 0.4))
        elif r['npc']:
            self.nudge(p.pid, r['npc'], self.q['drift_route'])
    return W + rw * self.q['route_frac'] * 2


def _border_drift(self, p):
    mine = {r['name'] for r in self.owned(p.pid)}
    for q in range(self.n):
        if q <= p.pid: continue
        theirs = {r['name'] for r in self.owned(q)}
        if not any(self.R[m]['adj'] & theirs for m in mine): continue
        armed = any(a['units'] and a['reg'] in mine | theirs and (self.R[a['reg']]['adj'] & (theirs if a['owner'] == p.pid else mine)) for a in self.armies if a['owner'] in (p.pid, q))
        if armed: self.nudge(p.pid, q, -self.q['border_tension'])
    for k, until in list(getattr(p, 'missions_drift', {}).items()):
        if until >= self.turn: self.nudge(p.pid, k, self.q['drift_route'])


def _est_round_end_b(self, p):
    if not self.q.get('v3b'): return _est_round_end(self, p)
    if not hasattr(p, 'est'): p.est = collections.Counter(); p.est_round = collections.Counter()
    ab = getattr(p, 'abolished', set())
    present = ({EST_OF_TAG.get(r['tag']) for r in self.owned(p.pid)} - {None}) - ab
    full = any(self.at_war(p.pid, q) and self.wars[self.key(p.pid, q)]['kind'] == 'full' for q in range(self.n) if q != p.pid)
    if full: self.est_add(p, 'Merchants', -1)
    if 'pious' in self.grudges(p.pid): self.est_add(p, 'Clergy', -1)
    rnd = p.est_round
    for e in present:
        if rnd[e] <= 0: rnd[e] -= 0.5
    for e in ESTATES:
        if e in ab: p.est[e] = 0; continue
        p.est[e] = p.est[e] * self.q['est_decay'] + rnd[e]
    pos = [e for e in ESTATES if rnd[e] > 0 and e not in ab]
    if pos:
        top = max(pos, key=lambda e: (rnd[e], self.rng.random()))
        have = set(getattr(p, 'laws', [])) | {c[2:] for c in self.all_cards(p) if c.startswith('F:')}
        pool = [x for x in EST_CARDS_B[top] if x not in have and not (x in ABOLISH and set(ABOLISH[x]) <= ab)]
        if pool:
            offer = self.rng.sample(pool, min(self.q['adv_offer'], len(pool)))
            def val(x):
                if x in LAWS: return self.law_value(p, x)
                if x in MARKET: return self.market_value(p, x)
                return self.ecard_value(p, x, 2)
            pick = max(offer, key=val)
            if val(pick) > 0.3:
                p.discard.append('F:' + pick); self.stats['est_cards'] += 1; self.stats['est_from_' + top] += 1
                if not hasattr(p, 'adv'): p.adv = collections.Counter()
                if pick not in LAWS: p.adv[pick] += 1
    # grievances strike regions; rarely the whole nation
    if not hasattr(p, 'griev_count'): p.griev_count = collections.Counter()
    for e in sorted(present):
        if p.est[e] > self.q['griev_at']: continue
        p.griev_count[e] += 1; self.stats['griev_' + e] += 1; self.stats['grievances'] += 1
        p.est[e] += 2
        if self.rng.random() < self.q['crisis_chance']:
            self.stats['crisis_' + e] += 1
            if e == 'Clergy':
                for k in self.near_cs(p):
                    if self.world['minors'][k]['pers'] == 'pious': self.set_rel(p.pid, k, self.get_rel(p.pid, k) - 2)
            elif e == 'Merchants': p.gold = max(0, p.gold - 4)
            elif e == 'Army':
                for a in self.armies_of(p.pid): a['morale'] = max(1, a['morale'] - 2)
            elif e == 'Industry': p.strike = self.turn + 1
            elif e == 'Crown': p.prestige = max(0, p.prestige - 2)
            else:
                for r in self.owned(p.pid):
                    if EST_OF_TAG.get(r['tag']) == e: r['mood'] = 0
        else:
            rs = [r for r in self.owned(p.pid) if EST_OF_TAG.get(r['tag']) == e and r['mood'] > 0]
            if rs: self.rng.choice(rs)['mood'] = 0; self.stats['griev_regional'] += 1
    p.est_round = collections.Counter()
    self.border_drift(p)


_old_ecv3b = Game8.ecard_value
def _ecv3b(self, p, name, left):
    if name in ABOLISH:
        es = ABOLISH[name]; gc = sum(getattr(p, 'griev_count', collections.Counter())[e] for e in es)
        if set(es) <= getattr(p, 'abolished', set()): return -5
        return 1.0 + 2.0 * gc - (2 if 'Merchants' in es and p.focus == 'trade' else 0)
    if name in DIPLO:
        foes = [q for q in range(self.n) if q != p.pid]
        lowrel = min((self.get_rel(p.pid, q) for q in foes), default=5)
        return {'Press Campaign': 3.5 if (p.focus == 'war' or lowrel <= 4) else 1.0, 'Sow Discord': 2.5, 'Trade Treaty': 3.5,
                'Embargo': 2.0, 'Border Incident': 3.0 if p.focus == 'war' else 0.5, 'Missionaries': 2.5}[name]
    return _old_ecv3b(self, p, name, left)
Game8.ecard_value = _ecv3b

_old_ecp3b = Game8.ecard_play
def _ecp3b(self, p, c):
    name = c[2:]
    if name not in ABOLISH and name not in DIPLO: return _old_ecp3b(self, p, c)
    self.stats['ecard_plays'] += 1; self.stats['play_' + name] += 1; p.banish = c
    others = [q for q in range(self.n) if q != p.pid]
    if name in ABOLISH:
        if not hasattr(p, 'abolished'): p.abolished = set()
        for e in ABOLISH[name]:
            p.abolished.add(e); self.stats['abolish_' + e] += 1
            for r in self.owned(p.pid):
                if EST_OF_TAG.get(r['tag']) == e: r['mood'] = 0
        if name == 'Disestablishment':
            for k in self.near_cs(p):
                if self.world['minors'][k]['pers'] == 'pious': self.set_rel(p.pid, k, self.get_rel(p.pid, k) - 2)
    elif name == 'Press Campaign':
        q = min(others, key=lambda q: (self.get_rel(p.pid, q), self.players[q].vp * -1))
        self.nudge(p.pid, q, -2)
    elif name == 'Sow Discord':
        lead = max(others, key=lambda q: self.players[q].vp)
        rest = [q for q in others if q != lead]
        if rest:
            q2 = max(rest, key=lambda q: self.players[q].vp); self.nudge(lead, q2, -2)
    elif name == 'Trade Treaty':
        p.gold += self.q['contract_cost']; o0 = getattr(p, 'orders', []); p.orders = o0 + [r['name'] for r in self.owned(p.pid)][:3]
        self.sign_route(p); p.orders = o0
    elif name == 'Embargo':
        lead = max(others, key=lambda q: self.players[q].vp)
        if not hasattr(self, 'embargo'): self.embargo = {}
        self.embargo[lead] = (p.pid, self.turn + 3); self.nudge(p.pid, lead, -1)
    elif name == 'Border Incident':
        q = min(others, key=lambda q: self.get_rel(p.pid, q)); self.nudge(p.pid, q, -2); self.est_add(p, 'Army', 2)
    elif name == 'Missionaries':
        ks = [k for k in self.near_cs(p) if self.world['minors'][k]['pers'] == 'pious'] or sorted(self.near_cs(p))
        if ks:
            if not hasattr(p, 'missions_drift'): p.missions_drift = {}
            p.missions_drift[ks[0]] = self.turn + 4
Game8.ecard_play = _ecp3b

_old_grudges3b = Game8.grudges
def _grudges3b(self, pid):
    g = _old_grudges3b(self, pid)
    if 'Clergy' in getattr(self.players[pid], 'abolished', set()): g.discard('pious')
    return g
Game8.grudges = _grudges3b

Game8.access = _access; Game8.nudge = _nudge; Game8.main_goods = _main_goods; Game8.passive_works = _passive_works_b
Game8.border_drift = _border_drift; Game8.est_round_end = _est_round_end_b


# ============ v0.3 test, part 3: estates per faction, tiered overlapping card pools, defection, gold sinks
ESTATES9 = ('Crown', 'Clergy', 'Nobility', 'Merchants', 'Industrialists', 'Workers', 'Academy', 'Army', 'Admiralty')
FACTION_ESTATES = {
    'Kesselmark': ('Crown', 'Industrialists', 'Workers', 'Army', 'Merchants'),
    'Vantaro': ('Merchants', 'Admiralty', 'Crown', 'Academy', 'Clergy'),
    'Ambara': ('Clergy', 'Nobility', 'Crown', 'Merchants', 'Army'),
    'Kaisen': ('Crown', 'Army', 'Nobility', 'Clergy', 'Industrialists'),
    'Qolla': ('Workers', 'Industrialists', 'Army', 'Academy', 'Clergy'),
    'Vellaine': ('Crown', 'Nobility', 'Clergy', 'Merchants', 'Academy'),
    'Albis': ('Merchants', 'Army', 'Academy', 'Workers', 'Clergy'),
    'Hanlin': ('Crown', 'Academy', 'Industrialists', 'Merchants', 'Nobility'),
    'Tavaru': ('Admiralty', 'Merchants', 'Clergy', 'Crown', 'Academy'),
    'Zaporova': ('Army', 'Nobility', 'Workers', 'Clergy', 'Merchants'),
    'Pashar': ('Crown', 'Clergy', 'Merchants', 'Nobility', 'Army'),
    'Novgara': ('Merchants', 'Workers', 'Clergy', 'Academy', 'Admiralty'),
    'Morwen': ('Admiralty', 'Merchants', 'Crown', 'Nobility', 'Workers'),
    'Zanjar': ('Merchants', 'Admiralty', 'Crown', 'Clergy', 'Academy'),
    'Tarkhan': ('Army', 'Nobility', 'Crown', 'Clergy', 'Merchants'),
    'Columbra': ('Industrialists', 'Academy', 'Merchants', 'Workers', 'Army'),
}
TAG_ESTATES = {'Pious': ('Clergy', 'Crown'), 'Rural': ('Nobility', 'Workers', 'Crown'), 'Mercantile': ('Merchants', 'Crown'),
               'Maritime': ('Admiralty', 'Merchants', 'Crown'), 'Industrial': ('Industrialists', 'Workers', 'Crown'),
               'Academic': ('Academy', 'Crown'), 'Frontier': ('Army', 'Nobility', 'Crown'), 'Martial': ('Army', 'Nobility', 'Crown'),
               'Capital': ('Crown', 'Workers', 'Merchants')}
# card -> (tier, estates that can offer it)
CARD_POOL = {
    'Trade Treaty': (1, ('Merchants', 'Admiralty', 'Crown')), 'Press Campaign': (2, ('Crown', 'Army', 'Workers')),
    'Missionaries': (1, ('Clergy', 'Crown')), 'Cultural Exchange': (1, ('Academy', 'Crown', 'Merchants')),
    'Border Incident': (2, ('Army', 'Nobility')), 'Land Rights': (1, ('Nobility', 'Crown')),
    'Government Stimulus': (1, ('Industrialists', 'Workers', 'Crown')), 'Lobbyists': (1, ('Merchants', 'Nobility')),
    'Arms Dealer': (1, ('Army', 'Industrialists', 'Merchants')), 'Folded Hour': (1, ('Academy', 'Industrialists')),
    'Lost Library': (1, ('Academy', 'Clergy')), "Mystic's Vision": (1, ('Clergy', 'Academy')),
    'Opera Craze': (1, ('Crown', 'Workers', 'Merchants')), 'Grand Exposition': (1, ('Industrialists', 'Merchants', 'Academy')),
    'Cogwork Workshop': (1, ('Industrialists', 'Academy', 'Workers')), 'Free Company Contract': (1, ('Army', 'Merchants', 'Admiralty')),
    'Conscription Act': (1, ('Army', 'Nobility', 'Workers')), 'Free Trade Act': (1, ('Merchants', 'Admiralty')),
    'Concordat': (1, ('Clergy', 'Crown', 'Nobility')), 'Secular Charter': (1, ('Academy', 'Industrialists', 'Workers')),
    'Public Works Act': (1, ('Industrialists', 'Workers', 'Crown')),
    'Embargo': (2, ('Merchants', 'Admiralty')), 'Sow Discord': (2, ('Crown', 'Academy')), 'Excommunication': (2, ('Clergy',)),
    'Royal Marriage': (2, ('Crown', 'Nobility')), 'Military Mission': (2, ('Army', 'Admiralty')),
    'Revolutionary Agitation': (2, ('Workers', 'Academy')), 'Nationalism': (2, ('Army', 'Crown', 'Workers')),
    'Propaganda Ministry': (2, ('Crown', 'Workers')), 'Police State': (2, ('Crown', 'Nobility', 'Army')),
    'War Bonds': (2, ('Merchants', 'Crown', 'Nobility')), 'Gold Standard': (2, ('Merchants',)), 'Central Bank': (2, ('Merchants', 'Crown')),
    'Chartered Company': (2, ('Merchants', 'Admiralty')), 'Reform Act': (2, ('Workers', 'Academy', 'Merchants')),
    'Arcane Licensing Act': (2, ('Academy', 'Merchants')),
    'Crusade Call': (3, ('Clergy', 'Crown')), 'Dynastic Claim': (3, ('Crown', 'Nobility')), 'Martial Law': (3, ('Army', 'Crown')),
}
DIPLO2 = ('Excommunication', 'Crusade Call', 'Royal Marriage', 'Dynastic Claim', 'Military Mission', 'Cultural Exchange', 'Revolutionary Agitation')
for _n in DIPLO2:
    FCARD[_n] = (_n, 'enc'); ECARDS[_n] = dict(rel={}, src=())


def _est_set(self, p):
    return set(FACTION_ESTATES.get(p.civ, ('Crown', 'Merchants', 'Army', 'Clergy', 'Nobility')))


def _est_of(self, p, tag):
    es = self.est_set(p)
    for e in TAG_ESTATES.get(tag, ('Crown',)):
        if e in es: return e
    return None


def _tier(self, p, e):
    st = getattr(p, 'stand', collections.Counter())[e]
    return 1 + (st >= self.q['tier_at'][0]) + (st >= self.q['tier_at'][1])


def _drift_tick(self, p):
    for (kind, tgt), (until, d) in list(getattr(p, 'drifts', {}).items()):
        if until < self.turn: del p.drifts[(kind, tgt)]; continue
        self.nudge(p.pid, tgt, d)


def _add_drift(self, p, tgt, rounds, d):
    if not hasattr(p, 'drifts'): p.drifts = {}
    p.drifts[('d', tgt)] = (self.turn + rounds, d)


def _expose(self, p, victims):
    if self.rng.random() < self.q['expose_chance']:
        self.stats['propaganda_exposed'] += 1
        for q in victims: self.nudge(p.pid, q, -1)
        return True
    return False


def _region_feelings(self, p):
    """Foreign player regions warm to p through trade and neglect; very warm ones in Unrest defect."""
    if not hasattr(self, 'rfeel'): self.rfeel = collections.Counter()
    mine = {r['name'] for r in self.owned(p.pid)}
    routes = set(getattr(p, 'routes_v3', {}))
    for rn, r in sorted(self.R.items()):
        o = r['owner']
        if o is None or o < 0 or o == p.pid or r['kind'] == 'capital': continue
        k = (rn, p.pid)
        g = 0.0
        if rn in routes and self.route_works(p, rn) > 0: g += 0.5
        if r['adj'] & mine:
            g += 0.15 if self.get_rel(p.pid, o) >= 5 else 0
            if r['mood'] <= 0: g += 0.3
        if self.at_war(p.pid, o): g -= 1.0
        self.rfeel[k] = self.rfeel[k] * 0.85 + g
        if self.rfeel[k] >= self.q['defect_at'] and r['mood'] <= 0 and r['adj'] & mine and not self.at_war(p.pid, o):
            self.take(p, rn, 'annex'); self.rfeel[k] = 0
            self.stats['defections'] += 1
            q = self.players[o]
            self.set_rel(p.pid, o, min(self.get_rel(p.pid, o) - 3, 2))
            if not hasattr(q, 'claims'): q.claims = {}
            q.claims[rn] = (p.pid, self.turn + 10)
            routes.discard(rn)


def _pay_sinks(self, p):
    owned = self.owned(p.pid)
    c = self.q['city_upkeep'] * sum(1 for r in owned if ('City' in r['imps'] if self.q.get('cities') else r['level'] >= 3))
    c += self.q['imp_upkeep'] * sum(len(r['imps']) for r in owned)
    if self.armies_of(p.pid): c += self.q['army_upkeep_all']
    self.stats['sink_gold'] += c
    p.gold -= c
    if self.q.get('finance') and p.gold < 0 and -p.gold <= self.credit(p):
        return
    if p.gold < 0:
        # unpaid upkeep: a random improved region falls into Unrest
        ok = [r for r in owned if r['mood'] > 0 and (r['imps'] or r['level'] >= 3)]
        if ok: self.rng.choice(ok)['mood'] = 0; self.stats['sink_unpaid'] += 1
        p.gold = 0


def _est_round_end_c(self, p):
    if not self.q.get('v3c'): return _est_round_end_b(self, p)
    if not hasattr(p, 'est'): p.est = collections.Counter(); p.est_round = collections.Counter()
    if not hasattr(p, 'stand'): p.stand = collections.Counter()
    es = self.est_set(p)
    snap = getattr(p, '_snap', None)
    cur = dict(disc=p.discovery, lv=p.cnt['levelups'], sells=p.cnt['sells'], mil=p.works_spent['military'], regions=len(self.owned(p.pid)),
               ships=sum(len(f['ships']) for f in self.fleets_of(p.pid)) if self.q['fleets'] else 0, prest=p.prestige)
    if snap:
        if cur['disc'] > snap['disc']: self.est_add(p, 'Academy', 0.5 * (cur['disc'] - snap['disc'])); self.est_add(p, 'Admiralty', 0.25 * (cur['disc'] - snap['disc']))
        if cur['lv'] > snap['lv']: self.est_add(p, 'Industrialists', 1.0 * (cur['lv'] - snap['lv'])); self.est_add(p, 'Workers', 0.5 * (cur['lv'] - snap['lv']))
        if cur['sells'] > snap['sells']: self.est_add(p, 'Merchants', 0.5 * (cur['sells'] - snap['sells']))
        if cur['mil'] > snap['mil']: self.est_add(p, 'Army', 1)
        if cur['regions'] > snap['regions']: self.est_add(p, 'Nobility', 1); self.est_add(p, 'Crown', 0.5)
        if cur['ships'] > snap['ships']: self.est_add(p, 'Admiralty', 1)
        if cur['prest'] > snap['prest']: self.est_add(p, 'Crown', 0.5); self.est_add(p, 'Clergy', 0.25)
    p._snap = cur
    full = any(self.at_war(p.pid, q) and self.wars[self.key(p.pid, q)]['kind'] == 'full' for q in range(self.n) if q != p.pid)
    if full:
        if not getattr(p, 'tb', {}).get(('no_war_anger', 'Merchants')): self.est_add(p, 'Merchants', -1)
        self.est_add(p, 'Workers', -0.5)
    if 'pious' in self.grudges(p.pid): self.est_add(p, 'Clergy', -1)
    sea_routes = sum(1 for rt in getattr(p, 'routes_v3', {}).values() if rt['mode'] == 'sea')
    if not any(self.at_war(p.pid, q) for q in range(self.n) if q != p.pid): self.est_add(p, 'Clergy', 0.5); self.est_add(p, 'Workers', 0.5)
    ind = sum(1 for r in self.owned(p.pid) if r['tag'] == 'Industrial')
    if ind: self.est_add(p, 'Industrialists', 0.25 * ind)
    if self.rails[p.pid]: self.est_add(p, 'Industrialists', 0.25)
    if sea_routes: self.est_add(p, 'Admiralty', 0.25 * sea_routes)
    rnd = p.est_round
    for e in list(rnd):
        if e not in es: del rnd[e]
    for e in es:
        if rnd[e] <= 0: rnd[e] -= 0.5
        p.est[e] = p.est[e] * self.q['est_decay'] + rnd[e]
        p.stand[e] += max(0, rnd[e])
    # offer
    pos = [e for e in es if rnd[e] > 0]
    if pos:
        top = max(pos, key=lambda e: (rnd[e], self.rng.random()))
        t = self.tier(p, top)
        have = set(getattr(p, 'laws', [])) | {c[2:] for c in self.all_cards(p) if c.startswith('F:')}
        alt = KIT_STANDIN.get((p.civ, top)) if self.q.get('kit') else None
        pool = [x for x, (tr, ests) in CARD_POOL.items() if (top in ests or alt in ests) and tr <= t and x not in have]
        if pool:
            hi = [x for x in pool if CARD_POOL[x][0] == t]
            offer = self.rng.sample(pool, min(self.q['adv_offer'], len(pool)))
            if hi and not any(x in hi for x in offer): offer[-1] = self.rng.choice(hi)
            def val(x):
                if x in LAWS: return self.law_value(p, x)
                if x in MARKET: return self.market_value(p, x)
                return self.ecard_value(p, x, 2)
            pick = max(offer, key=val)
            if val(pick) > 0.3:
                p.discard.append('F:' + pick); self.stats['est_cards'] += 1; self.stats['est_from_' + top] += 1; self.stats['tier%d_cards' % CARD_POOL[pick][0]] += 1
                if not hasattr(p, 'adv'): p.adv = collections.Counter()
                if pick not in LAWS: p.adv[pick] += 1
    # regional grievances, rare crises
    for e in sorted(es):
        if p.est[e] > self.q['griev_at']: continue
        self.stats['griev_' + e] += 1; self.stats['grievances'] += 1
        p.est[e] += 2
        rs = [r for r in self.owned(p.pid) if self.est_of(p, r['tag']) == e and r['mood'] > 0]
        if not rs and self.rng.random() < 0.6: continue
        if self.rng.random() < self.q['crisis_chance'] or not rs:
            self.stats['crisis_' + e] += 1
            if e == 'Clergy':
                for k in self.near_cs(p):
                    if self.world['minors'][k]['pers'] == 'pious': self.set_rel(p.pid, k, self.get_rel(p.pid, k) - 2)
            elif e == 'Merchants': p.gold = max(0, p.gold - 4)
            elif e == 'Army':
                for a in self.armies_of(p.pid): a['morale'] = max(1, a['morale'] - 2)
            elif e in ('Industrialists', 'Workers'): p.strike = self.turn + 1
            elif e == 'Crown': p.prestige = max(0, p.prestige - 2)
            elif e == 'Admiralty':
                for f in self.fleets_of(p.pid):
                    for sh in f['ships']: sh['hp'] = min(sh['hp'], 5.0)
            else:
                for r in rs: r['mood'] = 0
        else:
            self.rng.choice(rs)['mood'] = 0; self.stats['griev_regional'] += 1
    p.est_round = collections.Counter()
    self.border_drift(p); self.drift_tick(p); self.region_feelings(p); self.pay_sinks(p)
    p.infl = 0


_old_ecv3c = Game8.ecard_value
def _ecv3c(self, p, name, left):
    if name in DIPLO2:
        others = [q for q in range(self.n) if q != p.pid]
        lowrel = min((self.get_rel(p.pid, q) for q in others), default=5)
        return {'Excommunication': 3.0 if lowrel <= 4 else 1.5, 'Crusade Call': 4.0 if (p.focus == 'war' or lowrel <= 3) else 1.5,
                'Royal Marriage': 3.0, 'Dynastic Claim': 4.0 if p.focus == 'war' else 2.0, 'Military Mission': 3.0,
                'Cultural Exchange': 3.0, 'Revolutionary Agitation': 2.5}[name]
    if self.q.get('v3c') and name == "Mystic's Vision": return 3.0
    return _old_ecv3c(self, p, name, left)
Game8.ecard_value = _ecv3c

_old_ecp3c = Game8.ecard_play
def _ecp3c(self, p, c):
    name = c[2:]
    others = [q for q in range(self.n) if q != p.pid]
    if self.q.get('v3c') and name == "Mystic's Vision":
        self.stats['ecard_plays'] += 1; self.est_add(p, 'Clergy', 2); p.prestige += 1
        if getattr(p, 'adv', None) and p.adv[name] > 0: p.adv[name] -= 1; p.banish = c
        return
    if self.q.get('v3c') and name in ('Press Campaign', 'Sow Discord'):
        r = _old_ecp3c(self, p, c)
        if name == 'Press Campaign':
            q = min(others, key=lambda q: (self.get_rel(p.pid, q), -self.players[q].vp))
            if not hasattr(self, 'embargo'): self.embargo = {}
            self.embargo[q] = (p.pid, self.turn + 3)
            self.expose(p, [x for x in others if x != q])
        else:
            lead = max(others, key=lambda q: self.players[q].vp)
            self.expose(p, [lead])
        return r
    if name not in DIPLO2: return _old_ecp3c(self, p, c)
    self.stats['ecard_plays'] += 1; self.stats['play_' + name] += 1; p.banish = c
    foe = min(others, key=lambda q: (self.get_rel(p.pid, q), -self.players[q].vp))
    friend = max(others, key=lambda q: (self.get_rel(p.pid, q), self.rng.random()))
    if name == 'Excommunication':
        for r in self.owned(foe):
            if r['tag'] == 'Pious': r['mood'] = 0
        self.nudge(p.pid, foe, -1)
    elif name == 'Crusade Call':
        self.est_add(p, 'Merchants', -2); self.est_add(p, 'Academy', -1); self.expose(p, [q for q in others if q != foe])
        for q in others:
            if q != foe and 'Clergy' in self.est_set(self.players[q]): self.nudge(q, foe, -2)
        self.nudge(p.pid, foe, -2)
    elif name == 'Royal Marriage':
        self.add_drift(p, friend, 6, 0.5)
    elif name == 'Dynastic Claim':
        if not hasattr(p, 'claims_on'): p.claims_on = {}
        p.claims_on[foe] = self.turn + 8; self.nudge(p.pid, foe, -2)
        for q in others:
            if q != foe: self.nudge(p.pid, q, -0.5)
    elif name == 'Military Mission':
        ks = sorted(self.near_cs(p), key=lambda k: -self.get_rel(p.pid, k))
        if ks: self.add_drift(p, ks[0], 6, 0.5)
    elif name == 'Cultural Exchange':
        self.add_drift(p, friend, 4, 0.5); p.prestige += 1
    elif name == 'Revolutionary Agitation':
        for r in self.owned(foe):
            if r['tag'] == 'Industrial' and self.rng.random() < 0.5: r['mood'] = 0
        if self.rng.random() < 0.5: self.nudge(p.pid, foe, -2); self.stats['propaganda_exposed'] += 1
Game8.ecard_play = _ecp3c

# claims make war cheaper at home
_old_sc3c = Game8.support_chance
def _sc3c(self, p):
    c = _old_sc3c(self, p)
    if c and self.q.get('v3c'):
        foes = [q for q in range(self.n) if q != p.pid and self.at_war(p.pid, q)]
        cl = getattr(p, 'claims', {}); co = getattr(p, 'claims_on', {})
        if any(v[0] in foes and v[1] >= self.turn for v in cl.values()) or any(co.get(q, -1) >= self.turn for q in foes):
            c = max(0.0, c - 0.15)
    return c
Game8.support_chance = _sc3c

# Army favour from conquests
_old_take3c = Game8.take
def _take3c(self, p, rname, how, *a, **k):
    old = self.R[rname]['owner']
    r = _old_take3c(self, p, rname, how, *a, **k)
    if self.q.get('v3c') and how == 'conquest':
        self.est_add(p, 'Army', 1); self.est_add(p, 'Crown', 0.5)
        cl = getattr(p, 'claims', {})
        if rname in cl: del cl[rname]; self.stats['claims_retaken'] += 1
    return r
Game8.take = _take3c

Game8.est_set = _est_set; Game8.est_of = _est_of; Game8.tier = _tier; Game8.drift_tick = _drift_tick; Game8.add_drift = _add_drift
Game8.expose = _expose; Game8.region_feelings = _region_feelings; Game8.pay_sinks = _pay_sinks; Game8.est_round_end = _est_round_end_c


CATEGORY = {'Steel': ('Materiel',), 'Timber': ('Materiel',), 'Grain': ('Provisions',), 'Spice': ('Provisions', 'Luxuries'), 'Cloth': ('Luxuries',)}
def _categories(self, p):
    cats = {'Provisions'} if self.R.get(f'{p.seat} Capital', {}).get('owner') == p.pid else set()
    for g in self.access(p):
        cats |= set(CATEGORY.get(g, ()))
    return cats
Game8.categories = _categories

_old_rend_c = Game8.est_round_end
def _rend_c2(self, p):
    if self.q.get('v3c') and p.infl > 0:
        p.gold = min(self.q['gold_cap'], p.gold + p.infl * 1.5); self.stats['infl_to_gold'] += p.infl; p.infl = 0
    return _old_rend_c(self, p)
Game8.est_round_end = _rend_c2


# ============ v0.3 test, part 4: estate trees
from estate_trees import TREES


def _tree_value(self, p, node):
    name, focus, eff = node
    v = 1.0 + self.rng.random() * 0.8
    if focus == p.focus: v += 1.5
    elif focus == 'any': v += 0.4
    for e in eff:
        k = e[0]
        if k == 'card' and e[1] in LAWS and e[1] in getattr(p, 'laws', []): v -= 1
        if k in ('wf_settle',) and not self.settle_target(p): v -= 1
        if k == 'wf_units' and not (self.q['fleets'] and self.has_port(p)): v -= 2
    return v


def _apply_node(self, p, node):
    name, focus, eff = node
    if not hasattr(p, 'tb'): p.tb = collections.Counter()
    self.stats['tree_nodes'] += 1; self.stats['node_' + name] += 1
    if not hasattr(p, 'nodes_taken'): p.nodes_taken = []
    p.nodes_taken.append(name)
    gc = self.q['gold_cap']
    for e in eff:
        k = e[0]
        if k == 'card':
            p.discard.append('F:' + e[1]); self.stats['tree_cards'] += 1
        elif k in ('gold_pr', 'sale_gold', 'lvl_disc', 'rail_disc', 'morale', 'strain', 'mp_regen', 'army_upkeep', 'drift_all', 'works_mult'):
            p.tb[(k, None)] += e[1]; self.stats['tree_passives'] += 1
        elif k in ('prest_every', 'disc_every'):
            p.tb[(k, None)] = min(p.tb[(k, None)] or 99, e[1]); self.stats['tree_passives'] += 1
        elif k in ('tag_out', 'unit_disc'):
            p.tb[(k, e[1])] += e[2]; self.stats['tree_passives'] += 1
        elif k == 'route_bonus':
            p.tb[('route_bonus', e[1])] += e[2]; self.stats['tree_passives'] += 1
        elif k == 'cat':
            p.tb[('cat', e[1])] = 1; self.stats['tree_passives'] += 1
        elif k in ('supply_free', 'no_war_anger'):
            p.tb[(k, e[1] if len(e) > 1 else None)] = 1; self.stats['tree_passives'] += 1
        else:
            self.stats['tree_windfalls'] += 1
            if k == 'wf_gold': p.gold = min(gc, p.gold + e[1])
            elif k == 'wf_prest': p.prestige += e[1]
            elif k == 'wf_disc': p.discovery += e[1]
            elif k == 'wf_levelup':
                rs = [r for r in self.owned(p.pid) if r['level'] < 3]
                for r in sorted(rs, key=lambda r: (-(r['kind'] == 'capital'), -r['level']))[:e[1]]:
                    r['level'] += 1; self.stats['levelups'] += 1; p.cnt['levelups'] += 1; self.improvement_pick(p, r)
            elif k == 'wf_settle':
                for _ in range(e[1]):
                    t = self.settle_target(p)
                    if t: self.take(p, t, 'settle'); p.discovery += 1; self.ruins(p, t)
            elif k == 'wf_fort':
                rs = [r for r in self.owned(p.pid) if 'Fortifications' not in r['imps']]
                rs.sort(key=lambda r: -len([n for n in r['adj'] if self.R[n]['owner'] not in (p.pid,)]))
                for r in rs[:e[1]]: r['imps'].append('Fortifications')
            elif k == 'wf_units':
                if self.q['fleets'] and self.has_port(p):
                    fl = self.fleets_of(p.pid)
                    if fl: fl[0]['ships'] += [dict(t=e[1], hp=10.0) for _ in range(e[2])]
                    else:
                        ports = [r for r in self.owned(p.pid) if r['tag'] == 'Maritime' and r['seas']]
                        self.fleets.append(dict(owner=p.pid, zone=sorted(ports[0]['seas'])[0], ships=[dict(t=e[1], hp=10.0) for _ in range(e[2])], cards=[]))
            elif k == 'wf_legend':
                p.gold += self.q['legend_fee'] if self.q.get('v20') else 0
                self.gain_legend(p, e[1])
            elif k == 'wf_content':
                for r in self.owned(p.pid): r['mood'] = 2
            elif k == 'wf_rails':
                for _ in range(e[1]): self.build_rail(p)


def _tree_round(self, p):
    if not hasattr(p, 'tree'): p.tree = {}
    es = self.est_set(p); st = getattr(p, 'stand', collections.Counter())
    for e in sorted(es):
        t = p.tree.get(e, {'path': None, 'tier': 0})
        while t['tier'] < 3 and st[e] >= self.q['tree_at'][t['tier']]:
            tr = TREES[e]
            if t['tier'] == 0:
                opts = [(path, nodes[0], self.tree_value(p, nodes[0]) + 0.5 * max(self.tree_value(p, n) for n in nodes[1]) + 0.5 * self.tree_value(p, nodes[2])) for path, nodes in tr.items()]
                path, node, _ = max(opts, key=lambda o: o[2])
                t['path'] = path; self.stats['path_%s_%s' % (e, path)] += 1
            elif t['tier'] == 1:
                node = max(tr[t['path']][1], key=lambda n: self.tree_value(p, n))
            else:
                node = tr[t['path']][2]
            self.apply_node(p, node); t['tier'] += 1
            self.stats['tree_tier%d' % t['tier']] += 1
        p.tree[e] = t
    tb = getattr(p, 'tb', None)
    if not tb: return
    gc = self.q['gold_cap']
    if tb[('gold_pr', None)]: p.gold = min(gc, p.gold + tb[('gold_pr', None)])
    if tb[('prest_every', None)] and self.turn % tb[('prest_every', None)] == 0: p.prestige += 1
    if tb[('disc_every', None)] and self.turn % tb[('disc_every', None)] == 0: p.discovery += 1
    if tb[('mp_regen', None)]: p.manpower += tb[('mp_regen', None)]
    if tb[('morale', None)]:
        for a in self.armies_of(p.pid): a['morale'] = min(10, max(a['morale'], 6 + tb[('morale', None)]))
    if tb[('lvl_disc', None)]: p.lvl_disc = max(p.lvl_disc, tb[('lvl_disc', None)])
    if tb[('army_upkeep', None)] and self.armies_of(p.pid): p.gold = min(gc, p.gold + tb[('army_upkeep', None)])
    if tb[('drift_all', None)]:
        for q in range(self.n):
            if q != p.pid and not self.at_war(p.pid, q): self.nudge(p.pid, q, tb[('drift_all', None)])


_old_rend_t = Game8.est_round_end
def _rend_t(self, p):
    r = _old_rend_t(self, p)
    if self.q.get('trees'): self.tree_round(p)
    return r
Game8.est_round_end = _rend_t

_old_sb_t = Game8.sale_bonus
def _sb_t(self, p, g):
    return _old_sb_t(self, p, g) + (getattr(p, 'tb', {}).get(('sale_gold', None), 0) if self.q.get('trees') else 0)
Game8.sale_bonus = _sb_t

_old_rw_t = Game8.route_works
def _rw_t(self, p, rname):
    w = _old_rw_t(self, p, rname)
    tb = getattr(p, 'tb', None)
    if w > 0 and tb:
        mode = getattr(p, 'routes', {}).get(rname, {'mode': 'land'})['mode']
        w += tb.get(('route_bonus', 'all'), 0) + tb.get(('route_bonus', mode), 0)
    return w
Game8.route_works = _rw_t

_old_uc_t = Game8.ucost
def _uc_t(self, p, u):
    c = _old_uc_t(self, p, u)
    tb = getattr(p, 'tb', None)
    if tb and tb.get(('unit_disc', u)): c = max(0.5 if u != 'Levy' else 0, c - tb[('unit_disc', u)])
    return c
Game8.ucost = _uc_t

_old_cat_t = Game8.categories
def _cat_t(self, p):
    c = _old_cat_t(self, p)
    tb = getattr(p, 'tb', None)
    if tb: c |= {k[1] for k in tb if k[0] == 'cat'}
    return c
Game8.categories = _cat_t

_old_sc_t = Game8.support_chance
def _sc_t(self, p):
    c = _old_sc_t(self, p)
    tb = getattr(p, 'tb', None)
    if c and tb and tb.get(('strain', None)): c = max(0.0, c - tb[('strain', None)])
    return c
Game8.support_chance = _sc_t

_old_sup_t = Game8.supply_cost
def _sup_t(self, p):
    if getattr(p, 'tb', {}).get(('supply_free', None)): return 0
    return _old_sup_t(self, p)
Game8.supply_cost = _sup_t

Game8.tree_value = _tree_value; Game8.apply_node = _apply_node; Game8.tree_round = _tree_round


URBAN = ('Capital', 'Mercantile', 'Industrial', 'Maritime', 'Academic')
def _try_city(self, p, regs, rest):
    p._city_spent = 0
    owned = self.owned(p.pid)
    have = sum(1 for r in owned if 'City' in r['imps'])
    if have >= 1 + len(owned) // self.q['city_per']: return False
    cats = self.categories(p)
    if not ({'Materiel', 'Provisions'} <= cats): self.stats['city_blocked_cats'] += 1; return False
    cands = [r for r in owned if r['level'] >= 3 and r['tag'] in URBAN and 'City' not in r['imps'] and (not self.q.get('v3') or r['name'] in regs)]
    if not cands: return False
    r = max(cands, key=lambda r: (r['kind'] == 'capital', r['tag'] == 'Mercantile'))
    r['imps'].append('City'); p._city_spent = self.q['city_works']; self.stats['cities_built'] += 1
    return True
Game8.try_city = _try_city


# ============ v0.3 test, part 5: finance (credit, concessions, subsidies)
FIN = ('Railway Concession', 'War Subsidy')
for _n in FIN:
    FCARD[_n] = (_n, 'enc'); ECARDS[_n] = dict(rel={}, src=())
CARD_POOL['Railway Concession'] = (2, ('Merchants', 'Industrialists', 'Crown'))
CARD_POOL['War Subsidy'] = (2, ('Merchants', 'Crown'))


def _credit(self, p):
    if getattr(p, 'no_credit', -1) >= self.turn: return 0
    tb = getattr(p, 'tb', {})
    c = self.q['credit_base'] + tb.get(('credit', None), 0)
    if c <= 0: return 0
    return c + p.prestige // 4 + len(getattr(p, 'routes_v3', {}))


def _default(self, p):
    self.stats['defaults'] += 1
    p.gold = 0; p.no_credit = self.turn + 5
    self.est_add(p, 'Merchants', -4)
    for q in range(self.n):
        if q != p.pid: self.nudge(q, p.pid, -1)


def _finance_round(self, p):
    gc = self.q['gold_cap']
    if p.gold < 0:
        i = max(1, math.ceil(-p.gold * self.q['interest'])); p.gold -= i; self.stats['interest_paid'] += i
        if self.credit(p) > 0 and -p.gold > self.credit(p): self.default(p)
        elif self.credit(p) <= 0: p.gold = 0
    tb = getattr(p, 'tb', {})
    keep = []
    for c in getattr(self, 'concessions', []):
        if c['owner'] != p.pid: keep.append(c); continue
        r = self.R[c['region']]; o = r['owner']
        if o == p.pid: continue
        if o is not None and o >= 0 and self.at_war(p.pid, o):
            self.stats['concessions_seized'] += 1
            self.players[o].gold = min(gc, self.players[o].gold + 4)
            continue
        if r['npc'] in self.world['gps'] and self.get_rel(p.pid, r['npc']) <= 2:
            self.stats['concessions_seized'] += 1; continue
        ret = 1 + tb.get(('invest_bonus', None), 0)
        p.gold = min(gc, p.gold + ret); self.stats['concession_gold'] += ret
        if o is not None and o >= 0:
            self.players[o].gold = min(gc, self.players[o].gold + 0.5)
            if not hasattr(self, 'rfeel'): self.rfeel = collections.Counter()
            self.rfeel[(c['region'], p.pid)] += 0.3
            self.nudge(p.pid, o, 0.1)
        elif r['npc']:
            self.nudge(p.pid, r['npc'], 0.2)
        keep.append(c)
    self.concessions = keep


def _concession_target(self, p):
    mine = {r['name'] for r in self.owned(p.pid)}
    taken = {c['region'] for c in getattr(self, 'concessions', [])}
    best = None
    for rn, r in sorted(self.R.items()):
        if rn in taken or r['owner'] == p.pid: continue
        o = r['owner']
        if o is not None:
            if o < 0 or self.at_war(p.pid, o) or self.get_rel(p.pid, o) < 4: continue
        elif not (r['kind'] in ('kingdom', 'militarist') and r['npc'] in self.world['minors'] and self.get_rel(p.pid, r['npc']) >= 5): continue
        near = bool(r['adj'] & mine) or rn in getattr(p, 'routes_v3', {})
        if not near: continue
        v = r['level'] + self.rng.random() + (1 if o is not None else 0)
        if best is None or v > best[0]: best = (v, rn)
    return best[1] if best else None


_old_ecv_f = Game8.ecard_value
def _ecv_f(self, p, name, left):
    if name == 'Railway Concession':
        n = sum(1 for c in getattr(self, 'concessions', []) if c['owner'] == p.pid)
        return (4.0 if p.gold >= self.q['concession_cost'] + 2 and n < 3 and self.concession_target(p) else 0.2) + (1 if p.focus == 'trade' else 0)
    if name == 'War Subsidy':
        return 3.5 if self.subsidy_target(p) and p.gold >= self.q['subsidy_gold'] + 2 else 0.2
    return _old_ecv_f(self, p, name, left)
Game8.ecard_value = _ecv_f


def _subsidy_target(self, p):
    others = [q for q in range(self.n) if q != p.pid]
    if not others: return None
    rival = min(others, key=lambda q: (self.get_rel(p.pid, q), -self.players[q].vp))
    allies = [q for q in others if q != rival and self.at_war(q, rival) and not self.at_war(p.pid, q)]
    return (rival, max(allies, key=lambda q: self.get_rel(p.pid, q))) if allies else None


_old_ecp_f = Game8.ecard_play
def _ecp_f(self, p, c):
    name = c[2:]
    if name not in FIN: return _old_ecp_f(self, p, c)
    self.stats['ecard_plays'] += 1; self.stats['play_' + name] += 1
    if name == 'Railway Concession':
        t = self.concession_target(p)
        if t and p.gold >= self.q['concession_cost']:
            p.gold -= self.q['concession_cost']
            if not hasattr(self, 'concessions'): self.concessions = []
            self.concessions.append(dict(owner=p.pid, region=t)); self.stats['concessions'] += 1
            o = self.R[t]['owner']
            if o is not None and o >= 0: self.R[t]['level'] = min(3, self.R[t]['level'] + (1 if self.rng.random() < 0.3 else 0))
    else:
        st = self.subsidy_target(p)
        if st and p.gold >= self.q['subsidy_gold']:
            rival, ally = st
            p.gold -= self.q['subsidy_gold']; q = self.players[ally]
            q.gold = min(self.q['gold_cap'], q.gold + self.q['subsidy_gold'])
            a = self.best_army(q)
            if a: a['units'] += [dict(t='Conscripts', hp=10.0)]
            self.nudge(p.pid, ally, 1); self.nudge(p.pid, rival, -1); self.stats['subsidies'] += 1
    if getattr(p, 'adv', None) and p.adv[name] > 0: p.adv[name] -= 1; p.banish = c
Game8.ecard_play = _ecp_f

_old_apply_f = Game8.apply_node
def _apply_f(self, p, node):
    name, focus, eff = node
    rest = []
    if not hasattr(p, 'tb'): p.tb = collections.Counter()
    for e in eff:
        if e[0] in ('credit', 'invest_bonus'): p.tb[(e[0], None)] += e[1]; self.stats['tree_passives'] += 1
        else: rest.append(e)
    return _old_apply_f(self, p, (name, focus, rest))
Game8.apply_node = _apply_f

_old_rend_f = Game8.est_round_end
def _rend_f(self, p):
    r = _old_rend_f(self, p)
    if self.q.get('finance'): self.finance_round(p)
    return r
Game8.est_round_end = _rend_f

Game8.credit = _credit; Game8.default = _default; Game8.finance_round = _finance_round
Game8.concession_target = _concession_target; Game8.subsidy_target = _subsidy_target


# ============ v0.3 test, part 6: bots that weigh war, truces
def _set_truce(self, k, n):
    if not self.q.get('warmind'): return
    if not hasattr(self, 'truce'): self.truce = {}
    self.truce[k] = self.turn + n; self.stats['truces'] += 1


def _war_cost(self, p, rname):
    """Extra strength ratio a bot wants before attacking: what a war would cost, and how it feels."""
    r = self.R[rname]; q = r['owner']
    if q is None or q < 0 or q == p.pid or self.at_war(p.pid, q): return 0.0
    c = 0.0
    # material: trade and investments lost
    routes = sum(1 for rn in getattr(p, 'routes_v3', {}) if self.R[rn]['owner'] == q)
    conc = sum(1 for x in getattr(self, 'concessions', []) if x['owner'] == p.pid and self.R[x['region']]['owner'] == q)
    c += 0.15 * routes + 0.15 * conc
    # will: how the people feel about the target, and how the estates would take it
    rel = self.get_rel(p.pid, q)
    c += 0.08 * (rel - 3)
    est = getattr(p, 'est', {})
    if 'Merchants' in self.est_set(p) and est.get('Merchants', 0) < 0: c += 0.15
    if 'Workers' in self.est_set(p) and est.get('Workers', 0) < 0: c += 0.1
    # friction: recent losses and unrest at home
    recent = sum(n for t, n in getattr(p, 'losses', []) if self.turn - t <= 4)
    c += 0.04 * min(6, recent)
    c += 0.05 * sum(1 for x in self.owned(p.pid) if x['mood'] <= 0)
    # fear: a stronger enemy
    mine = sum(self.army_strength(a) for a in self.armies_of(p.pid)); theirs = sum(self.army_strength(a) for a in self.armies_of(q))
    if theirs > mine: c += 0.2
    # temperament
    if p.focus in ('trade', 'build'): c += 0.15
    # grievance: they took our land, or we have a claim
    if any(v[0] == q and v[1] >= self.turn for v in getattr(p, 'claims', {}).values()) or getattr(p, 'claims_on', {}).get(q, -1) >= self.turn: c -= 0.25
    return c


Game8.set_truce = _set_truce; Game8.war_cost = _war_cost


# ============ v0.3 test, part 7: round-by-round battles
import battle3 as _B3


def _run_battle3(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm):
    # desertion before battle: unpaid levies slip away
    for side in (att, darmy):
        if not side or side['owner'] is None or side['owner'] < 0: continue
        p = self.players[side['owner']]
        if p.gold <= 0:
            for u in [u for u in side['units'] if u['t'] == 'Levy']:
                if self.rng.random() < 0.15: side['units'].remove(u); self.stats['b3_deserted'] += 1
    terr = _B3.terrain_of(r)
    if fort and terr == 'open': terr = 'fort'
    n_a0 = len(att['units']); n_d0 = len(dunits)
    out = _B3.resolve(att['units'], dunits, self.rng, terrain=terr, edge=edge, att_general=ag, def_general=dg, att_morale=am, def_morale=dm)
    dead_a = sum(1 for u in att['units'] if u['hp'] <= 1.0); dead_d = sum(1 for u in dunits if u['hp'] <= 1.0)
    for side, dead in ((att, dead_a), (darmy, dead_d)):
        if side and side['owner'] is not None and side['owner'] >= 0 and dead:
            p = self.players[side['owner']]
            if not hasattr(p, 'losses'): p.losses = []
            p.losses.append((self.turn, dead))
    self.stats['b3_battles'] += 1; self.stats['b3_rounds'] += out['rounds']
    self.stats['b3_' + out['result']] += 1; self.stats['b3_m_' + out['margin']] += 1
    self.stats['b3_dead'] += dead_a + dead_d; self.stats['b3_units'] += n_a0 + n_d0
    self.stats['b3_att_loss'] += out['att_loss']; self.stats['b3_def_loss'] += out['def_loss']
    if max(out['att_loss'], out['def_loss']) >= 0.9: self.stats['b3_wipeouts'] += 1
    win_m = {'att_win': -1, 'def_win': -3, 'stalemate': -1}[out['result']]
    att['morale'] = max(1, att['morale'] + win_m)
    if darmy: darmy['morale'] = max(1, darmy['morale'] + {'att_win': -3, 'def_win': -1, 'stalemate': -1}[out['result']])
    if out['result'] == 'att_win':
        return {'decisive': 'Collapse', 'withdrew': 'Repulse'}.get(out['margin'], 'Rout')
    if out['result'] == 'def_win':
        return 'Held'
    return 'Stalemate'


Game8.run_battle3 = _run_battle3


# ============ v0.3 test, part 7: war score, peace terms, hidden war aims
def _war(self, a, b):
    k = self.key(a, b)
    w = self.wars.get(k)
    if w is None: return None
    w.setdefault('score', {a: 0, b: 0}); w.setdefault('taken', {a: 0, b: 0}); w.setdefault('aims', {})
    w['score'].setdefault(a, 0); w['score'].setdefault(b, 0); w['taken'].setdefault(a, 0); w['taken'].setdefault(b, 0)
    return w


_old_sw_t = Game8.start_war
def _sw_t(self, p, q, rname):
    r = _old_sw_t(self, p, q, rname)
    if self.q.get('terms') and q is not None and q >= 0:
        w = self.war(p.pid, q)
        if w:
            w['att'] = p.pid
            if self.q.get('initiative'):
                ratio = self.side_strength(p.pid) / max(1.0, self.side_strength(q))
                w['score'][p.pid] += max(0, min(6, int(round(2 * (ratio - 1)))))
                self.stats['initiative_pts'] += w['score'][p.pid]
            lead = max(range(self.n), key=lambda i: self.players[i].vp)
            if any(v[0] == q and v[1] >= self.turn for v in getattr(p, 'claims', {}).values()) or getattr(p, 'claims_on', {}).get(q, -1) >= self.turn: aim = 'revenge'
            elif q == lead and p.focus != 'war': aim = 'contain'
            elif p.focus == 'war': aim = 'conquer'
            else: aim = 'grab'
            w['aims'][p.pid] = aim; self.stats['aim_' + aim] += 1
            w['aims'].setdefault(q, 'defend')
            # allies dragged in by pacts get an aid aim
            for k2, w2 in self.wars.items():
                if p.pid in k2 and w2 is not w and w2.get('start') == self.turn and w2['kind'] == 'full':
                    ally = k2[0] if k2[1] == p.pid else k2[1]
                    ww = self.war(ally, p.pid); ww['aims'][ally] = 'aid'; ww['aims'].setdefault(p.pid, 'defend'); ww['att'] = p.pid
    return r
Game8.start_war = _sw_t

_old_fight_t = Game8.fight
def _fight_t(self, a, tgt):
    q = self.R[tgt]['owner']; o = a['owner']
    res = _old_fight_t(self, a, tgt)
    if self.q.get('terms') and q is not None and q >= 0 and o is not None and o >= 0 and q != o:
        w = self.war(o, q)
        if w and w['kind'] == 'full':
            if res in ('Repulse', 'Rout', 'Collapse'): w['score'][o] += 1
            elif res in ('Held', 'Defeat'): w['score'][q] += 1
    return res
Game8.fight = _fight_t

_old_take_t = Game8.take
def _take_t(self, p, rname, how, *a, **k):
    old = self.R[rname]['owner']; cap = self.R[rname]['kind'] == 'capital'
    r = _old_take_t(self, p, rname, how, *a, **k)
    if how == 'conquest' and old is not None and old >= 0: self.R[rname]['prev_owner'] = old
    if self.q.get('terms') and how == 'conquest' and old is not None and old >= 0 and old != p.pid:
        w = self.war(p.pid, old)
        if w and w['kind'] == 'full':
            w['score'][p.pid] += self.q.get('pts_region', 2) + (4 if cap else 0); w['taken'][p.pid] += 1
            if cap: w['capital_taken_by'] = p.pid
    return r
Game8.take = _take_t


def _side_strength(self, pid):
    return sum(self.army_strength(a) for a in self.armies_of(pid))


def _aim_met(self, w, pid, foe):
    aim = w['aims'].get(pid, 'defend'); sc = w['score'][pid]; tk = w['taken'][pid]
    if aim == 'grab': return tk >= 1
    if aim == 'conquer': return tk >= 3 or w.get('capital_taken_by') == pid
    if aim == 'revenge':
        cl = [rn for rn, v in getattr(self.players[pid], 'claims', {}).items() if v[0] == foe and v[1] >= self.turn]
        return (not cl) or sc >= 4
    if aim == 'contain': return sc >= 4
    if aim == 'aid': return sc >= 2 or self.turn - w['start'] >= 4
    return False  # defend: satisfied by any peace without loss


def _collapsing(self, w, pid, foe):
    p = self.players[pid]
    capital_gone = self.R.get(f'{p.seat} Capital', {}).get('owner') != pid
    return capital_gone or self.side_strength(pid) < 0.4 * max(1.0, self.side_strength(foe))


def _wants_peace(self, w, pid, foe):
    p = self.players[pid]
    lead = w['score'][foe] - w['score'][pid]
    if self.aim_met(w, pid, foe): return 'aim'
    if self.collapsing(w, pid, foe): return 'collapse'
    if lead >= 3: return 'losing'
    if self.turn - w['start'] >= 5 and p.focus != 'war': return 'weary'
    if getattr(p, 'est', {}).get('Merchants', 0) < -2 and 'Merchants' in self.est_set(p): return 'merchants'
    if w['aims'].get(pid) == 'defend' and self.side_strength(pid) < self.side_strength(foe) and self.turn - w['start'] <= 1: return 'early'
    return None


def _peace_round(self):
    for k, w in list(self.wars.items()):
        a, b = k
        if a < 0 or b < 0 or a >= self.n or b >= self.n: continue
        if w['kind'] == 'full' and self.q.get('occupation_pts'):
            ww = self.war(a, b)
            for x, y in ((a, b), (b, a)):
                held = sum(1 for r in self.owned(x) if r.get('prev_owner') == y)
                m = (1.5 if self.q.get('kit') else 2) if (self.q.get('doctrines') and self.players[x].civ == 'Zaporova') else 1
                ww['score'][x] += m * self.q['occupation_pts'] * min(3, held)
        if w['kind'] == 'dispute':
            # either side may let a border dispute drop at any time, keeping what each holds
            for x, y in ((a, b), (b, a)):
                px = self.players[x]
                if px.focus != 'war' and self.side_strength(x) < 1.3 * max(1.0, self.side_strength(y)) and self.rng.random() < 0.35:
                    del self.wars[k]; self.stats['dispute_dropped'] += 1; self.set_truce(k, self.q['truce_dispute']); break
            continue
        w = self.war(a, b)
        wa, wb = self.wants_peace(w, a, b), self.wants_peace(w, b, a)
        if not wa and not wb: continue
        # who is ahead decides terms
        win, lose = (a, b) if w['score'][a] >= w['score'][b] else (b, a)
        suer = a if wa and (not wb or w['score'][a] <= w['score'][b]) else b
        why = wa if suer == a else wb
        diff = w['score'][win] - w['score'][lose]
        X = max(0, diff - self.q.get('held_credit', 2) * w['taken'][win])
        if suer == lose and self.turn - w['start'] <= 1: self.stats['early_suits'] += 1
        # the loser weighs the offer against fighting on
        pl = self.players[lose]
        risk = 4 * self.side_strength(win) / max(1.0, self.side_strength(lose))
        coll = self.collapsing(w, lose, win)
        accept = coll or X <= risk or why in ('aim',) and suer == lose
        if not accept:
            self.stats['terms_refused'] += 1; continue
        self.make_peace(w, k, win, lose, X, why, coll)


def _make_peace(self, w, k, win, lose, X, why, coll):
    pw, pl = self.players[win], self.players[lose]
    gc = self.q['gold_cap']; gpp = self.q['gold_per_point']
    paid = dict(gold=0, regions=0, prest=0)
    rest = X
    g = min(int(pl.gold) // gpp, rest)
    if g > 0:
        pl.gold -= g * gpp; pw.gold = min(gc, pw.gold + g * gpp); rest -= g; paid['gold'] = g * gpp
    if rest > 0:
        mine_w = {r['name'] for r in self.owned(win)}
        cands = sorted([r for r in self.owned(lose) if r['kind'] != 'capital' and r['adj'] & mine_w], key=lambda r: (r['level'], r['name']))
        for r in cands:
            cost = 2 * r['level']
            if rest <= 0: break
            if cost > rest + 1: continue
            self.take(pw, r['name'], 'annex'); rest -= cost; paid['regions'] += 1
            if not hasattr(pl, 'claims'): pl.claims = {}
            pl.claims[r['name']] = (win, self.turn + 12)
    if rest > 0:
        t = min(pl.prestige, rest); pl.prestige -= t; pw.prestige += t; paid['prest'] = t
    del self.wars[k]
    self.set_rel(win, lose, 2 if paid['regions'] else 3)
    self.set_truce(k, self.q['truce_full'])
    self.stats['peace_terms'] += 1; self.stats['peace_why_' + why] += 1; self.stats['peace_X'] += X
    self.stats['peace_gold'] += paid['gold']; self.stats['peace_regions'] += paid['regions']; self.stats['peace_prestige'] += paid['prest']
    self.stats['war_rounds_total'] += self.turn - w['start']
    if X == 0: self.stats['white_peace'] += 1
    if coll: self.stats['capitulations'] += 1


Game8.war = _war; Game8.side_strength = _side_strength; Game8.aim_met = _aim_met; Game8.collapsing = _collapsing
Game8.wants_peace = _wants_peace; Game8.peace_round = _peace_round; Game8.make_peace = _make_peace


# ============ v0.3 test, part 8: mobilization, attrition, Fuel
# params: mobil=False, fuel=False, mob_rate=(0,0.25,0.4,0.6), mob_cap=8, mob_works=(0,0,1,2), field_grace=2
MECH = ('Landship',); STEAM = ('Ironclad',)
FUEL_GOOD = {'Coal Valley': 'Coal', 'Oil Seep': 'Oil'}
CATEGORY.update({'Coal': ('Fuel', 'Materiel'), 'Oil': ('Fuel',)})

_old_good8 = Game8.good
def _good8(self, r):
    if self.q.get('fuel') and r.get('rtype') in FUEL_GOOD and not r.get('far'):
        g = FUEL_GOOD[r['rtype']]
        BASE_PRICE.setdefault('Coal', 4); BASE_PRICE.setdefault('Oil', 5)
        if g not in self.price: self.price[g] = BASE_PRICE[g]
        return g
    return _old_good8(self, r)
Game8.good = _good8


def _mob_stage(self, p):
    ws = self.wars_of(p) if hasattr(self, 'wars_of') else []
    if not ws: target = 0
    else:
        s = getattr(p, 'war_streak', 0)
        target = 1 if s <= 2 else 2 if s <= 5 else 3
        if not any(w['kind'] == 'full' for w in ws): target = min(target, 1)
    cur = getattr(p, 'mob', 0)
    p.mob = target if target >= cur else cur - 1   # demobilizing takes a round per stage
    return p.mob


def _mobilize(self, p):
    st = self.mob_stage(p)
    self.stats[f'mob_stage{st}_rounds'] += 1
    if st == 0:
        for a in self.armies_of(p.pid): a['field'] = 0
        return
    cats = self.categories(p)
    armies = self.armies_of(p.pid)
    fleets = self.fleets_of(p.pid) if self.q['fleets'] else []
    units = sum(len(a['units']) for a in armies) + sum(1 for f in fleets for s in f['ships'] if SHIPS[s['t']]['war'])
    cost = units * self.q['mob_rate'][st]
    if 'Provisions' not in cats: cost *= 1.5; self.stats['mob_no_prov'] += 1
    if 'Materiel' not in cats: cost *= 1.25; self.stats['mob_no_mat'] += 1
    mech = sum(1 for a in armies for u in a['units'] if u['t'] in MECH) + sum(1 for f in fleets for s in f['ships'] if s['t'] in STEAM)
    if self.q.get('fuel') and mech and 'Fuel' not in cats:
        cost += mech; self.stats['mob_no_fuel'] += 1
        for a in armies:
            for u in a['units']:
                if u['t'] in MECH: u['hp'] = min(u['hp'], 6.0)   # stalled engines
        for f in fleets:
            for s in f['ships']:
                if s['t'] in STEAM: s['hp'] = max(3.0, s['hp'] - 1)
    if 'War Economy' in getattr(p, 'laws', []) or 'Total War' in getattr(p, 'nodes_taken', []): cost *= 0.75
    cost = min(self.q['mob_cap'], cost)
    self.stats['mob_gold'] += cost
    if p.gold >= cost: p.gold -= cost
    else:
        short = cost - p.gold; p.gold = 0; self.stats['mob_unpaid'] += 1
        for a in armies:   # unpaid troops: desertion and sagging nerve
            a['morale'] = max(1, a['morale'] - 1)
            for u in a['units']: u['hp'] = max(2.0, u['hp'] - min(2.0, short / max(1, units)))
    p.mob_drain = self.q['mob_works'][st]
    # field attrition: long campaigns away from home wear armies down
    for a in armies:
        if self.R[a['reg']]['owner'] == p.pid: a['field'] = 0; continue
        a['field'] = a.get('field', 0) + 1
        over = a['field'] - self.q['field_grace']
        if over > 0:
            a['morale'] = max(2, a['morale'] - 1 - (1 if over >= 3 else 0)); self.stats['attrition_morale'] += 1
            if 'Provisions' not in cats or over >= 3:
                for u in a['units']: u['hp'] = max(3.0, u['hp'] - 0.5)
                self.stats['attrition_hp'] += 1


_old_sinks8 = Game8.pay_sinks
def _sinks8(self, p):
    _old_sinks8(self, p)
    if self.q.get('mobil'): self.mobilize(p)

_old_pw8 = Game8.passive_works
def _pw8(self, p):
    W = _old_pw8(self, p)
    d = getattr(p, 'mob_drain', 0) if self.q.get('mobil') else 0
    if d:
        d = min(d, int(W * 0.25)); self.stats['mob_works_lost'] += d
        W -= d
    return W

_old_wc8 = Game8.war_cost
def _wc8(self, p, rname):
    c = _old_wc8(self, p, rname)
    if self.q.get('mobil') and c != 0.0:
        units = sum(len(a['units']) for a in self.armies_of(p.pid))
        c += 0.02 * units + (0.1 if p.gold < 6 else 0)
        if self.q.get('fuel') and 'Fuel' not in self.categories(p) and any(u['t'] in MECH for a in self.armies_of(p.pid) for u in a['units']): c += 0.05
    return c

Game8.mob_stage = _mob_stage; Game8.mobilize = _mobilize; Game8.pay_sinks = _sinks8; Game8.passive_works = _pw8; Game8.war_cost = _wc8

_old_mt8 = Game8.market_tick
def _mt8(self):
    for g, b in BASE_PRICE.items(): self.price.setdefault(g, b)
    return _old_mt8(self)
Game8.market_tick = _mt8


# ============ v0.3 test, part 9: integration pass, army position in war score, supply distance
# params: integ=False, pos_score=False, supply_dist=False, pos_max=3
QUEST_ESTATE = {'regions': ('Nobility', 'Crown'), 'levelups': ('Industrialists', 'Workers'), 'city': ('Industrialists', 'Crown'),
                'contracts': ('Merchants',), 'sell': ('Merchants', 'Workers'), 'mission': ('Clergy', 'Crown'), 'battle': ('Army',),
                'conquer': ('Army', 'Nobility'), 'settle': ('Nobility', 'Crown'), 'chart': ('Academy', 'Admiralty'),
                'prestige': ('Crown', 'Clergy'), 'gold': ('Merchants', 'Crown'), 'ships': ('Admiralty',), 'loyal': ('Crown',), 'army': ('Army',)}
ESTATE_WANTS = {'Workers': 'Provisions', 'Industrialists': 'Fuel', 'Army': 'Materiel', 'Nobility': 'Luxuries', 'Admiralty': 'Fuel', 'Merchants': 'Luxuries'}
CREED_ESTATE = {'pious': ('Clergy',), 'industrial': ('Industrialists', 'Workers'), 'militarist': ('Army',), 'mercantile': ('Merchants',)}


def _supply_dist(self, pid, reg, cap=5):
    if self.R[reg]['owner'] == pid: return 0
    seen = {reg}; front = [reg]
    for d in range(1, cap + 1):
        nxt = []
        for x in front:
            for n in self.R[x]['adj']:
                if n in seen: continue
                if self.R[n]['owner'] == pid: return d
                seen.add(n); nxt.append(n)
        front = nxt
    return cap


# --- 1. quests become estate petitions
_old_issue9 = Game8.issue_quest
def _issue9(self, p, tier):
    if not self.q.get('integ'): return _old_issue9(self, p, tier)
    es = self.est_set(p)
    for _ in range(4):
        _old_issue9(self, p, tier)
        q = p.quests.get(tier)
        if not q: return
        own = [e for e in QUEST_ESTATE.get(q['kind'], ('Crown',)) if e in es]
        if own: q['estate'] = own[0]; return
        del p.quests[tier]
    _old_issue9(self, p, tier)
    if p.quests.get(tier): p.quests[tier]['estate'] = 'Crown' if 'Crown' in es else sorted(es)[0]
Game8.issue_quest = _issue9

_old_cq9 = Game8.check_quests
def _cq9(self, p, end_of_round=False):
    if not self.q.get('integ'): return _old_cq9(self, p, end_of_round)
    before = {t: (q['kind'], q.get('estate'), q['target']) for t, q in p.quests.items()}
    done0 = {t: self.stats['quests_done_' + t] for t in before}
    _old_cq9(self, p, end_of_round)
    for t, (k, e, tg) in before.items():
        if not e: continue
        if self.stats['quests_done_' + t] > done0[t]:
            self.est_add(p, e, {'easy': 1.0, 'medium': 1.5, 'hard': 2.5}[t] * (1.5 if (self.q.get('doctrines') and p.civ == 'Hanlin') else 1)); self.stats['petition_done'] += 1
        elif p.quests.get(t, {}).get('target') != tg:
            if not (self.q.get('doctrines') and p.civ == 'Hanlin'): self.est_add(p, e, -0.75)
            self.stats['petition_failed'] += 1
Game8.check_quests = _cq9


# --- 2. encounters and legends move estates, not just city-states
_old_cs9 = Game8.creed_shift
def _cs9(self, p, rel, apply=True):
    v = _old_cs9(self, p, rel, apply)
    if apply and self.q.get('integ') and rel:
        es = self.est_set(p)
        for c, d in rel.items():
            for e in CREED_ESTATE.get(c, ()):
                if e in es and not (self.q.get('doctrines') and p.civ == 'Tavaru' and d < 0): self.est_add(p, e, 0.75 * d); self.stats['enc_estate_shift'] += 1
    return v
Game8.creed_shift = _cs9


# --- 3. estates want resource categories; Prestige steadies the Crown
_old_rend9 = Game8.est_round_end
def _rend9(self, p):
    if self.q.get('integ') and self.turn >= 4:
        cats = self.categories(p); es = self.est_set(p)
        if self.q.get('doctrines') and p.civ == 'Zanjar': cats = cats | {'Luxuries'}
        for e, c in ESTATE_WANTS.items():
            if e in es:
                ok = c in cats
                self.est_add(p, e, 0.2 if ok else -0.2); self.stats['want_met' if ok else 'want_unmet'] += 1
        if 'Crown' in es and p.prestige >= 8 and not self.q.get('renown'): self.est_add(p, 'Crown', 0.2)
    return _old_rend9(self, p)
Game8.est_round_end = _rend9


# --- 4. war support is driven by the mobilization stage
def _sc9(self, p):
    if not (self.q.get('integ') and self.q.get('mobil')): return _old_sc9(self, p)
    ws = self.wars_of(p)
    if not ws: return 0.0
    st = max(1, getattr(p, 'mob', 0))
    if self.q.get('doctrines') and p.civ == 'Albis': st = 1
    c = (0, 0.25, 0.4, 0.5)[st]
    if self.q.get('doctrines') and p.civ == 'Kaisen': c -= 0.05
    c += self.q['ws_prog'] * max(-2, min(3, -getattr(p, 'ws', 0)))
    recent = sum(n for t, n in getattr(p, 'losses', []) if self.turn - t <= 2)
    c += min(0.10, self.q['ws_loss'] * recent)
    foes = [q for q in range(self.n) if q != p.pid and self.at_war(p.pid, q)]
    if foes: c += self.q['ws_rel'] * (sum(self.get_rel(p.pid, q) for q in foes) / len(foes) - 3)
    c -= min(0.1, 0.02 * (p.prestige // 3)) * (2 if (self.q.get('doctrines') and p.civ == 'Pashar' and not self.q.get('kit')) else 1)
    L = set(getattr(p, 'laws', []))
    if 'Conscription Act' in L: c += 0.05
    if 'Propaganda Ministry' in L: c -= 0.15
    elif 'Police State' in L: c *= 0.5
    elif 'Martial Law' in L: c = 0
    elif 'Nationalism' in L: c -= 0.12
    elif 'War Bonds' in L: c -= 0.10
    return max(0.0, min(0.5, c))
_old_sc9 = Game8.support_chance
Game8.support_chance = _sc9


# --- 5. mobilization with supply distance
def _mobilize9(self, p):
    if not self.q.get('supply_dist'): return _mobilize(self, p)
    st = self.mob_stage(p)
    self.stats[f'mob_stage{st}_rounds'] += 1
    armies = self.armies_of(p.pid)
    if st == 0:
        for a in armies: a['field'] = 0
        return
    cats = self.categories(p)
    fleets = self.fleets_of(p.pid) if self.q['fleets'] else []
    rate = self.q['mob_rate'][st]
    cost = sum(1 for f in fleets for s in f['ships'] if SHIPS[s['t']]['war']) * rate * (0.5 if (self.q.get('doctrines') and p.civ == 'Morwen') else 1)
    if self.q.get('doctrines') and p.civ == 'Kaisen' and st == 1 and not self.q.get('kit'): rate = 0.0   # standing army: partial mobilization is free
    dists = {}
    for a in armies:
        d = self.supply_dist(p.pid, a['reg']); dists[id(a)] = d
        if self.q.get('doctrines') and p.civ == 'Columbra': d = d // 2
        n_u = len(a['units'])
        if self.q.get('doctrines') and p.civ == 'Novgara': n_u -= 0.5 * sum(1 for u in a['units'] if u['t'] in ('Levy', 'Conscripts'))
        cost += n_u * rate * (1 + 0.2 * max(0, min(4, d - 1)))
        self.stats['supply_dist_sum'] += d; self.stats['supply_dist_n'] += 1
    if 'Provisions' not in cats: cost *= 1.5; self.stats['mob_no_prov'] += 1
    if 'Materiel' not in cats: cost *= 1.25; self.stats['mob_no_mat'] += 1
    mech = sum(1 for a in armies for u in a['units'] if u['t'] in MECH) + (0 if (self.q.get('doctrines') and p.civ == 'Morwen') else sum(1 for f in fleets for s in f['ships'] if s['t'] in STEAM))
    if self.q.get('fuel') and mech and 'Fuel' not in cats:
        cost += mech; self.stats['mob_no_fuel'] += 1
        for a in armies:
            for u in a['units']:
                if u['t'] in MECH: u['hp'] = min(u['hp'], 6.0)
        if not (self.q.get('doctrines') and p.civ == 'Morwen'):
            for f in fleets:
                for s in f['ships']:
                    if s['t'] in STEAM: s['hp'] = max(3.0, s['hp'] - 1)
    if 'War Economy' in getattr(p, 'laws', []) or 'Total War' in getattr(p, 'nodes_taken', []): cost *= 0.75
    cap = self.q['mob_cap']
    if self.q.get('doctrines'):
        if p.civ == 'Qolla': cap = 5
        if p.civ == 'Vantaro' and cost > 0: cost *= 0.7; self.est_add(p, 'Merchants', -0.2)
    cost = min(cap, cost)
    self.stats['mob_gold'] += cost
    units = sum(len(a['units']) for a in armies)
    if p.gold >= cost: p.gold -= cost
    else:
        short = cost - p.gold; p.gold = 0; self.stats['mob_unpaid'] += 1
        for a in armies:
            a['morale'] = max(1, a['morale'] - 1)
            for u in a['units']: u['hp'] = max(2.0, u['hp'] - min(2.0, short / max(1, units)))
    p.mob_drain = self.q['mob_works'][st]
    if self.q.get('doctrines') and p.civ in ('Kesselmark', 'Albis'): p.mob_drain = 0
    if self.q.get('doctrines') and p.civ == 'Kesselmark' and st == 3: self.est_add(p, 'Workers', -0.3)
    for a in armies:
        if self.q.get('doctrines') and p.civ == 'Tarkhan' and sum(1 for u in a['units'] if ROLE.get(u['t']) == 'cav') * 2 >= len(a['units']):
            a['field'] = 0; self.stats['doc_tarkhan_noattr'] += 1; continue
        d = dists[id(a)]
        if not a.get('front', d > 0): a['field'] = 0; continue
        a['field'] = a.get('field', 0) + 1
        grace = max(0, self.q['field_grace'] - max(0, d - 2))   # long supply lines: attrition starts sooner
        over = a['field'] - grace
        if over > 0:
            loss = 1 + (1 if d >= 4 else 0) + (1 if over >= 4 else 0)
            if self.q.get('doctrines') and self.R[a['reg']]['owner'] is not None and 0 <= self.R[a['reg']]['owner'] < self.n and self.players[self.R[a['reg']]['owner']].civ == 'Ambara':
                loss += 1; self.stats['doc_ambara_attr'] += 1
            a['morale'] = max(2, a['morale'] - loss); self.stats['attrition_morale'] += 1
            if 'Provisions' not in cats or over >= 3 or d >= 3:
                hp = 0.5 * max(1, min(3, d - 1)) * (1.5 if 'Provisions' not in cats else 1)
                for u in a['units']: u['hp'] = max(3.0, u['hp'] - hp)
                self.stats['attrition_hp'] += 1
Game8.supply_dist = _supply_dist; Game8.mobilize = _mobilize9


# --- 6. war score counts where the armies stand
def _position(self, x, y):
    yreg = {r['name'] for r in self.owned(y)}
    P = 0.0
    for a in self.armies_of(x):
        s = self.army_strength(a); reg = a['reg']
        if reg in yreg: w = 1.0
        elif self.R[reg]['adj'] & yreg: w = 0.7
        elif any(self.R[n]['adj'] & yreg for n in self.R[reg]['adj']): w = 0.35
        else: w = 0.1
        P += s * w
    return P

_old_pr9 = Game8.peace_round
def _pr9(self):
    if not self.q.get('pos_score'): return _old_pr9(self)
    added = {}
    for k, w in list(self.wars.items()):
        a, b = k
        if w['kind'] != 'full' or a < 0 or b < 0 or a >= self.n or b >= self.n: continue
        ww = self.war(a, b)
        Pa, Pb = self.position(a, b), self.position(b, a)
        if Pa + Pb <= 0: continue
        t = self.q['pos_max'] * (Pa - Pb) / (Pa + Pb)
        add = {a: max(0.0, t), b: max(0.0, -t)}
        for x, v in add.items(): ww['score'][x] += v
        added[k] = (ww, add); self.stats['pos_points'] += abs(t)
    _old_pr9(self)
    for k, (ww, add) in added.items():
        for x, v in add.items(): ww['score'][x] -= v
Game8.position = _position; Game8.peace_round = _pr9


# --- 7. a high-Prestige nation is a less tempting target
_old_wc9 = Game8.war_cost
def _wc9(self, p, rname):
    c = _old_wc9(self, p, rname)
    q = self.R[rname]['owner']
    if self.q.get('integ') and c != 0.0 and q is not None and 0 <= q < self.n:
        c += min(0.15, 0.03 * (self.players[q].prestige // 3)) * (2 if (self.q.get('doctrines') and self.players[q].civ == 'Pashar') else 1)
    return c
Game8.war_cost = _wc9


# part 9b: supply distance = how far the army stands from its capital (supply line), +1 on foreign soil;
# 'field' counts rounds spent on an active front (adjacent to, or inside, an enemy at war)
def _supply_dist9b(self, pid, reg, cap=6):
    p = self.players[pid]; home = f'{p.seat} Capital'
    src = {home} if self.R.get(home, {}).get('owner') == pid else {r['name'] for r in self.owned(pid) if r['kind'] == 'capital'} or {r['name'] for r in self.owned(pid)[:1]}
    if reg in src: return 0
    seen = set(src); front = list(src); d = 0
    while front and d < cap:
        d += 1; nxt = []
        for x in front:
            for n in self.R[x]['adj']:
                if n in seen: continue
                if n == reg:
                    return max(0, d - 1) + (0 if self.R[reg]['owner'] == pid else 1)
                seen.add(n); nxt.append(n)
        front = nxt
    return cap
Game8.supply_dist = _supply_dist9b

_old_mob9b = Game8.mobilize
def _mob9b(self, p):
    # mark which armies are on an active front before the attrition step
    foes = {q for q in range(self.n) if q != p.pid and self.at_war(p.pid, q)}
    fr = {r['name'] for q in foes for r in self.owned(q)}
    for a in self.armies_of(p.pid):
        on = a['reg'] in fr or bool(self.R[a['reg']]['adj'] & fr)
        a['front'] = on
        if not on: a['field'] = -1   # becomes 0 after the +1 below; rests behind the lines
    return _old_mob9b(self, p)
Game8.mobilize = _mob9b


# part 10: national doctrines in peace terms
_old_mp10 = Game8.make_peace
def _mp10(self, w, k, win, lose, X, why, coll):
    if self.q.get('doctrines'):
        if self.players[lose].civ == 'Vellaine' and X > 0: X = int(X * 0.7); self.stats['doc_vellaine'] += 1
        g0 = self.players[win].gold
    r = _old_mp10(self, w, k, win, lose, X, why, coll)
    if self.q.get('doctrines'):
        pw = self.players[win]
        if pw.civ == 'Pashar' and X > 0: pw.prestige += 2; self.stats['doc_pashar'] += 1
        if pw.civ == 'Vantaro' and pw.gold > g0: pw.gold = min(self.q['gold_cap'], pw.gold + 0.5 * (pw.gold - g0)); self.stats['doc_vantaro'] += 1
    return r
Game8.make_peace = _mp10


# national stand-ins: where a nation lacks an estate, another of its estates also offers that estate's cards
KIT_STANDIN = {('Novgara', 'Merchants'): 'Crown', ('Novgara', 'Workers'): 'Army', ('Zanjar', 'Admiralty'): 'Army', ('Vantaro', 'Admiralty'): 'Army',
               ('Albis', 'Merchants'): 'Crown', ('Columbra', 'Academy'): 'Crown', ('Tavaru', 'Admiralty'): 'Army', ('Morwen', 'Admiralty'): 'Army'}


# ============ v0.3 test, part 11 (v3l): cleanup, one Unrest track, mobilization dial,
# ultimatums, terms menu, infamy, battle fog and defender stances
# params: v3l, fog, infamy, kit

class RegionDict(dict):
    """A region that reports every slide into Unrest to the game's single Unrest track."""
    game = None
    def __setitem__(self, k, v):
        g = RegionDict.game
        if k == 'mood' and g is not None and g.q.get('v3l') and not getattr(g, '_quiet', False):
            old = self.get('mood', 1)
            if v <= 0:
                if old <= 0:
                    dict.__setitem__(self, 'agit', self.get('agit', 0) + 1)
                    g.stats['unrest_escalations'] += 1
                    if self['agit'] >= 2 and self.get('owner') is not None and 0 <= self['owner'] < g.n:
                        dict.__setitem__(self, k, v); g.revolt(self); return
                else:
                    dict.__setitem__(self, 'agit', 0); g.stats['unrest_new'] += 1
            elif old <= 0:
                dict.__setitem__(self, 'agit', 0); g.stats['unrest_calmed'] += 1
        dict.__setitem__(self, k, v)


_old_init11 = Game8.__init__
def _init11(self, seed, params=None, log=False):
    _old_init11(self, seed, params, log)
    if self.q.get('v3l'):
        for k in list(self.R):
            self.R[k] = RegionDict(self.R[k])
        self.world['R'] = self.R
    RegionDict.game = self
Game8.__init__ = _init11


def _revolt(self, r):
    p = self.players[r['owner']]
    dict.__setitem__(r, 'agit', 0)
    rf = getattr(self, 'rfeel', {})
    suitors = [q for q in range(self.n) if q != p.pid and r['adj'] & {x['name'] for x in self.owned(q)} and not self.at_war(p.pid, q)
               and rf.get((r['name'], q), 0) >= 0.8 and r['kind'] != 'capital']
    if suitors:
        q = max(suitors, key=lambda q: rf.get((r['name'], q), 0))
        self._quiet = True
        self.take(self.players[q], r['name'], 'annex')
        self._quiet = False
        self.stats['revolt_defect'] += 1; self.stats['defections'] += 1
        self.set_rel(p.pid, q, min(self.get_rel(p.pid, q) - 2, 3))
        if not hasattr(p, 'claims'): p.claims = {}
        p.claims[r['name']] = (q, self.turn + 10)
        return
    self.stats['revolt_riot'] += 1
    if r['level'] > 1: dict.__setitem__(r, 'level', r['level'] - 1)
    e = self.est_of(p, r['tag'])
    if e in self.est_set(p): self.est_add(p, e, -1)
Game8.revolt = _revolt

_old_take11 = Game8.take
def _take11(self, p, rname, how):
    q0 = self._quiet if hasattr(self, '_quiet') else False
    self._quiet = True
    try:
        return _old_take11(self, p, rname, how)
    finally:
        self._quiet = q0
        r = self.R.get(rname)
        if r is not None and isinstance(r, RegionDict): dict.__setitem__(r, 'agit', 0)
Game8.take = _take11


# --- legacy war charges gone: mobilization is the one material cost of war
_old_sup11 = Game8.supply_cost
def _sup11(self, p):
    return 0 if self.q.get('v3l') else _old_sup11(self, p)
Game8.supply_cost = _sup11


# --- mobilization dial (chosen, not automatic)
def _choose_mob(self, p):
    ws = self.wars_of(p)
    full = [w for w in ws if w['kind'] == 'full']
    if not ws:
        return 1 if (p.focus == 'war' and p.gold >= 12) else 0
    if not full: return 1
    st = 2
    foes = [q for q in range(self.n) if q != p.pid and self.at_war(p.pid, q) and self.wars.get(self.key(p.pid, q), {}).get('kind') == 'full']
    worst = 0; best = 0
    for q in foes:
        w = self.war(p.pid, q)
        if not w: continue
        d = w['score'][q] - w['score'][p.pid]
        worst = max(worst, d); best = max(best, -d)
        if self.collapsing(w, p.pid, q): worst = max(worst, 5)
    if (worst >= 3 and p.gold >= 5) or (p.focus == 'war' and p.gold >= 10): st = 3
    elif best >= 3 or p.gold < 4: st = 1
    return st

def _mob_stage11(self, p):
    if not self.q.get('v3l'): return _mob_stage(self, p)
    tgt = self.choose_mob(p)
    cur = getattr(p, 'mob', 0)
    if getattr(p, 'disarmed', -1) >= self.turn: tgt = min(tgt, 1)
    p.mob = tgt if tgt >= cur else cur - 1
    return p.mob
Game8.choose_mob = _choose_mob; Game8.mob_stage = _mob_stage11

_old_mob11 = Game8.mobilize
def _mob11(self, p):
    _old_mob11(self, p)
    if not self.q.get('v3l'): return
    st = getattr(p, 'mob', 0)
    # what each stage buys
    floor = {2: 5, 3: 6}.get(st)
    for a in self.armies_of(p.pid):
        if floor: a['morale'] = max(a['morale'], floor)
        if st == 3:
            for u in a['units']: u['hp'] = min(10.0, u['hp'] + 1.0)
    if st and not self.wars_of(p): self.stats['mob_armed_peace'] += 1
    # infamy fades, and while high it sours everyone
    inf = getattr(p, 'infamy', 0.0)
    if inf > 0:
        p.infamy = inf * 0.9
        if self.q.get('infamy') and inf >= 4:
            for q in range(self.n):
                if q != p.pid and self.rng.random() < min(0.4, 0.04 * inf) and self.get_rel(q, p.pid) > 2:
                    self.set_rel(q, p.pid, self.get_rel(q, p.pid) - 1); self.stats['infamy_rel'] += 1
Game8.mobilize = _mob11


# --- total war: each battle won counts double
_old_fight11 = Game8.fight_table
def _fight11(self, att, rname):
    r0 = self.R[rname]['owner']
    res = _old_fight11(self, att, rname)
    if self.q.get('v3l') and self.q.get('terms') and r0 is not None and 0 <= r0 < self.n and att['owner'] is not None and att['owner'] >= 0:
        w = self.war(att['owner'], r0)
        if w and w['kind'] == 'full':
            pa = self.players[att['owner']]; pd = self.players[r0]
            if res in ('Rout', 'Collapse', 'Repulse', 'Walkover') and getattr(pa, 'mob', 0) == 3: w['score'][pa.pid] += 1; self.stats['totalwar_pts'] += 1
            if res == 'Held' and getattr(pd, 'mob', 0) == 3: w['score'][pd.pid] += 1; self.stats['totalwar_pts'] += 1
    return res
Game8.fight_table = _fight11


# --- battle fog and defender stances
def _fog(self, p, a, n):
    scout = any(ROLE.get(u['t']) == 'cav' for u in a['units']) or sum(1 for x in self.R[n]['adj'] if self.R[x]['owner'] == p.pid) >= 2
    sig = 0.12 if scout else 0.3
    self.stats['fog_scouted' if scout else 'fog_blind'] += 1
    return math.exp(self.rng.gauss(0, sig))
Game8.fog = _fog

_old_rb11 = Game8.run_battle3
def _rb11(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm):
    if not self.q.get('v3l') or not darmy:
        return _old_rb11(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm)
    est = self.ustr(att['units'], att['owner']) / max(0.5, self.ustr(dunits, darmy['owner'])) * math.exp(self.rng.gauss(0, 0.2))
    key_reg = r['kind'] == 'capital' or 'City' in r['imps'] or fort
    if est >= 1.7 and not key_reg: st = 'delay'
    elif self.q.get('siege') and key_reg and est >= 2.4: st = 'delay'      # fall back to the citadel, live to fight
    elif est <= 1.1 and (any(ROLE.get(u['t']) == 'cav' for u in dunits) or darmy['morale'] >= 7): st = 'counter'
    else: st = 'hold'
    self.stats['stance_' + st] += 1
    orig = _B3.resolve
    def res_with(*aa, **kw):
        kw['def_stance'] = st; return orig(*aa, **kw)
    _B3.resolve = res_with
    try:
        out = _old_rb11(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm)
    finally:
        _B3.resolve = orig
    self.stats[f'stance_{st}_{out}'] += 1
    return out
Game8.run_battle3 = _rb11


# --- ultimatums and infamy
_old_sw11 = Game8.start_war
def _sw11(self, p, q, rname):
    if not (self.q.get('v3l') and q is not None and 0 <= q < self.n):
        return _old_sw11(self, p, q, rname)
    pq = self.players[q]
    ratio = self.side_strength(p.pid) / max(1.0, self.side_strength(q))
    demand = max(1, min(6, int(round(2 * (ratio - 1)))))
    # the target weighs conceding against fighting
    concede = self.concedes(p, pq, ratio) and not self.q.get('v3m')
    self.stats['ultimatums'] += 1
    if concede:
        gpp = self.q['gold_per_point']; rest = demand
        g = min(int(pq.gold) // gpp, rest)
        if g > 0: pq.gold -= g * gpp; p.gold = min(self.q['gold_cap'], p.gold + g * gpp); rest -= g
        if rest >= 2:
            mine = {x['name'] for x in self.owned(p.pid)}
            if rname in {x['name'] for x in self.owned(q)} and self.R[rname]['kind'] != 'capital':
                self.take(p, rname, 'annex'); rest = 0; self.stats['ultimatum_region'] += 1
                if not hasattr(pq, 'claims'): pq.claims = {}
                pq.claims[rname] = (p.pid, self.turn + 12)
        self.set_rel(p.pid, q, self.get_rel(p.pid, q) - 2)
        pq.prestige = max(0, pq.prestige - 1)
        if 'Crown' in self.est_set(pq): self.est_add(pq, 'Crown', -1)
        p.infamy = getattr(p, 'infamy', 0.0) + 1.0
        self.set_truce(self.key(p.pid, q), 3)
        self.stats['ultimatum_conceded'] += 1; self.stats['ultimatum_pts'] += demand
        self._conceded = True
        return None
    r = _old_sw11(self, p, q, rname)
    w = self.war(p.pid, q)
    if w is not None:
        w['rally'] = (q, self.turn + 4)   # refusing an ultimatum steadies the defender's people
        self.stats['ultimatum_refused'] += 1
    p.infamy = getattr(p, 'infamy', 0.0) + 2.0
    return r
Game8.start_war = _sw11

_old_sc11 = Game8.support_chance
def _sc11(self, p):
    c = _old_sc11(self, p)
    if self.q.get('v3l') and c > 0:
        for w in self.wars_of(p):
            rl = w.get('rally')
            if rl and rl[0] == p.pid and self.turn <= rl[1]: c = max(0.0, c - 0.15); break
    return c
Game8.support_chance = _sc11

_old_wc11 = Game8.war_cost
def _wc11(self, p, rname):
    c = _old_wc11(self, p, rname)
    if self.q.get('v3l') and c != 0.0:
        q = self.R[rname]['owner']
        if self.q.get('infamy'): c += 0.02 * getattr(p, 'infamy', 0.0)
        if q is not None and 0 <= q < self.n:
            pq = self.players[q]
            if self.q.get('infamy'): c -= min(0.3, 0.03 * getattr(pq, 'infamy', 0.0))   # the infamous are fair game
            if getattr(pq, 'mob', 0) >= 1: c += 0.1               # a mobilized neighbor is a hard target
    return c
Game8.war_cost = _wc11

_old_truce11 = Game8.set_truce
def _truce11(self, k, n):
    if self.q.get('v3l') and self.q.get('infamy'):
        w = self.wars.get(k)
        att = w.get('att') if w else None
        if att is not None: n += int(getattr(self.players[att], 'infamy', 0.0) // 4)
    return _old_truce11(self, k, n)
Game8.set_truce = _truce11


# --- peace terms as a menu chosen by the winner
def _make_peace11(self, w, k, win, lose, X, why, coll):
    if not self.q.get('v3l'): return _make_peace(self, w, k, win, lose, X, why, coll)
    pw, pl = self.players[win], self.players[lose]
    # a weary winner asks for less
    wwin = self.wants_peace(w, win, lose)
    if wwin in ('weary', 'merchants') and not coll: X = int(X * 0.7)
    aim = w['aims'].get(win, 'defend')
    order = {'conquer': ['land', 'gold', 'prestige'], 'grab': ['land', 'gold', 'prestige'], 'revenge': ['claims', 'land', 'gold'],
             'contain': ['disarm', 'prestige', 'gold'], 'aid': ['gold', 'prestige'], 'defend': ['gold', 'disarm', 'prestige']}.get(aim, ['gold', 'land', 'prestige'])
    if pw.focus in ('trade', 'build') and aim in ('defend', 'aid'): order = ['gold', 'prestige']
    gc = self.q['gold_cap']; gpp = self.q['gold_per_point']
    paid = collections.Counter(); rest = X
    mine_w = {r['name'] for r in self.owned(win)}
    for term in order + ['gold', 'prestige']:
        if rest <= 0: break
        if term == 'gold':
            g = min(int(pl.gold) // gpp, rest)
            if g > 0: pl.gold -= g * gpp; pw.gold = min(gc, pw.gold + g * gpp); rest -= g; paid['gold'] += g * gpp
        elif term in ('land', 'claims'):
            cl = getattr(pw, 'claims', {})
            cands = [r for r in self.owned(lose) if r['kind'] != 'capital' and r['adj'] & mine_w]
            if term == 'claims': cands = [r for r in cands if r['name'] in cl and cl[r['name']][0] == lose] or cands
            for r in sorted(cands, key=lambda r: (-r['level'], r['name'])):
                cost = 2 * r['level']
                if cost > rest + 1: continue
                self.take(pw, r['name'], 'annex'); rest -= cost; paid['regions'] += 1; mine_w.add(r['name'])
                if not hasattr(pl, 'claims'): pl.claims = {}
                pl.claims[r['name']] = (win, self.turn + 12)
                pw.infamy = getattr(pw, 'infamy', 0.0) + 1.0
                if rest <= 0: break
        elif term == 'disarm' and rest >= 3:
            for a in self.armies_of(lose):
                drop = len(a['units']) // 3
                for u in sorted(a['units'], key=lambda u: UCOST[u['t']])[:drop]: a['units'].remove(u)
            pl.mob = 0; pl.disarmed = self.turn + 4; rest -= 3; paid['disarm'] += 1
        elif term == 'prestige':
            t = min(pl.prestige, rest)
            if t > 0: pl.prestige -= t; pw.prestige += t; rest -= t; paid['prest'] += t
    del self.wars[k]
    self.set_rel(win, lose, 2 if paid['regions'] else 3)
    self.set_truce(k, self.q['truce_full'])
    self.stats['peace_terms'] += 1; self.stats['peace_why_' + why] += 1; self.stats['peace_X'] += X
    for t, v in paid.items(): self.stats['term_' + t] += v
    self.stats['war_rounds_total'] += self.turn - w['start']
    if X == 0: self.stats['white_peace'] += 1
    if coll: self.stats['capitulations'] += 1
Game8.make_peace = _make_peace11

_old_mp10 = _make_peace11
Game8.make_peace = _mp10


def _concedes(self, p, pq, ratio):
    """Does the target give in to an ultimatum rather than fight?"""
    if pq.focus == 'war' or any(w['kind'] == 'full' for w in self.wars_of(pq)): return False
    if any(pq.pid in pr for pr in getattr(self, 'pacts', [])): return False
    if ratio < 1.8: return False
    return self.rng.random() < min(0.8, 0.25 * (ratio - 1))
Game8.concedes = _concedes


# Unrest countdown: a region left in Unrest grows restive and may revolt
_old_mob11b = Game8.mobilize
def _mob11b(self, p):
    _old_mob11b(self, p)
    if not self.q.get('v3l'): return
    for r in self.owned(p.pid):
        if r['mood'] > 0:
            if 'unrest_t' in r: dict.__delitem__(r, 'unrest_t')
            continue
        if 'unrest_t' not in r: dict.__setitem__(r, 'unrest_t', self.turn); continue
        left = self.q.get('revolt_after', 4) - (self.turn - r['unrest_t'])
        if left <= 0 and r['kind'] != 'capital' and self.rng.random() < self.q.get('revolt_p', 0.5):
            self.revolt(r); dict.__setitem__(r, 'unrest_t', self.turn); self.stats['revolt_countdown'] += 1
Game8.mobilize = _mob11b


# ============ part 12: rebuilt national kits (replaces the hidden output multiplier)
# Signature cards are played most rounds, so each is budgeted to about 4-5 Gold of value and uses v0.3 systems.
def _kit_val(self, p, c, left):
    f = FCARD.get(c[2:])
    if not (self.q.get('kit') and f): return None
    civ = c[2:]; atwar = bool(self.wars_of(p)) or getattr(p, 'mob', 0) >= 1
    nroutes = len(getattr(p, 'routes_v3', {}))
    if civ == 'Kesselmark': return 4.0 if (atwar and self.armies_of(p.pid)) else 2.5
    if civ == 'Kaisen': return 3.5 if (atwar and self.armies_of(p.pid)) else 2.5
    if civ == 'Tarkhan': return 3.0 if (atwar and self.armies_of(p.pid)) else 2.5
    if civ == 'Qolla': return 3.0
    if civ == 'Novgara': return 4.0 + 1.5 * sum(1 for r in self.owned(p.pid) if r['mood'] <= 0)
    if civ == 'Ambara': return 5.0
    if civ == 'Albis': return 4.5
    if civ == 'Vantaro': return 3.5 + 1.0 * min(4, nroutes)
    if civ == 'Zanjar': return 3.0 + 1.0 * min(4, nroutes)
    if civ == 'Morwen': return 5.0 if self.fleets_of(p.pid) else 4.0
    if civ == 'Pashar': return 3.5
    if civ == 'Hanlin': return 5.0
    if civ == 'Zaporova': return 5.0 if (self.settle_target(p) and p.gold >= 3) else 2.0
    return None

def _kit_do(self, p, c):
    f = FCARD.get(c[2:])
    if not (self.q.get('kit') and f): return False
    civ = c[2:]; gc = self.q['gold_cap']
    atwar = bool(self.wars_of(p)) or getattr(p, 'mob', 0) >= 1
    def gold(x): p.gold = min(gc, p.gold + x)
    def unit(t):
        if self.armies_of(p.pid):
            a = min(self.armies_of(p.pid), key=lambda a: len(a['units']))
            if len(a['units']) < self.q['army_cap']: a['units'].append(dict(t=t, hp=10.0)); return True
        return False
    nroutes = len(getattr(p, 'routes_v3', {}))
    if civ == 'Kesselmark':          # Gun Foundry: guns for the army at war, exports in peace
        if not (atwar and unit('Artillery')): gold(3)
    elif civ == 'Kaisen':            # Daimyo's Call: levies and steadiness
        if atwar: unit('Conscripts')
        else: unit('Levy'); gold(1)
    elif civ == 'Tarkhan':           # Kurultai: riders when war is near, horse fairs otherwise
        if not (self.wars_of(p) and unit('Uhlans')): gold(2)
    elif civ == 'Qolla': gold(3)     # Silver Mountain
    elif civ == 'Novgara':           # Veche Bell: the assembly calms the city and votes funds
        for r in self.owned(p.pid):
            if r['mood'] <= 0: r['mood'] = 1
        gold(4)
        for e in ('Merchants', 'Workers'):
            if e in self.est_set(p): self.est_add(p, e, 0.5)
    elif civ == 'Ambara':            # Highland Synod
        p.prestige += 1; gold(2)
        if 'Clergy' in self.est_set(p): self.est_add(p, 'Clergy', 1)
    elif civ == 'Albis':             # Free Companies: hire out in peace, hire in at war
        if not (atwar and unit('Jager')): gold(4)
    elif civ == 'Vantaro':           # Bank of Vantaro: interest on trade, and a word with the Merchants
        gold(3 + min(4, nroutes))
        if 'Merchants' in self.est_set(p): self.est_add(p, 'Merchants', 0.5)
    elif civ == 'Zanjar': gold(3 + min(4, nroutes))   # Monsoon Fleet: the season's cargo
    elif civ == 'Morwen':            # Admiralty Order
        fl = self.fleets_of(p.pid)
        if fl and len(fl[0]['ships']) < self.q['fleet_cap'] and self.rng.random() < 0.5: fl[0]['ships'].append(dict(t='Ironclad', hp=10.0))
        else: gold(5)
    elif civ == 'Pashar':            # Imperial Firman: the Porte's favor among the city-states
        gold(1); p.prestige += 1
        ks = [kk for kk in self.world['minors'] if self.npc_alive(kk) and self.get_rel(p.pid, kk) < 9]
        if ks:
            kk = max(ks, key=lambda kk: (self.get_rel(p.pid, kk), kk)); self.set_rel(p.pid, kk, min(9, self.get_rel(p.pid, kk) + 1))
    elif civ == 'Zaporova':          # Free Steppe: land grants for settlers, at a price
        w = self.settle_target(p)
        if w and p.gold >= 3: p.gold -= 3; self.take(p, w, 'settle'); p.discovery += 1; self.ruins(p, w)
        else: gold(2)
    elif civ == 'Hanlin':            # Imperial Examination: able officials for every estate
        self.draw(p, 2)
        es = sorted(self.est_set(p), key=lambda e: p.est[e])
        if es: self.est_add(p, es[0], 1.0)
        gold(2)
    else:
        return False
    p.acts.add('use:faction'); self.stats['fcard_uses'] += 1; self.stats['kit_' + civ] += 1
    return True

_old_fv12 = Game8.fcard_value
def _fv12(self, p, c, left):
    v = _kit_val(self, p, c, left) if c.startswith('F:') else None
    return v if v is not None else _old_fv12(self, p, c, left)
_old_do12 = Game8.do_fcard
def _do12(self, p, c):
    if c.startswith('F:') and _kit_do(self, p, c): return
    return _old_do12(self, p, c)
Game8.fcard_value = _fv12; Game8.do_fcard = _do12

_old_lm12 = Game8.landmark_income
def _lm12(self, p):
    if self.q.get('kit') and p.civ in ('Qolla', 'Morwen'):
        if p.civ == 'Qolla': p.gold = min(self.q['gold_cap'], p.gold + 1)
        else: p.gold = min(self.q['gold_cap'], p.gold + min(2, sum(1 for f in self.fleets_of(p.pid) for x in f['ships'] if SHIPS[x['t']]['war'])))
        if p.civ == 'Qolla': return
        return
    return _old_lm12(self, p)
Game8.landmark_income = _lm12


# part 12b: every estate can complain, and Merchants can be pleased (by trade routes, not Luxuries)
if True:
    _EW_OLD = dict(ESTATE_WANTS)
_old_rend12 = Game8.est_round_end
def _rend12(self, p):
    if self.q.get('kit'):
        ESTATE_WANTS.pop('Merchants', None)
        es = self.est_set(p)
        sn = getattr(p, '_snap2', None)
        atwar = bool(self.wars_of(p))
        cur = dict(mil=p.works_spent['military'], disc=p.discovery, regions=len(self.owned(p.pid)))
        if not hasattr(p, 'quiet'): p.quiet = collections.Counter()
        if sn:
            p.quiet['army'] = 0 if (atwar or cur['mil'] > sn['mil']) else p.quiet['army'] + 1
            p.quiet['acad'] = 0 if cur['disc'] > sn['disc'] else p.quiet['acad'] + 1
            lost = sn['regions'] - cur['regions']
            if lost > 0 and 'Nobility' in es: self.est_add(p, 'Nobility', -1.5 * lost); self.stats['est_noble_loss'] += 1
        p._snap2 = cur
        if 'Army' in es and p.quiet['army'] >= 4: self.est_add(p, 'Army', -0.6); self.stats['est_army_halfpay'] += 1
        if 'Academy' in es and p.quiet['acad'] >= 4: self.est_add(p, 'Academy', -0.4); self.stats['est_acad_idle'] += 1
        if 'Crown' in es:
            un = sum(1 for r in self.owned(p.pid) if r['mood'] <= 0)
            if un: self.est_add(p, 'Crown', -min(1.0, 0.3 * un)); self.stats['est_crown_unrest'] += 1
        if 'Merchants' in es:
            nr = sum(1 for rn in getattr(p, 'routes_v3', {}) if self.route_works(p, rn) > 0)
            if nr: self.est_add(p, 'Merchants', 0.3 * min(4, nr))
    else:
        ESTATE_WANTS.update(_EW_OLD)
    return _old_rend12(self, p)
Game8.est_round_end = _rend12


_old_ss12 = Game8.sea_slots
def _ss12(self, p):
    return _old_ss12(self, p) + (2 if (self.q.get('kit') and p.civ == 'Zanjar') else 0)
Game8.sea_slots = _ss12


# ============ v0.3 test, part 13 (v3m): war goals, war exhaustion, treaty drafts
GOAL_OF_AIM = {'conquer': 'land', 'grab': 'land', 'revenge': 'reclaim', 'contain': 'disarm', 'aid': 'reparations', 'defend': 'hold'}
GOAL_ESTATE = {'land': ('Nobility',), 'reclaim': ('Nobility', 'Crown'), 'reparations': ('Merchants',), 'humble': ('Crown',), 'disarm': ('Army',), 'hold': ('Crown', 'Army')}

def _goal(self, w, pid):
    g = w.setdefault('goals', {})
    if pid not in g:
        aim = w['aims'].get(pid, 'defend')
        gl = GOAL_OF_AIM.get(aim, 'reparations')
        if gl == 'disarm' and self.rng.random() < 0.5: gl = 'humble'
        g[pid] = gl; self.stats['goal_' + gl] += 1
    return g[pid]

def _exh(self, w, pid):
    e = w.setdefault('ex', {}).setdefault(pid, collections.Counter())
    return sum(e.values())

def _exh_tick(self, w, a, b):
    last = w.setdefault('exlast', {a: w['score'][a], b: w['score'][b]})
    for x, y in ((a, b), (b, a)):
        px = self.players[x]
        e = w.setdefault('ex', {}).setdefault(x, collections.Counter())
        cats = self.categories(px)
        mat_bad = px.gold < 2 or (getattr(px, 'mob', 0) >= 2 and not {'Provisions', 'Materiel'} <= cats)
        if getattr(px, 'mob', 0) == 3 and px.gold < 12: mat_bad = True
        e['mat'] = min(4, e['mat'] + 1) if mat_bad else max(0, e['mat'] - (1 if px.gold >= 10 else 0))
        unrest = any(r['mood'] <= 0 for r in self.owned(x))
        griev = any(px.est.get(es, 0) < self.q['griev_at'] for es in self.est_set(px)) if hasattr(px, 'est') else False
        e['will'] = min(4, e['will'] + 1) if (unrest or griev) else max(0, e['will'] - 1)
        gained = w['score'][x] - last.get(x, 0)
        e['mom'] = max(0, e['mom'] - 1) if gained >= 1 else min(4, e['mom'] + 1)
        last[x] = w['score'][x]
        E = sum(e.values()); px.exh = max(getattr(px, 'exh_round', {}).get(self.turn, 0), E)
        px.exh_round = {self.turn: px.exh}
        self.stats['exh_sum'] += E; self.stats['exh_n'] += 1
        if E >= 10: self.stats['exh_broken'] += 1

def _drafts(self, w, L, T, X):
    """Three treaty drafts the ambassadors bring back, each worth about the war-score gap."""
    gl, gt = self.goal(w, L), self.goal(w, T)
    if X <= 0:
        return [dict(name='white', pts=0, form='none')]
    form_L = {'land': 'land', 'reclaim': 'land', 'reparations': 'gold', 'humble': 'prestige', 'disarm': 'disarm', 'hold': 'gold'}[gl]
    form_T = 'gold' if self.players[T].gold >= 3 * X or gt == 'hold' else ('prestige' if self.players[T].prestige >= X else 'gold')
    if form_T == form_L: form_T = 'prestige' if form_L != 'prestige' else 'gold'
    return [dict(name='victor', pts=X, form=form_L), dict(name='vanquished', pts=X, form=form_T),
            dict(name='honour', pts=max(0, X // 2), form='gold', honour=True)]

def _apply_draft(self, w, k, L, T, d, why, coll):
    pw, pl = self.players[L], self.players[T]
    gc = self.q['gold_cap']; gpp = self.q['gold_per_point']; rest = d['pts']
    paid = collections.Counter(); mine = {r['name'] for r in self.owned(L)}
    forms = [d['form'], 'gold', 'prestige', 'land']
    for f in forms:
        if rest <= 0: break
        if f == 'gold':
            g = min(int(pl.gold) // gpp, rest)
            if g > 0: pl.gold -= g * gpp; pw.gold = min(gc, pw.gold + g * gpp); rest -= g; paid['gold'] += g * gpp
        elif f == 'prestige':
            t = min(pl.prestige, rest)
            if t > 0: pl.prestige -= t; pw.prestige += t; rest -= t; paid['prest'] += t
        elif f == 'disarm' and rest >= 3:
            for a in self.armies_of(T):
                drop = len(a['units']) // 3
                for u in sorted(a['units'], key=lambda u: UCOST[u['t']])[:drop]: a['units'].remove(u)
            pl.mob = 0; pl.disarmed = self.turn + 4; rest -= 3; paid['disarm'] += 1
        elif f == 'land':
            cl = getattr(pw, 'claims', {})
            cands = [r for r in self.owned(T) if r['kind'] != 'capital' and r['adj'] & mine]
            cands.sort(key=lambda r: (0 if (r['name'] in cl and cl[r['name']][0] == T) else 1, -r['level'], r['name']))
            for r in cands:
                if 2 * r['level'] > rest + 1: continue
                self.take(pw, r['name'], 'annex'); rest -= 2 * r['level']; paid['regions'] += 1; mine.add(r['name'])
                if not hasattr(pl, 'claims'): pl.claims = {}
                pl.claims[r['name']] = (L, self.turn + 12)
                pw.infamy = getattr(pw, 'infamy', 0.0) + 1.0
                if rest <= 0: break
    # did each side get what it went to war for?
    for x, gx in ((L, self.goal(w, L)), (T, self.goal(w, T))):
        px = self.players[x]
        met = (gx in ('land', 'reclaim') and x == L and paid['regions']) or (gx == 'reparations' and x == L and paid['gold']) or \
              (gx == 'humble' and x == L and paid['prest']) or (gx == 'disarm' and x == L and paid['disarm']) or (gx == 'hold' and not (x == T and paid['regions']))
        if met:
            px.prestige += 1; self.stats['goal_met'] += 1
            for es in GOAL_ESTATE[gx]:
                if es in self.est_set(px): self.est_add(px, es, 1.5)
        else:
            self.stats['goal_missed'] += 1
    del self.wars[k]
    rel = 4 if d.get('agreed') else (2 if paid['regions'] else 3)
    self.set_rel(L, T, rel)
    self.set_truce(k, self.q['truce_full'] + (2 if d.get('honour') else 0))
    self.stats['peace_terms'] += 1; self.stats['peace_why_' + why] += 1; self.stats['peace_X'] += d['pts']
    self.stats['draft_' + d['name']] += 1
    for t, v in paid.items(): self.stats['term_' + t] += v
    self.stats['war_rounds_total'] += self.turn - w['start']
    if d['pts'] == 0: self.stats['white_peace'] += 1
    if coll: self.stats['capitulations'] += 1
    for x in (L, T):
        if 'ex' in w: self.stats['exh_at_peace'] += sum(w['ex'].get(x, {}).values())

def _peace13(self):
    for k, w in list(self.wars.items()):
        a, b = k
        if a < 0 or b < 0 or a >= self.n or b >= self.n: continue
        if w['kind'] == 'full' and self.q.get('occupation_pts'):
            ww = self.war(a, b)
            for x, y in ((a, b), (b, a)):
                held = sum(1 for r in self.owned(x) if r.get('prev_owner') == y)
                m = (1.5 if self.q.get('kit') else 2) if (self.q.get('doctrines') and self.players[x].civ == 'Zaporova') else 1
                ww['score'][x] += m * self.q['occupation_pts'] * min(3, held)
        if w['kind'] == 'dispute':
            for x, y in ((a, b), (b, a)):
                px = self.players[x]
                if px.focus != 'war' and self.side_strength(x) < 1.3 * max(1.0, self.side_strength(y)) and self.rng.random() < 0.35:
                    del self.wars[k]; self.stats['dispute_dropped'] += 1; self.set_truce(k, self.q['truce_dispute']); break
            continue
        w = self.war(a, b)
        self.goal(w, a); self.goal(w, b)
        self.exh_tick(w, a, b)
        Ea, Eb = self.exh(w, a), self.exh(w, b)
        wa, wb = self.wants_peace(w, a, b), self.wants_peace(w, b, a)
        if Ea >= 7 and not wa: wa = 'exhausted'
        if Eb >= 7 and not wb: wb = 'exhausted'
        if not wa and not wb: continue
        self.stats['talks'] += 1
        L, T = (a, b) if w['score'][a] >= w['score'][b] else (b, a)
        diff = w['score'][L] - w['score'][T]
        X = int(max(0, diff - self.q.get('held_credit', 1) * w['taken'][L]))
        ds = self.drafts(w, L, T, X)
        if self.wonder_has(self.players[L], 'Aether Telegraph') or self.wonder_has(self.players[T], 'Aether Telegraph'):
            if X > 0: ds.append(dict(name='telegraph', pts=max(0, X - 1), form=ds[0]['form']))
        EL, ET = self.exh(w, L), self.exh(w, T)
        wL, wT = (wa, wb) if L == a else (wb, wa)
        collT = self.collapsing(w, T, L)
        # leader's pick
        if len(ds) == 1: pickL = pickT = 0
        else:
            pickL = 2 if (wL in ('weary', 'merchants', 'exhausted') or EL >= 7) else 0
            pickT = 0 if collT else 1
        fightL = (not wL) and EL < 7 and diff <= 8 and self.rng.random() < 0.6
        rT = self.side_strength(T) / max(1.0, self.side_strength(L))
        fightT = (not collT) and ET < 10 and ((rT >= 0.8 and diff <= 4 and ET < 6) or (self.players[T].focus == 'war' and ET < 5)) and wT not in ('exhausted', 'collapse')
        if EL >= 10: fightL = False
        if fightL or fightT:
            self.stats['fight_on_L' if fightL else 'fight_on_T'] += 1
            if fightT and not fightL: w['ex'][T]['will'] = min(4, w['ex'][T]['will'] + 1)
            continue
        if pickL == pickT: d = dict(ds[pickL]); d['agreed'] = True; self.stats['draft_agreed'] += 1
        else: d = dict(ds[pickL] if diff >= 3 else ds[pickT])
        self.apply_draft(w, k, L, T, d, wT or wL or 'talks', collT)

Game8.goal = _goal; Game8.exh = _exh; Game8.exh_tick = _exh_tick; Game8.drafts = _drafts; Game8.apply_draft = _apply_draft

_core_peace_prev = _old_pr9
def _peace_dispatch(self):
    return _peace13(self) if self.q.get('v3m') else _core_peace_prev(self)
_old_pr9 = _peace_dispatch

# exhaustion makes the war itself dearer
_old_mob13 = Game8.mobilize
def _mob13(self, p):
    g0 = p.gold
    _old_mob13(self, p)
    if self.q.get('v3m') and self.wars_of(p):
        E = getattr(p, 'exh', 0)
        if E >= 4:
            extra = min(4.0, (0.2 if E < 7 else 0.4) * max(0.0, g0 - p.gold))
            p.gold = max(0, p.gold - extra); self.stats['exh_gold'] += extra
    elif self.q.get('v3m'): p.exh = 0
Game8.mobilize = _mob13

_old_sc13 = Game8.support_chance
def _sc13(self, p):
    c = _old_sc13(self, p)
    if self.q.get('v3m') and c > 0 and getattr(p, 'exh', 0) >= 7: c = min(0.6, c + 0.1)
    return c
Game8.support_chance = _sc13


# ============ part 14: Aether and the Wonders of the Age
AETHER_RT = {'Wild Moor', 'Old Castle', 'University Town'}
CATEGORY['Aether'] = ('Aether',)
_old_good14 = Game8.good
def _good14(self, r):
    if self.q.get('aether') and r.get('rtype') in AETHER_RT and not r.get('far'):
        BASE_PRICE.setdefault('Aether', 6)
        if 'Aether' not in self.price: self.price['Aether'] = BASE_PRICE['Aether']
        return 'Aether'
    return _old_good14(self, r)
Game8.good = _good14

WONDERS = [  # name, cost, second category, what it does
    ('Cloud Dreadnought', 16, 'Fuel', 'war score +1 a round in every war; your attacks see through fog'),
    ('Aether Telegraph', 12, 'Materiel', 'peace talks bring a fourth, cheaper draft; +1 relation drift with all'),
    ('Grand Difference Engine', 14, 'Materiel', '+2 Works a round'),
    ('Clockwork Legion', 14, 'Fuel', 'two Landships that never cost mobilization'),
    ('Sky Lighthouse', 12, 'Luxuries', '+1 to every sea route, +1 port slot'),
    ("Philosopher's Foundry", 16, 'Materiel', 'counts as having Materiel, Fuel and Provisions'),
    ('Great Orrery', 12, 'Luxuries', '+1 discovery a round'),
    ('Mirror of the Fey Court', 12, 'Luxuries', 'estates drift toward content (+0.3 each a round)'),
]

def _wonder_has(self, p, name):
    return name in getattr(p, 'wonders', ())

def _wonders_init(self):
    if not hasattr(self, 'wrow'):
        deck = list(WONDERS); self.rng.shuffle(deck)
        self.wdeck = deck; self.wrow = [self.wdeck.pop() for _ in range(3)]
        self.wprog = collections.defaultdict(collections.Counter)

def _wonder_round(self, p):
    self.wonders_init()
    if not hasattr(p, 'wonders'): p.wonders = []
    cats = self.categories(p)
    surplus = p.gold - (10 if self.wars_of(p) else 6)
    want = p.focus in ('build', 'explore') or p.gold >= 14 or (self.q.get('tracks2') and p.focus == 'war' and not self.wars_of(p) and p.gold >= 10)
    if surplus < 2 or not want or not self.wrow: return
    # back the wonder closest to completion that suits us
    def eff(wd): return (1.0 if 'Aether' in cats else 0.5) * (1.0 if wd[2] in cats else 0.75)
    MARTIAL = ('Cloud Dreadnought', 'Clockwork Legion')
    def pref(wd): return 1.6 if (p.focus == 'war' and wd[0] in MARTIAL) else 1.0
    opts = [wd for wd in self.wrow if not (self.q.get('tracks2') and p.focus == 'war' and wd[0] not in MARTIAL and p.gold < 16)]
    if not opts: return
    best = max(opts, key=lambda wd: (self.wprog[wd[0]][p.pid] + 0.01) / wd[1] * eff(wd) * pref(wd))
    put = min(int(surplus), 4)
    p.gold -= put
    self.wprog[best[0]][p.pid] += put * eff(best); self.stats['wonder_gold'] += put
    if 'Aether' not in cats: self.stats['wonder_no_aether'] += 1
    if self.wprog[best[0]][p.pid] >= best[1]:
        self.complete_wonder(p, best)

def _complete_wonder(self, p, wd):
    name = wd[0]
    p.wonders.append(name); p.vp += 3; p.vp_src['Wonders'] += 3; p.prestige += 2
    self.stats['wonders_built'] += 1; self.stats['wonder_' + name.split()[0]] += 1
    for q, v in self.wprog[name].items():
        if q != p.pid and v > 0:
            pq = self.players[q]; back = int(v * 0.6)
            pq.gold = min(self.q['gold_cap'], pq.gold + back); self.stats['wonder_refund'] += back
            if v >= wd[1] / 2 and not self.q.get('awards'): pq.vp += 1; pq.vp_src['Wonders'] += 1; self.stats['wonder_patent'] += 1
    del self.wprog[name]
    self.wrow.remove(wd)
    if self.wdeck: self.wrow.append(self.wdeck.pop())
    if name == 'Clockwork Legion':
        ar = self.armies_of(p.pid)
        if ar:
            for _ in range(2): ar[0]['units'].append(dict(t='Landship', hp=10.0, clock=True))

Game8.wonder_has = _wonder_has; Game8.wonders_init = _wonders_init; Game8.wonder_round = _wonder_round; Game8.complete_wonder = _complete_wonder

_old_rend14 = Game8.est_round_end
def _rend14(self, p):
    r = _old_rend14(self, p)
    if self.q.get('wonders'):
        self.wonder_round(p)
        if self.wonder_has(p, 'Great Orrery'): p.discovery += 1
        if self.wonder_has(p, 'Mirror of the Fey Court'):
            for e in self.est_set(p): self.est_add(p, e, 0.3)
        if self.wonder_has(p, 'Aether Telegraph') and self.turn % 3 == 0:
            for q in range(self.n):
                if q != p.pid and self.get_rel(p.pid, q) < 7: self.set_rel(p.pid, q, self.get_rel(p.pid, q) + 1)
        if self.wonder_has(p, 'Cloud Dreadnought'):
            for q in range(self.n):
                if q != p.pid and self.at_war(p.pid, q):
                    w = self.war(p.pid, q)
                    if w and w['kind'] == 'full': w['score'][p.pid] += 1
    return r
Game8.est_round_end = _rend14

_old_pw14 = Game8.passive_works
def _pw14(self, p):
    W = _old_pw14(self, p)
    return W + (2 if self.wonder_has(p, 'Grand Difference Engine') else 0)
Game8.passive_works = _pw14

_old_cat14 = Game8.categories
def _cat14(self, p):
    c = _old_cat14(self, p)
    if self.wonder_has(p, "Philosopher's Foundry"): c = c | {'Materiel', 'Fuel', 'Provisions'}
    return c
Game8.categories = _cat14

_old_ss14 = Game8.sea_slots
def _ss14(self, p):
    return _old_ss14(self, p) + (1 if self.wonder_has(p, 'Sky Lighthouse') else 0)
Game8.sea_slots = _ss14

_old_rw14 = Game8.route_works
def _rw14(self, p, rn):
    v = _old_rw14(self, p, rn)
    rt = getattr(p, 'routes_v3', {}).get(rn)
    if v > 0 and rt and rt.get('mode') == 'sea' and self.wonder_has(p, 'Sky Lighthouse'): v += 1
    return v
Game8.route_works = _rw14

_old_fog14 = Game8.fog
def _fog14(self, p, a, n):
    return 1.0 if self.wonder_has(p, 'Cloud Dreadnought') else _old_fog14(self, p, a, n)
Game8.fog = _fog14



# ============ part 15: organic reactions to war (replaces the infamy counter), reasons for war
# params: reactions=False
def _war_reason(self, p, q, rname):
    """Is there a reason the public will accept? Organic: nothing is a token."""
    cl = getattr(p, 'claims', {})
    if rname in cl and cl[rname][0] == q: return 'claim'
    if any(v[0] == q and v[1] >= self.turn for v in cl.values()): return 'claim'
    if self.get_rel(p.pid, q) <= 2: return 'grievance'          # border incidents, embargoes, insults, old wars
    for x in range(self.n):
        if x not in (p.pid, q) and self.at_war(x, q) and (self.has_pact(p.pid, x) or self.get_rel(p.pid, x) >= 7): return 'ally'
    rf = getattr(self, 'rfeel', {})
    if rf.get((rname, p.pid), 0) >= 1.0: return 'liberation'    # the region wants to join you
    return None

def _react(self, p, q, rname, reason):
    mine = {r['name'] for r in self.owned(p.pid)}
    border = set().union(*[self.R[n]['adj'] for n in mine]) if mine else set()
    half = 0.5 if reason else 1.0
    tot = 0
    for x in range(self.n):
        if x in (p.pid, q): continue
        rxq = self.get_rel(x, q)
        if self.at_war(x, q) or rxq <= 3: d = 0                     # no love lost for the victim
        elif self.has_pact(x, q) or rxq >= 7: d = -3                 # friends and allies care a lot
        else:
            d = -1
            if {r['name'] for r in self.owned(x)} & border: d = -2   # a neighbor of the aggressor wonders who is next
        d = int(round(d * half))
        if d: self.set_rel(x, p.pid, max(1, self.get_rel(x, p.pid) + d)); tot += d
    for kk in self.world['minors']:
        if not self.npc_alive(kk): continue
        rq = self.get_rel(q, kk)
        near = any(r.get('npc') == kk and r['name'] in border for r in self.R.values())
        d = -2 if rq >= 7 else (-1 if near else 0)
        d = int(round(d * half))
        if d: self.set_rel(p.pid, kk, max(0, self.get_rel(p.pid, kk) + d)); tot += d
    self.stats['react_rel'] += tot
    return tot

_old_sw15 = Game8.start_war
def _sw15(self, p, q, rname):
    if not (self.q.get('reactions') and q is not None and 0 <= q < self.n and not self.at_war(p.pid, q)):
        return _old_sw15(self, p, q, rname)
    reason = self.war_reason(p, q, rname)
    self.stats['war_reason_' + (reason or 'none')] += 1
    r = _old_sw15(self, p, q, rname)
    w = self.war(p.pid, q)
    if w is not None:
        w['popular'] = (p.pid, self.turn + 4, 1 if reason else -1)
        self.react(p, q, rname, reason)
        if 'Crown' in self.est_set(p): self.est_add(p, 'Crown', 0.5 if reason else -0.5)
    return r

_old_sc15 = Game8.support_chance
def _sc15(self, p):
    c = _old_sc15(self, p)
    if self.q.get('reactions') and c > 0:
        for w in self.wars_of(p):
            pop = w.get('popular')
            if pop and pop[0] == p.pid and self.turn <= pop[1]:
                c = max(0.0, min(0.6, c - 0.1 * pop[2])); break
    return c

_old_wc15 = Game8.war_cost
def _wc15(self, p, rname):
    c = _old_wc15(self, p, rname)
    if self.q.get('reactions') and c != 0.0:
        q = self.R[rname]['owner']
        if q is not None and 0 <= q < self.n and not self.at_war(p.pid, q):
            reason = self.war_reason(p, q, rname)
            c += -0.1 if reason else 0.15
            friends = sum(1 for x in range(self.n) if x not in (p.pid, q) and (self.has_pact(x, q) or self.get_rel(x, q) >= 7))
            c += 0.04 * friends * (0.5 if reason else 1.0)
    return c

# with reactions on, the infamy counter's effects are off
_old_wc11_inf = _wc11
Game8.war_reason = _war_reason; Game8.react = _react; Game8.start_war = _sw15; Game8.support_chance = _sc15; Game8.war_cost = _wc15


# ============ part 16: hybrid strategies (test only)
# params: hybrid=False. Each bot gets a plan: pure, blend (60/40 each round) or pivot (switch after round 8)
FOCI = ('build', 'explore', 'trade', 'war')
_old_init16 = Game8.__init__
def _init16(self, seed, params=None, log=False):
    _old_init16(self, seed, params, log)
    if self.q.get('hybrid'):
        rr = random.Random(seed * 7 + 3)
        for p in self.players:
            a = p.focus; u = rr.random()
            if u < 0.4: p.plan = ('pure', a, a)
            else:
                b = rr.choice([f for f in FOCI if f != a])
                p.plan = ('blend' if u < 0.7 else 'pivot', a, b)
Game8.__init__ = _init16

_old_rend16 = Game8.est_round_end
def _rend16(self, p):
    r = _old_rend16(self, p)
    if self.q.get('hybrid') and hasattr(p, 'plan'):
        kind, a, b = p.plan
        if kind == 'blend': p.focus = a if self.rng.random() < 0.6 else b
        elif kind == 'pivot': p.focus = a if self.turn < 8 else b
    return r
Game8.est_round_end = _rend16


# ============ part 17 (v3o): one-shot stances in peace talks
# params: stances=False
STANCE = {'maximalist': 3, 'moderate': 2, 'minimalist': 1, 'neutral': 0, 'concessions': -1, 'capitulation': -3}
LEVEL_PTS = {0.5: 1, 1: 2, 1.5: 3, 2: 4, 2.5: 5, 3: 7}

def _stances_open(self, w, me, foe):
    """Which stances this side may take: set by war score and by the home front."""
    pm = self.players[me]; es = self.est_set(pm)
    lead = w['score'][me] - w['score'][foe]
    E = self.exh(w, me); ex = w.get('ex', {}).get(me, collections.Counter())
    hawk = any(e in es and pm.est.get(e, 0) >= 2 for e in ('Army', 'Nobility'))
    dove = any(e in es and pm.est.get(e, 0) < self.q['griev_at'] for e in ('Merchants', 'Workers')) or ex['will'] >= 3
    shift = 1 if hawk else 0
    capital = any(r['kind'] == 'capital' and r.get('prev_owner') == foe for r in self.owned(me))
    ok = ['concessions', 'capitulation']
    if lead >= -3 + 0: ok.append('neutral')
    if lead >= 0 - shift: ok.append('minimalist')
    if lead >= 2 - shift: ok.append('moderate')
    if (lead >= 5 - shift or capital) and not dove and E < 7: ok.append('maximalist')
    fight = E < 10
    if E >= 10: ok = [s for s in ok if STANCE[s] <= 1]
    return ok, fight, hawk, dove

def _pick_stance(self, w, me, foe, wants, coll):
    ok, fight, hawk, dove = self.stances_open(w, me, foe)
    pm = self.players[me]; lead = w['score'][me] - w['score'][foe]; E = self.exh(w, me)
    rme = self.side_strength(me) / max(1.0, self.side_strength(foe))
    if fight:
        if lead > 0 and not wants and E < 7 and self.rng.random() < 0.6: return 'fight'
        if lead <= 0 and not coll and wants not in ('exhausted', 'collapse') and E < 6 and \
           ((rme >= 0.8 and -lead <= 4) or (pm.focus == 'war' and E < 5)) and self.rng.random() < 0.7: return 'fight'
    if coll or E >= 10: return 'capitulation'
    pos = [s for s in ok if STANCE[s] > 0]
    if pos:
        top = max(pos, key=lambda s: STANCE[s])
        if wants in ('weary', 'merchants', 'exhausted') or E >= 7 or self.rng.random() < 0.35:
            lower = [s for s in pos if STANCE[s] == STANCE[top] - 1]
            return lower[0] if lower else top
        return top
    if lead <= -3: return 'concessions'
    return 'neutral' if 'neutral' in ok else 'concessions'

def _talks17(self, w, k, a, b, wa, wb):
    sa = self.pick_stance(w, a, b, wa, self.collapsing(w, a, b))
    sb = self.pick_stance(w, b, a, wb, self.collapsing(w, b, a))
    self.stats['stance_' + sa] += 1; self.stats['stance_' + sb] += 1
    if 'fight' in (sa, sb):
        self.stats['talks_fight'] += 1; return
    va, vb = STANCE[sa], STANCE[sb]
    s = va + vb
    if s >= 2:
        self.stats['talks_deadlock'] += 1
        for x in (a, b): w['ex'][x]['mom'] = min(4, w['ex'][x]['mom'] + 1)   # nothing gained at the table either
        return
    # who is asking?
    if va > 0: L, T, ask = a, b, va
    elif vb > 0: L, T, ask = b, a, vb
    else:
        L, T, ask = (a, b, 0) if w['score'][a] >= w['score'][b] else (b, a, 0)
    lvl = ask if s <= 0 else ask - 0.5
    if s == 1: self.stats['talks_compromise'] += 1
    else: self.stats['talks_deal'] += 1
    pts = LEVEL_PTS.get(lvl, 0) if lvl > 0 else 0
    gl = self.goal(w, L)
    form = {'land': 'land', 'reclaim': 'land', 'reparations': 'gold', 'humble': 'prestige', 'disarm': 'disarm', 'hold': 'gold'}[gl]
    if (sa == 'capitulation' and T == a) or (sb == 'capitulation' and T == b): form = 'land' if form == 'gold' and gl != 'reparations' else form
    d = dict(name=('compromise' if s == 1 else ('white' if pts == 0 else 'deal')), pts=pts, form=form, agreed=(s == 0), honour=(pts == 0))
    # the home front judges the peace
    for x, sx in ((a, sa), (b, sb)):
        px = self.players[x]; es = self.est_set(px)
        if STANCE[sx] < 0:
            for e in ('Army', 'Nobility'):
                if e in es and px.est.get(e, 0) >= 2: self.est_add(px, e, -1.5); self.stats['hawks_humiliated'] += 1
    self.apply_draft(w, k, L, T, d, 'talks', self.collapsing(w, T, L))

Game8.stances_open = _stances_open; Game8.pick_stance = _pick_stance; Game8.talks17 = _talks17

def _peace17(self):
    for k, w in list(self.wars.items()):
        a, b = k
        if a < 0 or b < 0 or a >= self.n or b >= self.n: continue
        if w['kind'] == 'full' and self.q.get('occupation_pts'):
            ww = self.war(a, b)
            for x, y in ((a, b), (b, a)):
                held = sum(1 for r in self.owned(x) if r.get('prev_owner') == y)
                m = (1.5 if self.q.get('kit') else 2) if (self.q.get('doctrines') and self.players[x].civ == 'Zaporova') else 1
                ww['score'][x] += m * self.q['occupation_pts'] * min(3, held)
        if w['kind'] == 'dispute':
            for x, y in ((a, b), (b, a)):
                px = self.players[x]
                if px.focus != 'war' and self.side_strength(x) < 1.3 * max(1.0, self.side_strength(y)) and self.rng.random() < 0.35:
                    del self.wars[k]; self.stats['dispute_dropped'] += 1; self.set_truce(k, self.q['truce_dispute']); break
            continue
        w = self.war(a, b)
        self.goal(w, a); self.goal(w, b)
        self.exh_tick(w, a, b)
        Ea, Eb = self.exh(w, a), self.exh(w, b)
        wa, wb = self.wants_peace(w, a, b), self.wants_peace(w, b, a)
        if Ea >= 7 and not wa: wa = 'exhausted'
        if Eb >= 7 and not wb: wb = 'exhausted'
        if not wa and not wb: continue
        self.stats['talks'] += 1
        self.talks17(w, k, a, b, wa, wb)

_core_peace_prev17 = _old_pr9
def _peace_dispatch17(self):
    return _peace17(self) if self.q.get('stances') else _core_peace_prev17(self)
_old_pr9 = _peace_dispatch17


# ============ part 18 (v3p): stances become contextual term packages
# params: packages=False
# What each estate wants out of a peace (used for Maximalist extras and for judging the treaty at home)
ESTATE_DEMAND = {'Nobility': 'land', 'Army': 'disarm', 'Crown': 'prestige', 'Merchants': 'gold', 'Workers': 'gold',
                 'Clergy': 'prestige', 'Admiralty': 'port', 'Industrialists': 'industry', 'Academy': 'aether'}

_old_take18 = Game8.take
def _take18(self, p, rname, how):
    old = self.R[rname]['owner']
    r = _old_take18(self, p, rname, how)
    if self.q.get('packages') and how == 'conquest' and old is not None and 0 <= old < self.n:
        w = self.wars.get(self.key(p.pid, old))
        if w is not None:
            occ = w.setdefault('occ', {})
            if rname in occ.get(old, set()): occ[old].discard(rname)      # retaken
            else: occ.setdefault(p.pid, set()).add(rname)
    return r
Game8.take = _take18

_old_sw18 = Game8.start_war
def _sw18(self, p, q, rname):
    new = q is not None and 0 <= q < self.n and not self.at_war(p.pid, q)
    r = _old_sw18(self, p, q, rname)
    if self.q.get('packages') and new:
        w = self.wars.get(self.key(p.pid, q))
        if w is not None:
            w['over'] = {p.pid: rname}
            cl = getattr(self.players[q], 'claims', {})
            tq = [n for n, v in cl.items() if v[0] == p.pid and self.R[n]['owner'] == p.pid]
            if tq: w['over'][q] = tq[0]
    return r
Game8.start_war = _sw18

def _lead_est(self, p, prefer=('Nobility', 'Army', 'Crown', 'Merchants', 'Admiralty', 'Industrialists', 'Academy', 'Clergy', 'Workers')):
    es = self.est_set(p)
    cand = [e for e in prefer if e in es]
    return max(cand, key=lambda e: (p.est.get(e, 0), -prefer.index(e))) if cand else None

def _border_regions(self, frm, to):
    mine = {r['name'] for r in self.owned(to)}
    return [r for r in self.owned(frm) if r['kind'] != 'capital' and r['adj'] & mine]

def _package(self, w, A, B, lvl):
    """The concrete terms side A would sign at stance level lvl (0 = status quo ante)."""
    occ = w.get('occ', {})
    occA = {n for n in occ.get(A, set()) if self.R[n]['owner'] == A}
    occB = {n for n in occ.get(B, set()) if self.R[n]['owner'] == B}
    lead = max(0.0, w['score'][A] - w['score'][B])
    pk = dict(keep=set(), give_back=set(), back_to_A=set(), cede=[], gold=0, prestige=0, disarm=False, extra=None, label='')
    if lvl <= 0:
        pk.update(give_back=occA, back_to_A=occB, label='status quo ante: prewar borders')
        return pk
    pk['keep'] = occA
    if lvl == 1:
        pk['label'] = 'keep what we hold' if occA else 'token reparations'
        if not occA: pk['gold'] = 3
        return pk
    pk['back_to_A'] = occB
    tgt = w.get('over', {}).get(A)
    border = self.border_regions(B, A)
    if tgt and self.R[tgt]['owner'] == B and tgt not in occA: pk['cede'].append(tgt)
    elif not occA and border:
        pk['cede'].append(min(border, key=lambda r: (r['level'], r['name']))['name'])
    pk['gold'] = int(2 * max(1.0, lead))
    pk['label'] = 'our land back, the province we fought over, reparations'
    if lvl >= 3:
        pk['gold'] = int(3 * max(1.0, lead))
        e = self.lead_est(self.players[A]); pk['extra'] = e
        want = ESTATE_DEMAND.get(e)
        rest = [r for r in border if r['name'] not in pk['cede']]
        if want == 'land' and rest: pk['cede'].append(max(rest, key=lambda r: r['level'])['name'])
        elif want == 'port':
            ports = [r for r in rest if r.get('seas')]
            if ports: pk['cede'].append(ports[0]['name'])
            else: pk['gold'] += 3
        elif want == 'industry':
            ind = [r for r in rest if set(CATEGORY.get(self.good(r) or '', ())) & {'Materiel', 'Fuel'}]
            if ind: pk['cede'].append(ind[0]['name'])
            else: pk['gold'] += 3
        elif want == 'aether':
            ae = [r for r in rest if self.good(r) == 'Aether' or r.get('rtype') == 'University Town']
            if ae: pk['cede'].append(ae[0]['name'])
            else: pk['prestige'] += 2
        elif want == 'disarm': pk['disarm'] = True
        elif want == 'prestige': pk['prestige'] += 3
        elif want == 'gold': pk['gold'] = int(pk['gold'] * 1.5)
        pk['label'] = 'large cessions, heavy reparations' + (f', and what the {e} want' if e else '')
    return pk

def _apply_package(self, w, k, A, B, pk, why, coll, agreed=False, payer_extra=0):
    pa, pb = self.players[A], self.players[B]
    gc = self.q['gold_cap']; got = collections.Counter()
    def move(n, to):
        if self.R[n]['owner'] != to and self.R[n]['kind'] != 'capital':
            frm = self.R[n]['owner']
            self.take(self.players[to], n, 'annex'); got['land_' + str(to)] += 1
            if frm is not None and 0 <= frm < self.n:
                pf = self.players[frm]
                if not hasattr(pf, 'claims'): pf.claims = {}
                pf.claims[n] = (to, self.turn + 12)
    for n in pk['give_back']:
        prev = self.R[n].get('prev_owner')
        if prev == B: move(n, B)
    for n in pk['back_to_A']: move(n, A)
    for n in pk['cede']: move(n, A)
    g = min(int(pb.gold), pk['gold'])
    pb.gold -= g; pa.gold = min(gc, pa.gold + g); got['gold'] += g
    short = pk['gold'] - g
    pr = min(pb.prestige, pk['prestige'] + short // 3)
    pb.prestige -= pr; pa.prestige += pr; got['prest'] += pr
    if pk['disarm']:
        for a in self.armies_of(B):
            drop = len(a['units']) // 3
            for u in sorted(a['units'], key=lambda u: UCOST[u['t']])[:drop]: a['units'].remove(u)
        pb.mob = 0; pb.disarmed = self.turn + 4; got['disarm'] += 1
    if payer_extra:   # mutual concessions: the conceding side adds a little
        x = min(int(pb.gold), payer_extra); pb.gold -= x; pa.gold = min(gc, pa.gold + x); got['gold'] += x
    # the home fronts judge the treaty, estate by estate
    gainA = got['land_' + str(A)]; gainB = got['land_' + str(B)]
    for x, gained, lost in ((A, gainA, gainB), (B, gainB, gainA)):
        px = self.players[x]; es = self.est_set(px)
        for e in es:
            want = ESTATE_DEMAND.get(e)
            sat = None
            if want in ('land', 'port', 'industry', 'aether'): sat = gained > 0 if x == A else (lost == 0)
            elif want == 'gold': sat = (got['gold'] > 0) if x == A else (got['gold'] <= 2)
            elif want == 'prestige': sat = (got['prest'] > 0 or pk['label'].startswith('large')) if x == A else (got['prest'] == 0)
            elif want == 'disarm': sat = bool(got['disarm']) if x == A else not got['disarm']
            if sat is None: continue
            if sat: self.est_add(px, e, 0.6); self.stats['est_treaty_pleased'] += 1
            elif e in ('Army', 'Nobility', 'Crown'): self.est_add(px, e, -0.8); self.stats['est_treaty_soured'] += 1
    # the war goals, as before
    for x in (A, B):
        gx = self.goal(w, x); px = self.players[x]
        met = (gx in ('land', 'reclaim') and got['land_' + str(x)] > 0) or (gx == 'reparations' and x == A and got['gold'] > 0) or \
              (gx == 'humble' and x == A and got['prest'] > 0) or (gx == 'disarm' and x == A and got['disarm']) or \
              (gx == 'hold' and got['land_' + str(A if x == B else B)] == 0)
        if met:
            px.prestige += 1; self.stats['goal_met'] += 1; px.goals_met = getattr(px, 'goals_met', 0) + 1
            for es in GOAL_ESTATE[gx]:
                if es in self.est_set(px): self.est_add(px, es, 1.0)
        else: self.stats['goal_missed'] += 1
    del self.wars[k]
    lost_any = got['land_' + str(A)] + got['land_' + str(B)]
    self.set_rel(A, B, 4 if agreed else (2 if got['land_' + str(A)] else 3))
    self.set_truce(k, self.q['truce_full'] + (2 if pk['label'].startswith('status') else 0))
    self.stats['peace_terms'] += 1; self.stats['pkg_' + pk['label'].split(':')[0].split(',')[0].replace(' ', '_')] += 1
    self.stats['term_gold'] += got['gold']; self.stats['term_regions'] += got['land_' + str(A)]; self.stats['term_returned'] += got['land_' + str(B)]
    self.stats['term_prest'] += got['prest']; self.stats['term_disarm'] += got['disarm']
    self.stats['war_rounds_total'] += self.turn - w['start']
    if coll: self.stats['capitulations'] += 1

def _talks18(self, w, k, a, b, wa, wb):
    if not self.q.get('packages'): return _talks17(self, w, k, a, b, wa, wb)
    sa = self.pick_stance(w, a, b, wa, self.collapsing(w, a, b))
    sb = self.pick_stance(w, b, a, wb, self.collapsing(w, b, a))
    self.stats['stance_' + sa] += 1; self.stats['stance_' + sb] += 1
    if 'fight' in (sa, sb): self.stats['talks_fight'] += 1; return
    va, vb = STANCE[sa], STANCE[sb]; s = va + vb
    da, db = self.diplo(a, b), self.diplo(b, a)
    edge = {a: da - db, b: db - da}
    asker = a if va > vb else b
    if s == 2 and edge[asker] >= 2:      # skilled envoys find a compromise where others would deadlock
        s = 1; self.stats['diplo_saved_talks'] += 1
    if s >= 2:
        self.stats['talks_deadlock'] += 1
        for x in (a, b): w['ex'][x]['mom'] = min(4, w['ex'][x]['mom'] + 1)
        return
    for x, sx in ((a, sa), (b, sb)):
        px = self.players[x]; es = self.est_set(px)
        if STANCE[sx] < 0:
            for e in ('Army', 'Nobility'):
                if e in es and px.est.get(e, 0) >= 2: self.est_add(px, e, -1.5); self.stats['hawks_humiliated'] += 1
    if va > 0 or vb > 0:
        A, B, ask = (a, b, va) if va > 0 else (b, a, vb)
        lvl = min(3, ask) if s <= 0 else ask - 1
        pk = self.package(w, A, B, lvl)
        if s == 1:   # close enough: the lower package, plus half the difference in reparations
            hi = self.package(w, A, B, min(3, ask))
            share = 0.5 + 0.25 * max(-1, min(1, edge[A]))      # the better-connected side gets the better half
            pk['gold'] += int((hi['gold'] - pk['gold']) * share); self.stats['talks_compromise'] += 1
            if edge[A] >= 1: self.stats['diplo_tilt_asker'] += 1
            elif edge[A] <= -1: self.stats['diplo_tilt_other'] += 1
        else: self.stats['talks_deal'] += 1
        self.apply_package(w, k, A, B, pk, 'talks', self.collapsing(w, B, A), agreed=(s == 0))
    else:
        # nobody is asking: prewar borders; whoever offered concessions adds a little
        A, B = (a, b) if va >= vb else (b, a)
        pk = self.package(w, A, B, 0)
        self.stats['talks_deal'] += 1
        self.apply_package(w, k, A, B, pk, 'talks', False, agreed=(s == 0), payer_extra=3 * (-min(va, vb)))

_old_so18 = Game8.stances_open
def _so18(self, w, me, foe):
    ok, fight, hawk, dove = _old_so18(self, w, me, foe)
    if self.q.get('packages') and 'minimalist' not in ok:
        occ = w.get('occ', {})
        mine = sum(1 for n in occ.get(me, set()) if self.R[n]['owner'] == me)
        theirs = sum(1 for n in occ.get(foe, set()) if self.R[n]['owner'] == foe)
        if mine > theirs and w['score'][me] - w['score'][foe] >= -2 and self.exh(w, me) < 10: ok.append('minimalist')   # "keep what we hold"
    return ok, fight, hawk, dove
Game8.stances_open = _so18

Game8.lead_est = _lead_est; Game8.border_regions = _border_regions; Game8.package = _package; Game8.apply_package = _apply_package; Game8.talks17 = _talks18


def _diplo(self, me, foe):
    """Diplomatic standing in talks: friends abroad, Prestige, and the Aether Telegraph."""
    p = self.players[me]
    friends = sum(1 for x in range(self.n) if x not in (me, foe) and self.get_rel(me, x) >= 7)
    friends += sum(1 for kk in self.world['minors'] if self.npc_alive(kk) and self.get_rel(me, kk) >= 8)
    return friends // 2 + p.prestige // 6 + (1 if self.wonder_has(p, 'Aether Telegraph') else 0)
Game8.diplo = _diplo


# part 19: the Wealth track counts v0.3 trade routes (they were invisible to it)
_old_co19 = Game8.contracts_of
def _co19(self, pid):
    if self.q.get('wealth_routes') and self.q.get('v3'):
        return list(getattr(self.players[pid], 'routes_v3', {}))
    return _old_co19(self, pid)
Game8.contracts_of = _co19


# ============ part 20: VP tracks redrawn to measure different things (params: tracks2=False)
_old_track20 = Game8.track
def _track20(self, pid, t):
    if not self.q.get('tracks2'): return _old_track20(self, pid, t)
    p = self.players[pid]
    if t == 'Dominion':     # breadth: land held, and city-states under your patronage
        def wgt(r):
            ct = r.get('conq_turn')
            return 0.5 if (ct is not None and self.turn - ct < self.q['integrate_turns']) else 1.0
        return len(self.owned(pid)) + 2 * sum(1 for k in self.kingdoms() if self.npc_alive(k) and self.patron(k) == pid)
    own = self.owned(pid)
    if t == 'Progress':     # depth: institutions, not acreage
        return 2 * len(getattr(p, 'nodes_taken', [])) + 2 * sum(1 for r in own if 'City' in r['imps']) + 3 * len(getattr(p, 'wonders', [])) + sum(1 for r in own if r['level'] >= 3) + sum(len(r['imps']) for r in own if 'City' not in r['imps'])
    if t == 'Wealth':       # commerce: routes, routes into you, trading towns, treasury
        routes = len(getattr(p, 'routes_v3', {}))
        inbound = 0.5 * sum(1 for q in self.players if q.pid != pid for rn in getattr(q, 'routes_v3', {}) if self.R[rn]['owner'] == pid)
        towns = sum(r['level'] for r in own if r['tag'] in ('Mercantile', 'Maritime'))
        return min(routes, 5) + min(inbound, 3) + towns
    if t == 'Accord' and self.q.get('accord_old'): return _old_track20(self, pid, 'Accord')
    if t == 'Accord':       # harmony abroad and at home
        abroad = sum(1 for q in range(self.n) if q != pid and self.get_rel(pid, q) >= 6)
        cs = sum(1 for k in self.world['minors'] if self.npc_alive(k) and self.get_rel(pid, k) >= 7)
        home = sum(1 for e in self.est_set(p) if getattr(p, 'est', {}).get(e, 0) >= 1)
        return min(abroad, 3) + min(cs, 2) + home
    if t == 'Prestige':     # standing, with martial glory weighed in
        return p.prestige + 2 * getattr(p, 'bwins', 0) + 3 * getattr(p, 'goals_met', 0)
    return _old_track20(self, pid, t)
Game8.track = _track20

_old_ft20 = Game8.fight_table
def _ft20(self, att, rname):
    d0 = self.R[rname]['owner']
    res = _old_ft20(self, att, rname)
    if self.q.get('tracks2') or self.q.get('ledgers') or self.q.get('awards'):
        ao = att.get('owner')
        if res in ('Rout', 'Collapse', 'Repulse') and ao is not None and 0 <= ao < self.n:
            self.players[ao].bwins = getattr(self.players[ao], 'bwins', 0) + 1
        elif res == 'Held' and d0 is not None and 0 <= d0 < self.n:
            self.players[d0].bwins = getattr(self.players[d0], 'bwins', 0) + 1
    return res
Game8.fight_table = _ft20


# ============ part 21 (v3s): opposed ledgers, and a point-salad variant
# params: ledgers=False, salad=False
LEDGERS = ['Dominion', 'Concord', 'Commerce', 'Industry', 'Culture', 'Discovery']
_TRACKS_OLD = list(TRACKS)

_old_init21 = Game8.__init__
def _init21(self, seed, params=None, log=False):
    _old_init21(self, seed, params, log)
    TRACKS[:] = LEDGERS if self.q.get('ledgers') else _TRACKS_OLD
Game8.__init__ = _init21

def _home_cats(self, pid):
    c = set()
    for r in self.owned(pid):
        g = self.good(r)
        if g: c |= set(CATEGORY.get(g, ()))
    return c

def _import_cats(self, pid):
    p = self.players[pid]; c = set(); goods = set()
    for rn in getattr(p, 'routes_v3', {}):
        if rn in self.R and self.route_works(p, rn) > 0:
            g = self.good(self.R[rn])
            if g: goods.add(g); c |= set(CATEGORY.get(g, ()))
    return c, goods

_old_track21 = Game8.track
def _track21(self, pid, t):
    if not self.q.get('ledgers'): return _old_track21(self, pid, t)
    p = self.players[pid]; own = self.owned(pid)
    if t == 'Dominion':     # land, client states, and martial glory
        return len(own) + sum(1 for k in self.kingdoms() if self.npc_alive(k) and self.patron(k) == pid) + getattr(p, 'bwins', 0) // 2 + 2 * getattr(p, 'goals_met', 0)
    if t == 'Concord':      # long peace and a contented realm
        peace = min(10, self.turn - getattr(p, 'last_war', 0))
        content = sum(1 for e in self.est_set(p) if getattr(p, 'est', {}).get(e, 0) >= 1)
        calm = sum(1 for r in own if r['mood'] >= 1) / max(1, len(own))
        return peace + 2 * content + int(5 * calm)
    if t == 'Commerce':     # variety through trade: what you bring in that you don't make
        imp, goods = self.import_cats(pid)
        lack = imp - self.home_cats(pid)
        inbound = sum(1 for q in self.players if q.pid != pid for rn in getattr(q, 'routes_v3', {}) if rn in self.R and self.R[rn]['owner'] == pid)
        return 3 * len(lack) + len(goods) + min(5, len(getattr(p, 'routes_v3', {}))) + min(3, inbound)
    if t == 'Industry':     # output and self-sufficiency
        home = self.home_cats(pid); imp, _ = self.import_cats(pid)
        selfmade = (home - imp) & {'Materiel', 'Fuel', 'Provisions', 'Luxuries', 'Aether'}   # made here, not bought abroad
        mills = sum(r['level'] for r in own if r['tag'] == 'Industrial')
        cities = sum(1 for r in own if 'City' in r['imps'])
        return 3 * len(selfmade) + mills + 2 * cities + sum(1 for r in own if r['level'] >= 3)
    if t == 'Culture':      # soft power: what foreigners admire
        rf = getattr(self, 'rfeel', {})
        admired = sum(1 for (rn, q), v in rf.items() if q == pid and v >= 0.8 and self.R[rn]['owner'] not in (None, pid))
        nodes = sum(1 for n in getattr(p, 'nodes_taken', []) if n in CULTURE_NODES)
        return 2 * len(getattr(p, 'wonders', [])) + 2 * admired + 2 * nodes + sum(r['level'] for r in own if r.get('rtype') in CULTURE_RT)
    return _old_track21(self, pid, t)
Game8.track = _track21; Game8.home_cats = _home_cats; Game8.import_cats = _import_cats
CULTURE_RT = {'University Town', 'Pilgrim Shrine', 'Monastery Valley', 'Old Castle', 'Spa Town', 'Cathedral City', 'Vineyard Hills'}
CULTURE_NODES = set()
try:
    from estate_trees import TREES as _TR21
    for est in ('Clergy', 'Academy'):
        for path in _TR21.get(est, {}).values() if isinstance(_TR21.get(est), dict) else _TR21.get(est, []):
            for item in path:
                for nd in (item if isinstance(item, list) else [item]):
                    if isinstance(nd, tuple): CULTURE_NODES.add(nd[0])
except Exception:
    pass

# the oppositions, made mechanical
_old_rend21 = Game8.est_round_end
def _rend21(self, p):
    if self.q.get('ledgers'):
        if self.wars_of(p): p.last_war = self.turn
        es = self.est_set(p)
        if 'Industrialists' in es:      # cheap imports undercut our own mills
            imp, _ = self.import_cats(p.pid)
            clash = len(imp & self.home_cats(p.pid) & {'Materiel', 'Fuel', 'Luxuries'})
            if clash: self.est_add(p, 'Industrialists', -0.25 * clash); self.stats['ledger_import_clash'] += clash
        # cultural pull: admired nations warm the regions around them
        pull = min(3, len(getattr(p, 'wonders', [])) + (sum(1 for n in getattr(p, 'nodes_taken', []) if n in CULTURE_NODES) // 2 if self.q.get('renown') else p.prestige // 10))
        if pull and hasattr(self, 'rfeel'):
            mine = {r['name'] for r in self.owned(p.pid)}
            for rn, r in self.R.items():
                o = r['owner']
                if o is not None and 0 <= o < self.n and o != p.pid and r['adj'] & mine and not self.at_war(p.pid, o):
                    self.rfeel[(rn, p.pid)] += 0.08 * pull
    return _old_rend21(self, p)
Game8.est_round_end = _rend21

_old_sw21 = Game8.start_war
def _sw21(self, p, q, rname):
    r = _old_sw21(self, p, q, rname)
    if self.q.get('ledgers') and q is not None and 0 <= q < self.n and hasattr(self, 'rfeel'):
        for x in self.owned(q): self.rfeel[(x['name'], p.pid)] = min(0, self.rfeel[(x['name'], p.pid)] - 1)   # the victim's people turn on you
    return r
Game8.start_war = _sw21


# --- point salad: trickles of VP from everywhere, and the ledgers count only at the end
def _vp(self, p, src, x):
    p.vp += x; p.vp_src[src] += x; self.stats['salad_' + src] += x

_old_rend21b = Game8.est_round_end
def _rend21b(self, p):
    r = _old_rend21b(self, p)
    if self.q.get('salad'):
        sn = getattr(p, '_salad', None)
        cur = dict(nodes=len(getattr(p, 'nodes_taken', [])), cities=sum(1 for x in self.owned(p.pid) if 'City' in x['imps']),
                   bw=getattr(p, 'bwins', 0), goals=getattr(p, 'goals_met', 0), disc=p.discovery)
        imp, _ = self.import_cats(p.pid)
        seen = getattr(p, '_imp_seen', set())
        if sn:
            if cur['nodes'] > sn['nodes']: self.vp(p, 'Estates', cur['nodes'] - sn['nodes'])            # estate rewards can be VP
            if cur['cities'] > sn['cities']: self.vp(p, 'Cities', 2 * (cur['cities'] - sn['cities']))
            if cur['bw'] > sn['bw']: self.vp(p, 'Battles', 0.5 * (cur['bw'] - sn['bw']))
            if cur['goals'] > sn['goals']: self.vp(p, 'Treaties', 2 * (cur['goals'] - sn['goals']))
            d = cur['disc'] // 8 - sn['disc'] // 8
            if d > 0: self.vp(p, 'Charts', d)
        new = imp - seen
        if new: self.vp(p, 'Imports', len(new)); p._imp_seen = seen | new
        if not self.wars_of(p) and self.turn - getattr(p, 'last_war', 0) >= 3 and self.turn % 2 == 0: self.vp(p, 'Peace', 1)
        es = self.est_set(p)
        if es and all(getattr(p, 'est', {}).get(e, 0) >= 0 for e in es) and self.turn % 2 == 0: self.vp(p, 'Concord', 1)
        p._salad = cur
    return r
Game8.est_round_end = _rend21b; Game8.vp = _vp

_old_score21 = Game8.score
def _score21(self, tracks, final=False):
    if self.q.get('salad') and not final: return      # no mid-game Diet scoring of ledgers
    return _old_score21(self, tracks, final)
Game8.score = _score21


# --- axes: each pair of opposed ledgers is one axis; on each axis you score only your better pole
AXES = [('Dominion', 'Concord'), ('Commerce', 'Industry'), ('Culture', 'Discovery')]

def _track_points(self, t, final, sole):
    vals = collections.defaultdict(list)
    for q in range(self.n): vals[self.track(q, t)].append(q)
    place = 0; pts = list(self.q['amb']) + [0]; out = collections.Counter()
    for lv in sorted(vals, reverse=True):
        if place >= len(self.q['amb']) or lv <= 0: break
        g = vals[lv]
        share = sum((pts + [0, 0, 0])[place:place + len(g)]) / len(g)
        for q in g:
            s = share
            if not final and q == sole and place == 0: s = max(0, s - self.q['envy'])
            out[q] = s
        place += len(g)
    return out

_old_score_ax = Game8.score
def _score_ax(self, tracks, final=False):
    if not self.q.get('axes'): return _old_score_ax(self, tracks, final)
    leader_vp = max(p.vp for p in self.players)
    leaders = [p.pid for p in self.players if p.vp == leader_vp]
    sole = leaders[0] if len(leaders) == 1 and leader_vp > 0 else None
    m = self.q.get('axis_mult', 2)
    for a, b in AXES:
        if not final and a not in tracks and b not in tracks: continue
        pa, pb = self.track_points(a, final, sole), self.track_points(b, final, sole)
        for q in range(self.n):
            s = max(pa[q], pb[q])
            if s <= 0: continue
            pole = a if pa[q] >= pb[q] else b
            s = int(round(s * m))
            self.players[q].vp += s; self.players[q].vp_src[pole] += s
            self.stats['axis_pole_' + pole] += 1
    self.election()
Game8.track_points = _track_points; Game8.score = _score_ax


# ============ part 22 (v3t): point salad with slowly revealed awards
# params: awards=False, award_reveal_every=4, cap_vp=2, city_vp=1, goal_vp=1, import_vp=1, wonder_vp=2
NODE_TIER = {}
try:
    from estate_trees import TREES as _TR22
    for _e, _paths in _TR22.items():
        for _pn, _path in _paths.items():
            for _i, _item in enumerate(_path):
                for _nd in (_item if isinstance(_item, list) else [_item]):
                    NODE_TIER[_nd[0]] = _i + 1
except Exception:
    pass

def _aw_val(self, p, name):
    own = self.owned(p.pid)
    if name == 'Colonial Empire': return 2 * sum(1 for r in own if r.get('far')) + sum(1 for rt in getattr(p, 'routes_v3', {}).values() if rt.get('mode') == 'sea')
    if name == 'Greatest Dominion': return len(own)
    if name == 'Grand Army': return round(sum(self.army_strength(a) for a in self.armies_of(p.pid)), 1)
    if name == 'Ruler of the Waves': return sum(1 for f in self.fleets_of(p.pid) for s in f['ships'] if SHIPS[s['t']]['war']) if self.q['fleets'] else 0
    if name == 'Merchant Princes': return len(getattr(p, 'routes_v3', {}))
    if name == 'Workshop of the World': return sum(r['level'] for r in own if r['tag'] == 'Industrial') + 2 * sum(1 for r in own if 'City' in r['imps'])
    if name == 'Patron of the Arts':
        rf = getattr(self, 'rfeel', {})
        adm = sum(1 for (rn, q), v in rf.items() if q == p.pid and v >= 0.8 and self.R[rn]['owner'] not in (None, p.pid))
        return 2 * len(getattr(p, 'wonders', [])) + sum(r['level'] for r in own if r.get('rtype') in CULTURE_RT) + adm
    if name == 'Contented Realm': return round(sum(max(0, getattr(p, 'est', {}).get(e, 0)) for e in self.est_set(p)), 1)
    if name == 'Long Peace': return 0 if self.wars_of(p) else self.turn - getattr(p, 'last_war', 0)
    if name == "Explorers' Society": return p.discovery
    if name == 'Glory': return getattr(p, 'bwins', 0)
    if name == 'Kingmaker': return sum(1 for k in self.world['minors'] if self.npc_alive(k) and self.get_rel(p.pid, k) >= 6) + sum(1 for k in self.kingdoms() if self.npc_alive(k) and self.patron(k) == p.pid)
    if name == 'Treasury': return int(p.gold)
    if name == 'Conquests': return sum(1 for r in own if r.get('prev_owner') is not None and r.get('prev_owner') != p.pid and r.get('conq_turn') is not None)
    if name == 'Grand Towns': return sum(1 for r in own if r['level'] >= 3)
    if name == 'Curiosities': return len(p.relics) + len(getattr(p, 'legends', []))
    if name == 'Aether Monopoly': return sum(1 for r in own if self.good(r) == 'Aether')
    return 0

AWARDS = {  # name: (payout curve at 6 seats, bot focus that chases it)
    'Colonial Empire': ([6, 3], 'explore'), 'Greatest Dominion': ([5, 3, 2, 1], 'war'), 'Grand Army': ([4, 3, 2, 1], 'war'),
    'Ruler of the Waves': ([6, 2], 'trade'), 'Merchant Princes': ([5, 3, 1], 'trade'), 'Workshop of the World': ([5, 3, 1], 'build'),
    'Patron of the Arts': ([5, 3, 1], 'build'), 'Contented Realm': ([4, 3, 2, 1], 'build'), 'Long Peace': ([5, 3], 'trade'),
    "Explorers' Society": ([5, 3, 1], 'explore'), 'Glory': ([5, 3, 1], 'war'), 'Kingmaker': ([6, 3], 'trade'),
    'Curiosities': ([5, 2], 'explore'), 'Aether Monopoly': ([7, 2], 'explore'),
    'Conquests': ([5, 3, 1], 'war'), 'Grand Towns': ([5, 3, 1], 'build'),
}

def _curve(self, name):
    c = [max(1, int(round(x * self.q.get('award_scale', 1.0)))) for x in AWARDS[name][0]]
    if self.n <= 4 and len(c) > 2: c = c[:-1]
    if self.n >= 8 and len(c) >= 3: c = c + [1]
    return c

_old_init22 = Game8.__init__
def _init22(self, seed, params=None, log=False):
    _old_init22(self, seed, params, log)
    if self.q.get('awards'):
        rr = random.Random(seed * 13 + 5)
        k = 4 if self.n <= 4 else (5 if self.n <= 6 else 6)
        self.award_set = rr.sample(sorted(AWARDS), k)
        order = list(self.award_set); rr.shuffle(order)
        for i, p in enumerate(self.players):
            p.known_awards = [order[i % k]]; p.base_focus = p.focus
        self.stats['awards_in_play'] += k
Game8.__init__ = _init22

def _reveal(self):
    for p in self.players:
        unknown = [a for a in self.award_set if a not in p.known_awards]
        if not unknown: continue
        others = [a for a in unknown if any(a in q.known_awards for q in self.players if q is not p)]
        p.known_awards.append(self.rng.choice(others or unknown)); self.stats['award_reveals'] += 1

def _award_rank(self, p, name):
    v = self.aw_val(p, name)
    return 1 + sum(1 for q in self.players if q is not p and self.aw_val(q, name) > v), v

_old_rend22 = Game8.est_round_end
def _rend22(self, p):
    r = _old_rend22(self, p)
    if not self.q.get('awards'): return r
    if self.wars_of(p): p.last_war = self.turn
    if p.pid == self.n - 1 and self.turn % self.q['award_reveal_every'] == 0: self.reveal()
    # small, rare VP: capstones, cities, war goals, first imports
    sn = getattr(p, '_aw_snap', None)
    caps = sum(1 for n in getattr(p, 'nodes_taken', []) if NODE_TIER.get(n) == 3)
    cities = sum(1 for x in self.owned(p.pid) if 'City' in x['imps'])
    goals = getattr(p, 'goals_met', 0)
    imp, _ = self.import_cats(p.pid); seen = getattr(p, '_imp_seen', set())
    if sn:
        if caps > sn[0]: self.vp(p, 'Capstones', self.q['cap_vp'] * (caps - sn[0]))
        if cities > sn[1]: self.vp(p, 'Cities', self.q['city_vp'] * (cities - sn[1]))
        if goals > sn[2]: self.vp(p, 'Treaties', self.q['goal_vp'] * (goals - sn[2]))
    new = imp - seen
    if new and sn:
        k_ok = max(0, min(len(new), self.q.get('import_cap', 99) + (2 if (self.q.get('kit2') and p.civ == 'Zanjar') else 0) - getattr(p, '_imp_vp', 0)))
        if k_ok: self.vp(p, 'Imports', self.q['import_vp'] * k_ok); p._imp_vp = getattr(p, '_imp_vp', 0) + k_ok
    p._imp_seen = seen | imp
    p._aw_snap = (caps, cities, goals)
    # builders: a region raised to tier 3 for the first time; conquerors: a conquest held 4 rounds
    cred = getattr(p, '_aw_cred', set())
    for x in self.owned(p.pid):
        if x['level'] >= 3 and ('t3', x['name']) not in cred:
            cred.add(('t3', x['name']))
            if sn and sum(1 for c in cred if c[0] == 't3') <= self.q.get('town_cap', 99): self.vp(p, 'Grand towns', self.q.get('town_vp', 1))
        ct = x.get('conq_turn')
        if ct is not None and self.turn - ct >= 4 and x.get('prev_owner') not in (None, p.pid) and ('cq', x['name'], ct) not in cred:
            cred.add(('cq', x['name'], ct)); self.vp(p, 'Conquests held', self.q.get('conq_vp', 1))
    p._aw_cred = cred
    if self.q.get('imp_vp_every'):      # builders: every N improvements standing in your realm (first 3 milestones)
        nimp = sum(len(x['imps']) for x in self.owned(p.pid))
        ms = min(3, nimp // self.q['imp_vp_every'])
        got = getattr(p, '_imp_ms', 0)
        if ms > got and sn: self.vp(p, 'Improvements', ms - got)
        p._imp_ms = max(got, ms)
    # bots chase an award they know they can place in
    base = getattr(p, 'base_focus', p.focus); p.focus = base
    best = None
    for a in p.known_awards:
        rk, v = self.award_rank(p, a)
        c = self.curve(a)
        if v > 0 and rk <= len(c):
            gain = c[rk - 1] if rk > 1 else c[0] - (c[1] if len(c) > 1 else 0)
            if best is None or gain > best[0]: best = (gain, a)
    if best and self.rng.random() < 0.3:
        p.focus = AWARDS[best[1]][1]; self.stats['award_chase'] += 1
    return r
Game8.est_round_end = _rend22
Game8.aw_val = _aw_val; Game8.curve = _curve; Game8.reveal = _reveal; Game8.award_rank = _award_rank

def _score_awards(self):
    for a in self.award_set:
        c = self.curve(a)
        vals = collections.defaultdict(list)
        for p in self.players: vals[self.aw_val(p, a)].append(p)
        place = 0
        for v in sorted(vals, reverse=True):
            if place >= len(c) or v <= 0: break
            g = vals[v]
            share = sum((c + [0] * 8)[place:place + len(g)]) / len(g)
            for p in g:
                s = int(round(share))
                if s: p.vp += s; p.vp_src['Awards'] += s; self.stats['award_vp'] += s
                p.vp_src['aw:' + a] += s
            place += len(g)
    for p in self.players: p.focus = getattr(p, 'base_focus', p.focus)

_old_score22 = Game8.score
def _score22(self, tracks, final=False):
    if not self.q.get('awards'): return _old_score22(self, tracks, final)
    if final: self.score_awards()
    self.election()
Game8.score = _score22; Game8.score_awards = _score_awards

_old_cw22 = Game8.complete_wonder
def _cw22(self, p, wd):
    v0 = p.vp
    _old_cw22(self, p, wd)
    if self.q.get('awards'):
        adj = (p.vp - v0) - self.q['wonder_vp']
        p.vp -= adj; p.vp_src['Wonders'] -= adj
        for q in self.players:   # no patent VP in the salad
            if q is not p and q.vp_src.get('Wonders', 0) > 0 and q.vp_src['Wonders'] % 1 == 0: pass
Game8.complete_wonder = _cw22


# ============ part 23 (v0.4): sieges. Walls and streets give defenders a real chance to hold or slip away
# params: siege=False
SIEGE_TERRAIN = {'fort': dict(front=2, cover=0.45, cav=0.5, art=1.4), 'city': dict(front=2, cover=0.4, cav=0.4, art=1.1)}
_old_rb23 = Game8.run_battle3
def _rb23(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm):
    if not self.q.get('siege'): return _old_rb23(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm)
    terr = _B3.terrain_of(r)
    if fort and terr == 'open': terr = 'fort'
    if terr not in SIEGE_TERRAIN: return _old_rb23(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm)
    saved = {k: dict(_B3.TERRAIN[k]) for k in SIEGE_TERRAIN}
    for k, v in SIEGE_TERRAIN.items(): _B3.TERRAIN[k].update(v)
    orig = _B3.resolve
    def res_siege(*aa, **kw):
        kw['rounds'] = min(kw.get('rounds', 8), 5)          # an assault that hasn't broken the walls by round 5 becomes a siege
        kw['def_morale'] = kw.get('def_morale', 6) + 1
        return orig(*aa, **kw)
    _B3.resolve = res_siege
    try:
        out = _old_rb23(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm + 1)
    finally:
        _B3.resolve = orig
        for k, v in saved.items(): _B3.TERRAIN[k].clear(); _B3.TERRAIN[k].update(v)
    self.stats['siege_' + out] += 1
    return out
Game8.run_battle3 = _rb23


# ============ part 24 (v0.4): Prestige becomes Renown, a slow VP trickle; the Diet is gone
# params: renown=False, renown_rate=6, no_diet=False
def _get_prest(self):
    return self.__dict__.get('_prest', 0)
def _set_prest(self, v):
    self.__dict__['_prest'] = v
    g = RegionDict.game
    if g is None or not g.q.get('renown') or 'vp_src' not in self.__dict__: return
    want = max(0, int(v // g.q['renown_rate']))
    have = self.__dict__.get('_renown_vp', 0)
    if want != have:
        d = want - have
        self.vp += d; self.vp_src['Renown'] += d; self.__dict__['_renown_vp'] = want
        g.stats['renown_vp'] += d
        if d > 0 and 'Crown' in g.est_set(self) if hasattr(self, 'est') else False: g.est_add(self, 'Crown', 0.3 * d)
Pl.prestige = property(_get_prest, _set_prest)

# standing effects Prestige used to give are retired with it
_old_sc24 = Game8.support_chance
def _sc24(self, p):
    c = _old_sc24(self, p)
    if self.q.get('renown') and c > 0 and self.wars_of(p):
        c += min(0.1, 0.02 * (p.prestige // 3))      # undo the old Prestige discount
    return min(0.6, c)
Game8.support_chance = _sc24

_old_wc24 = Game8.war_cost
def _wc24(self, p, rname):
    c = _old_wc24(self, p, rname)
    q = self.R[rname]['owner']
    if self.q.get('renown') and c != 0.0 and q is not None and 0 <= q < self.n:
        c -= min(0.15, 0.03 * (self.players[q].prestige // 3))
    return c
Game8.war_cost = _wc24

_old_dip24 = Game8.diplo
def _dip24(self, me, foe):
    d = _old_dip24(self, me, foe)
    if self.q.get('renown'):
        p = self.players[me]
        d -= p.prestige // 6
        d += sum(1 for n in getattr(p, 'nodes_taken', []) if n in ('Diplomatic Corps', 'Cultural Institutes', 'Royal Charter'))
    return d
Game8.diplo = _dip24

# --- no Diet: no ambitions, no Emperor, no elections
_old_da24 = Game8.declare_ambition
def _da24(self, p):
    if self.q.get('no_diet'): return
    return _old_da24(self, p)
Game8.declare_ambition = _da24
_old_el24 = Game8.election
def _el24(self):
    if self.q.get('no_diet'): self.emperor = None; return
    return _old_el24(self)
Game8.election = _el24


# part 25 (v0.4): the two weakest kits get a passive each
_old_rend25 = Game8.est_round_end
def _rend25(self, p):
    r = _old_rend25(self, p)
    if self.q.get('kit2'):
        if p.civ == 'Albis' and not self.wars_of(p):        # Armed Neutrality: bankers to both sides
            p.gold = min(self.q['gold_cap'], p.gold + 1); self.stats['kit2_albis'] += 1
    return r
Game8.est_round_end = _rend25

_old_wc25 = Game8.war_cost
def _wc25(self, p, rname):
    c = _old_wc25(self, p, rname)
    q = self.R[rname]['owner']
    if self.q.get('kit2') and c != 0.0 and q is not None and 0 <= q < self.n and self.players[q].civ == 'Albis' and not self.wars_of(self.players[q]):
        c += 0.15                                            # attacking the neutral cantons offends everyone
    return c
Game8.war_cost = _wc25


# ============ part 26 (v0.5): Renown is spent, not scored; subversion, sway and revolts; field works
# params: renown_spend=False, renown_cap=12, agitate=False, fieldworks=False

# --- Renown spending (bots). Renown_rate is set huge in v0.5 so it no longer converts to VP.
def _renown_round(self, p):
    if not self.q.get('renown_spend'): return
    if p.prestige > self.q['renown_cap']: p.prestige = self.q['renown_cap']
    own = self.owned(p.pid)
    # 1. legitimacy at home: calm a region in Unrest
    un = [r for r in own if r['mood'] <= 0 and r['kind'] != 'capital']
    if un and p.prestige >= 2:
        r = max(un, key=lambda r: (r.get('agit', 0), r['level'], r['name'])); p.prestige -= 2; r['mood'] = 1
        self.stats['renown_calm'] += 1; return
    # 2. cultural sway: court a neighboring foreign region
    if p.prestige >= 3 and hasattr(self, 'rfeel'):
        mine = {r['name'] for r in own}
        cl = getattr(p, 'claims', {})
        cands = [r for r in self.R.values() if r['owner'] is not None and 0 <= r['owner'] < self.n and r['owner'] != p.pid
                 and r['kind'] != 'capital' and r['adj'] & mine and not self.at_war(p.pid, r['owner'])]
        if cands and (p.focus in ('build', 'explore', 'trade') or self.rng.random() < 0.3):
            def score(r): return self.rfeel[(r['name'], p.pid)] + (1.0 if r['name'] in cl else 0) + (0.8 if r['mood'] <= 0 else 0) + 0.1 * r['level']
            r = max(cands, key=score)
            p.prestige -= 3; self.rfeel[(r['name'], p.pid)] += 1.0; self.stats['renown_sway'] += 1
            o = r['owner']
            if self.rng.random() < 0.15: self.set_rel(o, p.pid, max(1, self.get_rel(o, p.pid) - 1)); self.stats['renown_sway_resented'] += 1
            return
    # 3. patronage: a city-state's favour
    if p.prestige >= 4:
        ks = [k for k in self.world['minors'] if self.npc_alive(k) and self.get_rel(p.pid, k) < 9]
        if ks:
            k = max(ks, key=lambda k: (self.get_rel(p.pid, k), k)); p.prestige -= 2; self.set_rel(p.pid, k, self.get_rel(p.pid, k) + 1)
            self.stats['renown_patron'] += 1
Game8.renown_round = _renown_round

# Renown at the table: spend 3 to ask one step higher than the war score alone allows
_old_so26 = Game8.stances_open
def _so26(self, w, me, foe):
    ok, fight, hawk, dove = _old_so26(self, w, me, foe)
    p = self.players[me]
    if self.q.get('renown_spend') and p.prestige >= 3:
        for st in ('minimalist', 'moderate', 'maximalist'):
            if st not in ok:
                if st == 'maximalist' and (dove or self.exh(w, me) >= 7): break
                ok.append(st); p._renown_unlock = st; break
    return ok, fight, hawk, dove
Game8.stances_open = _so26
_old_ps26 = Game8.pick_stance
def _ps26(self, w, me, foe, wants, coll):
    p = self.players[me]; p._renown_unlock = None
    s = _old_ps26(self, w, me, foe, wants, coll)
    if self.q.get('renown_spend') and getattr(p, '_renown_unlock', None) == s:
        p.prestige -= 3; self.stats['renown_talks'] += 1
    return s
Game8.pick_stance = _ps26

# --- covert agitation: stir up a neighbour's region (may be exposed)
def _agitate_round(self, p):
    if not self.q.get('agitate') or p.gold < 6 or self.turn - getattr(p, 'last_agit', -9) < 3: return
    if self.rng.random() > (0.35 if p.focus == 'war' else 0.2): return
    mine = {r['name'] for r in self.owned(p.pid)}
    cl = getattr(p, 'claims', {}); rf = getattr(self, 'rfeel', {})
    cands = [r for r in self.R.values() if r['owner'] is not None and 0 <= r['owner'] < self.n and r['owner'] != p.pid and r['kind'] != 'capital'
             and r['adj'] & mine and (rf.get((r['name'], p.pid), 0) >= 0.4 or r['name'] in cl or self.at_war(p.pid, r['owner']))]
    if not cands: return
    r = max(cands, key=lambda r: (rf.get((r['name'], p.pid), 0) + (1 if r['name'] in cl else 0), r['name']))
    p.gold -= 3; p.last_agit = self.turn; o = r['owner']
    self.stats['agitations'] += 1
    if self.rng.random() < 0.55:
        r['mood'] = 0
        if hasattr(self, 'rfeel'): self.rfeel[(r['name'], p.pid)] += 0.5
        self.stats['agitation_ok'] += 1
    if self.rng.random() < 0.35:   # agents caught
        self.set_rel(o, p.pid, max(1, min(self.get_rel(o, p.pid) - 2, 2)))
        self.stats['agitation_exposed'] += 1
Game8.agitate_round = _agitate_round

# --- revolts: an army in the region holds it down; claimants and courted neighbours take the region
_old_revolt26 = Game8.revolt
def _revolt26(self, r):
    if not self.q.get('agitate'): return _old_revolt26(self, r)
    o = r['owner']
    if any(a['reg'] == r['name'] for a in self.armies_of(o)):
        self.stats['revolt_suppressed'] += 1
        e = self.est_of(self.players[o], r['tag'])
        if e in self.est_set(self.players[o]): self.est_add(self.players[o], e, -0.5)
        dict.__setitem__(r, 'agit', 0); return
    rf = getattr(self, 'rfeel', collections.Counter())
    for q in range(self.n):
        cl = getattr(self.players[q], 'claims', {})
        if q != o and r['name'] in cl and cl[r['name']][0] == o: rf[(r['name'], q)] += 1.0   # the old masters' loyalists rise
    self.rfeel = rf
    return _old_revolt26(self, r)
Game8.revolt = _revolt26

# --- field works: armies that hold their ground at war dig in
def _fieldworks_round(self, p):
    if not self.q.get('fieldworks'): return
    atwar = bool(self.wars_of(p))
    for a in self.armies_of(p.pid):
        lvl = a.get('works', 0)
        if atwar and a.get('last_reg') == a['reg'] and lvl < 2 and p.gold >= 1:
            p.gold -= 1; a['works'] = lvl + 1; self.stats['fieldworks_dug'] += 1
        elif a.get('last_reg') != a['reg'] or not atwar:
            a['works'] = 0
        a['last_reg'] = a['reg']
Game8.fieldworks_round = _fieldworks_round

_old_rend26 = Game8.est_round_end
def _rend26(self, p):
    r = _old_rend26(self, p)
    self.renown_round(p); self.agitate_round(p); self.fieldworks_round(p)
    return r
Game8.est_round_end = _rend26

_old_rb26 = Game8.run_battle3
def _rb26(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm):
    lvl = darmy.get('works', 0) if (self.q.get('fieldworks') and darmy) else 0
    terr = _B3.terrain_of(r)
    if fort and terr == 'open': terr = 'fort'
    if not lvl or terr in ('fort', 'city'):
        return _old_rb26(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm)
    saved = dict(_B3.TERRAIN[terr])
    T = _B3.TERRAIN[terr]
    T['cover'] = min(0.45, T['cover'] + 0.12 * lvl); T['cav'] = T['cav'] * (1 - 0.15 * lvl); T['art'] = T['art'] * (1 + 0.1 * lvl)
    try:
        out = _old_rb26(self, att, darmy, dunits, r, edge, fort, ag, dg, am, dm + 0.5 * lvl)
    finally:
        T.clear(); T.update(saved)
    self.stats[f'fieldworks_battle_{out}'] += 1
    return out
Game8.run_battle3 = _rb26


# part 26b: a region in Unrest that strongly favours a neighbour may go over to it (uncommon)
def _defect_round(self, p):
    if not self.q.get('agitate') or not hasattr(self, 'rfeel'): return
    for r in self.owned(p.pid):
        if r['mood'] > 0 or r['kind'] == 'capital': continue
        if any(a['reg'] == r['name'] for a in self.armies_of(p.pid)): continue
        best = None
        for q in range(self.n):
            if q == p.pid or self.at_war(p.pid, q): continue
            if not (r['adj'] & {x['name'] for x in self.owned(q)}): continue
            v = self.rfeel[(r['name'], q)] + (1.0 if r['name'] in getattr(self.players[q], 'claims', {}) else 0)
            if v >= self.q.get('defect2_at', 2.0) and (best is None or v > best[0]): best = (v, q)
        if best and self.rng.random() < self.q.get('defect2_p', 0.35):
            q = best[1]; pq = self.players[q]
            self._quiet = True; self.take(pq, r['name'], 'annex'); self._quiet = False
            self.rfeel[(r['name'], q)] = 0
            self.set_rel(p.pid, q, min(self.get_rel(p.pid, q) - 2, 2))
            if not hasattr(p, 'claims'): p.claims = {}
            p.claims[r['name']] = (q, self.turn + 12)
            self.stats['defections'] += 1; self.stats['defect2'] += 1
            return
Game8.defect_round = _defect_round

_old_rend26b = Game8.est_round_end
def _rend26b(self, p):
    self.defect_round(p)
    return _old_rend26b(self, p)
Game8.est_round_end = _rend26b


# part 26c: defection is decided at the moment a region falls into Unrest
_RD_set = RegionDict.__setitem__
def _rd_set26(self, k, v):
    g = RegionDict.game
    falling = (k == 'mood' and g is not None and g.q.get('agitate') and not getattr(g, '_quiet', False)
               and v <= 0 and self.get('mood', 1) > 0 and self.get('owner') is not None and 0 <= self['owner'] < g.n)
    _RD_set(self, k, v)
    if falling: g.on_unrest(self)
RegionDict.__setitem__ = _rd_set26

def _on_unrest(self, r):
    if r['kind'] == 'capital' or not hasattr(self, 'rfeel'): return
    o = r['owner']
    if any(a['reg'] == r['name'] for a in self.armies_of(o)): return
    best = None
    for q in range(self.n):
        if q == o or self.at_war(o, q): continue
        if not (r['adj'] & {x['name'] for x in self.owned(q)}): continue
        v = self.rfeel[(r['name'], q)] + (1.0 if r['name'] in getattr(self.players[q], 'claims', {}) else 0)
        if v >= self.q.get('defect2_at', 2.0) and (best is None or v > best[0]): best = (v, q)
    self.stats['unrest_with_suitor' if best else 'unrest_no_suitor'] += 1
    if best and self.rng.random() < self.q.get('defect2_p', 0.35):
        q = best[1]; pq = self.players[q]; p = self.players[o]
        self._quiet = True
        try: self.take(pq, r['name'], 'annex')
        finally: self._quiet = False
        self.rfeel[(r['name'], q)] = 0
        self.set_rel(o, q, min(self.get_rel(o, q) - 2, 2))
        if not hasattr(p, 'claims'): p.claims = {}
        p.claims[r['name']] = (q, self.turn + 12)
        self.stats['defections'] += 1; self.stats['defect2'] += 1
Game8.on_unrest = _on_unrest


# ============ part 27 (v0.6): covert operations: networks, security, heat; the Chancery estate
# params: covert=False
TREES['Chancery'] = {
    'Secret Police': [('Political Police', 'any', [('wf_gold', 1)]),
                      [('Informers', 'build', [('wf_gold', 1)]), ('Okhrana', 'war', [('card', 'Martial Law')])],
                      ('Police Apparatus', 'any', [('card', 'Police State')])],
    'Intelligence Service': [('Cipher Office', 'any', [('wf_gold', 1)]),
                             [('Foreign Bureau', 'trade', [('wf_gold', 1)]), ('Codebreakers', 'any', [('wf_gold', 2)])],
                             ('The Great Game', 'any', [('wf_gold', 2)])],
    'Agents Provocateurs': [('Pamphleteers', 'war', [('wf_gold', 1)]),
                            [('Bomb Throwers', 'war', [('wf_gold', 1)]), ('False Flags', 'war', [('wf_gold', 1)])],
                            ('Puppet Masters', 'war', [('wf_gold', 2)])],
}
for _n, _t in (('Political Police', 1), ('Informers', 2), ('Okhrana', 2), ('Police Apparatus', 3), ('Cipher Office', 1), ('Foreign Bureau', 2),
               ('Codebreakers', 2), ('The Great Game', 3), ('Pamphleteers', 1), ('Bomb Throwers', 2), ('False Flags', 2), ('Puppet Masters', 3)):
    NODE_TIER[_n] = _t
CHANCERY_NATIONS = {'Pashar': 'Merchants', 'Hanlin': 'Nobility', 'Vellaine': 'Academy'}   # the estate each one gives up
for _c in ('Police State', 'Martial Law', 'Propaganda Ministry', 'Sow Discord', 'Border Incident', 'Press Campaign', 'Revolutionary Agitation'):
    if _c in CARD_POOL: CARD_POOL[_c] = (CARD_POOL[_c][0], tuple(CARD_POOL[_c][1]) + ('Chancery',))
ESTATE_DEMAND['Chancery'] = 'gold'
AWARDS['Spymaster'] = ([5, 3, 1], 'trade')

_old_es27 = Game8.est_set
def _es27(self, p):
    es = _old_es27(self, p)
    if self.q.get('covert') and p.civ in CHANCERY_NATIONS:
        es = tuple(e for e in es if e != CHANCERY_NATIONS[p.civ]) + ('Chancery',)
    return es
Game8.est_set = _es27

def _has(p, node): return node in getattr(p, 'nodes_taken', ())

def _security(self, pid):
    p = self.players[pid]; es = self.est_set(p)
    s = 1 + (1 if 'Chancery' in es else 0) + sum(1 for n in ('Political Police', 'Informers', 'Police Apparatus') if _has(p, n))
    if 'Police State' in getattr(p, 'laws', []): s += 1
    return s

def _region_security(self, r):
    o = r['owner']; s = self.security(o)
    if any(a['reg'] == r['name'] for a in self.armies_of(o)): s += 1
    if r['kind'] == 'capital': s += 2
    if 'City' in r['imps'] or 'Fortifications' in r['imps']: s += 1
    return s

def _net_cap(self, p):
    es = self.est_set(p)
    return (2 if 'Chancery' in es else 1) + (1 if _has(p, 'Cipher Office') else 0) + (1 if _has(p, 'The Great Game') else 0)

def _covert_round(self, p):
    if not self.q.get('covert'): return
    if not hasattr(self, 'nets'): self.nets = {}
    mine = {r['name'] for r in self.owned(p.pid)}
    es = self.est_set(p); chan = 'Chancery' in es
    routes = set(getattr(p, 'routes_v3', {}))
    rf = self.rfeel if hasattr(self, 'rfeel') else collections.Counter()
    # grow, cool down, prune
    for (pid, rn), n in list(self.nets.items()):
        if pid != p.pid: continue
        r = self.R[rn]
        if r['owner'] in (None, p.pid) or not (0 <= r['owner'] < self.n): del self.nets[(pid, rn)]; continue
        top = 3 + (1 if _has(p, 'The Great Game') else 0)
        fast = rn in routes or _has(p, 'Foreign Bureau')
        if n['level'] < top and (fast or (self.turn - n['born']) % 2 == 0): n['level'] += 1
        if self.turn - n.get('last_op', -9) >= 2 and n['heat'] > 0: n['heat'] -= 1
    # plant a new network (2 Gold) in a bordering or trade-linked foreign region
    have = [k for k in self.nets if k[0] == p.pid]
    if len(have) < self.net_cap(p) and p.gold >= 4:
        cl = getattr(p, 'claims', {})
        cands = [r for r in self.R.values() if r['owner'] is not None and 0 <= r['owner'] < self.n and r['owner'] != p.pid and (p.pid, r['name']) not in self.nets
                 and (r['adj'] & mine or r['name'] in routes)]
        if cands:
            def val(r):
                return (2 if self.at_war(p.pid, r['owner']) else 0) + (1.5 if r['name'] in cl else 0) + rf[(r['name'], p.pid)] + (1 if r['name'] in routes else 0) + (0.5 if r['mood'] <= 0 else 0) - 0.5 * self.region_security(r)
            r = max(cands, key=lambda r: (val(r), r['name']))
            p.gold -= 2; self.nets[(p.pid, r['name'])] = dict(level=1, heat=0, born=self.turn); self.stats['net_planted'] += 1
    # operations: deterministic contests of network level against regional security
    ops_left = 1 + (1 if chan else 0)
    for (pid, rn), n in sorted(self.nets.items(), key=lambda kv: -kv[1]['level']):
        if pid != p.pid or ops_left <= 0: continue
        r = self.R[rn]; o = r['owner']; sec = self.region_security(r)
        if n['level'] < sec: continue
        op = self.choose_op(p, r, n)
        if not op: continue
        add = OP_HEAT.get(op, 1) + (0 if n['level'] > sec else 1)
        if n['heat'] + add >= 3 and not self.at_war(p.pid, o):      # a careful spymaster won't burn a network in peacetime
            op = 'whisper' if n['heat'] + 1 + (0 if n['level'] > sec else 1) < 3 else None
            if not op: continue
        ops_left -= 1; n['last_op'] = self.turn
        n['heat'] += OP_HEAT.get(op, 1) + (0 if n['level'] > sec else 1)
        self.do_op(p, r, n, op)
        if 'Chancery' in es: self.est_add(p, 'Chancery', 0.6)
        if (p.pid, rn) in self.nets and n['heat'] >= 3:     # burned: the owner learns who
            del self.nets[(p.pid, rn)]
            self.set_rel(o, p.pid, max(1, min(self.get_rel(o, p.pid) - 2, 2)))
            self.stats['net_exposed'] += 1
            if 'Chancery' in es: self.est_add(p, 'Chancery', -1.0)
    # counter-intelligence: sweep suspicious networks you can out-match
    for (pid, rn), n in list(self.nets.items()):
        r = self.R[rn]
        if r['owner'] == p.pid and n['heat'] >= 2 and self.region_security(r) >= n['level']:
            del self.nets[(pid, rn)]; self.stats['net_swept'] += 1
            self.set_rel(p.pid, pid, max(1, self.get_rel(p.pid, pid) - 1))

def _choose_op(self, p, r, n):
    o = r['owner']; rf = self.rfeel if hasattr(self, 'rfeel') else collections.Counter()
    es = self.est_set(p); chan = 'Chancery' in es
    d = rf[(r['name'], p.pid)] + (1.0 if r['name'] in getattr(p, 'claims', {}) else 0)
    thr = self.q.get('defect2_at', 2.5) - (0.5 if _has(p, 'Puppet Masters') else 0)
    if r['mood'] <= 0 and d >= thr - 0.5 and n['level'] >= 2 and not self.at_war(p.pid, o): return 'incite'
    if self.at_war(p.pid, o):
        if p.focus == 'war' and not getattr(p, 'scouted', {}).get(r['name'], -9) >= self.turn: return 'scout'
        if chan and o not in getattr(p, 'dossiers', set()): return 'dossier'
        return 'foment'
    if chan and _has(p, 'Codebreakers') and hasattr(self, 'award_set') and any(a not in p.known_awards for a in self.award_set): return 'steal'
    if chan and _has(p, 'Bomb Throwers') and self.players[o].vp >= p.vp: return 'sabotage'
    if chan and _has(p, 'False Flags') and self.n >= 3 and self.rng.random() < 0.3: return 'false_flag'
    if d >= 1.0 and r['mood'] > 0: return 'foment'
    return 'whisper'

def _do_op(self, p, r, n, op):
    o = r['owner']; self.stats['op_' + op] += 1
    if not hasattr(self, 'rfeel'): self.rfeel = collections.Counter()
    if op == 'whisper': self.rfeel[(r['name'], p.pid)] += 1.0
    elif op == 'foment': r['mood'] = 0
    elif op == 'incite':
        d = self.rfeel[(r['name'], p.pid)] + (1.0 if r['name'] in getattr(p, 'claims', {}) else 0)
        if r['mood'] <= 0 and d >= self.q.get('defect2_at', 2.5) - (0.5 if _has(p, 'Puppet Masters') else 0) - 0.5 and not any(a['reg'] == r['name'] for a in self.armies_of(o)):
            pq = self.players[o]
            self._quiet = True
            try: self.take(p, r['name'], 'annex')
            finally: self._quiet = False
            self.rfeel[(r['name'], p.pid)] = 0
            if not hasattr(pq, 'claims'): pq.claims = {}
            pq.claims[r['name']] = (p.pid, self.turn + 12)
            self.set_rel(o, p.pid, min(self.get_rel(o, p.pid) - 2, 2))
            self.stats['defections'] += 1; self.stats['op_incite_done'] += 1
            self.nets.pop((p.pid, r['name']), None)
    elif op == 'scout':
        if not hasattr(p, 'scouted'): p.scouted = {}
        for x in [r['name']] + sorted(r['adj']): p.scouted[x] = self.turn + 3
    elif op == 'dossier':
        if not hasattr(p, 'dossiers'): p.dossiers = set()
        p.dossiers.add(o)
    elif op == 'steal':
        unk = [a for a in self.award_set if a not in p.known_awards]
        if unk: p.known_awards.append(sorted(unk)[0])
    elif op == 'sabotage':
        if hasattr(self, 'wprog'):
            for wn, prog in self.wprog.items():
                if prog.get(o, 0) > 0: prog[o] = max(0, prog[o] - 3); self.stats['op_sabotage_wonder'] += 1; break
            else:
                self.players[o].gold = max(0, self.players[o].gold - 3)
    elif op == 'false_flag':
        others = [x for x in range(self.n) if x not in (p.pid, o)]
        if others:
            x = max(others, key=lambda x: self.get_rel(o, x)); self.set_rel(o, x, max(1, self.get_rel(o, x) - 2))

OP_HEAT = {'whisper': 1, 'scout': 1, 'steal': 1, 'dossier': 1, 'foment': 2, 'incite': 2, 'sabotage': 2, 'false_flag': 2}
Game8.security = _security; Game8.region_security = _region_security; Game8.net_cap = _net_cap
Game8.covert_round = _covert_round; Game8.choose_op = _choose_op; Game8.do_op = _do_op

# scouted regions have no fog; dossiers buy a stance step at the table
_old_fog27 = Game8.fog
def _fog27(self, p, a, n):
    if self.q.get('covert') and getattr(p, 'scouted', {}).get(n, -9) >= self.turn: self.stats['fog_scouted_spy'] += 1; return 1.0
    return _old_fog27(self, p, a, n)
Game8.fog = _fog27

_old_so27 = Game8.stances_open
def _so27(self, w, me, foe):
    ok, fight, hawk, dove = _old_so27(self, w, me, foe)
    p = self.players[me]
    if self.q.get('covert') and foe in getattr(p, 'dossiers', set()):
        for st in ('minimalist', 'moderate', 'maximalist'):
            if st not in ok and not (st == 'maximalist' and dove):
                ok.append(st); p.dossiers.discard(foe); self.stats['dossier_used'] += 1; break
    return ok, fight, hawk, dove
Game8.stances_open = _so27

# Secret Police: Informers calm one region a round; Okhrana stops revolts (but the Workers resent it)
_old_rend27 = Game8.est_round_end
def _rend27(self, p):
    if self.q.get('covert'):
        if _has(p, 'Informers'):
            un = [r for r in self.owned(p.pid) if r['mood'] <= 0]
            if un: un[0]['mood'] = 1; self.stats['informers_calm'] += 1
        if _has(p, 'Okhrana') and 'Workers' in self.est_set(p): self.est_add(p, 'Workers', -0.2)
    r = _old_rend27(self, p)
    self.covert_round(p)
    return r
Game8.est_round_end = _rend27

_old_agr27 = Game8.agitate_round
def _agr27(self, p):
    if self.q.get('covert'): return          # the old dice-roll agitation is replaced by networks
    return _old_agr27(self, p)
Game8.agitate_round = _agr27

_old_onu27 = Game8.on_unrest
def _onu27(self, r):
    o = r['owner']
    if self.q.get('covert') and o is not None and 0 <= o < self.n and _has(self.players[o], 'Okhrana'):
        self.stats['okhrana_blocked'] += 1; return
    return _old_onu27(self, r)
Game8.on_unrest = _onu27

_old_awv27 = Game8.aw_val
def _awv27(self, p, name):
    if name == 'Spymaster': return sum(n['level'] for (pid, rn), n in getattr(self, 'nets', {}).items() if pid == p.pid)
    return _old_awv27(self, p, name)
Game8.aw_val = _awv27
