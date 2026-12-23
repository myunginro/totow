"""Territories variant (v0.9 test): each hex region is three wedge territories.

Geometry: a hex has six sides; territory k owns sides 2k and 2k+1 (k0: E and NE, k1: NW and W, k2: SW and SE).
The three wedges of one region all touch; across a side, a wedge touches the wedge of the neighbour that owns the
opposite side.

Holdings: every nation (or the neutral world) holding territories in a region has its own *holding* of that region,
which is what the rest of the rules call a region: its own region card, tier, improvements and enhancements.
- A holding's tier is capped by the territories it holds there (1, 2 or 3).
- Taking the last territory of someone's holding takes their holding (developments and all) if you had none there;
  if you already had one, the two merge (higher tier, joined improvements, enhancements up to five).
- A holding of one or two territories yields part of a region's goods ((n + 1) / 4).
- Armies stand on territories and move territory to territory; attacks hit one territory.
- Dominion counts land in region-equivalents (territories / 3).
"""
import collections

DIRS_EVEN = {(-1, 0): 3, (1, 0): 0, (-1, -1): 2, (0, -1): 1, (-1, 1): 4, (0, 1): 5}
DIRS_ODD = {(-1, 0): 3, (1, 0): 0, (0, -1): 2, (1, -1): 1, (0, 1): 4, (1, 1): 5}
# which territory owns each hex side (E=0, NE=1, NW=2, W=3, SW=4, SE=5), by region size
SIDES = {2: [0, 0, 0, 1, 1, 1], 3: [0, 0, 1, 1, 2, 2], 4: [0, 0, 1, 2, 2, 3], 5: [0, 0, 1, 2, 3, 4]}
STATIC = ('geo', 'cell', 'kind', 'feat', 'prov', 'npc', 'seat', 'far', 'island', 'ruins', 'slots', 'seas', 'rtype', 'tag', 'want_order')


class SnapDict(dict):
    """A dict whose iteration is a snapshot, so holdings may be created or removed while the rules loop over regions."""
    def values(self): return list(dict.values(self))
    def items(self): return list(dict.items(self))
    def keys(self): return list(dict.keys(self))
    def __iter__(self): return iter(list(dict.keys(self)))

    alias = None

    def __missing__(self, key):
        """A holding absorbed by another answers as the holding that absorbed it."""
        seen = 0
        while self.alias and key in self.alias and seen < 20:
            key = self.alias[key]; seen += 1
            if dict.__contains__(self, key): return dict.__getitem__(self, key)
        raise KeyError(key)

    def get(self, key, default=None):
        try: return self[key]
        except KeyError: return default


