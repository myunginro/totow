"""Turn-by-turn journal of one seat in a sim8 game, without touching the game's random draws."""
import json, sys, collections, copy
import sim8

W = None  # watched pid


class Game8N(sim8.Game8):
    def __init__(self, seed, params, watch):
        super().__init__(seed, params, log=True)
        self.watch = watch
        self.J = collections.defaultdict(list)   # turn -> list of (kind, data)

    # ---------- helpers
    def me(self):
        return self.players[self.watch]

    def j(self, _kind, **d):
        self.J[self.turn].append((_kind, d))

    def snap(self):
        p = self.me()
        return dict(gold=round(p.gold, 1), infl=p.infl, mp=round(p.manpower, 1), prestige=p.prestige, disc=p.discovery, vp=p.vp,
                    regions=sorted((r['name'], r['level'], r['mood'], r['tag']) for r in self.owned(p.pid)),
                    units=collections.Counter(u['t'] for a in self.armies_of(p.pid) for u in a['units']),
                    armies=[(a['reg'], len(a['units']), a['morale'], len(a.get('cards', []))) for a in self.armies_of(p.pid)],
                    ships=collections.Counter(s['t'] for f in self.fleets_of(p.pid) for s in f['ships']),
                    fleets=[(f['zone'], len(f['ships'])) for f in self.fleets_of(p.pid)],
                    contracts=sorted(self.contracts_of(p.pid)), tok=dict(p.tok),
                    wars=[(q, self.wars[self.key(p.pid, q)]['kind']) for q in range(self.n) if q != p.pid and self.at_war(p.pid, q)],
                    deck=sum(len(x) for x in self.piles(p)))

    def cardinfo(self, c):
        p = self.me()
        if c == 'District': return dict(card=c, works=1)
        if c in sim8.PICKS: return dict(card=c, pick=True)
        if c.startswith('C:'): return dict(card=c, works=self.contract_works(p, c[2:]))
        r = self.R[c]; g = self.good(r)
        return dict(card=c, tag=r['tag'], level=r['level'], mood=r['mood'], works=self.works(p, c),
                    good=g, sale=(self.price[g] + r['level'] - 1 + (1 if p.civ == 'Zanjar' else 0)) if g else None)

    # ---------- wrapped phases
    def token_phase(self, p):
        if p.pid != self.watch:
            return super().token_phase(p)
        before = self.snap(); given0 = collections.Counter(p.tok_given); hand0 = list(p.hand)
        self.j('status', **before, prices=dict(self.price), emperor=self.emperor)
        self.j('hand', cards=[self.cardinfo(c) for c in hand0])
        self.j('gs_need', need=str(self.gs_need(p)[0]) if self.gs_need(p) else None)
        super().token_phase(p)
        alloc = {k: p.tok_given[k] - given0[k] for k in 'CGD'}
        self.j('tokens', alloc=alloc, carried=before['tok'])
        gone = list((collections.Counter(hand0) - collections.Counter(p.hand)).elements())
        shown = [c for c in gone if c in p.retained]
        committed = list((collections.Counter(gone) - collections.Counter(shown)).elements())
        if committed:
            self.j('commit', cards=committed, armies=self.snap()['armies'], fleets=self.snap()['fleets'])
        if shown:
            self.j('show', cards=shown)

    def ch_targets(self, p):
        acts = super().ch_targets(p)
        if p.pid == self.watch:
            self.j('ch_options', opts=[(round(v, 1), a, t) for v, a, t in acts[:5]])
        return acts

    def set_rel(self, a, b, v):
        old = self.get_rel(a, b)
        super().set_rel(a, b, v)
        if self.watch in (a, b) and self.get_rel(a, b) != old:
            other = b if a == self.watch else a
            self.j('rel', who=other if isinstance(other, str) else f'P{other}', old=old, new=self.get_rel(a, b))

    def try_sell(self, p, c, w):
        price0 = None
        if p.pid == self.watch:
            g = self.good(self.R[c]); price0 = self.price.get(g) if g else None
        ok = super().try_sell(p, c, w)
        if p.pid == self.watch and price0 is not None:
            self.j('sell' if ok else 'nosell', card=c, works=w, good=self.good(self.R[c]), price=price0)
        return ok

    def play_cards(self, p):
        if p.pid != self.watch:
            return super().play_cards(p)
        hand0 = list(p.hand); c0 = p.tok['C']; s0 = self.snap()
        lv0 = {r['name']: r['level'] for r in self.owned(p.pid)}
        super().play_cards(p)
        s1 = self.snap()
        played = list(self.last_played)
        rest = list(hand0)
        for c in played:
            if c in rest: rest.remove(c)
        self.j('council', played=played, unplayed=rest, used=c0 - p.tok['C'])
        lv1 = {r['name']: r['level'] for r in self.owned(p.pid)}
        ups = [(n, lv0.get(n), l) for n, l in lv1.items() if n in lv0 and l > lv0[n]]
        new = sorted(set(lv1) - set(lv0))
        du = s1['units'] - s0['units']; ds = s1['ships'] - s0['ships']
        self.j('spend', works=getattr(self, '_lastW', None), units=dict(du), ships=dict(ds), levelups=ups, new=new,
               gold=round(s1['gold'] - s0['gold'], 1), disc=s1['disc'] - s0['disc'], prestige=s1['prestige'] - s0['prestige'], infl=s1['infl'] - s0['infl'])

    def spend(self, p, W, regs, bonus=None):
        if p.pid == self.watch:
            self._lastW = W + (sum((bonus or {}).values()) if bonus else 0)
        return super().spend(p, W, regs, bonus)

    def diplomacy(self, p):
        if p.pid != self.watch:
            return super().diplomacy(p)
        s0 = self.snap()
        super().diplomacy(p)
        s1 = self.snap()
        newc = sorted(set(s1['contracts']) - set(s0['contracts']))
        newr = sorted(set(r[0] for r in s1['regions']) - set(r[0] for r in s0['regions']))
        du = s1['units'] - s0['units']
        if newc or newr or du:
            self.j('gold_actions', contracts=newc, bought=newr, mercs=dict(du), gold=round(s1['gold'] - s0['gold'], 1))

    def declare_ambition(self, p):
        had = any(q == p.pid for q, _ in self.ambitions)
        super().declare_ambition(p)
        if p.pid == self.watch and not had:
            t = [t for q, t in self.ambitions if q == p.pid]
            ranks = {tr: self.rank(p.pid, tr) for tr in sim8.TRACKS}
            self.j('ambition', track=t[0] if t else None, ranks={k: (v[0], round(v[1], 1)) for k, v in ranks.items()},
                   vals={tr: round(self.track(p.pid, tr), 1) for tr in sim8.TRACKS})

    def start_war(self, p, q, rname):
        super().start_war(p, q, rname)
        if self.watch in (p.pid, q):
            w = self.wars[self.key(p.pid, q)]
            self.j('war', attacker=f'P{p.pid}', defender=f'P{q}', kind=w['kind'], target=rname)

    def fight(self, att, rname):
        downer = self.R[rname]['owner']; downer_npc = self.R[rname]['npc']
        ds = self.def_strength(rname)
        mine = att['owner'] == self.watch
        res = super().fight(att, rname)
        if mine or downer == self.watch:
            self.j('battle', attacker=f"P{att['owner']}" if att['owner'] >= 0 else 'great power', target=rname,
                   defender=f'P{downer}' if downer is not None else downer_npc, result=res, mine=mine)
        return res

    def upkeep(self, p):
        if p.pid != self.watch:
            return super().upkeep(p)
        g0 = p.gold; u0 = sum(len(a['units']) for a in self.armies_of(p.pid))
        super().upkeep(p)
        self.j('upkeep', gold_change=round(p.gold - g0, 1), gold=round(p.gold, 1), deserted=u0 - sum(len(a['units']) for a in self.armies_of(p.pid)))

    def gp_turn(self):
        own0 = {r['name'] for r in self.owned(self.watch)}
        super().gp_turn()
        lost = own0 - {r['name'] for r in self.owned(self.watch)}
        if lost:
            self.j('gp_loss', regions=sorted(lost))

    def score(self, tracks, final=False):
        v0 = [p.vp for p in self.players]
        vals = {t: [round(self.track(q, t), 1) for q in range(self.n)] for t in tracks}
        super().score(tracks, final)
        self.j('diet', final=final, tracks=tracks, vals=vals, gained=[p.vp - v0[i] for i, p in enumerate(self.players)],
               vp=[p.vp for p in self.players], emperor=self.emperor)


if __name__ == '__main__':
    seed, n, watch = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
    params = json.load(open('v7final_0.json'))['params']; params.update(json.load(open('v11_params.json'))); params.update(n_seats=n, rules=True, tax=0.5)
    g = Game8N(seed, params, watch)
    players = [(p.pid, p.civ, p.focus) for p in g.players]
    rank = g.run()
    out = dict(players=players, rank=[(p.pid, p.civ, p.vp, len(g.owned(p.pid))) for p in rank], turns=g.turn,
               journal={t: g.J[t] for t in sorted(g.J)}, log=g.logs)
    json.dump(out, open(f'journal_{seed}_{watch}.json', 'w'), indent=1, default=str)
    print(out['rank'], g.turn)
