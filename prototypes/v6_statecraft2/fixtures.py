"""Controlled economic and bargaining choices on the same ledger as campaigns."""
from coupled import *
from random import Random
# Existing Network helper without collision with this module name.
import importlib.util
spec=importlib.util.spec_from_file_location('old_state_fixtures',Path(__file__).resolve().parents[1]/'v6_statecraft'/'fixtures.py')
prev=importlib.util.module_from_spec(spec);spec.loader.exec_module(prev)
Network=prev.Network

def broker_case(job):
    seed,carrier,project,bypass,shock,fee=job
    rng=Random(seed);c=CoupledConfig(actors=4,width=3,frontier=True,carrier=carrier,fee=fee,foreign='none',assets='old')
    w=E.make_world(erules(c));s=Coupled(c,w);s.transit.update({E.pair(a,b):99 for a,b in ((0,1),(1,2),(2,3),(0,3))})
    gold=[50.,10.,10.,10.];gold[1]-=3.;bank=10.;demand=delivered=0.;outage=0.
    for r in range(1,13):
        cap=3. if project=='route' else 1.2
        if shock and 5<=r<=8:cap=0.
        net=Network([(2,1,cap),(1,0,cap),(3,0,1.1),(2,0,2.8 if bypass else 0.)])
        groups={(i,0):E.Group((i,0),[]) for i in range(4)}
        groups[0,0].demand['oil']=3.5+rng.uniform(-.25,.25);groups[2,0].supply['oil']=4.+rng.uniform(-.25,.25);groups[3,0].supply['oil']=1.5
        s.market(w,r,groups,net,list(groups),gold,True)
        d=groups[0,0].got['oil'];delivered+=d;demand+=groups[0,0].demand['oil']
        if 5<=r<=8:outage+=d
        if project=='industry':
            income=min(bank,.35);bank-=income;gold[1]+=income
        assert abs(sum(gold)+bank-87)<1e-6
    return dict(seed=seed,carrier=carrier,project=project,bypass=bypass,shock=shock,fee=fee,volume=delivered,fulfillment=delivered/demand,
        disruption=outage,broker_cash=gold[1],buyer_cash=gold[0],broker_receipts=s.leg_revenue[1],broker_service=s.carrier_by[1])

class Investment(Coupled):
    def __init__(self,c,w,choice,site,shock):
        super().__init__(c,w);self.choice=choice;self.foreign_site=site;self.shock=shock;self.units=[];self.sync_forces()
    def options(self,i,e,r):
        if i!=0:return []
        cap=self.w.nations[i].capital
        if r==1:
            if self.choice=='industry':return [Action(99,2.6,.9,'industry',cap,'standard')]
            if self.choice=='domestic':return [Action(99,2.6,.9,'extract',cap,'oil')]
            return [Action(99,2.6,.9,'foreign-right',self.foreign_site,self.choice)]
        return []
    def tick(self,r):
        super().tick(r)
        k=E.pair(self.w.nations[0].capital,self.foreign_site)
        if self.shock and 5<=r<=9:self.w.cut.add(k)
        else:self.w.cut.discard(k)

