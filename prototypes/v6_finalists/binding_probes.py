"""Strong controlled causal fixtures for physical services.
The initial resource endowment is deliberately synthetic. No actual player
order or knowledge granted; shadow output only. Full campaigns separate.
"""
from shadow import *
def fixture(seed,name):
    n,width,topo,developed=SCENARIOS[name]
    c=minimal_config(seed,n,width,topo,developed,tuple(ROLES[(seed+i)%len(ROLES)] for i in range(n)),fixed=True,rounds=22)
    s=Finalist(c,make_hex_world(c),replace(MODES['open'],composition=True),name,'physical')
    s.tick(1)
    return s
def clear(s,p):
    for t in s.w.sites:
        t.geology[p]=0.;t.extraction[p]=0.;t.stock[p]=0.
def configure_factory(t):
    t.population=5.;t.factories=3;t.pending=0;t.recipes={'standard':3};t.damage=0;t.disruption=0;t.will=1.
def pair_probe(seed,kind):
    s=fixture(seed,'developed' if kind!='port' else 'maritime')
    c,w=s.c,s.w
    # Avoid external supply in extraction/freight tests, except port import.
    clear(s,'oil')
    if kind=='drilling':
        t=w.sites[w.nations[0].capital];configure_factory(t);t.geology['oil']=1.;t.extraction['oil']=.6
        a=Action(0,3.,.9,'facility',t.id,'drilling')
    else:
        # Same connection, one fuel producer and one major consumer; the
        # network must actually cross the edge, not a same-region pool.
        peers=[]
        for k,(domain,_) in w.edges.items():
            x,y=(w.sites[j] for j in k)
            if not E.active(x) or not E.active(y) or x.region==y.region:continue
            if kind=='terminal' and domain=='land' and x.owner==y.owner==0:peers.append(k)
            if kind=='port' and domain=='sea' and x.owner!=y.owner and 0 in (x.owner,y.owner):peers.append(k)
        if not peers:return None
        a0,b0=peers[0];a0,b0=(a0,b0) if w.sites[a0].owner==0 else (b0,a0)
        target=w.sites[a0];source=w.sites[b0]
        if kind=='terminal' and target.region==w.sites[w.nations[0].capital].region:pass
        configure_factory(target);target.link=1;source.link=1
        source.geology['oil']=9.;source.extraction['oil']=1.;source.will=1.;source.population=2.;source.factories=0;source.pending=0;source.recipes={}
        w.nations[0].gold=30.
        # Keep only the actual connection between source and destination
        # regions; preserve flows within regions.
        for k in w.edges:
            x,y=(w.sites[j] for j in k)
            if x.region!=y.region and k!=E.pair(a0,b0) and (x.region in (target.region,source.region) or y.region in (target.region,source.region)):
                w.cut.add(k)
        w.edge_factor[E.pair(a0,b0)]=.20
        t=target
        a=Action(0,3.,.9,'facility',t.id,kind)
    baseline=probe(s,0,a,1,False);feature=probe(s,0,a,1,True)
    # A complete cut is not repaired by a terminal.
    cut=dict()
    if kind!='drilling':
        w.cut.add(E.pair(a0,b0));u=probe(s,0,a,1,False);v=probe(s,0,a,1,True)
        cut={f'cut_{k}':v[k]-u[k] for k in u}
    return dict(seed=seed,item=kind,site=t.id,**{k:feature[k]-baseline[k] for k in baseline},**{'base_'+k:baseline[k] for k in baseline},**cut)

def depot(seed,feature):
    s=fixture(seed,'developed');t=s.w.sites[s.w.nations[0].capital]
    configure_factory(t);clear(s,'oil');t.warehouse=1;t.geology['oil']=12.;t.extraction['oil']=1.
    if feature:s.operating.add((t.id,'depot'))
    with s.economic_access(True):E.economic(s.w,1,True,s)
    held=t.stock['oil']
    t.extraction['oil']=0.
    with s.economic_access(True):e=E.economic(s.w,2,True,s)
    return dict(seed=seed,feature=int(feature),held=held,short=e['by'][0]['short']['oil'],power=e['by'][0]['power'],remaining=t.stock['oil'])

def kits(seed,feature):
    s=fixture(seed,'developed');t=s.w.sites[s.w.nations[0].capital];configure_factory(t);t.warehouse=1
    # Actual paid manufacturing at the same powered site with limited ledger.
    e=snapshot(s,1);s.production_limit=s.limit_sites(0,e)
    s.production_limit={t.id:s.production_limit.get(t.id,0.)}
    if feature:s.operating.add((t.id,'assembly'))
    wallet=Wallet(dict(heavy=0.,light=1.0,naval=0.,agrarian=0.,civil=0.,rd=0.,flex=0.))
    orders=[];paid=s.plan_manufacturing(0,e,1,wallet,1.,Counter(),orders)
    arms=sum(q for j,p,q,cost in orders if p=='arms')
    return dict(seed=seed,feature=int(feature),paid=paid,arms=arms,throughput=s.limit_sites(0,e)[t.id],remaining=sum(wallet.left.values()))
if __name__=='__main__':
    rows=[]
    for seed,item in product(range(301,306),('drilling','terminal','port')):
        r=pair_probe(seed,item)
        if r:rows.append(r)
    # unify keys for drilling, which has no cut comparator
    keys=sorted(set().union(*(r.keys() for r in rows)))
    save('binding_probes.csv',[{k:r.get(k,'') for k in keys} for r in rows])
    save('depot_probe.csv',[depot(s,f) for s,f in product(range(301,306),(False,True))])
    save('kit_probe.csv',[kits(s,f) for s,f in product(range(301,306),(False,True))])
    print('binding',len(rows),'shadow pairs + 20 depot/kit cases')
