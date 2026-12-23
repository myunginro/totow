"""Kleinstaaten v0.4 simulator: generated worlds with CPU great powers, city-states,
fog of war, exploration, fleets and overseas colonies. Builds on sim.py (v0.2/v0.3 rules)."""
import random, collections, math, statistics, json, sys
import sim
from sim import P, FEATURE, NPC_TACTICS

SEATS3 = ['P0', 'P1', 'P2', 'P3']
FOCI = ['war', 'trade', 'build', 'explore']
NAMES = ['Altmark', 'Bergen', 'Corvey', 'Dornach', 'Eschwald', 'Falkenau', 'Grimmen', 'Hohenfels', 'Isenburg',
         'Jessen', 'Kaltenbach', 'Lindau', 'Mittenwald', 'Neuhafen', 'Oberstein', 'Pfalzburg', 'Quedlin', 'Rotenburg',
         'Schwarzach', 'Tiefenau', 'Ulmen', 'Vellmar', 'Wendburg', 'Zell', 'Arnstadt', 'Brakel', 'Celle', 'Dessau',
         'Erbach', 'Fulda', 'Gotha', 'Hanau', 'Ilmenau', 'Kassel', 'Lahr', 'Marburg', 'Nauen', 'Olpe', 'Passau',
         'Rheda', 'Soest', 'Torgau', 'Unna', 'Varel', 'Weimar', 'Xanten', 'Zerbst', 'Ahlen', 'Bocholt', 'Coburg',
         'Diez', 'Emden', 'Forchheim', 'Goslar', 'Husum', 'Itzehoe', 'Jever', 'Kleve', 'Lingen', 'Minden', 'Nidda',
         'Ohrdruf', 'Plauen', 'Rastatt', 'Sulz', 'Tecklenburg', 'Uelzen', 'Verden', 'Wesel', 'Zeitz', 'Aurich',
         'Bautzen', 'Calw', 'Dahn', 'Eutin', 'Frankenberg', 'Geldern', 'Hameln', 'Idar', 'Kirn', 'Lauenburg']

GEN_DEFAULTS = (dict(loyal_colonies=False, alden_calm=False, conquest_unrest=False, modifiers=False, spread_after=3, overseas_fix=True, districts=False, district_every=2, track_cap=0, envy=0, deck_target=30, amb_third=0, final_mult=1.0, behind_bonus=0, eisen_progress=True, minor_decay=True, legate=1, eisen_buff=False, mission_thr=2.0, patron_accord=True, missions=True, elector_rel=7, n_islands=3, gw=14, gh=9, land_frac=0.58, n_minors=9, gp_size=7, gp_every=2, gp_army=12, scout_n=3,
              max_fleets=2, explore_focus=True, gen_vp_target=40, focus_aggr=dict(war=0.4, build=1.2, trade=1.4, explore=1.4)))
P.update(GEN_DEFAULTS)


def hex_nb(x, y, W, H):
    if y % 2 == 0:
        cand = [(x - 1, y), (x + 1, y), (x - 1, y - 1), (x, y - 1), (x - 1, y + 1), (x, y + 1)]
    else:
        cand = [(x - 1, y), (x + 1, y), (x, y - 1), (x + 1, y - 1), (x, y + 1), (x + 1, y + 1)]
    return [(a, b) for a, b in cand if 0 <= a < W and 0 <= b < H]


def bfs(start, nbrs, allowed):
    dist = {start: 0}
    q = collections.deque([start])
    while q:
        c = q.popleft()
        for n in nbrs(c):
            if n in allowed and n not in dist:
                dist[n] = dist[c] + 1
                q.append(n)
    return dist


def gen_world(rng):
    for _ in range(200):
        w = _gen(rng)
        if w:
            return w
    raise RuntimeError('map generation failed')


