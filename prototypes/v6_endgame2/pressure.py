"""Late-pressure counterfactuals: same starting map, same policies, actual
route denial or plant damage. Exogenous stress fixtures, not player actions.
"""
from pilot import *
class LatePressure(EndgameLab):
    def __init__(self,*a,pressure='none',**kw):
        super().__init__(*a,**kw)
        self.late_pressure=pressure;self.added=set();self.intervention=[]
    def tick(self,r):
        super().tick(r)
        if r==17 and self.late_pressure=='cut':
            self.added={k for k in self.w.edges if
                (self.w.sites[k[0]].owner==0)!=(self.w.sites[k[1]].owner==0)}-self.w.cut
            self.w.cut.update(self.added)
            self.intervention.append(dict(r=r,edges=sorted(self.added)))
        if r==20 and self.late_pressure=='cut':
            self.w.cut.difference_update(self.added)
        if r==17 and self.late_pressure=='damage':
            sites=sorted((t for t in E.owner_sites(self.w,0) if t.factories),key=lambda t:(-t.factories,t.id))[:2]
            for t in sites:t.damage=max(t.damage,.7)
            self.intervention.append(dict(r=r,sites=[t.id for t in sites]))
def one_pressure(j):
    seed,mp,arch,pressure=j
    n=F.SCENARIOS[mp][0];modes=['G']*n if arch=='G' else [('A','B')[(i+seed)%2] for i in range(n)]
    s=build(seed,mp,modes,seed%4,'none',rounds=26,cls=LatePressure,pressure=pressure)
    h,s,cr=R.run_reference(s.c,s.w,s);z=result(s,h)
    return dict(job=j,scores=z['scores'],victor=winner(z['scores']),history=h,facts=s.facts,stats=dict(s.stats),intervention=s.intervention,cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    jobs=[(seed,mp,arch,pressure) for seed,mp in ((601,'developed'),(602,'island_asym')) for arch in ('G','AB') for pressure in ('cut','damage')]
    with ProcessPoolExecutor(max_workers=4) as p:rows=list(p.map(one_pressure,jobs))
    (ROOT/'pressure.json').write_text(json.dumps(rows))
    print(len(rows))
