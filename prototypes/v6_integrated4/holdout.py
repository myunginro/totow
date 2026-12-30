"""Fresh multi-seat full bundled and score/clock ablations, no production port.
Stress shocks are fixtures, not automatic Final Crisis events."""
from trade_lab import *
class Holdout(TradeLab):
    def __init__(self,*a,stress='none',**kw):
        self.stress=stress;self.shock_log=[]
        super().__init__(*a,**kw)
    def tick(self,r):
        super().tick(r)
        if self.stress=='cut' and 17<=r<=19:
            for k in self.w.edges:
                a,b=(self.w.sites[x].owner for x in k)
                if (a==0)!=(b==0) and a>=0 and b>=0:self.w.edge_factor[k]=0.
            self.shock_log.append((r,'external route cut'))
        elif self.stress=='damage' and r==17:
            sites=sorted(E.owner_sites(self.w,0),key=lambda t:(-t.factories,t.id))[:2]
            for t in sites:t.damage=max(t.damage,.7)
            self.shock_log.append((r,'external plant damage',[t.id for t in sites]))

def one(j):
    seed,mp,m,v=j;n=F.SCENARIOS[mp][0]
    # Baseline prior candidate, functional endgame only, scheduled authority
    # cross-check, pure directed control, legacy-score control, stresses.
    score='original' if v=='baseline' else 'legacy' if v=='legacy' else 'secure' if m=='B' else 'finished'
    op='annex' if v=='baseline' else 'denial'
    shock=v if v in ('cut','damage') else 'none'
    mode='G' if v=='G' else 'A'
    s=build(seed,mp,[mode]*n,seed%4,'none',rounds=26,cls=Holdout,model=m,assurance='certified' if m=='A' else 'trial',
        roster=True,politics=True,firm=True,unified=True,compact=True,intent='baseline',
        maintenance='aggregate' if m=='A' else 'typed',foreign=m=='C',strict=True,return_terms=m=='C',
        operation=op,standing=score,contract_policy='marginal' if v=='marginal' else 'priority',stress=shock)
    s.c=replace(s.c,end_mode='crisis')
    # Native clocks: voluntary A, collective B, scheduled C; alternate
    # swaps clock only on same functional standing/bundle.
    clock=('scheduled' if m!='C' else 'declare') if v in ('clock','legacy') else ('declare' if m=='A' else 'collective' if m=='B' else 'scheduled')
    R.FinalCrisis=Collective if clock=='collective' else Scheduled if clock=='scheduled' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    # End-state alternate measure read-only, does not imply counterfactual play.
    metrics={k:winner([q[k] for q in s.accounting[-1]]) for k in ('original','finished','secure','legacy')}
    return dict(job=j,history=h,stats=dict(s.stats),scores=z['scores'],winner=winner(z['scores']),length=len(h),crisis=cr.start,clock=clock,shock=s.shock_log,
       metrics=metrics,accounting=s.accounting,qualification=sorted(cr.ever),roles=s.c.roles,types=s.types,denial=s.oprows,compacts=s.compact_trace,
       rights=[vars(x) for x in s.licenses],specials=[d for d in z['decisions'] if d['special']],roster_error=s.roster_audit(),cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    # Fresh seeds/map openings; factorial main effects then new shock fixtures.
    js=[(seed,mp,m,v) for seed,mp in ((711,'developed'),(712,'island_asym'),(713,'maritime'),(714,'eight')) for m in ('A','B','C') for v in ('baseline','full','marginal','clock','G','legacy','cut','damage')]
    with (Path(__file__).parent/'holdout.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for n,x in enumerate(pool.map(one,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(n,len(js),x['job'],flush=True)