def _gen(rng):
    W, H = P['gw'], P['gh']
    cells = [(x, y) for x in range(W) for y in range(H)]
    nb = lambda c: hex_nb(c[0], c[1], W, H)
    blobs = [(rng.uniform(1.5, W - 2.5), rng.uniform(1.5, H - 2.5), rng.uniform(2.0, 4.0)) for _ in range(6)]
    elev = {}
    for (x, y) in cells:
        e = sum(math.exp(-((x - bx) ** 2 + (y - by) ** 2) / (2 * r * r)) for bx, by, r in blobs)
        edge = min(x, y, W - 1 - x, H - 1 - y)
        e -= 0.5 * max(0, 1.5 - edge)
        e += rng.uniform(-0.15, 0.15)
        elev[(x, y)] = e
    thr = sorted(elev.values())[int(len(cells) * (1 - P['land_frac']))]
    land = {c for c in cells if elev[c] > thr}
    # seed a few small islands in open water
    for _ in range(P['n_islands']):
        opts = [c for c in cells if c not in land and min(c[0], c[1], W - 1 - c[0], H - 1 - c[1]) >= 0
                and all(n not in land for n in hex_nb(c[0], c[1], W, H))
                and all(m not in land for n in hex_nb(c[0], c[1], W, H) for m in hex_nb(n[0], n[1], W, H))]
        if not opts:
            break
        c = rng.choice(opts)
        land.add(c)
        if rng.random() < 0.6:
            ext = [n for n in hex_nb(c[0], c[1], W, H) if n not in land]
            if ext:
                land.add(rng.choice(ext))
    # components
    comps, seen = [], set()
    for c in land:
        if c in seen:
            continue
        d = bfs(c, nb, land)
        seen |= set(d)
        comps.append(set(d))
    comps.sort(key=len, reverse=True)
    main = comps[0]
    if len(main) < 45:
        return None
    islands = set().union(*comps[1:]) if len(comps) > 1 else set()
    land_nb = lambda c: [n for n in nb(c) if n in land]
    main_nb = lambda c: [n for n in nb(c) if n in main]
    dist_cache = {}
    def D(a, b):
        if a not in dist_cache:
            dist_cache[a] = bfs(a, nb, main)
        return dist_cache[a].get(b, 99)
    ocean = set(cells) - land
    coastal = {c for c in land if any(n in ocean for n in nb(c))}
    # players
    cand = [c for c in main if min(c[0], c[1], W - 1 - c[0], H - 1 - c[1]) >= 1]
    best = None
    for _ in range(300):
        pick = rng.sample(cand, 4)
        md = min(D(a, b) for i, a in enumerate(pick) for b in pick[i + 1:])
        coast_ok = all(any(n in coastal for n in [p] + [m for m in main_nb(p)] + [k for m in main_nb(p) for k in main_nb(m)]) for p in pick)
        score = md + (2 if coast_ok else 0) + rng.random() * 0.1
        if best is None or score > best[0]:
            best = (score, pick, md, coast_ok)
    _, caps, md, coast_ok = best
    if md < 4 or not coast_ok:
        return None
    # great powers at the edges, far from players
    gcand = [c for c in main if min(c[0], c[1], W - 1 - c[0], H - 1 - c[1]) <= 1 and min(D(c, k) for k in caps) >= 4]
    if len(gcand) < 2:
        return None
    gbest = None
    for _ in range(200):
        g = rng.sample(gcand, 2)
        s = D(g[0], g[1]) + 0.5 * sum(min(D(x, k) for k in caps) for x in g)
        if gbest is None or s > gbest[0]:
            gbest = (s, g)
    gps = gbest[1]
    owner = {}
    for i, c in enumerate(caps):
        owner[c] = ('P', i)
    for gi, gc in enumerate(gps):
        d = bfs(gc, nb, main)
        claimed = 0
        for c in sorted(d, key=lambda c: d[c]):
            if claimed >= P['gp_size']:
                break
            if c in owner or min(D(c, k) for k in caps) < 3:
                continue
            owner[c] = ('G', gi); claimed += 1
    homes = {}
    for i, c in enumerate(caps):
        d = bfs(c, nb, main)
        h = [x for x in sorted(d, key=lambda x: (d[x], rng.random())) if x not in owner and d[x] <= 2][:3]
        if len(h) < 3:
            return None
        homes[i] = h
        for x in h:
            owner[x] = ('H', i)
    # fairness: home must include a coastal cell
    if not all(any(x in coastal for x in homes[i] + [caps[i]]) for i in range(4)):
        return None
    free = [c for c in main if c not in owner]
    rng.shuffle(free)
    seeds = []
    for c in free:
        if len(seeds) >= P['n_minors']:
            break
        if all(D(c, s) >= 2 for s in seeds) and all(D(c, o) >= 2 for o in owner if owner[o][0] in ('P', 'G')):
            seeds.append(c)
    if len(seeds) < P['n_minors'] - 2:
        return None
    pers_cycle = ['mercantile', 'pious', 'industrial', 'militarist']
    minors = {}
    for mi, sc in enumerate(seeds):
        owner[sc] = ('M', mi)
        size = rng.choice([1, 2, 2, 3])
        frontier = [n for n in main_nb(sc) if n not in owner]
        rng.shuffle(frontier)
        for n in frontier[:size - 1]:
            owner[n] = ('M', mi)
        minors[mi] = pers_cycle[mi % 4]
    # fairness: count free + minor cells within 4 of each capital
    reach = []
    for i, c in enumerate(caps):
        d = bfs(c, nb, main)
        reach.append(sum(1 for x in d if d[x] <= 4 and (x not in owner or owner[x][0] == 'M')))
    if min(reach) < 0.6 * max(reach):
        return None
    # sea zones
    near_ocean = {c for c in ocean if any(n in land for n in nb(c)) or any(m in land for n in nb(c) for m in nb(n))}
    zone_of, zones = {}, []
    for c in sorted(near_ocean, key=lambda c: (c[1], c[0])):
        if c in zone_of:
            continue
        zi = len(zones)
        group = [c]; zone_of[c] = zi
        q = collections.deque([c])
        while q and len(group) < 4:
            x = q.popleft()
            for n in nb(x):
                if n in near_ocean and n not in zone_of and len(group) < 4:
                    zone_of[n] = zi; group.append(n); q.append(n)
        zones.append(group)
    # build regions
    names = list(NAMES); rng.shuffle(names)
    R, cname = {}, {}
    def nm(c):
        if c not in cname:
            cname[c] = names.pop()
        return cname[c]
    gp_names = ['Gallic Republic', 'Danubian Empire']
    minor_names = {mi: f'{nm(sc)} ({minors[mi]})' for mi, sc in enumerate(seeds)}
    for c in land:
        o = owner.get(c)
        seas = sorted({f'Sea{zone_of[n]}' for n in nb(c) if n in zone_of})
        base = dict(imps=[], traits=[], owner=None, npc=None, npc_str=0, npc_base=0, adj=set(), seas=set(seas),
                    ruins=False, island=c in islands, cell=c)
        if o and o[0] == 'P':
            i = o[1]
            name = f'{SEATS3[i]} Capital'
            R[name] = dict(base, name=name, feat='City', prov=SEATS3[i], slots=3, kind='capital')
        elif o and o[0] == 'H':
            i = o[1]
            hl = homes[i]
            coast = [x for x in hl if x in coastal]
            port_cell = coast[0] if coast else None
            rest = [x for x in hl if x != port_cell]
            feat = 'Port' if c == port_cell else ('Farmland' if c == rest[0] else ('Coal' if c == rest[1] else 'Cathedral'))
            name = f'{SEATS3[i]} {feat}'
            R[name] = dict(base, name=name, feat=feat, prov=SEATS3[i], slots=2, kind='lordship',
                           npc=f'{SEATS3[i]}-{feat}', npc_str=P['lordship_str'], npc_base=P['lordship_str'])
        elif o and o[0] == 'G':
            gi = o[1]
            is_cap = c == gps[gi]
            feat = 'City' if is_cap else rng.choice(['Farmland', 'Coal', 'Oil', 'Cathedral'] + (['Port'] if c in coastal else []))
            st = 11 if is_cap else 7
            name = nm(c)
            R[name] = dict(base, name=name, feat=feat, prov=gp_names[gi], slots=3 if is_cap else 2, kind='gp',
                           npc=gp_names[gi], npc_str=st, npc_base=st)
        elif o and o[0] == 'M':
            mi = o[1]
            pers = minors[mi]
            is_seat = c == seeds[mi]
            if is_seat:
                feat = {'mercantile': 'Port' if c in coastal else 'City', 'pious': 'Cathedral',
                        'industrial': rng.choice(['Coal', 'Oil']), 'militarist': 'City'}[pers]
            else:
                feat = rng.choice(['Farmland', 'Coal', 'Oil'] + (['Port'] if c in coastal else []))
            mil = pers == 'militarist'
            st = (6 if mil else 5) if is_seat else (5 if mil else 4)
            name = nm(c)
            R[name] = dict(base, name=name, feat=feat, prov=minor_names[mi], slots=3 if is_seat else 2,
                           kind='militarist' if mil else 'kingdom', npc=minor_names[mi], npc_str=st, npc_base=st,
                           seat=is_seat, pers=pers)
        else:
            if c in islands:
                feat = rng.choice(['Oil', 'Coal', 'Port'] if c in coastal else ['Oil', 'Coal'])
            else:
                opts = ['Farmland'] * 5 + ['Coal'] * 4 + ['Oil'] * 4 + ['Cathedral'] * 2 + (['Port'] * 5 if c in coastal else [])
                feat = rng.choice(opts)
            name = nm(c)
            R[name] = dict(base, name=name, feat=feat, prov='Wilds', slots=2, kind='wild',
                           ruins=rng.random() < (0.35 if c in islands else 0.25))
            if c in islands:
                R[name]['traits'].append('Industrious')
    by_cell = {r['cell']: k for k, r in R.items()}
    for k, r in R.items():
        for n in nb(r['cell']):
            if n in by_cell:
                r['adj'].add(by_cell[n])
    seas = {}
    for zi, group in enumerate(zones):
        z = f'Sea{zi}'
        adjz = {f'Sea{zone_of[n]}' for c in group for n in nb(c) if n in zone_of and zone_of[n] != zi}
        regs = {by_cell[n] for c in group for n in nb(c) if n in by_cell}
        seas[z] = dict(adj=adjz, regions=regs)
    minor_info = {minor_names[mi]: dict(pers=minors[mi], seat=by_cell[sc]) for mi, sc in enumerate(seeds)}
    return dict(R=R, seas=seas, minors=minor_info, gps={gp_names[i]: by_cell[g] for i, g in enumerate(gps)},
                land=len(land), islands=len(islands), W=W, H=H)


