"""Paid single-project counterfactuals, same physical seeded opening.
These fixtures deliberately set up a suitable site; not campaign prevalence.
"""
from experiments import *
from dataclasses import replace
FAMILY_ANCHOR={'tools':('industry','standard'),'assembly':('industry','standard'),'irrigation':('extract','food'),'drilling':('extract','oil'),'oreworks':('extract','ore'),'terminal':('link',''),'port':('link',''),'depot':('warehouse',''),'dock':('industry','standard'),'bureau':('link',''),'institute':('industry','standard')}
class Controlled(VerticalGame):
    def options_facilities(self,i,e,r):
        if i!=0 or r!=1 or not self.fixture_package:return []
        return [(a,k,d) for a,k,d in super().options_facilities(i,e,r) if a.target==self.fixture_target and a.item==self.fixture_item]
def run(job):
    seed,item,package=job;topo='island' if item in ('port','dock') else 'continental'
    c=minimal_config(seed,2,3,topo,True,roles=('industrial','expansion'),fixed=True,rounds=18,slots=1)
    w=make_hex_world(c)
    # Same explicit industrial fixture in both arms; paid projects are not gifted.
    own=E.owner_sites(w,0);target=next((t for t in own if t.coast and any(w.edges[E.pair(t.id,j)][0]=='sea' for j in w.adj[t.id])),own[0]) if topo=='island' else own[0]
    target.population=3.;target.factories=2;target.pending=0;target.recipes={'standard':2};target.link=1;target.warehouse=1
    for p in GOODS:target.geology[p]=max(2.5,target.geology[p]);target.extraction[p]=.6
    w.nations[0].gold=20.
    ru=rules('G',all_known=True,bundles=True,composition=True,institute_service=True,prune_facilities=True)
    s=Controlled(c,w,ru,trace=True)
    kind,p=FAMILY_ANCHOR[item]
    s.fixture_package=package;s.fixture_target=target.id;s.fixture_item=item+"|"+kind+"|"+p
    if package:s.manual[0,1]=[dict(kind='facility',item=item+'|'+kind+'|'+p,target=target.id,card=BY[item].name)]
    else:s.manual[0,1]=[dict(kind=kind,item=p,target=target.id,card=None)]
    h,s,cr=run_reference(c,w,s)
    # actual first-phase starts, no fabricated choice success.
    trace=next(x for x in s.traces if x[0]==1 and x[1]==0)
    started=any(x[0]=='facility' and x[1]==target.id for x in trace[3]) if package else any(x[0]==kind and x[1]==target.id for x in trace[2]+trace[3]+trace[4])
    completion=any(i==0 and j==target.id and facility_item(f)==item for r,i,j,f,total in s.facility_trace)
    return dict(seed=seed,map=topo,mode=item+('_bundle' if package else '_ordinary'),shock='none',rounds=18,crisis=False,package=package,started=int(started),completion=int(completion),score=h[-1]['scores'][0],power=mean(x['powers'][0] for x in h),readiness=mean(x['operational'][0] for x in h),final_asset=int(item in s.installations[target.id]),extra_raw=sum(s.asset_effect[x] for x in ('irrigation','drilling','oreworks')),extra_freight=s.asset_effect['extra_freight_used'],kit_savings=s.asset_effect['kit_savings'],extra_storage=s.asset_effect['extra_raw_stored'],bureau=s.asset_effect['bureau'],institute=s.asset_effect['institute_accelerated'])
if __name__=='__main__':
    jobs=list(cart(range(3),FAMILY_ANCHOR,(False,True)))
    with ProcessPoolExecutor(max_workers=6) as p:rows=list(p.map(run,jobs))
    write('controlled',rows);print('controlled',len(rows),flush=True)
