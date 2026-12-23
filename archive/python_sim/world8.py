"""World generator for 4-8 seats: a home continent with islands and bays, plus far shores across the ocean."""
import math, random, collections
from sim3 import hex_nb, bfs

SYL_A = ['Ka', 'Mor', 'Vel', 'Ash', 'Tan', 'Qu', 'Ber', 'Lu', 'Sai', 'Or', 'Zar', 'Hal', 'Ny', 'Ost', 'Ri', 'Dun',
         'Em', 'Pa', 'Sel', 'Tor', 'Ul', 'Vi', 'Yen', 'Ko', 'Mal', 'Ar', 'Bel', 'Cas', 'Dor', 'Fen', 'Gal', 'Hes', 'Iz', 'Jor']
SYL_B = ['ra', 'len', 'mir', 'dan', 'gu', 'vo', 'sha', 'tel', 'ka', 'ros', 'mbe', 'lin', 'zu', 'ver', 'qa', 'nor',
         'bad', 'ta', 'wen', 'ssa', 'ho', 'rim', 'gar', 'del']
SYL_C = ['', '', 'a', 'o', 'heim', 'abad', 'pur', 'ga', 'ville', 'stad', 'ko', 'ia', 'mar', 'tan']
GP_NAMES = ['Aurelian Republic', 'Velikan Empire', 'Jade Throne']


def name_gen(rng):
    used = set()
    def gen():
        for _ in range(1000):
            n = rng.choice(SYL_A) + rng.choice(SYL_B) + rng.choice(SYL_C)
            if n not in used:
                used.add(n); return n
        n = f'Region{len(used)}'; used.add(n); return n
    return gen


def gen_world8(rng, n, P):
    for _ in range(2000):
        w = _gen(rng, n, P)
        if w:
            return w
    raise RuntimeError('map generation failed')


