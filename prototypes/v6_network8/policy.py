"""Equal bounded preparedness policy across surviving L/M/N rules.
No free material, guaranteed contracts, hidden opponent data or scoring change.
"""
from prepared import *

class PreparedPolicy(PreparedLab):
    def __init__(self,*a,**kw):
        self.policy_rows=[];super().__init__(*a,**kw)
    def raw(self,i,e,r):
        opts=super().raw(i,e,r);d=e['by'][i]
        if r<5 or r+3>self.c.rounds:return opts
        # Only currently observed reliance, actual local fuel/demand/stock,
        # route saturation. Bonuses capped and never introduce illegal action.
        exposure=d['imports']['oil']+.5*d['imports']['ore']+.35*d['imports']['food']
        best={}
        for a in opts:
            if a.kind=='reserve-plan':
                val=min(1.3,.85*exposure)
            elif a.kind in ('warehouse','link') and a.target in e['keys']:
                t=self.w.sites[a.target];g=e['groups'][e['keys'][a.target]]
                deficit=max(0.,g.army_need+g.fleet_need-g.got['oil'])
                need=sum(max(0.,g.demand[p]-g.got[p]) for p in GOODS)
                if a.kind=='warehouse':
                    room=max(0.,self.w.rules.reserves*t.warehouse*E.condition(t)-t.stock['oil'])
                    val=min(1.3,.55*deficit+.25*exposure*min(1.,g.army_need+g.fleet_need)/(1+room))
                else:
                    util=0.
                    for j in self.w.adj[t.id]:
                        k=E.pair(e['keys'][t.id],e['keys'].get(j,(-1,-1)));cap=e['edge_limit'].get(k,0.)
                        if cap>EPS:util=max(util,e['edge_used'].get(k,0.)/cap)
                    val=min(1.3,.7*min(1.,util)*min(1.5,need)+.25*deficit)
            else:continue
            if val>.15:best[a.kind,a.target]=val
        # Only best candidate per family gets adjustment, avoid wholesale
        # repricing the option catalogue or rewarding every speculative depot.
        selected={}
        for (kind,site),bonus in best.items():
            if kind not in selected or (bonus,-site)>(selected[kind][1],-selected[kind][0]):selected[kind]=(site,bonus)
        if selected:self.policy_rows.append((r,i,selected))
        return [replace(a,value=a.value+selected[a.kind][1]) if a.kind in selected and a.target==selected[a.kind][0] else a for a in opts]

    def firm_intents(self,r,e):
        # Retain inherited reserve and firm proposal rules; no assumed free
        # consent, bypassing paid plans, or new actions in this intervention.
        return super().firm_intents(r,e)

if __name__=='__main__':
    # Reuse the same openings, paired with main and stress depot controls.
    import prepared
    base=prepared.PreparedLab;prepared.PreparedLab=PreparedPolicy
    js=[(seed,mp,m,v,'depot',stress,'A') for seed,mp in MAPS[1:3] for m in 'AB' for v in 'LMN' for stress in ('none','targetcut')]
    with (Path(__file__).parent/'policy.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=5) as pool:
        for i,x in enumerate(pool.map(prepared.campaign,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(i,len(js),x['job'],len(x['legs']),len(x['specials']),flush=True)
