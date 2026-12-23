"""Growth and overseas logistics (v0.8b).

Ways to gain land:
  Expand      region-card mode: claim an empty region next to that region. Industry 2 + 0.4 per region you hold.
  Set Sail    region-card mode from a coastal region: an expedition crosses the sea to empty coast that borders no
              nation (yours included) and founds a foothold of 2 regions. Gold + Industry + Grain, and it takes
              1 + (sea steps // 3) rounds to arrive. You can Expand from the foothold afterwards.
  Growth      organic: a well-fed realm with spare Grain spreads settlers from a content tier-2+ region.
  Claim       an army that spends a whole round on empty land annexes it (once every 2 rounds; restless at first).
  Annex       a city-state allied for 2+ rounds at relations 8+ joins you through an Envoy and a Gold payment.
  Conquest    as before.

Overseas logistics: any region not joined to the capital by your own land is overseas. Its goods are shipped home
(8% lost per sea leg, min 40%), its needs are shipped out (+10% per leg, max +60%), and each overseas region
costs 0.5 Gold a round plus 1 Gold per separate cluster. With no safe sea path (hostile warships, pirates) or
unpaid upkeep, it is cut off: it produces nothing for you and may turn restless. Armies standing overseas pay the
sea leg on their baskets too.
"""
import collections

GQ = dict(expand_base=2.0, expand_per=0.3, expand_per_turn=2,
          voyage_gold=3.0, voyage_gold_per=0.5, voyage_works=3, voyage_grain=1, voyage_inflight=1, voyage_loss=0.5,
          overseas_gold=0.35, cluster_gold=0.75, leg_loss=0.08, leg_cost=0.1,
          grow_rate=0.3, grow_cap=0.6, grow_reserve=1.0,
          claim_cd=2, annex_rel=8, annex_rounds=2, annex_gold=3, annex_per=2)


