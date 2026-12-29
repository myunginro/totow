"""Purpose-built oil import dependence, paired external sea cut.
Synthetic fixture tests mechanism, not prevalence or game balance.
"""
from resilience import *
from contracts import ContractGame
class ImportPower(ContractGame):
    def __init__(self,c,w,ru,cut):
        super().__init__(c,w,ru)
        self.cut_requested=cut;self.round=0;self.metrics={}
        # Nation zero initially has factories but no petroleum geology.
        # Other islands have actual extractable oil and no gifted new inventory.
        for t in w.sites:
            if t.home==0:
                t.geology['oil']=0.;t.extraction['oil']=0.;t.stock['oil']=0.
            else:
                t.geology['oil']=max(4.,t.geology['oil']);t.extraction['oil']=max(.85,t.extraction['oil'])
    def tick(self,r):
        self.round=r;super().tick(r)
    @contextmanager
    def economic_access(self,apply=False):
        old=set(self.w.cut)
        try:
            if self.cut_requested and 9<=self.round<=14:
                self.w.cut.update(k for k,(kind,_) in self.w.edges.items() if kind=='sea' and (self.w.sites[k[0]].owner==0)!=(self.w.sites[k[1]].owner==0))
            with super().economic_access(apply):yield
        finally:self.w.cut=old
    def logistics_service(self,e,r):
        super().logistics_service(e,r);d=e['by'][0]
        self.metrics[r]=dict(oil_import=d['imports']['oil'],oil_short=d['short']['oil'],power=d['power'],trade=sum(d['imports'].values()),sea_edges=sum(1 for k,(kind,_) in self.w.edges.items() if kind=='sea' and (self.w.sites[k[0]].owner==0)!=(self.w.sites[k[1]].owner==0)))
def experiment(job):
    seed,mode,cut=job
    c=minimal_config(seed,4,3,'island',True,('commercial','industrial','fortress','maneuver'),fixed=True,rounds=24)
    s=ImportPower(c,make_hex_world(c),MODE[mode],cut);h,s,_=run_reference(c,s.w,s)
    out=dict(seed=seed,mode=mode,cut=int(cut),score=h[-1]['scores'][0],sites=h[-1]['sites'][0],pre_score=h[7]['scores'][0])
    for period,rr in [('pre',range(4,9)),('mid',range(9,15)),('post',range(15,21))]:
        for k in ('oil_import','oil_short','power','trade','sea_edges'):
            out[period+'_'+k]=mean(s.metrics[r][k] for r in rr)
        out[period+'_readiness']=mean(h[r-1]['operational'][0] for r in rr)
    out['capacity_error']=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit)
    out['stock_error']=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS)
    return out
if __name__=='__main__':
    jobs=list(product(range(44,47),MODE,(False,True)))
    with ProcessPoolExecutor(max_workers=6) as p:rows=list(p.map(experiment,jobs))
    write_csv('maritime_raw.csv',rows);summary=[]
    for mode in MODE:
        for cut in (0,1):
            g=[r for r in rows if r['mode']==mode and r['cut']==cut]
            summary.append(dict(mode=mode,cut=cut,n=len(g),**{k:mean(r[k] for r in g) for k in g[0] if k not in ('seed','mode','cut')}))
    write_csv('maritime_summary.csv',summary)
    for r in summary:print(r['mode'],r['cut'],round(r['pre_oil_import'],2),round(r['mid_oil_import'],2),round(r['mid_oil_short'],2),round(r['mid_power'],2),round(r['post_power'],2))