def investment_case(job):
    seed,choice,scarce,shock,host_rich,*extra=job
    length=extra[0] if extra else 9
    c=CoupledConfig(actors=3,width=3,frontier=True,seed=seed,geography='strip',rounds=14,war=False,pact=False,commerce='regional',
        expertise='none',investment='none',assets='old',carrier='legs',foreign='offtake',activation='each',services='old',license_length=length)
    w=E.make_world(erules(c))
    cap=w.nations[0].capital;host=w.nations[1].capital;alt=w.nations[2].capital
    # Explicit isolated market links; all other actors are held fixed. Resource
    # geography differences are known and matched across choices.
    w.edges={k:v for k,v in w.edges.items() if w.sites[k[0]].owner==w.sites[k[1]].owner}
    for a,b,capcity in ((cap,host,2.5),(cap,alt,.7)):
        w.edges[E.pair(a,b)]=('sea',capcity);w.sites[a].coast=True;w.sites[b].coast=True
    w.adj=defaultdict(list)
    for a,b in w.edges:w.adj[a].append(b);w.adj[b].append(a)
    for t in w.sites:
        t.stock=E.vec();t.geology['food']=3.;t.geology['ore']=2.6
        t.geology['oil']=(.18 if scarce else 1.8) if t.owner==0 else ((4. if host_rich else 1.8) if t.id==host else .3)
        t.extraction={p:.65 for p in GOODS};t.extraction['oil']=.45
        t.factories=0;t.recipes={};t.link=1
    for i,n in enumerate(w.nations):n.gold+=7
    w.sites[cap].factories=4;w.sites[cap].recipes={'motor':4}
    w.sites[host].factories=1;w.sites[host].recipes={'standard':1}
    s=Investment(c,w,choice,host,shock);h,s=run_coupled(c,w,s)
    return dict(seed=seed,choice=choice,scarce=scarce,shock=shock,host_rich=host_rich,length=length,
      investor_score=h[-1]['scores'][0],host_score=h[-1]['scores'][1],investor_output=sum(t['powers'][0] for t in h),
      host_output=sum(t['powers'][1] for t in h),investor_cash=h[-1]['gold'][0],host_cash=h[-1]['gold'][1],
      extracted=w.sites[host].extraction['oil'],rights=s.stats['right_delivered'],promised=s.stats['right_entitled'],
      royalty=s.stats['royalty_paid'],accepted=s.stats['foreign_started'],refused=s.stats['foreign_refused'])

def terms_case(job):
    seed,kind,will,host_will,available,model=job
    c=CoupledConfig(actors=2,width=3,frontier=True,seed=seed,rounds=12,geography='hex',commerce='regional',
        objectives='specific',settlements=model,foreign='none',assets='old',will_model='contextual',pact=True)
    w=make_hex_world(c);s=Coupled(c,w)
    # explicit contiguous site and claims, currently controlled by defender;
    # fixture can force a single direct maritime route for resource access.
    site=w.nations[1].capital;target=w.sites[site];cap=w.nations[0].capital
    for t in w.sites:
        t.geology['oil']=3. if t.owner==1 and available else .1
        if t.owner==0:t.extraction['oil']=.1
    target.coast=True;w.sites[cap].coast=True
    k=E.pair(cap,site)
    if k not in w.edges:w.edges[k]=('sea',2.);w.adj[cap].append(site);w.adj[site].append(cap)
    s.will=[will,host_will];s.last_war=[1,1];w.hostile[0,1]=4
    g=Goal(0,1,site,kind,1);s.goals[0,1]=g;s.goals[1,0]=Goal(1,0,site,'defense',1,1.,0.,1.)
    # Control: both sides have ongoing objectives. Term mechanism compares
    # continuation value to willingness; no unilateral forced settlement.
    for i in (0,1):
        u=s.alive(i)[0];u.objective=site if i==0 else cap
    e=E.economic(w,5,False,s)
    e['by'][0]['ready']=.8;e['by'][1]['ready']=.8
    before=sum(n.gold for n in w.nations)
    s.negotiate(5,e)
    assert abs(sum(n.gold for n in w.nations)-before)<1e-6
    accept=s.pact_active(0,1,5)
    if accept:
        for r in range(5,10):
            s.tick(r);E.economic(w,r,True,s)
    return dict(seed=seed,kind=kind,will=will,host_will=host_will,available=available,model=model,
      accept=int(accept),access_terms=s.stats['access_terms'],delivered=s.stats['right_delivered'],offered=s.stats['term_offers'],refused=s.stats['term_refused'])