class Game3(sim.Game):
    def __init__(self, seed, params=None, log=False, world_seed=None):
        if params:
            P.update(params)
        self.world = gen_world(random.Random(world_seed if world_seed is not None else seed * 7919 + 13))
        sim.CARDS['PapalLegate']['eff'] = ('rel', P['legate'])
        sim.CARDS['Burghers'] = dict(E=None, pitch=dict(G=1, S=1), kind='basic')
        sim.CARDS['DieselFoundry']['cost'] = dict(I=1) if P['eisen_buff'] else dict(I=2)
        super().__init__(seed, log=log)
        if P['eisen_buff']:
            for p in self.players:
                if p.civ == 'Eisenmark':
                    p.cap['I'] += 2; p.pool['I'] += 2
        foci = list(FOCI)
        self.rng.shuffle(foci)
        for i, p in enumerate(self.players):
            p.focus = foci[i] if P['explore_focus'] else 'balanced'
            p.known, p.charted, p.contacts, p.fleets = set(), set(), set(), []
            p.discovery = 0
        self.looted = set()
        for p in self.players:
            self.update_vision(p)
        # Aldenburg: friendly start only with pious city-states and the 2 nearest minors; reset others to 5
        for p in self.players:
            for k in self.kingdom_names():
                self.npc_rel[(p.pid, k)] = 5
            if p.civ == 'Aldenburg':
                cap = f'{p.seat} Capital'
                d = bfs(cap, lambda r: self.R[r]['adj'], set(self.R))
                near = []
                for r in sorted(d, key=d.get):
                    k = self.R[r]['npc']
                    if k in self.world['minors'] and k not in near:
                        near.append(k)
                for k, info in self.world['minors'].items():
                    if info['pers'] == 'pious':
                        self.npc_rel[(p.pid, k)] = 6

    # ---- hooks
    def make_map(self):
        return self.world['R']

    def seat_names(self):
        return SEATS3

    def kingdom_names(self):
        return list(self.world['minors']) + list(self.world['gps'])

    def annex_res(self, npc):
        info = self.world['minors'].get(npc)
        return 'G' if info and info['pers'] == 'mercantile' else 'N'

    def tracks(self):
        return sim.TRACKS + ['Discovery']

    def patron(self, k):
        vals = sorted(((self.get_rel(q, k), q) for q in range(4)), reverse=True)
        if vals[0][0] >= 7 and vals[0][0] > vals[1][0]:
            return vals[0][1]
        return None

    def track(self, pid, t):
        if t == 'Discovery':
            return self.players[pid].discovery
        if t == 'Progress' and P['eisen_progress'] and self.players[pid].civ == 'Eisenmark':
            return super().track(pid, t) + sum(1 for r in self.owned(pid) if 'Factory' in r['imps'])
        if t == 'Accord' and P['patron_accord']:
            n = sum(1 for q in range(4) if q != pid and self.get_rel(pid, q) >= 7)
            n += sum(1 for k in self.kingdom_names() if self.npc_alive(k) and self.patron(k) == pid)
            return n
        return super().track(pid, t)

    def post_init(self):
        if P['market'] and P['salt_start_contracts']:
            for p in self.players:
                if p.civ != 'Saltmere':
                    continue
                cap = f'{p.seat} Capital'
                d = bfs(cap, lambda r: self.R[r]['adj'], set(self.R))
                cands = [r for r in sorted(d, key=d.get) if self.R[r]['kind'] == 'kingdom' and self.R[r]['feat'] not in ('City', 'Cathedral')][:2]
                for rn in cands:
                    self.contracts[rn].append(p.pid); p.deck.append(('C', rn))
                    p.known.add(rn)
                self.rng.shuffle(p.deck)

    # ---- vision and exploration
    def update_vision(self, p):
        own = [r['name'] for r in self.owned(p.pid)]
        new = set(own)
        for r in own:
            new |= self.R[r]['adj']
        for g in p.gens:
            new.add(g['reg']); new |= self.R[g['reg']]['adj']
        for z in p.fleets:
            new |= self.world['seas'][z]['regions']
        for r in new - p.known:
            self.meet(p, r, passive=True)
        p.known |= new

    def meet(self, p, rname, passive=False):
        r = self.R[rname]
        npc = r['npc']
        if npc and npc in self.kingdom_names() and npc not in p.contacts:
            p.contacts.add(npc)
            if not passive:
                p.discovery += 1

    def reveal(self, p, rname, how):
        if rname in p.known:
            return
        p.known.add(rname)
        p.discovery += 1
        self.stats['revealed'] += 1
        self.meet(p, rname)
        r = self.R[rname]
        if r['ruins'] and rname not in self.looted:
            self.looted.add(rname)
            p.discovery += 2
            self.stats['ruins'] += 1
            self.pick(p, rname, 'ruins')

    def explore(self, p, n):
        own = {r['name'] for r in self.owned(p.pid)}
        frontier = collections.deque(own)
        dist = {r: 0 for r in own}
        order = []
        while frontier:
            c = frontier.popleft()
            for m in self.R[c]['adj']:
                if m not in dist:
                    dist[m] = dist[c] + 1
                    frontier.append(m)
                    if m not in p.known:
                        order.append(m)
        for r in order[:n]:
            self.reveal(p, r, 'scout')
        self.stats['explores'] += 1
        return len(order[:n])

    def coastal_own(self, p):
        return [r for r in self.owned(p.pid) if r['seas']]

    def colony_targets(self, p):
        own = {r['name'] for r in self.owned(p.pid)}
        out = []
        overseas_ok = self.supply_margin(p) >= 2
        for rn in p.known:
            r = self.R[rn]
            if r['kind'] != 'wild' or r['owner'] is not None:
                continue
            if r['adj'] & own:
                out.append(rn)
            elif r['seas'] & set(p.fleets) and overseas_ok:
                out.append(rn)
        return out

    def explore_options(self, p, e):
        acts = []
        mult = 1.8 if p.focus == 'explore' else 1.0
        unknown_near = sum(1 for r in self.R if r not in p.known)
        if e >= 1 and p.pool['S'] >= 1 and unknown_near:
            acts.append(('scout', 1, (1.6 + 0.02 * unknown_near) * mult))
        ct = self.colony_targets(p)
        if ct and e >= 1 and p.pop >= 2 and p.pool['G'] >= 1 and p.pool['S'] >= 1:
            acts.append(('colonize', 1, 6.0 * (1.2 if p.focus == 'explore' else 1.0)))
        if len(p.fleets) < P['max_fleets'] and self.coastal_own(p) and e >= 2 and p.pool['I'] >= 3 and (p.pool['F'] + p.pool['S'] >= 2 + len(p.fleets)):
            unch = sum(1 for z in self.world['seas'] if z not in p.charted)
            if unch:
                acts.append(('fleet', 2, (2.0 + 0.1 * unch) * mult))
        return acts

    def do_explore_actions(self, p, e, threshold):
        acts = self.explore_options(p, e)
        acts.sort(key=lambda a: -a[2] / a[1])
        done = 0
        for kind, cost, v in acts:
            if v < threshold or cost > e:
                continue
            if kind == 'scout' and p.pool['S'] >= 1:
                p.pool['S'] -= 1; self.explore(p, P['scout_n']); e -= 1
            elif kind == 'colonize':
                ct = self.colony_targets(p)
                if ct and p.pop >= 2 and p.pool['G'] >= 1 and p.pool['S'] >= 1:
                    best = max(ct, key=lambda rn: self.res_value(p, self.region_output(rn)) + (1 if self.R[rn]['island'] else 0) + self.rng.random() * 0.1)
                    p.pop -= 1; p.pool['G'] -= 1; p.pool['S'] -= 1
                    self.take_region(p, best, 'colonize'); e -= 1
                    self.stats['colonies'] += 1
                    if self.R[best]['island']: self.stats['island_colonies'] += 1
            elif kind == 'fleet' and p.pool['I'] >= 3:
                coast = self.coastal_own(p)
                z = sorted(self.rng.choice(coast)['seas'])[0]
                p.pool['I'] -= 3; p.fleets.append(z); e -= 2
                if z not in p.charted:
                    p.charted.add(z); p.discovery += 1
                self.stats['fleets'] += 1
        return e

    def mission_target(self, p):
        best = None
        for k in self.kingdom_names():
            if not self.npc_alive(k) or k not in p.contacts:
                continue
            cur = self.get_rel(p.pid, k)
            if cur >= 9:
                continue
            others = max(self.get_rel(q, k) for q in range(4) if q != p.pid)
            v = 0.5
            if cur + 1 >= 7 and cur + 1 > others and self.patron(k) != p.pid:
                v += 3.5  # becomes patron
            elif cur < 7 and cur + 2 >= 7:
                v += 1.0
            if self.world['minors'].get(k) and cur + 1 >= 8:
                v += 1.0  # annex threshold
            v += self.rng.random() * 0.1
            if best is None or v > best[0]:
                best = (v, k)
        return best

    def universal_actions(self, p, e):
        if P['modifiers']:
            for r in sorted(self.owned(p.pid), key=lambda r: -r.get('unrest', 0)):
                if r.get('unrest', 0) > 0 and e >= 1:
                    c = 1 if (P['alden_calm'] and p.civ == 'Aldenburg') else 2
                    res = 'N' if p.pool['N'] >= c else ('G' if p.pool['G'] >= c else None)
                    if res:
                        p.pool[res] -= c; r['unrest'] = 0; e -= 1; self.stats['calms'] += 1
        thr = 2.0 if p.focus == 'explore' else 3.0
        e = self.do_explore_actions(p, e, thr)
        if P['missions']:
            mt = self.mission_target(p)
            if mt and mt[0] >= P['mission_thr'] and e >= 1:
                res = 'N' if p.pool['N'] >= 2 else ('G' if p.pool['G'] >= 2 else None)
                if res:
                    p.pool[res] -= 2; e -= 1
                    self.set_rel(p.pid, mt[1], self.get_rel(p.pid, mt[1]) + 1)
                    self.stats['missions'] += 1
        e = super().universal_actions(p, e)
        e = self.do_explore_actions(p, e, 1.5)
        return e

    def move_fleets(self, p):
        for i, z in enumerate(p.fleets):
            opts = sorted(self.world['seas'][z]['adj'])
            if not opts:
                continue
            fresh = [o for o in opts if o not in p.charted]
            nz = self.rng.choice(fresh or opts)
            p.fleets[i] = nz
            if nz not in p.charted:
                p.charted.add(nz); p.discovery += 1; self.stats['charted'] += 1
            for rn in self.world['seas'][nz]['regions']:
                self.reveal(p, rn, 'fleet')

    # ---- focus-driven bot tweaks
    def imp_value(self, p, r, imp):
        v = super().imp_value(p, r, imp)
        return v * (1.25 if p.focus == 'build' else 1.0)

    def need_strength(self, p):
        if p.focus == 'war' and self.supply_margin(p) >= 1:
            return True
        return super().need_strength(p)

    def plan_orders(self, p):
        old = P['aggr']
        P['aggr'] = P['focus_aggr'].get(p.focus, 1.0) if P['explore_focus'] else old
        try:
            return super().plan_orders(p)
        finally:
            P['aggr'] = old

    def contract_target(self, p):
        if sum(1 for v in self.contracts.values() if p.pid in v) >= P['max_contracts'] + (2 if p.focus == 'trade' else 0):
            return None
        best = None
        mine = {x['name'] for x in self.owned(p.pid)}
        for rname in p.known:
            r = self.R[rname]
            if r['owner'] == p.pid or r['feat'] in ('City', 'Cathedral') or r['kind'] == 'wild' and r['owner'] is None:
                continue
            if r['owner'] is None:
                if r['kind'] not in ('kingdom', 'gp'):
                    continue
                if self.get_rel(p.pid, r['npc']) < P['kingdom_contract_rel']:
                    continue
            if p.pid in self.contracts[rname] or len(self.contracts[rname]) >= self.slots(rname):
                continue
            if not self.reachable(p, rname, mine):
                continue
            out, cost = self.contract_quote(p, rname)
            if out is None:
                continue
            v = self.res_value(p, out) - 0.5 * cost + self.rng.random() * 0.1 + (0.5 if p.focus == 'trade' else 0)
            if best is None or v > best[0]:
                best = (v, rname)
        return best[1] if best and best[0] > 0.3 else None

    def reachable(self, p, rname, mine):
        r = self.R[rname]
        if r['adj'] & mine or p.civ == 'Saltmere':
            return True
        if any(self.R[n]['adj'] & mine for n in r['adj']):
            return True
        return bool(r['seas'] & p.charted) and bool(self.coastal_own(p))

    def contract_quote(self, p, rname):
        out, cost = super().contract_quote(p, rname)
        if out is None:
            return out, cost
        mine = {x['name'] for x in self.owned(p.pid)}
        if not (self.R[rname]['adj'] & mine) and p.civ != 'Saltmere' and (self.R[rname]['seas'] & p.charted):
            cost = max(0, cost - 1)  # sea lane removes the distance surcharge
        return out, cost

    def best_attack_target(self, p, g, margin=1.0):
        best = None
        power = self.gen_power(p, g) + p.tempstr + 2.0
        for n in sorted(self.R[g['reg']]['adj']):
            rn = self.R[n]
            if rn['owner'] == p.pid or n not in p.known:
                continue
            if rn['owner'] is None and rn['kind'] == 'wild':
                continue
            if rn['owner'] is not None and not self.war_cost_ok(p, rn['owner']):
                continue
            if rn['owner'] is None and rn['kind'] in ('kingdom', 'gp') and self.get_rel(p.pid, rn['npc']) >= 7:
                continue
            d = self.defense_of(n) + 1.5
            adv = power - d
            if adv >= margin:
                val = adv + 3 + (2 if rn['owner'] is not None else 0) + self.rng.random() * 0.3
                if P['target_leader'] and rn['owner'] is not None and rn['owner'] == self.vp_leader():
                    val += 4
                if P['market'] and P['partner_penalty'] and rn['owner'] is not None and self.trade_partners(p.pid, rn['owner']):
                    if adv < margin + 1.5:
                        continue
                    val -= 2
                if best is None or val > best[0]:
                    best = (val, n)
        return best

    def defense_of(self, rname, vs_pid=None):
        d = super().defense_of(rname, vs_pid)
        r = self.R[rname]
        if r['owner'] is None and r['kind'] == 'gp':
            d += 1
        return d

    def battle(self, p, g, tgt):
        r = self.R[tgt]
        if r['owner'] is None and r['kind'] == 'gp':
            self.set_rel(p.pid, r['npc'], 1)
            self.stats['attacks_on_gp'] += 1
        elif r['owner'] is None and r['kind'] in ('kingdom', 'militarist'):
            self.stats['attacks_on_minors'] += 1
        super().battle(p, g, tgt)

    # ---- great powers
    def gp_turn(self):
        for gname in self.world['gps']:
            terr = [r for r in self.R.values() if r['owner'] is None and r['npc'] == gname]
            if not terr:
                continue
            cands = set()
            for r in terr:
                for n in r['adj']:
                    rn = self.R[n]
                    if rn['npc'] == gname and rn['owner'] is None:
                        continue
                    if rn['owner'] is not None:
                        if self.get_rel(rn['owner'], gname) <= 4:
                            cands.add(n)
                    elif rn['kind'] in ('kingdom', 'militarist', 'wild', 'lordship'):
                        cands.add(n)
            if not cands:
                continue
            t = min(sorted(cands), key=lambda x: self.defense_of(x) + self.rng.random() * 2)
            a = P['gp_army'] + self.rng.choice(NPC_TACTICS)
            d = self.defense_of(t) + self.rng.choice(NPC_TACTICS)
            rt = self.R[t]
            self.stats['gp_attacks'] += 1
            if rt['owner'] is not None:
                self.stats['gp_attacks_on_players'] += 1
            if a > d:
                old = rt['owner']
                if old is not None:
                    q = self.players[old]
                    card = ('R', t)
                    for pile in (q.deck, q.hand, q.discard):
                        if card in pile: pile.remove(card)
                    q.discard.append('Claim')
                    for gg in q.gens:
                        if gg['reg'] == t:
                            gg['str'] -= max(1, a - d)
                    q.gens = [gg for gg in q.gens if gg['str'] > 0]
                    self.stats['gp_took_player_region'] += 1
                if rt['owner'] is None and rt['kind'] in ('kingdom', 'militarist'):
                    self.stats['gp_took_minor_region'] += 1
                rt['owner'] = None; rt['npc'] = gname; rt['kind'] = 'gp'; rt['npc_str'] = 6; rt['npc_base'] = 6
                rt['unrest'] = 0; rt['strained'] = False
                self.contracts.pop(t, None)
                self.log(f'{gname} takes {t}')

    def election(self):
        votes = collections.Counter()
        electors = [f'{s} Capital' for s in SEATS3] + [m['seat'] for m in self.world['minors'].values()]
        for rname in electors:
            r = self.R[rname]
            if r['owner'] is not None:
                votes[r['owner']] += 1
            elif r['kind'] in ('kingdom', 'militarist') and r['npc']:
                k = r['npc']
                pt = self.patron(k) if P['patron_accord'] else None
                if pt is not None:
                    votes[pt] += 1
                elif not P['patron_accord']:
                    best = max(range(4), key=lambda q: (self.get_rel(q, k), self.rng.random()))
                    if self.get_rel(best, k) >= P['elector_rel']:
                        votes[best] += 1
        if votes:
            top = votes.most_common()
            if len(top) == 1 or top[0][1] > top[1][1]:
                self.emperor = top[0][0]
                self.players[self.emperor].vp += P['emperor_vp']
                self.players[self.emperor].vp_src['Emperor'] += P['emperor_vp']

    # ---- turn structure
    def resolve_orders(self, orders):
        super().resolve_orders(orders)
        for p in self.players:
            self.move_fleets(p)

    def npc_raids(self):
        super().npc_raids()

    def play_turn(self):
        for p in self.players:
            self.update_vision(p)
        super().play_turn()
        for p in self.players:
            self.absorb_unrest(p)
        if P['minor_decay'] and self.turn % 3 == 0:
            for (q, k), v in list(self.npc_rel.items()):
                if k in self.world['minors'] and v > 6:
                    self.npc_rel[(q, k)] = v - 1
        if self.turn % P['gp_every'] == 0:
            self.gp_turn()

    def upkeep(self, p):
        super().upkeep(p)
        # fleets cost 1 Fuel (or 1 Supply)
        keep = []
        for z in p.fleets:
            if p.pool['F'] >= 1: p.pool['F'] -= 1; keep.append(z)
            elif p.pool['S'] >= 1: p.pool['S'] -= 1; keep.append(z)
            elif P['overseas_fix']: self.stats['fleets_disbanded'] += 1
            else: p.discard.append('Unrest'); keep.append(z)
        p.fleets = keep
        # overseas colonies cost 1 Supply each
        cap = f'{p.seat} Capital'
        own = {r['name'] for r in self.owned(p.pid)}
        if cap in own:
            conn = bfs(cap, lambda r: self.R[r]['adj'], own)
            overseas = len(own) - len(conn)
        else:
            overseas = 0
        if overseas:
            lost = [r for r in own if r not in conn]
            for rn in lost:
                if p.pool['S'] >= 1: p.pool['S'] -= 1
                elif P['modifiers'] and self.R[rn].get('unrest', 0) == 0:
                    self.add_unrest(p, rn, 'colony')
                elif P['overseas_fix']:
                    r = self.R[rn]
                    card = ('R', rn)
                    for pile in (p.deck, p.hand, p.discard):
                        if card in pile: pile.remove(card)
                    r['owner'] = None; r['kind'] = 'wild'
                    self.stats['colonies_revolted'] += 1
                else:
                    p.discard.append('Unrest')
        if P['modifiers']:
            self.absorb_unrest(p)
            self.modifier_upkeep(p)
        # population districts: every 3 Population above the start adds a Burghers card to the capital
        if P['districts']:
            want = max(0, (p.pop - P['start_pop']) // P['district_every'])
            have = getattr(p, 'districts', 0)
            if want > have:
                p.discard.append('Burghers'); p.districts = have + 1
                self.stats['districts'] += 1

    def shop(self, p):
        if P['deck_target']:
            size = len(p.deck) + len(p.discard) + len(p.hand)
            old = P['smart_sell']
            P['smart_sell'] = size > P['deck_target']
            P['sell_basics'] = size > P['deck_target']
            try:
                return super().shop(p)
            finally:
                P['smart_sell'] = old
                P['sell_basics'] = True
        return super().shop(p)

    def score_tracks(self, tracks, final=False):
        mult = P['final_mult'] if final else 1.0
        leader_vp = max(pl.vp for pl in self.players)
        leaders = [pl.pid for pl in self.players if pl.vp == leader_vp]
        sole = leaders[0] if len(leaders) == 1 and leader_vp > 0 else None
        scored = collections.Counter()
        for t in tracks:
            vals = collections.defaultdict(list)
            for q in range(4):
                vals[self.track(q, t)].append(q)
            levels = sorted(vals, reverse=True)
            pts = [round(P['amb_first'] * mult), round(P['amb_second'] * mult), round(P['amb_third'] * mult)]
            place = 0
            for lv in levels:
                if place >= 3 or lv <= 0:
                    break
                group = vals[lv]
                share = sum((pts + [0, 0, 0])[place:place + len(group)]) // len(group)
                for q in group:
                    if P['track_cap'] and not final and scored[q] >= P['track_cap']:
                        continue
                    sh = share
                    if P['envy'] and not final and q == sole and place == 0:
                        sh = max(0, share - P['envy'])
                    self.players[q].vp += sh
                    self.players[q].vp_src[t] += sh
                    scored[q] += 1
                place += len(group)
        if not final and P['behind_bonus']:
            for pl in self.players:
                if leader_vp - pl.vp >= 10:
                    pl.vp += P['behind_bonus']; pl.vp_src['Catch-up'] += P['behind_bonus']
        if P['imperial']:
            self.election()

    # ---- region modifiers (Strained / Unrest)
    def mod_pitch(self, rname, out):
        r = self.R[rname]
        if not P['modifiers']:
            return out
        if r.get('unrest', 0) > 0:
            return {}
        if r.get('strained'):
            out = dict(out)
            if out:
                k = max(out, key=out.get)
                out[k] -= 1
                if out[k] <= 0: del out[k]
        return out

    def region_pitch(self, p, rname):
        return self.mod_pitch(rname, super().region_pitch(p, rname))

    def region_output(self, rname):
        return self.mod_pitch(rname, super().region_output(rname))

    def region_play_value(self, p, rname):
        r = self.R[rname]
        if P['modifiers'] and r.get('unrest', 0) > 0:
            return 0, None
        v, verb = super().region_play_value(p, rname)
        if P['modifiers'] and r.get('strained'):
            v += 1.0
        return v, verb

    def region_play(self, p, rname):
        ok = super().region_play(p, rname)
        if P['modifiers'] and self.R[rname].get('strained'):
            self.R[rname]['strained'] = False
            self.stats['strained_cleared_by_play'] += 1
        return ok

    def add_unrest(self, p, rname, why):
        r = self.R[rname]
        if r['owner'] != p.pid:
            return
        if P['loyal_colonies'] and r.get('loyal'):
            r['loyal'] = False
            self.stats['loyal_absorbed'] += 1
            return
        if r['name'] == f'{p.seat} Capital' and r.get('unrest', 0) >= 1:
            r['strained'] = True
            return
        r['unrest'] = r.get('unrest', 0) + 1
        r['unrest_age'] = 0
        self.stats['unrest_applied'] += 1
        self.stats[f'unrest_{why}'] += 1
        if r['unrest'] >= 2:
            self.revolt(p, rname)

    def revolt(self, p, rname):
        r = self.R[rname]
        card = ('R', rname)
        for pile in (p.deck, p.hand, p.discard):
            if card in pile: pile.remove(card)
        p.discard.append('Claim')
        gp = None
        for n in r['adj']:
            rn = self.R[n]
            if rn['owner'] is None and rn['kind'] == 'gp' and self.get_rel(p.pid, rn['npc']) <= 4:
                gp = rn['npc']; break
        r['owner'] = None; r['unrest'] = 0; r['strained'] = False; r['imps'] = [i for i in r['imps'] if i != 'Palace']
        if gp:
            r['kind'] = 'gp'; r['npc'] = gp; r['npc_str'] = r['npc_base'] = 6
            self.stats['revolts_to_gp'] += 1
        else:
            r['kind'] = 'kingdom'; r['npc'] = f'Free {rname}'; r['npc_str'] = r['npc_base'] = 3
        self.contracts.pop(rname, None)
        for g in p.gens:
            if g['reg'] == rname:
                own = [x['name'] for x in self.owned(p.pid)]
                if own: g['reg'] = own[0]
        self.stats['revolts'] += 1
        self.log(f'{rname} revolts against P{p.pid}')

    def unrest_target(self, p):
        own = self.owned(p.pid)
        cap = f'{p.seat} Capital'
        cands = [r for r in own if r['name'] != cap]
        if not cands:
            return cap if own else None
        def key(r):
            border = any(self.R[n]['owner'] != p.pid for n in r['adj'])
            return (r.get('unrest', 0), 0 if border else 1, self.rng.random())
        return min(cands, key=key)['name']

    def absorb_unrest(self, p):
        if not P['modifiers']:
            return
        for pile in (p.deck, p.discard, p.hand):
            while 'Unrest' in pile:
                pile.remove('Unrest')
                t = self.unrest_target(p)
                if t: self.add_unrest(p, t, 'converted')

    def modifier_upkeep(self, p):
        for r in self.owned(p.pid):
            if r.get('unrest', 0) > 0:
                if any(g['reg'] == r['name'] for g in p.gens):
                    r['unrest'] = 0; p.prestige = max(0, p.prestige - 1)
                    self.stats['martial_law'] += 1
                    continue
                r['unrest_age'] = r.get('unrest_age', 0) + 1
                if r['unrest_age'] % P['spread_after'] == 0:
                    for n in r['adj']:
                        rn = self.R[n]
                        if rn['owner'] == p.pid and rn['prov'] == r['prov'] and not rn.get('strained'):
                            rn['strained'] = True; self.stats['strained_spread'] += 1

    def take_region(self, p, rname, how):
        self._last_owner = self.R[rname]['owner']
        super().take_region(p, rname, how)
        if P['modifiers']:
            r = self.R[rname]
            r['unrest'] = 0
            r['strained'] = how == 'conquest'
            if how == 'conquest': self.stats['strained_conquest'] += 1
            if how == 'colonize' and P['loyal_colonies']:
                r['loyal'] = True
            if how == 'conquest' and P['conquest_unrest'] and self._last_owner is not None:
                r['strained'] = False
                r['unrest'] = 1; r['unrest_age'] = 0
                self.stats['unrest_conquest'] += 1

    def run(self):
        P['vp_target'] = P['gen_vp_target']
        return super().run()


def summarize3(n, params, seed0=0):
    base = dict(sim.PARAMS_BASE)
    base.update(GEN_DEFAULTS)
    base.update(params)
    res = collections.defaultdict(list)
    wins = collections.defaultdict(collections.Counter)
    src = collections.Counter(); focus_src = collections.defaultdict(collections.Counter)
    lead_n = lead_w = 0
    for i in range(n):
        P.clear(); P.update(base)
        g = Game3(seed0 + i)
        rank = g.run()
        w = rank[0]
        wins['civ'][w.civ] += 1; wins['focus'][w.focus] += 1; wins['seat'][w.seat] += 1
        res['turns'].append(g.turn)
        res['margin'].append(rank[0].vp - rank[1].vp)
        res['final_flip'].append(g.stats['final_flip'])
        res['land'].append(g.world['land'])
        for k in ('unrest_applied', 'unrest_converted', 'unrest_colony', 'unrest_conquest', 'revolts', 'revolts_to_gp', 'calms', 'martial_law', 'strained_conquest', 'strained_spread', 'strained_cleared_by_play', 'loyal_absorbed', 'fleets_disbanded', 'colonies_revolted', 'districts', 'missions', 'pvp_wars', 'pvp_captures', 'capitals_lost', 'battles', 'contracts', 'contract_uses', 'export_gold',
                  'revealed', 'ruins', 'colonies', 'island_colonies', 'fleets', 'charted', 'gp_attacks',
                  'gp_attacks_on_players', 'gp_took_player_region', 'gp_took_minor_region', 'attacks_on_gp',
                  'attacks_on_minors', 'take_annex', 'take_conquest', 'take_colonize', 'famine', 'timeout'):
            res[k].append(g.stats[k])
        for p in g.players:
            for k, v in p.vp_src.items():
                src[k] += v; focus_src[p.focus][k] += v
            res['regions_end'].append(len(g.owned(p.pid)))
            deck = p.deck + p.discard + p.hand
            res['deck'].append(len(deck))
            res['region_share'].append(sum(1 for c in deck if isinstance(c, tuple) or c in ('Peasants', 'Workshop', 'Clerks')) / max(1, len(deck)))
            res['known_frac'].append(len(p.known) / len(g.R))
            res['unrest_in_deck'].append(sum(1 for c in deck if c == 'Unrest'))
            res['deck_p10'].append(len(deck))
        minors_left = sum(1 for r in g.R.values() if r['owner'] is None and r['kind'] in ('kingdom', 'militarist'))
        res['minor_regions_left'].append(minors_left)
        mid = g.lead_history[len(g.lead_history) // 2][1] if g.lead_history else None
        if mid and max(mid) > 0:
            ls = [j for j, v in enumerate(mid) if v == max(mid)]
            if len(ls) == 1:
                lead_n += 1; lead_w += int(g.players[ls[0]] is w)
    m = lambda x: round(statistics.mean(x), 2)
    tot = sum(src.values())
    out = dict(games=n, turns_mean=m(res['turns']), turns_p10=sorted(res['turns'])[n // 10], turns_p90=sorted(res['turns'])[9 * n // 10],
               timeout_rate=m(res['timeout']), margin=m(res['margin']), close_games=round(sum(1 for x in res['margin'] if x <= 3) / n, 2),
               final_flip=m(res['final_flip']), midgame_leader_wins=round(lead_w / max(1, lead_n), 2),
               win_by_focus={k: round(v / n, 2) for k, v in sorted(wins['focus'].items())},
               win_by_civ={k: round(v / n, 2) for k, v in sorted(wins['civ'].items())},
               win_by_seat={k: round(v / n, 2) for k, v in sorted(wins['seat'].items())},
               vp_sources={k: round(v / tot, 2) for k, v in src.most_common()},
               vp_by_focus={f: {k: round(v / (n), 1) for k, v in c.most_common()} for f, c in focus_src.items()},
               land_regions=m(res['land']), regions_end=m(res['regions_end']), deck=m(res['deck']), region_share=m(res['region_share']),
               known_frac=m(res['known_frac']), unrest_in_deck=m(res['unrest_in_deck']),
               deck_range=(sorted(res['deck_p10'])[len(res['deck_p10']) // 10], sorted(res['deck_p10'])[9 * len(res['deck_p10']) // 10]), minor_regions_left=m(res['minor_regions_left']))
    for k in ('unrest_applied', 'unrest_converted', 'unrest_colony', 'unrest_conquest', 'revolts', 'revolts_to_gp', 'calms', 'martial_law', 'strained_conquest', 'strained_spread', 'strained_cleared_by_play', 'loyal_absorbed', 'fleets_disbanded', 'colonies_revolted', 'districts', 'missions', 'pvp_wars', 'pvp_captures', 'capitals_lost', 'battles', 'contracts', 'contract_uses', 'export_gold', 'revealed', 'ruins',
              'colonies', 'island_colonies', 'fleets', 'charted', 'gp_attacks', 'gp_attacks_on_players', 'gp_took_player_region',
              'gp_took_minor_region', 'attacks_on_gp', 'attacks_on_minors', 'take_annex', 'take_conquest', 'take_colonize', 'famine'):
        out[k] = m(res[k])
    return out


FINAL3 = None

if __name__ == '__main__':
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 100
    extra = json.loads(sys.argv[2]) if len(sys.argv) > 2 else {}
    base = json.load(open('final.json'))['params']
    base.update(dict(market=True))
    base.update(extra)
    print(json.dumps(summarize3(n, base, seed0=int(extra.get('seed0', 200000))), indent=1))