class GrowthMixin:
    def init_growth(self):
        for k, v in GQ.items(): self.q.setdefault(k, v)
        self.voyages = []
        self.cs_allied_t = {}

    # ------------------------------------------------------------------ helpers
    def free_wild(self, rn):
        r = self.R[rn]
        return r['owner'] is None and r['kind'] == 'wild'

    def foreign_adj(self, pid, rn):
        """Any nation other than pid (a player, a city-state or a great power) borders this land."""
        for n in self.R[rn]['adj']:
            x = self.R[n]
            if x['owner'] is not None and x['owner'] != pid: return True
            if x['owner'] is None and x['kind'] != 'wild': return True
        return False

    def _sea_bfs(self, src, avoid=frozenset(), cap=10):
        d = {s: 0 for s in src if s not in avoid}; fr = list(d)
        for k in range(1, cap + 1):
            nx = []
            for x in fr:
                for n in self.seas[x]['adj']:
                    if n in d or n in avoid: continue
                    d[n] = k; nx.append(n)
            fr = nx
        return d

    def home_land(self, p):
        own = set(self.owned_names(p.pid))
        if not own: return set()
        start = p.capital if p.capital in own else max(own, key=lambda n: (self.R[n]['level'], n))
        seen = {start}; fr = [start]
        while fr:
            nx = []
            for x in fr:
                for n in self.R[x]['adj']:
                    if n in own and n not in seen: seen.add(n); nx.append(n)
            fr = nx
        return seen

    def overseas(self, p):
        """{region: leg} for land not joined to the capital by your own land; leg None = cut off (no safe path)."""
        own = self.owned_names(p.pid)
        key = (self.turn, tuple(own), self._fleet_epoch)
        if getattr(p, '_os_key', None) == key: return p._os
        home = self.home_land(p); rest = set(own) - home; out = {}
        if rest:
            hseas = set()
            for n in home: hseas |= set(self.R[n]['seas'])
            unsafe = self.unsafe_seas(p); war_unsafe = self.war_unsafe_seas(p)
            d_safe = self._sea_bfs(hseas, avoid=unsafe); d_any = self._sea_bfs(hseas)
            d_harried = self._sea_bfs(hseas, avoid=war_unsafe) if war_unsafe != unsafe else d_safe
            bad_land = self.unsafe_regions(p)
            seen = set()
            for n in sorted(rest):
                if n in seen: continue
                comp = {n}; fr = [n]; seen.add(n)
                while fr:
                    nx = []
                    for x in fr:
                        for m in self.R[x]['adj']:
                            if m in rest and m not in comp: comp.add(m); seen.add(m); nx.append(m)
                    fr = nx
                cseas = set().union(*(set(self.R[m]['seas']) for m in comp))
                ds = [d_safe[s] for s in cseas if s in d_safe]; dh = [d_harried[s] for s in cseas if s in d_harried]
                legs = []
                if ds: legs.append(min(ds) + 1)
                elif dh: legs.append(min(dh) + 3); self.stats['os_harried'] += len(comp)   # pirates prey on the convoys: dearer, not cut
                lg = self.land_gap(comp, home, avoid=bad_land)
                if lg is not None: legs.append(lg)
                leg = min(legs) if legs else None
                if leg is not None: leg = min(6, leg)
                for m in comp: out[m] = leg
        p._os_key, p._os = key, out
        return out

    def land_gap(self, comp, home, avoid=frozenset()):
        """Steps overland from a cluster to the home land, not past hostile armies (None if none within 4)."""
        seen = set(comp); fr = list(comp)
        for d in range(1, 5):
            nx = []
            for x in fr:
                for n in self.R[x]['adj']:
                    if n in home: return d
                    if n not in seen and n not in avoid: seen.add(n); nx.append(n)
            fr = nx
        return None

    def war_unsafe_seas(self, p):
        """Seas closed by enemy warships at war with you (pirates only harry)."""
        threat = collections.Counter(); mine = collections.Counter()
        for f in self.fleets:
            if not f['ships'] or f['owner'] == 'pirate': continue
            st = self.fleet_strength(f)
            if st <= 0: continue
            if self.hostile_to(f['owner'], p):
                threat[f['sea']] += st
                for n in self.seas[f['sea']]['adj']: threat[n] += st * 0.6
            elif f['owner'] == p.pid: mine[f['sea']] += st
        return frozenset(s for s, t in threat.items() if t > mine[s])

    def clusters(self, p):
        os_ = self.overseas(p); seen = set(); k = 0
        for n in sorted(os_):
            if n in seen: continue
            k += 1; fr = [n]; seen.add(n)
            while fr:
                nx = []
                for x in fr:
                    for m in self.R[x]['adj']:
                        if m in os_ and m not in seen: seen.add(m); nx.append(m)
                fr = nx
        return k

    def link(self, p, rn):
        """Share of a region's goods that reaches the national stockpile."""
        os_ = self.overseas(p)
        if rn not in os_: return 1.0
        if self.R[rn].get('cut_off') or os_[rn] is None: return 0.0
        return max(0.4, 1 - self.q['leg_loss'] * os_[rn])

    def ship_mult(self, p, rn):
        """Cost of shipping a region's needs out to it."""
        os_ = self.overseas(p)
        if rn not in os_: return 1.0
        leg = os_[rn]
        return 1.6 if leg is None else 1.0 + self.q['leg_cost'] * min(6, leg)

    # ------------------------------------------------------------------ upkeep of overseas land (called from upkeep)
    def overseas_upkeep(self, p):
        os_ = self.overseas(p)
        for r in self.owned(p.pid):
            if r['name'] not in os_: r['cut_off'] = False
        if not os_: return
        cost_r = self.q['overseas_gold']; cl = self.clusters(p)
        need = cost_r * len(os_) + self.q['cluster_gold'] * cl
        self.stats['overseas_rounds'] += len(os_)
        if p.gold >= need:
            p.gold -= need; paid = len(os_)
        else:
            avail = max(0.0, p.gold - self.q['cluster_gold'] * cl)
            paid = int(avail // cost_r); p.gold = max(0.0, p.gold - self.q['cluster_gold'] * cl - paid * cost_r)
        self.stats['colony_gold'] += need
        for i, rn in enumerate(sorted(os_, key=lambda n: (os_[n] is None, os_[n] or 0, -self.R[n]['level'], n))):
            r = self.R[rn]
            r['cut_off'] = os_[rn] is None or i >= paid
            if r['cut_off']:
                self.stats['colony_cut_off'] += 1; self.stats['cut_unsafe' if os_[rn] is None else 'cut_unpaid'] += 1
                if not r['restless'] and self.rng.random() < 0.25: r['restless'] = True

    # ------------------------------------------------------------------ Expand (region card)
    def expand_cost(self, p):
        n = self.land(p.pid)
        c = round(self.q['expand_base'] + self.q['expand_per'] * n) - (2 if 'settlers' in p.perks else 0)
        return max(1, round(c * self.q.get('expand_terr_mult', 0.5))) if self.q.get('territories') else max(2, c)

    def expand_targets(self, r):
        return sorted(n for n in r['adj'] if self.free_wild(n))

    def expand(self, p, r, target):
        c = self.expand_cost(p)
        if not self.free_wild(target): return False
        n_t = self.q.get('expand_terr', 2) if self.q.get('territories') else 0
        if self.q.get('terrain') and self.q.get('territories'):
            while n_t > 1 and c + self.expand_extra(p, target, n_t) > self.cur['works']: n_t -= 1
            extra = self.expand_extra(p, target, n_t); c += extra
            if c <= self.cur['works']: self.stats['expand_terrain_extra'] += extra
        if c > self.cur['works']: return False
        self.cur['works'] -= c; self.cur['expanded'] = self.cur.get('expanded', 0) + 1
        self._take_n = n_t
        far = target in self.R and (self.R[target]['far'] or self.R[target].get('island'))
        self._take_whole = bool(self.q.get('territories') and self.q.get('expand_far_whole') and far)
        self.take(p, target, 'settle'); self._take_n = 0; self._take_whole = False; self.stats['settled'] += 1; self.stats['grow_expand'] += 1
        if target in self.R and (self.R[target]['far'] or target in self.overseas(p)): self.stats['grow_expand_overseas'] += 1
        return True

    # ------------------------------------------------------------------ Set Sail (region card)
    def voyage_cost(self, d):
        return self.q['voyage_gold'] + self.q['voyage_gold_per'] * d, self.q['voyage_works'], self.q['voyage_grain']

    def voyage_ok(self, pid, rn):
        if not self.free_wild(rn) or not self.R[rn]['seas']: return False
        if any(self.R[n]['owner'] == pid for n in self.R[rn]['adj']): return False
        return not self.foreign_adj(pid, rn)

    def voyage_sites(self, p, r):
        """[(region, sea steps, free neighbours)] reachable by a safe sea path from r."""
        key = (self.turn, p.pid, tuple(sorted(r['seas'])), len(self.voyages), self._fleet_epoch, len(self.owned_names(p.pid)))
        cache = getattr(self, '_vs_cache', None)
        if cache and cache[0] == key: return cache[1]
        d = self._sea_bfs(set(r['seas']), avoid=self.unsafe_seas(p))
        aimed = {v['target'] for v in self.voyages}
        out = []
        for rn, x in self.R.items():
            if rn in aimed or not self.voyage_ok(p.pid, rn): continue
            ds = [d[s] for s in x['seas'] if s in d]
            if not ds: continue
            nb = sum(1 for n in x['adj'] if self.free_wild(n) and not self.foreign_adj(p.pid, n))
            out.append((rn, min(ds), nb))
        out.sort(key=lambda t: t[0])
        self._vs_cache = (key, out)
        return out

    def launch_voyage(self, p, r, target, d):
        gold, works, grain = self.voyage_cost(d)
        if p.gold < gold or self.cur['works'] < works or p.stock['Grain'] < grain: return False
        p.gold -= gold; self.cur['works'] -= works; p.stock['Grain'] -= grain
        self.voyages.append(dict(pid=p.pid, target=target, d=d, arrive=self.turn + 1 + d // 3, gold=gold, seas=set(self.R[target]['seas'])))
        self.stats['voyage_launched'] += 1; self.stats['voyage_steps'] += d
        return True

    def voyages_round(self):
        for v in list(self.voyages):
            if v['arrive'] > self.turn: continue
            self.voyages.remove(v)
            p = self.players[v['pid']]
            if not self.owned(p.pid): continue
            t = v['target']
            goal = set(v.get('seas') or (self.R[t]['seas'] if t in self.R else ()))
            if t not in self.R: t = next((h['name'] for h in self.R.values() if h.get('geo') == v['target'].split('~')[0] and self.voyage_ok(p.pid, h['name'])), v['target'])
            if t not in self.R:
                p.gold = min(self.q['gold_cap'], p.gold + v['gold'] / 2); self.stats['voyage_failed'] += 1; continue
            if goal and not (goal - self.unsafe_seas(p)) and self.rng.random() < self.q['voyage_loss']:
                self.stats['voyage_lost'] += 1; continue
            if not self.voyage_ok(p.pid, t):         # someone got there first: try further along the same coast
                alt = sorted(rn for s in goal for rn in self.seas[s]['regions'] if self.voyage_ok(p.pid, rn))
                if not alt:
                    p.gold = min(self.q['gold_cap'], p.gold + v['gold'] / 2); self.stats['voyage_failed'] += 1; continue
                t = alt[0]; self.stats['voyage_redirected'] += 1
            self._take_whole = True
            self.take(p, t, 'settle'); self.stats['settled'] += 1; self.stats['voyage_landed'] += 1
            if t not in self.R or self.R[t]['owner'] != p.pid:
                t = next((h['name'] for h in self.owned(p.pid) if h.get('geo', h['name']) == (self.R[t]['geo'] if t in self.R else t.split('~')[0])), t)
            p.discovery += 2; self.first('colony_landed')
            nb = sorted((n for n in self.R[t]['adj'] if self.free_wild(n) and not self.foreign_adj(p.pid, n)),
                        key=lambda n: (-(self.good(self.R[n]) is not None), -bool(self.R[n].get('landmark')), n))
            if nb: self.take(p, nb[0], 'settle'); self.stats['settled'] += 1; self.stats['voyage_second'] += 1
            self._take_whole = False

    def colony_encounter(self, p):
        """An expedition's rare find: a lonely shore, settled at once (one region)."""
        far = sorted(rn for rn, x in self.R.items() if x['far'] and self.voyage_ok(p.pid, rn))
        if not far: return False
        self.take(p, self.rng.choice(far), 'settle'); self.stats['enc_colony'] += 1
        return True

    # ------------------------------------------------------------------ organic growth (end of round)
    def organic_growth(self, p):
        if not p.ledger or p.ledger['short'].get('people'): return
        spare = p.stock['Grain'] - self.q['grow_reserve']
        if spare <= 0: return
        ch = min(self.q['grow_cap'], self.q['grow_rate'] * spare)
        if 'Homestead Act' in p.policies: ch = min(0.8, ch * 1.6)
        if self.rng.random() >= ch: return
        cands = set()
        for r in self.owned(p.pid):
            if r['level'] >= 2 and r.get('content') and not r['unrest'] and not r.get('cut_off'):
                cands |= {n for n in r['adj'] if self.free_wild(n)}
        if not cands: return
        hungry = self.food(p)[0] <= self.food(p)[1] + 1
        t = max(sorted(cands), key=lambda n: ((self.good(self.R[n]) == 'Grain') * (2 if hungry else 1), self.good(self.R[n]) is not None, bool(self.R[n].get('landmark'))))
        for _ in range(self.q.get('terr_grow', 1) if self.q.get('territories') else 1):
            if t in self.R and self.free_wild(t): self.take(p, t, 'settle')
        p.stock['Grain'] -= 1
        self.stats['settled'] += 1; self.stats['grow_organic'] += 1

    # ------------------------------------------------------------------ army claims (end of round, before armies log position)
    def army_claims(self, p):
        if getattr(p, 'claim_t', 0) > self.turn: return
        for a in self.armies_of(p.pid):
            rn = a['reg']
            if not self.free_wild(rn) or a.get('last') != rn: continue
            if any(b['reg'] == rn and b['units'] and b['owner'] != p.pid for b in self.armies): continue
            self._claim_tid = a.get('ter'); self._take_whole = self.q.get('claim_whole', True)
            self.take(p, rn, 'settle'); self._take_whole = False
            if rn in self.R: self.R[rn]['restless'] = True
            p.claim_t = self.turn + self.q['claim_cd']
            self.stats['settled'] += 1; self.stats['grow_claim'] += 1
            return

    # ------------------------------------------------------------------ city-state annexation (through Envoy)
    def annex_cost(self, k):
        return self.q['annex_gold'] + self.q['annex_per'] * sum(1 for r in self.R.values() if r.get('npc') == k and r['owner'] is None)

    def annex_ready(self, p, k):
        t0 = self.cs_allied_t.get((p.pid, k))
        return (t0 is not None and self.turn - t0 >= self.q['annex_rounds'] and self.get_rel(p.pid, k) >= self.q['annex_rel'] - 1
                and p.gold >= self.annex_cost(k))

    def try_annex(self, p, k):
        if not self.annex_ready(p, k) or self.get_rel(p.pid, k) < self.q['annex_rel']: return False
        regs = sorted(rn for rn, r in self.R.items() if r.get('npc') == k and r['owner'] is None)
        if not regs: return False
        p.gold -= self.annex_cost(k)
        for rn in regs:
            g0 = self.R[rn]['garrison']
            self.take(p, rn, 'annex'); self.R[rn]['lean'] = None
            if g0: self.add_unit(p, 'Conscripts', region=self.R[rn])
        if k in self.minors: self.minors.remove(k)
        self.stats['cs_annexed'] += 1; self.stats['cs_annexed_regions'] += len(regs); self.stats['grow_annex'] += len(regs)
        return True
