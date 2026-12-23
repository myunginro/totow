"""Navies, sea lanes, safe trade paths and pirates (v0.8).

Fleets sit in sea zones. Trade routes are paths: a sea route runs through sea zones from your home waters to the
source; a land route runs over regions. A path cannot pass through or next to a hostile warship (or hostile army,
on land) unless your own force there is at least as strong. Routes reroute around danger and yield 15% less per
extra step; with no safe path at all they stop. Blockade is simply having no safe path out of a port.
"""
import collections
from .data import SHIPS, FLEET_CAP, UNITS
from . import supply as SU

POWER = dict(UNITS); POWER.update({'Levy': 1.2, 'Legend': 8, 'Battle Wizards': 4.5})


class NavyMixin:
    # ------------------------------------------------------------------ basics
    def init_navy(self):
        self.fleets = []
        self.seas = self.world['seas']
        self.pirate_seq = 0
        open_seas = sorted(s for s, d in self.seas.items() if not any(self.R[r]['owner'] is not None for r in d['regions']))
        for _ in range(max(1, self.n // 4)):           # a few lone brigs at the start
            if open_seas: self.spawn_pirates(self.rng.choice(open_seas), 1)

    def fleets_of(self, pid):
        return [f for f in self.fleets if f['owner'] == pid and f['ships']]

    def home_seas(self, p):
        """Seas touching your coastal regions."""
        key = (p.pid, self.turn, len(self.owned_names(p.pid)))
        if getattr(p, '_hs_key', None) == key: return p._hs
        s = set()
        for r in self.owned(p.pid): s |= set(r['seas'])
        p._hs_key, p._hs = key, s
        return s

    def port_seas(self, p):
        s = set()
        for r in self.owned(p.pid):
            if 'Port' in r['imps'] or r['kind'] == 'capital': s |= set(r['seas'])
        return s or self.home_seas(p)

    def sea_dist(self, a, b, avoid=frozenset(), cap=12):
        if a == b: return 0
        seen = {a}; fr = [a]
        for d in range(1, cap + 1):
            nx = []
            for x in fr:
                for n in self.seas[x]['adj']:
                    if n in avoid or n in seen: continue
                    if n == b: return d
                    seen.add(n); nx.append(n)
            fr = nx
        return None

    def sea_dist_home(self, p, s):
        hs = self.home_seas(p)
        if s in hs: return 0
        best = None
        for h in hs:
            d = self.sea_dist(h, s, cap=6)
            if d is not None and (best is None or d < best): best = d
        return best if best is not None else 6

    def hostile_to(self, owner, p):
        return owner == 'pirate' or (isinstance(owner, int) and owner != p.pid and self.at_war(owner, p.pid))

    def fleet_strength(self, f, owner=None):
        sh = 0.0
        op = self.players[f['owner']] if isinstance(f['owner'], int) else None
        for s in f['ships']:
            st = SHIPS[s['t']]
            if st.get('steam') and op is not None and op.fuel_short: continue
            gun = st['guns'] * (0.5 if (op is not None and op.steel_short) else 1.0)
            sh += gun * s['hp'] / 10
        return sh

    # ------------------------------------------------------------------ safety and route paths
    def unsafe_seas(self, p):
        """Seas a route of p's may not use: a hostile warship is in or next to it, and p's own warships there are weaker."""
        key = (p.pid, self.turn, self._fleet_epoch)
        if getattr(p, '_us_key', None) == key: return p._us
        threat = collections.Counter(); mine = collections.Counter()
        for f in self.fleets:
            if not f['ships']: continue
            st = self.fleet_strength(f)
            if st <= 0: continue
            if f['owner'] == 'pirate' and len(f['ships']) < self.q.get('pirate_block', 3): continue   # small bands only skim
            if self.hostile_to(f['owner'], p):
                threat[f['sea']] += st
                for n in self.seas[f['sea']]['adj']: threat[n] += st * 0.6
            elif f['owner'] == p.pid:
                mine[f['sea']] += st
        p._us = frozenset(s for s, t in threat.items() if t > mine[s])
        p._us_key = key
        return p._us

    def unsafe_regions(self, p):
        """Land a route of p's may not cross: a hostile army stands on or next to it."""
        bad = set()
        for a in self.armies:
            if not a['units'] or not self.hostile_to(a['owner'], p): continue
            bad.add(a['reg']); bad |= self.R[a['reg']]['adj']
        return bad

    def land_path(self, p, rn, avoid=frozenset(), cap=6):
        own = set(self.owned_names(p.pid))
        if rn in own: return 0
        seen = set(own); fr = list(own)
        for d in range(1, cap + 1):
            nx = []
            for x in fr:
                for n in self.R[x]['adj']:
                    if n in seen or (n in avoid and n != rn): continue
                    if n == rn: return d
                    seen.add(n); nx.append(n)
            fr = nx
        return None

    def sea_path(self, p, rn, avoid=frozenset()):
        starts = [s for s in self.port_seas(p) if s not in avoid]
        goals = set(self.R[rn]['seas'])
        best = None
        for s in starts:
            for t in goals:
                if t in avoid: continue
                d = self.sea_dist(s, t, avoid=avoid)
                if d is not None and (best is None or d < best): best = d
        return best

    def route_factor(self, p, rn, mode):
        """1.0 on the clean path; -15% per extra step around danger; 0 if no safe path."""
        if mode == 'sea':
            base = self.sea_path(p, rn)
            if base is None: return 1.0          # (opened by other means) treat as clear
            now = self.sea_path(p, rn, avoid=self.unsafe_seas(p))
        else:
            base = self.land_path(p, rn)
            if base is None: return 1.0
            now = self.land_path(p, rn, avoid=frozenset(self.unsafe_regions(p)))
        if now is None: self.stats['route_blocked'] += 1; return 0.0
        if now > base: self.stats['route_rerouted'] += 1
        f = max(0.25, 1.0 - 0.15 * (now - base))
        if mode == 'sea':                                 # pirates nearby skim a share of the cargo
            seas = set(self.R[rn]['seas']); near = set(seas)
            for s in seas: near |= set(self.seas[s]['adj'])
            mine = sum(self.fleet_strength(x) for x in self.fleets_of(p.pid) if x['sea'] in near)
            brigs = sum(len(x['ships']) for x in self.fleets if x['owner'] == 'pirate' and x['sea'] in near)
            if brigs and mine < brigs * 0.8:
                sk = min(0.3, self.q.get('pirate_skim', 0.05) * brigs); f *= 1 - sk; self.stats['pirate_skim'] += sk
        return f

    def refresh_routes(self, p):
        p.route_f = {rn: self.route_factor(p, rn, mode) for rn, mode in p.routes.items()}
        p.blockaded = bool(p.routes) and all(v == 0 for rn, v in p.route_f.items() if p.routes[rn] == 'sea') and any(m == 'sea' for m in p.routes.values())
        if p.blockaded: self.stats['blockaded_rounds'] += 1

    # ------------------------------------------------------------------ building ships
    def commission(self, p, r, t, fleet=None):
        """Build ship t at port region r; it joins fleet (paying 1 Industry per sea step) or starts a new fleet."""
        if not r['seas']: return False
        here = sorted(r['seas'])[0]
        d = 0 if fleet is None else (self.sea_dist(here, fleet['sea']) or 0)
        if fleet is not None and (d > 6 or len(fleet['ships']) >= FLEET_CAP): fleet = None; d = 0
        ind, goods, _ = SU.build_cost(t)
        cost = ind + d
        if self.cur['works'] < cost or any(p.stock[gd] < k for gd, k in goods.items()): return False
        self.cur['works'] -= cost
        for gd, k in goods.items(): p.stock[gd] -= k; self.stats['dev_' + gd] += k
        if fleet is None:
            fleet = dict(owner=p.pid, sea=here, ships=[], morale=7, rest=-1); self.fleets.append(fleet)
        fleet['ships'].append(dict(t=t, hp=10.0)); self.stats['ships_built'] += 1; self.stats['ship_' + t] += 1
        self._fleet_epoch += 1
        return True

    # ------------------------------------------------------------------ battles at sea
    def naval_battle(self, fa, fb):
        """Fleets fa and fb fight in one sea. Unarmed ships evade if faster; losers retreat home or are lost."""
        self.stats['sea_battles'] += 1
        weather = self.rng.random()          # >0.8: storm, steam favoured
        def fire(f):
            op = self.players[f['owner']] if isinstance(f['owner'], int) else None
            tot = 0.0
            for s in f['ships']:
                st = SHIPS[s['t']]
                if st.get('steam') and op is not None and op.fuel_short: continue
                g_ = st['guns'] * s['hp'] / 10 * (0.5 if (op is not None and op.steel_short) else 1.0)
                if weather > 0.8 and not (st.get('steam') or st.get('all_weather')): g_ *= 0.6
                tot += g_
            return tot * (0.8 + 0.05 * f['morale'])
        for rnd in range(4):
            a, b = fire(fa), fire(fb)
            if a <= 0 and b <= 0: break
            for src, dst, fp in ((fa, fb, a), (fb, fa, b)):
                dmg = fp * self.rng.uniform(0.7, 1.3) * 2.2
                while dmg > 0 and dst['ships']:
                    s = self.rng.choice(dst['ships'])
                    hull = SHIPS[s['t']]['hull']
                    hit = min(dmg, 3.0)
                    s['hp'] -= hit * 10 / (hull * 2.0)
                    dmg -= hit
                    if s['hp'] <= 0: dst['ships'].remove(s); self.stats['ships_sunk'] += 1
            if not fa['ships'] or not fb['ships']: break
        sa, sb = self.fleet_strength(fa), self.fleet_strength(fb)
        win, lose = (fa, fb) if sa >= sb else (fb, fa)
        # unarmed ships of the loser: escape if faster than the winner's fastest warship, else lost
        fastest = max((SHIPS[s['t']]['speed'] for s in win['ships'] if not SHIPS[s['t']].get('civil')), default=0)
        for s in list(lose['ships']):
            if SHIPS[s['t']].get('civil') and SHIPS[s['t']]['speed'] <= fastest: lose['ships'].remove(s); self.stats['ships_taken'] += 1
        self.retreat(lose)
        self._fleet_epoch += 1
        return win

    def retreat(self, f):
        if not f['ships']: return
        if f['owner'] == 'pirate':
            far = [s for s in self.seas if self.sea_dist(f['sea'], s, cap=3)]
            if far: f['sea'] = self.rng.choice(sorted(far))
            return
        p = self.players[f['owner']]
        ps = sorted(self.port_seas(p))
        if ps: f['sea'] = min(ps, key=lambda s: (self.sea_dist(f['sea'], s) or 99, s))
        f['morale'] = max(3, f['morale'] - 1); f['rest'] = self.turn + 1

    def bombard_bonus(self, p, tr):
        """Own warships in a sea touching the besieged coast lower the defenders' morale."""
        b = 0
        for f in self.fleets_of(p.pid):
            if f['sea'] in tr['seas'] and self.fleet_strength(f) > 0:
                b += 2 if any(SHIPS[s['t']].get('coastal') for s in f['ships']) else 1
        return min(2, b)

    def can_carry(self, p, army, sea):
        cap = sum(SHIPS[s['t']].get('carry', 0) for f in self.fleets_of(p.pid) if f['sea'] == sea for s in f['ships'])
        return cap >= len(army['units'])

    # ------------------------------------------------------------------ pirates
    def spawn_pirates(self, sea, k):
        self.fleets.append(dict(owner='pirate', sea=sea, ships=[dict(t='Pirate Brig', hp=10.0) for _ in range(k)], morale=6, rest=-1))
        self.stats['pirates_spawned'] += 1
        self._fleet_epoch = getattr(self, '_fleet_epoch', 0) + 1

    def lane_wealth(self):
        """How rich the shipping lanes are: sea routes plus overseas regions, all nations."""
        sea_routes = sum(1 for q in self.players for m in q.routes.values() if m == 'sea')
        overseas = sum(len(self.overseas(q)) for q in self.players)
        return sea_routes + overseas

    def pirates_round(self):
        """Pirates follow the money: few and small at first, more and bigger as the lanes grow rich."""
        busy = collections.Counter()
        for q in self.players:
            for rn, m in q.routes.items():
                if m == 'sea':
                    for s in self.R[rn]['seas']: busy[s] += 1
            for rn in self.overseas(q):
                for s in self.R[rn]['seas']: busy[s] += 0.7
        for f in [f for f in self.fleets if f['owner'] == 'pirate' and f['ships']]:
            opts = [f['sea']] + sorted(self.seas[f['sea']]['adj'])
            f['sea'] = max(opts, key=lambda s: (busy[s] + self.rng.random() * 1.5, s))
        live = [f for f in self.fleets if f['owner'] == 'pirate' and f['ships']]
        W = self.lane_wealth()
        target = int(W * self.q.get('pirate_per_wealth', 0.25))           # brigs the lanes can feed
        have = sum(len(f['ships']) for f in live)
        self.stats['lane_wealth'] += W; self.stats['pirate_brigs'] += have
        if self.turn in (4, 10, 16): self.stats[f'brigs_r{self.turn}'] += have
        if self.turn % 2 == 0 and have < target:
            want_fleets = 1 + W // 10
            if len(live) < want_fleets:
                quiet = sorted((s for s in self.seas if not any(fl['sea'] == s for fl in self.fleets if fl['ships'])), key=lambda s: (-busy[s], s))
                if quiet: self.spawn_pirates(quiet[min(len(quiet) - 1, self.rng.randrange(3))], 1)
            elif live:
                for _ in range(min(2, target - have)):
                    f = min(live, key=lambda f: (len(f['ships']), f['sea']))
                    if len(f['ships']) < 6: f['ships'].append(dict(t='Pirate Brig', hp=10.0))
        self.fleets = [f for f in self.fleets if f['ships']]
        self._fleet_epoch += 1