def asset_case(job):
    seed,asset,topology,variant=job
    c=CoupledConfig(actors=2,width=3,frontier=True,seed=seed,geography='hex',topology=topology,
        foreign='none',assets=variant,expertise='none',will_model='none')
    w=make_hex_world(c);s=Coupled(c,w)
    t=w.sites[w.nations[1].capital];i=0;other=w.nations[i].capital
    # Fixed local enhancements so denial of the targeted asset is observable.
    t.factories=4;t.recipes={'standard':4};t.link=2;t.extraction={p:1. for p in GOODS};t.geology={p:3. for p in GOODS}
    if topology=='island':
        k=E.pair(t.id,other);t.coast=True;w.sites[other].coast=True
        if k not in w.edges:w.adj[t.id].append(other);w.adj[other].append(t.id)
        w.edges[k]=('sea',2.)
    base=E.economic(w,1,False,s)
    s.footholds[i,t.id]={s.asset_cells[t.id][asset]}
    with s.economic_access():post=E.economic(w,1,False,s)
    restored=E.economic(w,1,False,s)
    assert base['raw']==restored['raw'] and t.extraction['oil']==1. and t.owner==1
    return dict(seed=seed,asset=asset,topology=topology,variant=variant,oil_lost=base['raw']['oil']-post['raw']['oil'],
       ore_lost=base['raw']['ore']-post['raw']['ore'],food_lost=base['raw']['food']-post['raw']['food'],
       output_lost=base['by'][1]['power']-post['by'][1]['power'],capacity_lost=sum(base['edge_limit'].values())-sum(post['edge_limit'].values()),
       trade_lost=base['trade']-post['trade'],owner=t.owner)

def maritime_case(job):
    seed,bypass,state,asset=job
    c=CoupledConfig(actors=3,width=3,frontier=True,seed=seed,geography='hex',topology='island',
        foreign='none',assets=asset,will_model='none',expertise='none')
    w=make_hex_world(c);s=Coupled(c,w);s.units=[];s.sync_forces()
    cap,source,alternate=[n.capital for n in w.nations]
    # Isolate international connections to two actual sea lanes; domestic
    # geography stays intact. No abstract global blockade flag.
    w.edges={k:v for k,v in w.edges.items() if w.sites[k[0]].owner==w.sites[k[1]].owner and v[0]=='land'}
    w.edges[E.pair(cap,source)]=('sea',3.)
    if bypass:w.edges[E.pair(cap,alternate)]=('sea',1.7)
    w.adj=defaultdict(list)
    for a,b in w.edges:w.adj[a].append(b);w.adj[b].append(a)
    for t in w.sites:
        t.stock=E.vec();t.coast=t.id in (cap,source,alternate);t.link=1;t.factories=0;t.recipes={}
        t.geology={'food':3.,'ore':3.,'oil':.04 if t.owner==0 else 3.3 if t.id in (source,alternate) else .15}
        t.extraction={p:.75 for p in GOODS}
    w.sites[cap].factories=5;w.sites[cap].recipes={'motor':5}
    for n in w.nations:n.gold+=20
    if state=='port-held':s.footholds[0,source]={s.asset_cells[source]['port']}
    if state=='sea-denied':w.edge_factor[E.pair(cap,source)]=.20
    with s.economic_access():e=E.economic(w,1,False,s)
    return dict(seed=seed,bypass=bypass,state=state,asset=asset,oil_import=e['by'][0]['imports']['oil'],
        output=e['by'][0]['power'],short=e['by'][0]['short']['oil'],trade=e['trade'],edge_capacity=e['edge_limit'].get(E.pair(e['keys'][cap],e['keys'][source]),0.))
def main():
    alljobs=[
        ('broker',broker_case,list(product(range(9300,9308),('source','legs','tariff'),('route','industry'),(False,True),(False,True),(.04,.12,.25))),['carrier','project','bypass','shock','fee']),
        ('investment',investment_case,list(product(range(9400,9408),('industry','domestic','royalty','offtake'),(False,True),(False,True),(False,True),(9,15))),['choice','scarce','shock','host_rich','length']),
        ('terms',terms_case,list(product(range(9500,9506),('territory','access'),(.25,.50,.75),(.25,.75),(False,True),('old','terms'))),['kind','will','host_will','available','model']),
        ('asset',asset_case,list(product(range(9600,9608),('industry','oil','ore','food','link','port'),('continental','island'),('old','cells'))),['asset','topology','variant']),
        ('maritime',maritime_case,list(product(range(9900,9908),(False,True),('open','port-held','sea-denied'),('old','cells'))),['bypass','state','asset'])]
    for name,func,jobs,keys in alljobs:
        with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(func,jobs,chunksize=4))
        write(name+'_raw.csv',rows);summarize(rows,keys,name+'_summary.csv');print(name,len(rows),flush=True)
if __name__=='__main__':main()
