"""Terrain (v0.10): what each territory is made of, and what lies between territories.

Terrain (per territory): plains, steppe, forest, hills, mountains, marsh, jungle (far shores), urban.
- Move cost to enter: plains/steppe/urban 1, forest/hills 2, marsh/jungle 3, mountains 3 (and only through a pass).
- Battles fight on the terrain of the territory attacked (mountain and marsh fronts are narrow).
- Expanding into rough land costs extra Industry; mountain regions need Steel for tier 2; marsh regions stay at
  tier 1 until the Drainage Act.
- Armies outside their own land lose strength each round in marsh, jungle and mountains (attrition).

Edges (between territories):
- Mountains are impassable except at passes (1-2 per mountain territory; the map is checked so every landmass stays
  connected). A pass costs 3.
- Rivers run along territory borders from high ground to the sea: +1 to cross, and an attack across one gives the
  defender +1 morale and the attacker -1 edge, unless bridged (a railway on either bank, or a Pontoon Bridge this turn).
  Holdings on a river grow more food and a little more of their good.
- Roads and railways: between two of your own holdings with roads (or rail) a step costs half (a quarter on rail).

Movement: each army has move points each turn (3; +1 for an all-cavalry army). Artillery and engines pay +1 in rough
land; mountain troops cross hills and mountains at 1. Entering a territory next to an enemy army at war ends the move
(zone of control). An army that has not moved this turn may always take one step.
"""
import collections, random

COST = {'plains': 1, 'steppe': 1, 'urban': 1, 'forest': 2, 'hills': 2, 'marsh': 3, 'jungle': 3, 'mountains': 3}
ROUGH = ('forest', 'hills', 'marsh', 'jungle', 'mountains')
ATTRITION = ('marsh', 'jungle', 'mountains')
EXPAND_EXTRA = {'forest': 1, 'hills': 1, 'marsh': 2, 'jungle': 2, 'mountains': 2}
BATTLE = {'plains': 'open', 'steppe': 'steppe', 'urban': 'open', 'forest': 'forest', 'hills': 'hills', 'marsh': 'marsh',
          'jungle': 'jungle', 'mountains': 'mountain'}
MOUNTAIN_TROOPS = {'Highland Spearmen', 'Mountain Runners', 'Mountain Gunners', 'Free Pike Companies', 'Frontier Rangers', 'Jager'}
HEAVY = {'Artillery', 'Landship', 'Foundry Guns', 'Steam Walkers', 'Rocket Batteries', 'Rail Guns', 'Mountain Gunners', 'Giant'}
CAV_BASE = {'Uhlans', 'Cuirassiers', 'Mamluks'}

RTYPE_BIOME = {'Mountain Pass': 'mountains', 'Tea Hills': 'hills', 'Vineyard Hills': 'hills', 'Old Castle': 'hills',
               'Coal Valley': 'hills', 'Ironworks': 'hills', 'Forest March': 'forest', 'Rubber Forest': 'jungle',
               'Wild Moor': 'marsh', 'Horse Plains': 'steppe', 'Breadbasket': 'plains', 'Noble Estates': 'plains',
               'Poor Farm': 'plains', 'Canal Junction': 'plains'}
URBAN = {'Market Town', 'University Town', 'Garrison Town', 'Old Mint', 'Railway Hub', 'Fortress City', 'Cathedral City',
         'Residenz', 'Arsenal Town', 'Hanseatic Harbor', 'Pilgrim Shrine'}


