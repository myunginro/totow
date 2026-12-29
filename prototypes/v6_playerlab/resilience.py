"""Paired shock and equal-count role-specific expertise experiments."""
from play import *
from itertools import product
from concurrent.futures import ProcessPoolExecutor
ROLE={'industrial':{0,1,8},'commercial':{1,11,12},'fortress':{0,6,7},'maneuver':{0,1,9},'expansion':{2,6,10}}
class Game(Hybrid):
    def __init__(self,c,w,ru,shock,asym):
        super().__init__(c,w,ru,shock)
        if asym:
            for i,role in enumerate(c.roles):
                k=set(ROLE[role])
                if 11 in k and not any(t.coast for t in E.owner_sites(w,i)):k.remove(11);k.add(6)
                self.known[i]=k
        self.metrics={}
    def logistics_service(self,e,r):
        super().logistics_service(e,r)
        d=e['by'][0]
        self.metrics[r]=dict(oil_short=d['short']['oil'],imports=sum(d['imports'].values()),equipment=sum(sum(self.bins[t.id].values()) for t in self.w.sites if t.owner==0),factory=sum(t.factories*E.condition(t) for t in self.w.sites if t.owner==0))
def run(job):
    seed,scenario,mode,asym,shock=job
    _,actors,width,topo,dev,roles,event=SCENARIO[scenario]
    if scenario=='frontier':event='damage'
    c=minimal_config(seed,actors,width,topo,dev,roles,fixed=True,rounds=24)
    s=Game(c,make_hex_world(c),MODE[mode],event if shock else 'none',asym)
    h,s,_=run_reference(c,s.w,s)
    mid=[x for x in h if 9<=x['round']<=14];late=[x for x in h if x['round']>=15]
    st=s.offer_stats[0];ph=max(1,st['phases']);mixes=[Counter({k:sum(g.recipe_output.get(k,0.) for g in s.last['groups'].values() if g.key[0]==i) for k in E.recipes(s.w.rules)}) for i in range(actors)]
    return dict(seed=seed,scenario=scenario,mode=mode,asym=int(asym),shock=int(shock),score=h[-1]['scores'][0],pre_score=h[7]['scores'][0],mid_power=mean(x['powers'][0] for x in mid),late_power=mean(x['powers'][0] for x in late),mid_readiness=mean(x['operational'][0] for x in mid),late_readiness=mean(x['operational'][0] for x in late),**{'mid_'+k:mean(s.metrics[x['round']][k] for x in mid) for k in ('imports','oil_short','equipment','factory')},assets=sum(len(s.installations[t.id]) for t in s.w.sites if t.owner==0),dud=st['dead_phase']/ph,rd=s.stats_by[0]['rd_completed'],recipe_diversity=difference(mixes),asset_diversity=difference([Counter(k for t in s.w.sites if t.owner==i for k in s.installations[t.id]) for i in range(actors)]),will=h[-1]['will'][0],sites=h[-1]['sites'][0],cap_violation=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit),stock_violation=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS))
def write_csv(name,rows):
    with open(ROOT/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
if __name__=='__main__':
    jobs=list(product(range(37,40),SCENARIO,MODE,(False,True),(False,True)))
    with ProcessPoolExecutor(max_workers=6) as p:rows=list(p.map(run,jobs))
    write_csv('resilience_raw.csv',rows)
    pairs=[]
    for seed,scenario,mode,asym in product(range(37,40),SCENARIO,MODE,(False,True)):
        a,b=[r for r in rows if (r['seed'],r['scenario'],r['mode'],r['asym'])==(seed,scenario,mode,int(asym))]
        assert a['shock']==0 and b['shock']==1 and abs(a['pre_score']-b['pre_score'])<1e-7
        pairs.append(dict(seed=seed,scenario=scenario,mode=mode,asym=int(asym),**{k:b[k]-a[k] for k in ['score','mid_power','late_power','mid_readiness','late_readiness','mid_imports','mid_oil_short','mid_equipment','mid_factory','dud','assets','will','sites']}))
    write_csv('resilience_pairs.csv',pairs)
    group=[]
    for scenario,mode,asym in product(SCENARIO,MODE,(0,1)):
        rs=[r for r in pairs if (r['scenario'],r['mode'],r['asym'])==(scenario,mode,asym)]
        group.append(dict(scenario=scenario,mode=mode,asym=asym,n=len(rs),**{k:mean(r[k] for r in rs) for k in rs[0] if k not in ('seed','scenario','mode','asym')}))
    write_csv('resilience_summary.csv',group)
    print('campaigns',len(rows),'pairs',len(pairs),'capacity residual',max(r['cap_violation'] for r in rows),'stock residual',max(r['stock_violation'] for r in rows))
