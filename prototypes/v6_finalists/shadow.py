"""Non-mutating one-checkpoint shadow probes: ordinary anchor vs feature.
Not paid construction, no simulated score gain from hypothetical assets.
"""
from finalists import *
from copy import deepcopy
def snapshot(s,r):
    with s.economic_access(False):return E.economic(s.w,r,False,s)
def probe(s,i,a,r,feature):
    t=s.w.sites[a.target];item=facility_item(a.item);b=anchor(a.item)
    saved=deepcopy(vars(t));was=s.operating.copy()
    try:
        if b:
            kind,p=b
            if kind=='extract':t.extraction[p]=min(1.,t.extraction[p]+.30)
            if kind=='link':t.link+=1
            if kind=='warehouse':t.warehouse+=1
            if kind=='industry':t.factories+=1;t.recipes[p]=t.recipes.get(p,0)+1
        if feature:s.operating.add((t.id,item))
        e=snapshot(s,r);d=e['by'][i]
        price=s.make_cost(i,t,KITS_FOR[item],e) if item in KITS_FOR and t.id in e['keys'] else 0.
        return dict(power=d['power'],food=d['food'],short=sum(d['short'].values()),oil_short=d['short']['oil'],food_short=d['short']['food'],ore_short=d['short']['ore'],oil_prod=d['prod']['oil'],food_prod=d['prod']['food'],ore_prod=d['prod']['ore'],imports=sum(d['imports'].values()),exports=sum(d['exports'].values()),stock=sum(e['stock_after'].values()),waste=sum(e['waste'].values()),route_used=sum(e['edge_used'].values()),price=price)
    finally:
        vars(t).clear();vars(t).update(saved);s.operating=was
def case(seed,name):
    n,width,topo,developed=SCENARIOS[name];c=minimal_config(seed,n,width,topo,developed,tuple(ROLES[(seed+i)%len(ROLES)] for i in range(n)),fixed=True,rounds=22)
    s=Finalist(c,make_hex_world(c),replace(MODES['open'],composition=True),name,'physical')
    s.tick(1);e=snapshot(s,1)
    before=deepcopy([(t.id,t.stock,t.extraction,t.factories,t.warehouse,t.link,t.damage) for t in s.w.sites]);gold=[n.gold for n in s.w.nations];know=[set(x) for x in s.known]
    rows=[]
    for i in range(n):
        groups=defaultdict(list)
        for a,k,_ in s.options_facilities(i,e,1):groups[facility_item(a.item)].append(a)
        for item,opts in groups.items():
            # Test the planner's strongest forecast for each design; include
            # zero service estimates so the test is not selection-on-success.
            a=max(opts,key=lambda a:(s.details[i,a.target,a.item][0],-a.target))
            v,qty,why=s.details[i,a.target,a.item]
            base=probe(s,i,a,1,False);feat=probe(s,i,a,1,True)
            rows.append(dict(seed=seed,map=name,actor=i,item=item,site=a.target,bundle=int(bool(anchor(a.item))),forecast=v,qty=qty,reason=why,**{k:feat[k]-base[k] for k in base},**{'base_'+k:base[k] for k in base}))
    assert before==[(t.id,t.stock,t.extraction,t.factories,t.warehouse,t.link,t.damage) for t in s.w.sites]
    assert gold==[n.gold for n in s.w.nations] and know==s.known and not s.operating
    return rows
def main():
    rows=[]
    for s,n in product(range(271,274),('developed','corridor','import')):rows+=case(s,n)
    save('shadow_probes.csv',rows)
    print('shadow',len(rows),'non-mutating probes')
if __name__=='__main__':main()