def _gen(rng, n, P):
    H = 9 if n <= 5 else 11
    Wh = max(13, math.ceil(P['cells_per_seat'] * n / H))
    gap, Wf = 3, 7
    W = Wh + gap + Wf
    cells = [(x, y) for x in range(W) for y in range(H)]
    nb = lambda c: hex_nb(c[0], c[1], W, H)
    # home continent
    blobs = [(rng.uniform(1.5, Wh - 2.5), rng.uniform(1.5, H - 2.5), rng.uniform(2.0, 4.0)) for _ in range(4 + n // 2)]
    elev = {}
    home_cells = [c for c in cells if c[0] < Wh]
    rough = P.get('coast_rough', 0)
    waves = [(rng.uniform(0.7, 1.6), rng.uniform(0, 6.283), rng.uniform(0, 6.283)) for _ in range(3)] if rough else []
    for (x, y) in home_cells:
        e = sum(math.exp(-((x - bx) ** 2 + (y - by) ** 2) / (2 * r * r)) for bx, by, r in blobs)
        if rough: e += rough * 0.3 * sum(math.sin(f * (x * math.cos(a) + y * math.sin(a)) + ph) for f, a, ph in waves) / 3
        edge = min(x, y, Wh - 1 - x, H - 1 - y)
        e -= 0.5 * max(0, 1.5 - edge) + rng.uniform(-0.15, 0.15)
        elev[(x, y)] = e
    thr = sorted(elev.values())[int(len(home_cells) * (1 - P['land_frac']))]
    land = {c for c in home_cells if elev[c] > thr}
    # far shores: one or two landmasses east of the ocean gap
    far_cells = [c for c in cells if c[0] >= Wh + gap]
    fblobs = [(rng.uniform(Wh + gap + 1, W - 1.5), rng.uniform(1.5, H - 2.5), rng.uniform(1.5, 2.6)) for _ in range(2 + n // 4)]
    fe = {c: sum(math.exp(-((c[0] - bx) ** 2 + (c[1] - by) ** 2) / (2 * r * r)) for bx, by, r in fblobs) + rng.uniform(-0.1, 0.1) for c in far_cells}
    fthr = sorted(fe.values())[int(len(far_cells) * (1 - P['far_frac']))]
    far = {c for c in far_cells if fe[c] > fthr}
    land |= far
    # irregular coasts: bays and inlets cut in, peninsulas reach out (v0.10 shapes; off unless asked for)
    n_bays = n_pen = 0
    for _ in range(P.get('bays', 0)):
        coast = sorted(c for c in land if any(k not in land for k in nb(c)) and 1 <= c[0] < W - 1 and 1 <= c[1] < H - 1)
        if not coast: break
        c = rng.choice(coast); land.discard(c); n_bays += 1
        inner = [k for k in nb(c) if k in land and sum(1 for m in nb(k) if m in land) >= 5]
        if inner and rng.random() < 0.7:
            k = rng.choice(inner); land.discard(k)
            deeper = [m for m in nb(k) if m in land and sum(1 for z in nb(m) if z in land) >= 6]
            if deeper and rng.random() < 0.4: land.discard(rng.choice(deeper))
    for _ in range(P.get('peninsulas', 0)):
        coast = sorted(c for c in land if c[0] < Wh and any(k not in land for k in nb(c)))
        if not coast: break
        c = rng.choice(coast); out = [k for k in nb(c) if k not in land and k[0] < Wh - 1]
        if not out: continue
        cur = rng.choice(out); dx, dy = cur[0] - c[0], cur[1] - c[1]; n_pen += 1
        for _step in range(rng.randint(2, 4)):
            if not (0 <= cur[0] < Wh and 0 <= cur[1] < H) or cur in land: break
            land.add(cur)
            nxt = [k for k in nb(cur) if k not in land and abs((k[0] - cur[0]) - dx) + abs((k[1] - cur[1]) - dy) <= 1 and 0 <= k[0] < Wh]
            if not nxt: break
            cur = rng.choice(nxt)
    # islands in the open sea
    for _ in range(P['n_islands'] + n // 2):
        opts = [c for c in cells if c not in land and all(m not in land for k in nb(c) for m in nb(k) + [k])]
        if not opts:
            break
        c = rng.choice(opts); land.add(c)
        if rng.random() < 0.6:
            ext = [k for k in nb(c) if k not in land]
            if ext: land.add(rng.choice(ext))
    comps, seen = [], set()
    for c in land:
        if c in seen: continue
        d = bfs(c, nb, land); seen |= set(d); comps.append(set(d))
    home_comps = sorted([cp for cp in comps if min(x for x, _ in cp) < Wh], key=len, reverse=True)
    main = home_comps[0]
    if len(main) < P['cells_per_seat'] * n * P['land_frac'] * 0.75:
        return None
    far_land = {c for cp in comps if cp is not main and min(x for x, _ in cp) >= Wh + gap for c in cp}
    islands = land - main - far_land
    ocean = set(cells) - land
    coastal = {c for c in land if any(k in ocean for k in nb(c))}
    cache = {}
    def D(a, b):
        if a not in cache:
            cache[a] = bfs(a, nb, main)
        return cache[a].get(b, 99)
    main_nb = lambda c: [k for k in nb(c) if k in main]
    # great powers first, on the coast-facing edges, far apart
    n_gp = 2 if n <= 5 else 3
    edge = [c for c in main if min(c[0], c[1], Wh - 1 - c[0], H - 1 - c[1]) <= 1]
    if len(edge) < n_gp:
        return None
    gps = [rng.choice(edge)]
    while len(gps) < n_gp:
        gps.append(max(edge, key=lambda c: (min(D(c, g) for g in gps), rng.random())))
    if min(D(a, b) for i, a in enumerate(gps) for b in gps[i + 1:]) < 5:
        return None
    # capitals: spread out, near the coast, away from great powers
    cand = [c for c in main if min(c[0], c[1], Wh - 1 - c[0], H - 1 - c[1]) >= 1 and min(D(c, g) for g in gps) >= 4]
    coastal_ok = lambda p: any(k in coastal for k in [p] + main_nb(p) + [z for m in main_nb(p) for z in main_nb(m)])
    ccand = [c for c in cand if coastal_ok(c)]
    if len(ccand) < n:
        return None
    best = None
    for _ in range(30):
        pick = [rng.choice(ccand)]
        while len(pick) < n:
            pick.append(max(ccand, key=lambda c: (min(D(c, p) for p in pick), rng.random())))
        md = min(D(a, b) for i, a in enumerate(pick) for b in pick[i + 1:])
        if md < P['min_cap_dist']:
            continue
        share = collections.Counter()
        for c in main:
            if min(D(g, c) for g in gps) <= 2:
                continue
            ds = sorted((D(k, c), j) for j, k in enumerate(pick))
            if ds[0][0] <= 4 and (len(ds) == 1 or ds[0][0] < ds[1][0]):
                share[ds[0][1]] += 1
        bal = min(share[j] for j in range(n)) / max(1, max(share.values()))
        if best is None or bal > best[0]:
            best = (bal, pick, md)
    if best is None:
        return None
    _, caps, md = best
    caps = list(caps); rng.shuffle(caps)
    if md < P['min_cap_dist']:
        return None
    owner = {}
    for i, c in enumerate(caps):
        owner[c] = ('P', i)
    for gi, gc in enumerate(gps):
        d = bfs(gc, nb, main); claimed = 0
        for c in sorted(d, key=lambda c: d[c]):
            if claimed >= P['gp_size']: break
            if c in owner or min(D(c, k) for k in caps) < 3: continue
            owner[c] = ('G', gi); claimed += 1
    homes = {}
    for i, c in enumerate(caps):
        d = bfs(c, nb, main)
        ring = [x for x in sorted(d, key=lambda x: (d[x], rng.random())) if x not in owner and d[x] <= 2]
        cst = [x for x in ring if x in coastal]
        h = ([cst[0]] if cst and caps[i] not in coastal else []) + [x for x in ring if not (cst and caps[i] not in coastal and x == cst[0])]
        h = h[:3]
        if len(h) < 3:
            return None
        homes[i] = h
        for x in h: owner[x] = ('H', i)
    if not all(any(x in coastal for x in homes[i] + [caps[i]]) for i in range(n)):
        return None
    free = [c for c in main if c not in owner]; rng.shuffle(free)
    n_minors = round(P['minors_per_seat'] * n)
    seeds = []
    for c in free:
        if len(seeds) >= n_minors: break
        if all(D(c, s) >= 2 for s in seeds) and all(D(c, o) >= 2 for o in owner if owner[o][0] in ('P', 'G')):
            seeds.append(c)
    if len(seeds) < n_minors - 2:
        return None
    # native city-states on the far shores
    fl = sorted(far_land); rng.shuffle(fl)
    fseeds = []
    for c in fl:
        if len(fseeds) >= P['far_minors'] + n // 4: break
        if all(abs(c[0] - s[0]) + abs(c[1] - s[1]) >= 3 for s in fseeds):
            fseeds.append(c)
    pers_cycle = ['mercantile', 'pious', 'industrial', 'militarist']
    minors = {}
    for mi, sc in enumerate(seeds + fseeds):
        owner[sc] = ('M', mi)
        size = rng.choice([1, 2, 2, 3])
        fr = [k for k in nb(sc) if k in land and k not in owner and ((k in main) == (sc in main))]
        rng.shuffle(fr)
        for k in fr[:size - 1]: owner[k] = ('M', mi)
        minors[mi] = rng.choice(pers_cycle) if sc in far_land else pers_cycle[mi % 4]
    reach = []
    for i, c in enumerate(caps):
        d = bfs(c, nb, main)
        reach.append(sum(1 for x in d if d[x] <= 4 and (x not in owner or owner[x][0] == 'M')))
    if min(reach) < P['fair'] * max(reach):
        return None
    # sea zones: every ocean cell, grouped in fours
    zone_of, zones = {}, []
    for c in sorted(ocean, key=lambda c: (c[0] // 3, c[1], c[0])):
        if c in zone_of: continue
        zi = len(zones); group = [c]; zone_of[c] = zi
        q = collections.deque([c])
        while q and len(group) < 4:
            x = q.popleft()
            for k in nb(x):
                if k in ocean and k not in zone_of and len(group) < 4:
                    zone_of[k] = zi; group.append(k); q.append(k)
        zones.append(group)
    nm = name_gen(rng)
    cname = {}
    def N(c):
        if c not in cname: cname[c] = nm()
        return cname[c]
    gp_names = GP_NAMES[:n_gp]
    minor_names = {mi: f'{N(sc)} ({minors[mi]})' for mi, sc in enumerate(seeds + fseeds)}
    seats = [f'P{i}' for i in range(n)]
    R = {}
    for c in land:
        o = owner.get(c)
        seas = {f'Sea{zone_of[k]}' for k in nb(c) if k in zone_of}
        base = dict(imps=[], traits=[], owner=None, npc=None, npc_str=0, npc_base=0, adj=set(), seas=seas, ruins=False,
                    island=c in islands, far=c in far_land, cell=c)
        if o and o[0] == 'P':
            name = f'{seats[o[1]]} Capital'
            R[name] = dict(base, name=name, feat='City', prov=seats[o[1]], slots=3, kind='capital')
        elif o and o[0] == 'H':
            i = o[1]; hl = homes[i]
            coast = [x for x in hl if x in coastal]
            port_cell = coast[0] if coast else None
            rest = [x for x in hl if x != port_cell]
            feat = 'Port' if c == port_cell else ('Farmland' if c == rest[0] else ('Coal' if c == rest[1] else 'Cathedral'))
            name = f'{seats[i]} {feat}'
            R[name] = dict(base, name=name, feat=feat, prov=seats[i], slots=2, kind='lordship', npc=f'{seats[i]}-{feat}')
        elif o and o[0] == 'G':
            gi = o[1]; is_cap = c == gps[gi]
            feat = 'City' if is_cap else rng.choice(['Farmland', 'Coal', 'Oil', 'Cathedral'] + (['Port'] if c in coastal else []))
            name = N(c)
            R[name] = dict(base, name=name, feat=feat, prov=gp_names[gi], slots=3 if is_cap else 2, kind='gp', npc=gp_names[gi], npc_str=11 if is_cap else 7)
        elif o and o[0] == 'M':
            mi = o[1]; pers = minors[mi]; sc = (seeds + fseeds)[mi]; is_seat = c == sc
            if is_seat:
                feat = {'mercantile': 'Port' if c in coastal else 'City', 'pious': 'Cathedral', 'industrial': rng.choice(['Coal', 'Oil']), 'militarist': 'City'}[pers]
            else:
                feat = rng.choice(['Farmland', 'Coal', 'Oil'] + (['Port'] if c in coastal else []))
            mil = pers == 'militarist'
            name = N(c)
            R[name] = dict(base, name=name, feat=feat, prov=minor_names[mi], slots=3 if is_seat else 2, kind='militarist' if mil else 'kingdom',
                           npc=minor_names[mi], seat=is_seat, pers=pers)
        else:
            if c in far_land:
                feat = rng.choice(['Spice', 'Spice', 'Farmland', 'Port' if c in coastal else 'Oil', 'Coal'])
            elif c in islands:
                feat = rng.choice(['Oil', 'Coal', 'Port'] if c in coastal else ['Oil', 'Coal'])
            else:
                feat = rng.choice(['Farmland'] * 5 + ['Coal'] * 4 + ['Oil'] * 4 + ['Cathedral'] * 2 + (['Port'] * 5 if c in coastal else []))
            name = N(c)
            R[name] = dict(base, name=name, feat=feat, prov='Wilds', slots=2, kind='wild', ruins=rng.random() < (0.45 if (c in islands or c in far_land) else 0.25))
    by_cell = {r['cell']: k for k, r in R.items()}
    for k, r in R.items():
        for m in nb(r['cell']):
            if m in by_cell: r['adj'].add(by_cell[m])
    seas = {}
    for zi, group in enumerate(zones):
        z = f'Sea{zi}'
        adjz = {f'Sea{zone_of[k]}' for c in group for k in nb(c) if k in zone_of and zone_of[k] != zi}
        regs = {by_cell[k] for c in group for k in nb(c) if k in by_cell}
        seas[z] = dict(adj=adjz, regions=regs, far=min(c[0] for c in group) >= Wh, cells=sorted(group))
    minor_info = {minor_names[mi]: dict(pers=minors[mi], seat=by_cell[sc], far=sc in far_land) for mi, sc in enumerate(seeds + fseeds)}
    return dict(bays=n_bays, peninsulas=n_pen, R=R, seas=seas, minors=minor_info, gps={gp_names[i]: by_cell[g] for i, g in enumerate(gps)}, seats=seats,
                land=len(land), main=len(main), far=len(far_land), islands=len(islands), W=W, H=H)


W8_DEFAULTS = dict(cells_per_seat=31, land_frac=0.58, far_frac=0.45, n_islands=3, gp_size=7, minors_per_seat=2.2, far_minors=2, min_cap_dist=4, fair=0.5)

if __name__ == '__main__':
    import sys, time
    for n in (4, 6, 8):
        t = time.time()
        w = gen_world8(random.Random(n * 11), n, W8_DEFAULTS)
        kinds = collections.Counter(r['kind'] for r in w['R'].values())
        print(n, w['W'], w['H'], 'land', w['land'], 'main', w['main'], 'far', w['far'], 'islands', w['islands'], dict(kinds), 'minors', len(w['minors']), 'seas', len(w['seas']), round(time.time() - t, 2))