class TerritoryMixin:
    # ------------------------------------------------------------------ setup
    def init_territories(self):
        self.R = SnapDict(self.R); self.world['R'] = self.R; self.R.alias = {}
        cell = {r['cell']: n for n, r in self.R.items()}
        self.T = {}
        self.gsize = {}
        import random as _r
        srng = _r.Random(hash(tuple(sorted(self.R))) & 0xffffffff)
        sizes = self.q.get('terr_sizes')              # e.g. {2: .2, 3: .5, 4: .25, 5: .05}; None = all 3
        for n, r in self.R.items():
            k = 3
            if sizes and r['kind'] != 'capital':
                x = srng.random(); acc = 0.0
                for sz, w in sorted(sizes.items()):
                    acc += w
                    if x < acc: k = int(sz); break
            self.gsize[n] = k
            r['geo'] = n; r['terr'] = set()
            for j in range(k):
                tid = f'{n}#{j}'
                self.T[tid] = dict(geo=n, k=j, h=n, adj=set())
                r['terr'].add(tid)
        for n, r in self.R.items():
            x, y = r['cell']; D = DIRS_ODD if y % 2 else DIRS_EVEN
            linked = set()
            side = SIDES[self.gsize[n]]
            for (dx, dy), d in D.items():
                m = cell.get((x + dx, y + dy))
                if m is None or m == n or m not in r['adj']: continue
                self.T[f'{n}#{side[d]}']['adj'].add(f'{m}#{SIDES[self.gsize[m]][(d + 3) % 6]}'); linked.add(m)
            for m in r['adj'] - linked:                  # links that are not hex sides (straits): heart to heart
                self.T[f'{n}#0']['adj'].add(f'{m}#0'); self.T[f'{m}#0']['adj'].add(f'{n}#0')
            k = self.gsize[n]
            for a in range(k):                            # inside a region: neighbours round the ring, and the heart (#0) touches all
                for b in range(k):
                    if a != b and (k <= 3 or a == 0 or b == 0 or abs(a - b) in (1, k - 1)):
                        self.T[f'{n}#{a}']['adj'].add(f'{n}#{b}')
        self.seas = self.world['seas']
        self.t_recompute()

    def land(self, pid):
        """Land held, in region-equivalents."""
        if not self.q.get('territories'): return len(self.owned_names(pid))
        return sum(len(r['terr']) / self.gsize[r['geo']] for r in self.owned(pid))

    def size_of(self, r):
        return self.gsize.get(r.get('geo', r['name']), 3) if self.q.get('territories') else 1

    def whole(self, r):
        return not self.q.get('territories') or len(r['terr']) >= self.size_of(r)

    def level_cap(self, r):
        """Tier 3 needs the whole region; tier 2 a majority of it. Marsh stays at tier 1 until drained."""
        if not self.q.get('territories'): return 3
        if self.q.get('terrain') and hasattr(self, 'TT') and self.heart_terrain(r) == 'marsh':
            o = r['owner']
            if not (isinstance(o, int) and o >= 0 and 'Drainage Act' in self.players[o].policies): return 1
        n, k = len(r['terr']), self.size_of(r)
        return 3 if n >= k else (2 if 2 * n > k else 1)

    def yield_share(self, r):
        if not self.q.get('territories'): return 1.0
        n, k = len(r['terr']), self.size_of(r)
        return 1.0 + self.q.get('whole_out', 0) if n >= k else 0.25 + 0.75 * n / k

    # ------------------------------------------------------------------ holdings
    def t_recompute(self):
        for h in self.R.values(): h['adj'] = set()
        for tid, t in self.T.items():
            a = t['h']
            for u in t['adj']:
                b = self.T[u]['h']
                if a != b: self.R[a]['adj'].add(b)
        for a in self.armies:
            if a.get('ter') in self.T: a['reg'] = self.T[a['ter']]['h']
        if hasattr(self, 'blocked'):
            for h in self.R.values(): h['padj'] = set()
            for tid, t in self.T.items():
                for u in t['adj']:
                    b = self.T[u]['h']
                    if t['h'] != b and frozenset((tid, u)) not in self.blocked: self.R[t['h']]['padj'].add(b)
        if hasattr(self, 'seas'):
            for sz in self.seas.values(): sz['regions'] = set()
            for h in self.R.values():
                for sz in h['seas']: self.seas[sz]['regions'].add(h['name'])
        self._fleet_epoch = getattr(self, '_fleet_epoch', 0) + 1

    def t_sync(self):
        """Armies whose region was changed by the rules get a territory in it (nearest to where they stood)."""
        for a in self.armies:
            if a.get('reg') not in self.R:
                if a.get('ter') in self.T: a['reg'] = self.T[a['ter']]['h']
                continue
            t = a.get('ter')
            if t in self.T and self.T[t]['h'] == a['reg']: continue
            terr = sorted(self.R[a['reg']]['terr'])
            near = [x for x in terr if t in self.T and x in self.T[t]['adj']]
            a['ter'] = (near or terr)[0]

    def holding_of(self, geo, owner):
        return next((h for h in self.R.values() if h['geo'] == geo and h['owner'] == owner), None)

    def new_holding(self, geo, owner, src):
        key = geo if geo not in self.R else f'{geo}~{owner}'
        i = 2
        while key in self.R: key = f'{geo}~{owner}.{i}'; i += 1
        h = {k: src[k] for k in STATIC if k in src}
        h.update(name=key, owner=owner, level=1, imps=set(), enh=[], unrest=False, unrest_t=0, restless=False, conq=None, prev=None,
                 garrison=[], rail=False, circle=None, unmet=0, content=True, dormant=set(), lean=None, terr=set(), adj=set(), cut_off=False)
        self.R[key] = h
        return h

    def pick_territory(self, p, h, how):
        terr = sorted(h['terr'])
        mine = {t for r in self.owned(p.pid) for t in r['terr']}
        if how == 'conquest' and getattr(self, '_attack_tid', None) in h['terr']: return self._attack_tid
        if how == 'settle' and getattr(self, '_claim_tid', None) in h['terr']: return self._claim_tid
        near = [t for t in terr if self.T[t]['adj'] & mine]
        if how == 'settle' and hasattr(self, 'TT'):
            from .terrain import EXPAND_EXTRA
            return min(near or terr, key=lambda t: (EXPAND_EXTRA.get(self.TT[t], 0), t))
        return (near or terr)[0]

    def take(self, p, rname, how):
        if not self.q.get('territories'): return self._take_region(p, rname, how)
        self.t_sync()
        h = self.R.get(rname)
        if h is None: return
        whole = how in ('annex', 'defect', 'return', 'sold') or getattr(self, '_take_whole', False)
        if whole:
            for tid in sorted(h['terr']):
                if self.T[tid]['h'] in self.R and self.R[self.T[tid]['h']]['owner'] != p.pid: self.take_territory(p, tid, how)
            return
        k = self._take_n if getattr(self, '_take_n', 0) else 1
        for i in range(k):
            h = self.R.get(rname)
            if h is None or h['owner'] == p.pid or not h['terr']: break
            self.take_territory(p, self.pick_territory(p, h, how), how)
        h = self.R.get(rname)
        if how == 'conquest' and self.q.get('conquest_mopup') and h is not None and h['owner'] != p.pid and 0 < len(h['terr']) <= self.q['conquest_mopup']:
            for tid in sorted(h['terr']): self.take_territory(p, tid, how)      # the last pocket falls with the battle
            self.stats['mopups'] += 1

    def take_territory(self, p, tid, how):
        t = self.T[tid]; old = self.R[t['h']]; geo = t['geo']
        if old['owner'] == p.pid: return
        mine = self.holding_of(geo, p.pid)
        if len(old['terr']) == 1 and mine is None:
            self._take_region(p, old['name'], how)        # the whole holding, developments and all
            self.t_recompute(); return
        old_owner = old['owner']
        if mine is None:
            mine = self.new_holding(geo, p.pid, old)
            p.discard.append('R:' + mine['name'])
            self.disp[(mine['name'], p.pid)] = 0
        old['terr'].discard(tid); mine['terr'].add(tid); t['h'] = mine['name']
        if how == 'conquest' and self.q.get('conquest_inherit'):     # taken land keeps its development, up to our cap
            mine['level'] = max(mine['level'], min(old['level'], self.level_cap(mine)))
            if self.q.get('conquest_inherit') == 'imps': mine['imps'] |= {i for i in old['imps'] if i != 'City'}
        if t['k'] == 0:                                    # the region's heart carries its circle and landmark
            for key in ('circle', 'landmark', 'opened', 'legacy_given'):
                if old.get(key) is not None: mine[key] = old[key]; old[key] = None if key in ('circle', 'landmark') else False
            if mine.get('circle'): mine['circle']['favour'] = 0
        if how == 'conquest':
            mine['conq'] = self.turn; mine['restless'] = True; mine['prev'] = old_owner
            if old_owner is not None and old_owner >= 0: mine['lean'] = old_owner; self.est_add(self.players[old_owner], 'Nobility', -0.5)
        if old_owner is not None and old_owner >= 0 and how in ('conquest', 'defect'):
            self.players[old_owner].claims[mine['name']] = (p.pid, self.turn + 12)
        if not old['terr']:                                # their holding is gone: ours absorbs it
            mine['level'] = max(mine['level'], old['level']); mine['imps'] |= old['imps']; mine['rail'] = mine['rail'] or old['rail']
            mine['enh'] = (mine['enh'] + [e for e in old['enh'] if e not in mine['enh']])[:5]
            if old_owner is not None and old_owner >= 0:
                po = self.players[old_owner]
                for pile in (po.deck, po.hand, po.discard):
                    if 'R:' + old['name'] in pile: pile.remove('R:' + old['name'])
                po.routes.pop(old['name'], None)
            for q in self.players: q.routes.pop(old['name'], None)
            del self.R[old['name']]
            self.R.alias[old['name']] = mine['name']
        for hh in (mine, old):
            if hh['name'] in self.R and hh['owner'] is not None and hh['terr']: hh['level'] = min(hh['level'], max(1, self.level_cap(hh)))
        self.stats['territories_taken'] += 1
        self.t_recompute()

    # ------------------------------------------------------------------ armies on territories
    def army_step(self, a, to_holding):
        """Move an army one territory toward a neighbouring region (or within its own)."""
        self.t_sync()
        t = a.get('ter')
        tgt = self.R[to_holding]['terr']
        nxt = sorted(x for x in self.T[t]['adj'] if x in tgt)
        if nxt: a['ter'] = nxt[0]; a['reg'] = to_holding; return True
        # step within the current region toward a territory that touches the target
        own = self.R[a['reg']]['terr']
        via = sorted(x for x in self.T[t]['adj'] if x in own and self.T[x]['adj'] & tgt)
        if via: a['ter'] = via[0]; return False
        a['ter'] = sorted(tgt)[0]; a['reg'] = to_holding    # fallback: teleport within one step of regions
        return True

    def attack_tid(self, a, target):
        self.t_sync()
        tgt = self.R[target]['terr']; t = a.get('ter')
        near = sorted(x for x in tgt if t in self.T and x in self.T[t]['adj'])
        if near: return near[0]
        own = self.R[a['reg']]['terr'] if a['reg'] in self.R else set()
        near = sorted(x for x in tgt if self.T[x]['adj'] & own)
        return (near or sorted(tgt))[0]