class TerrainMixin:
    # ------------------------------------------------------------------ generation
    def init_terrain(self):
        q = self.q
        rng = random.Random(hash(('terrain',) + tuple(sorted(self.T))) & 0xffffffff)
        geos = sorted({t['geo'] for t in self.T.values()})
        gadj = {g: set() for g in geos}
        for tid, t in self.T.items():
            for u in t['adj']:
                if self.T[u]['geo'] != t['geo']: gadj[t['geo']].add(self.T[u]['geo'])
        # smooth noise on the region graph: elevation and moisture
        def field(passes):
            v = {g: rng.random() for g in geos}
            for _ in range(passes):
                v = {g: 0.5 * v[g] + 0.5 * (sum(v[n] for n in gadj[g]) / len(gadj[g]) if gadj[g] else v[g]) for g in geos}
            lo, hi = min(v.values()), max(v.values())
            return {g: (v[g] - lo) / (hi - lo + 1e-9) for g in geos}
        elev, moist = field(2), field(2)
        rough_k = q.get('mountainousness', 1.0) * ((len(self.players) if hasattr(self, 'players') and self.players else self.n) / 6.0 if q.get('mtn_by_seats') else 1.0)
        home = {g for g in geos if self._is_home(g)}
        self.stats['bays'] = self.world.get('bays', 0); self.stats['peninsulas'] = self.world.get('peninsulas', 0)
        self._orig_size = dict(self.gsize)
        self._make_lakes(rng, geos, moist, home)
        self.TT = {}; self.elev = {}
        raw = sorted(min(1.0, max(0.0, elev[self.T[t]['geo']])) for t in self.T)
        self._e_mtn = raw[int(len(raw) * (1 - 0.11 * rough_k))]; self._e_hill = raw[int(len(raw) * (1 - 0.26 * rough_k))]
        for tid in sorted(self.T):
            t = self.T[tid]; g = t['geo']; r0 = self.R.get(g) or self.R[self.T[tid]['h']]
            e = min(1.0, max(0.0, elev[g] + rng.uniform(-0.12, 0.12))); m = moist[g]
            self.elev[tid] = e
            rt = r0['rtype']; far = r0['far']
            if t['k'] == 0 and (rt in URBAN or r0['kind'] in ('capital', 'kingdom', 'gp')):
                ter = 'urban'
            elif t['k'] == 0 and rt in RTYPE_BIOME:
                ter = RTYPE_BIOME[rt]
                if ter == 'mountains': ter = 'hills'            # a Mountain Pass region's heart is the pass itself
            elif rt in RTYPE_BIOME and rng.random() < 0.4:
                ter = RTYPE_BIOME[rt]
            elif e > self._e_mtn: ter = 'mountains'
            elif e > self._e_hill: ter = 'hills'
            elif m > 0.68: ter = 'jungle' if far and rng.random() < 0.6 else 'forest'
            elif m > 0.55 and e < 0.3: ter = 'marsh'
            elif m < 0.28 and e < 0.55: ter = 'steppe'
            else: ter = 'plains'
            if g in home and ter in ('mountains', 'marsh', 'jungle'): ter = 'hills' if ter == 'mountains' else 'forest'
            self.TT[tid] = ter
        # passes: mountain edges are blocked except 1-2 per mountain territory
        self.blocked = set(); self.passes = set()
        for tid in sorted(self.T):
            if self.TT[tid] != 'mountains': continue
            edges = sorted(frozenset((tid, u)) for u in self.T[tid]['adj'])
            outs = [e for e in edges if any(self.TT[x] != 'mountains' for x in e)]
            rng.shuffle(outs)
            k = 1 if rng.random() < 0.5 else (2 if rng.random() < 0.7 else 0)
            self.passes.update(outs[:k])
        for tid in self.T:
            for u in self.T[tid]['adj']:
                e = frozenset((tid, u))
                if (self.TT[tid] == 'mountains' or self.TT[u] == 'mountains') and e not in self.passes: self.blocked.add(e)
        self._repair_connectivity()
        # rivers run along region borders (hex sides), downhill to the coast; each hex side is one territory edge
        from .territories import DIRS_EVEN, DIRS_ODD, SIDES
        cellof = {self.R[g]['cell']: g for g in geos if g in self.R}
        def side_edge(A, B):
            x, y = self.R[A]['cell']; D = DIRS_ODD if y % 2 else DIRS_EVEN
            for (dx, dy), d in D.items():
                if cellof.get((x + dx, y + dy)) == B:
                    return d
            return None
        def tid_on(A, d):
            k = self._orig_size[A]
            t = f'{A}#{SIDES[k][d]}'
            return t if t in self.T else None
        gel = {g: elev[g] for g in geos}
        self.rivers = set(); self.river_banks = set(); self.river_list = []
        coast_g = {g for g in geos if g in self.R and self.R[g]['seas']}
        n_rivers = max(1, int(len(geos) * q.get('river_density', 1.0) / 7))
        starts = sorted((g for g in geos if gel[g] > 0.55 and g not in coast_g and g in self.R), key=lambda g: -gel[g])
        rng.shuffle(starts)
        used_sides = set()
        def common(X, Y): return [Z for Z in (gadj[X] & gadj[Y]) if Z in self.R]
        for g0 in starts:
            if len(self.river_list) >= n_rivers: break
            nb = sorted((n for n in gadj[g0] if n in self.R), key=lambda n: gel[n])
            if not nb: continue
            A, B = g0, nb[0]
            cs = sorted(common(A, B), key=lambda Z: gel[Z])
            if not cs: continue
            C = cs[0]                                  # the river starts at the vertex where A, B and C meet
            sides = []; seenv = {frozenset((A, B, C))}
            for _ in range(16):
                d = side_edge(A, B)
                if d is None or frozenset((A, B)) in used_sides: break
                ta, tb = tid_on(A, d), tid_on(B, (d + 3) % 6)
                if ta is None or tb is None: break                      # it runs into a lake: stop there
                if self.TT.get(ta) == 'mountains' and self.TT.get(tb) == 'mountains': break
                sides.append((frozenset((A, B)), frozenset((ta, tb))))
                # the far end of side A-B is the vertex A, B, X (X != C); from there go on along A-X or B-X
                far = [X for X in common(A, B) if X != C]
                if not far: break                                       # the far vertex touches the sea: the mouth
                X = far[0]
                opts = []
                for P_, Q_ in ((A, X), (B, X)):
                    nxt = [Y for Y in common(P_, Q_) if Y not in (A, B)]
                    if not nxt: opts.append((-1.0, P_, Q_, (A if P_ is B else B)))   # leads to the sea: best
                    else:
                        v = frozenset((P_, Q_, nxt[0]))
                        if v not in seenv: opts.append((gel[P_] + gel[Q_] + gel[nxt[0]], P_, Q_, (A if P_ is B else B)))
                if not opts: break
                _, P_, Q_, _o = min(opts, key=lambda o: (o[0], o[1], o[2]))
                if _ > (gel[A] + gel[B] + gel[X]) + 0.15: break         # would run uphill
                seenv.add(frozenset((A, B, X)))
                C = A if P_ is B else B
                A, B = P_, Q_
            if len(sides) >= 3:
                path = [e for _, e in sides]
                for hs, _ in sides: used_sides.add(hs)
                self.river_list.append(path); self.rivers.update(path)
                for e in path: self.river_banks.update(e)
        self.stats['rivers'] = len(self.river_list); self.stats['river_edges'] = len(self.rivers)
        self.stats['passes'] = len(self.passes)
        for ter in COST: self.stats['terr_' + ter] = sum(1 for x in self.TT.values() if x == ter)
        self.t_recompute()

    def _make_lakes(self, rng, geos, moist, home):
        """Inland lakes: a territory (sometimes two, across a region border) becomes water. It leaves its region,
        so the region is smaller, and armies go round it; holdings on its shore fish (more food)."""
        self.lakes = []; self.lake_banks = set()
        n = int(len(geos) * self.q.get('lake_density', 1.0) / 22)
        cands = sorted(tid for tid, t in self.T.items() if t['k'] != 0 and t['geo'] not in home and self.gsize.get(t['geo'], 3) >= 3
                       and not self.R[t['h']]['seas'] and self.R[t['h']]['kind'] == 'wild')
        rng.shuffle(cands)
        cands.sort(key=lambda tid: -moist[self.T[tid]['geo']])
        used = set()
        for tid in cands:
            if len(self.lakes) >= n: break
            if tid not in self.T or tid in used or any(u in used for u in self.T[tid]['adj']): continue
            body = [tid]
            more = [u for u in sorted(self.T[tid]['adj']) if u in cands and self.T[u]['geo'] != self.T[tid]['geo'] and self.gsize.get(self.T[u]['geo'], 3) >= 3]
            if more and rng.random() < 0.45: body.append(more[0])
            for x in body:
                t = self.T.pop(x); g = t['geo']
                for u in t['adj']:
                    if u in self.T: self.T[u]['adj'].discard(x); self.lake_banks.add(u)
                self.R[t['h']]['terr'].discard(x); self.gsize[g] -= 1; used.add(x)
            self.lakes.append(body)
        self.lake_banks -= used
        self.stats['lakes'] = len(self.lakes)

    def _is_home(self, g):
        r = self.R.get(g)
        return bool(r) and (r['kind'] == 'capital' or (g[:1] == 'P' and g[1:2].isdigit()))

    def _repair_connectivity(self):
        """Open passes until every landmass that touches by land is one piece for armies."""
        parent = {t: t for t in self.T}
        def find(x):
            while parent[x] != x: parent[x] = parent[parent[x]]; x = parent[x]
            return x
        for t in self.T:
            for u in self.T[t]['adj']:
                if frozenset((t, u)) not in self.blocked: parent[find(t)] = find(u)
        for e in sorted(self.blocked, key=lambda e: sorted(e)):
            a, b = sorted(e)
            # only open edges where a mountain meets a non-mountain or a mountain that leads somewhere
            if find(a) != find(b):
                parent[find(a)] = find(b); self.blocked.discard(e); self.passes.add(e); self.stats['passes_opened'] += 1

    # ------------------------------------------------------------------ queries
    def heart_terrain(self, r):
        return self.TT.get(f"{r.get('geo', r['name'])}#0", 'plains')

    def on_river(self, r):
        return any(t in self.river_banks or t in self.lake_banks for t in r['terr'])

    def bridged(self, e, p):
        if p is not None and getattr(p, 'pontoon_t', -1) == self.turn: return True
        for t in e:
            h = self.R.get(self.T[t]['h'])
            if h and (h['rail'] or 'Bridge' in h['imps']): return True
        return False

    def army_kinds(self, a):
        ts = [u['t'] for u in a['units']]
        base = lambda t: (self._base_of(t))
        cav = bool(ts) and all(base(t) in CAV_BASE for t in ts)
        heavy = any(t in HEAVY or base(t) in HEAVY for t in ts)
        mtn = bool(ts) and all(t in MOUNTAIN_TROOPS for t in ts)
        return cav, heavy, mtn

    def _base_of(self, t):
        from .data import NATIONAL_LAND
        return NATIONAL_LAND.get(t, {}).get('base', t)

    def army_mp(self, a):
        cav, _, _ = self.army_kinds(a)
        return self.q.get('mp_base', 3) + (1 if cav else 0)

    def step_cost(self, a, t, u):
        """Move points for army a to step from territory t to u; None if it cannot."""
        e = frozenset((t, u)); p = self.players[a['owner']] if isinstance(a['owner'], int) and a['owner'] >= 0 else None
        alpine = p is not None and getattr(p, 'alpine_t', -1) == self.turn
        if e in self.blocked and not alpine: return None
        ter = self.TT[u]; cav, heavy, mtn = self.army_kinds(a)
        c = COST[ter]
        if mtn and ter in ('hills', 'mountains'): c = 1
        if alpine and ter == 'mountains': c = min(c, 2)
        if heavy and ter in ROUGH: c += 1
        if e in self.rivers and not self.bridged(e, p): c += 1
        h1, h2 = self.R.get(self.T[t]['h']), self.R.get(self.T[u]['h'])
        if p is not None and h1 and h2 and h1['owner'] == h2['owner'] == p.pid:
            if h1['rail'] and h2['rail']: c *= 0.25
            elif ('Road' in h1['imps'] or h1['rail']) and ('Road' in h2['imps'] or h2['rail']): c *= 0.5
        return c

    def enemy_near(self, a, u):
        o = a['owner']
        for v in self.T[u]['adj']:
            if frozenset((u, v)) in self.blocked: continue
            for b in self.armies:
                if b.get('ter') == v and b['owner'] != o and b['units'] and isinstance(b['owner'], int) and b['owner'] >= 0 and self.at_war(o, b['owner']):
                    return True
        return False

    def _walkable(self, a, tid):
        h = self.R.get(self.T[tid]['h'])
        return h is not None and (h['owner'] == a['owner'] or (h['owner'] is None and h['kind'] == 'wild'))

    def terrain_move(self, a, to_holding):
        """One step along the cheapest path toward `to_holding` (into it if we may walk there, else to its border).
        Pays move points; False if no path or no points."""
        import heapq
        self.t_sync()
        t = a.get('ter')
        if t not in self.T or to_holding not in self.R: return False
        if 'mp' not in a or a.get('mp_t') != (self.turn, a['owner']): a['mp'] = self.army_mp(a); a['mp_t'] = (self.turn, a['owner']); a['moved'] = False
        th = self.R[to_holding]
        tgt = th['terr']
        enter = th['owner'] == a['owner'] or (th['owner'] is None and th['kind'] == 'wild')
        if enter: goal = lambda u: u in tgt
        else: goal = lambda u: any(v in tgt and frozenset((u, v)) not in self.blocked for v in self.T[u]['adj'])
        if goal(t) and not (enter and t not in tgt): return False
        dist = {t: 0.0}; first = {t: None}; pq = [(0.0, t)]
        found = None
        while pq:
            d, x = heapq.heappop(pq)
            if d > dist.get(x, 1e9): continue
            if x != t and goal(x): found = x; break
            if d > 12: break
            for u in self.T[x]['adj']:
                if not self._walkable(a, u) and not (enter and u in tgt): continue
                c = self.step_cost(a, x, u)
                if c is None: continue
                nd = d + c
                if nd < dist.get(u, 1e9):
                    dist[u] = nd; first[u] = u if x == t else first[x]; heapq.heappush(pq, (nd, u))
        if found is None: self.stats['moves_blocked'] += 1; return False
        u = first[found]; c = self.step_cost(a, t, u)
        if c > a['mp'] and a.get('moved'): self.stats['moves_out_of_mp'] += 1; return False
        a['mp'] = max(0, a['mp'] - c); a['moved'] = True
        if frozenset((t, u)) in self.rivers: self.stats['river_crossings'] += 1
        a['ter'] = u; a['reg'] = self.T[u]['h']
        self.stats['mp_spent'] += c
        if self.enemy_near(a, u): a['mp'] = 0; self.stats['zoc_stops'] += 1
        return True

    def approach(self, a, target):
        """Step inside our holding toward a territory that touches `target` (we do not walk into foreign land)."""
        return self.terrain_move(a, target)

    def attack_reach(self, a, target):
        """The territory of `target` this army can attack from where it stands, or None."""
        t = a.get('ter')
        if t not in self.T or target not in self.R: return None
        tgt = self.R[target]['terr']
        opts = sorted(u for u in self.T[t]['adj'] if u in tgt and frozenset((t, u)) not in self.blocked)
        if not opts and self.q.get('attack_from_holding') and a['reg'] in self.R:
            # the army deploys anywhere in the holding it stands in: attack across any open border of it
            src = {x: x for x in self.R[a['reg']]['terr']}
            opts = sorted(u for x in src for u in self.T[x]['adj'] if u in tgt and frozenset((x, u)) not in self.blocked)
            if opts:
                pick = min(opts, key=lambda u: (COST[self.TT[u]], u))
                for x in src:
                    if pick in self.T[x]['adj'] and frozenset((x, pick)) not in self.blocked: a['ter'] = x; break
                t = a['ter']
                opts = sorted(u for u in self.T[t]['adj'] if u in tgt and frozenset((t, u)) not in self.blocked)
        if not opts: return None
        # prefer to attack where the defender has no river and gentle ground
        p = self.players[a['owner']] if isinstance(a['owner'], int) and a['owner'] >= 0 else None
        return min(opts, key=lambda u: ((frozenset((t, u)) in self.rivers and not self.bridged(frozenset((t, u)), p)), COST[self.TT[u]], u))

    def attrition_round(self):
        loss = self.q.get('attrition', 1.0)
        for a in self.armies:
            t = a.get('ter')
            if t not in self.T or self.TT[t] not in ATTRITION: continue
            h = self.R.get(self.T[t]['h'])
            if h and h['owner'] == a['owner']: continue
            for u in a['units']:
                u['hp'] = max(1.0, u['hp'] - loss); self.stats['attrition_hp'] += loss
            a['units'] = [u for u in a['units'] if u['hp'] > 1.0]

    def expand_extra(self, p, target, n):
        """Extra Industry for the rough land an Expand of n territories into `target` would take."""
        h = self.R[target]
        mine = {t for r in self.owned(p.pid) for t in r['terr']}
        terr = sorted(h['terr'], key=lambda t: (not (self.T[t]['adj'] & mine), EXPAND_EXTRA.get(self.TT[t], 0), t))[:n]
        return round(sum(EXPAND_EXTRA.get(self.TT[t], 0) for t in terr) * self.q.get('terrain_expand', 0.5))
