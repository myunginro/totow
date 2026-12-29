"""Distinguish contract target identity from same-site project exclusion keys."""
from play import *
from itertools import product
from concurrent.futures import ProcessPoolExecutor
class ContractGame(Hybrid):
    def variants(self,i,raw,e,r,eligible):
        ru=self.rule(i)
        if ru.lifecycle not in ('J','V') or ru.lifecycle=='V' and ru.offer_hand!=1:
            return super().variants(i,raw,e,r,eligible)
        offers=self.offer_hand[i];self.offer_hand[i]=[]
        try:base=super().variants(i,raw,e,r,eligible)
        finally:self.offer_hand[i]=offers
        out=list(base);seen=set()
        for a,k,rd in base:
            if rd or k!=-1 and not (ru.lifecycle=='J' and k>=0 and CAT[k].kind=='industry'):continue
            if a.kind=='facility':continue
            for j in offers:
                if not self.offer_match(i,j,a):continue
                b=self.adjust(i,j,a)
                if b.cost>=a.cost-EPS and b.cash>=a.cash-EPS and self.duration(b,ru,False,code(j))>=self.duration(a,ru,False,k):continue
                key=(a.kind,a.item,a.target,a.unit,j)
                if key in seen:continue
                seen.add(key);out.append((b,code(j),False))
        return out
def run(job):
    seed,map_name,mode,fixed=job
    actors,width,topo,dev=MAPS[map_name]
    c=minimal_config(seed,actors,width,topo,dev,tuple(ROLES[(seed+i)%len(ROLES)] for i in range(actors)),fixed=True,rounds=24)
    s=(ContractGame if fixed else Hybrid)(c,make_hex_world(c),MODE[mode]);h,s,_=run_reference(c,s.w,s)
    st=sum(s.offer_stats,Counter());ph=st['phases']
    return dict(seed=seed,map=map_name,mode=mode,corrected=int(fixed),score=mean(h[-1]['scores']),power=mean(mean(x['powers']) for x in h),readiness=mean(mean(x['operational']) for x in h),dead=st['dead_phase']/ph,options=st['actions']/ph,assets=sum(s.paid_assets.values())/actors,capacity_error=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit),stock_error=max(abs(s.manufactured[p]-s.consumed[p]-s.discarded[p]-sum(b[p] for b in s.bins.values())) for p in PRODUCTS))
def fixture(mode,cls,offer):
    c=minimal_config(34,4,4,'corridor',True,('industrial','fortress','maneuver','commercial'),fixed=True,rounds=22)
    s=cls(c,make_hex_world(c),MODE[mode])
    s.tick(1);e=E.economic(s.w,1,False,s);raw=s.raw(0,e,1)
    s.offer_hand[0]=[offer];v=s.variants(0,raw,e,1,s.known[0])
    expected={(a.target,a.item) for a in raw if a.kind=='extract' and s.offer_match(0,offer,a)}
    got={(a.target,a.item) for a,k,rd in v if a.kind=='extract' and k==code(offer)}
    return expected,got
def main():
    for mode in ('J','H'):
        for offer in (3,8):
            expected,old=fixture(mode,Hybrid,offer);_,new=fixture(mode,ContractGame,offer)
            assert expected==new and expected
            print(mode,OFFERS[offer].name,'eligible',len(expected),'old',len(old),'new',len(new),flush=True)
    jobs=list(product(range(40,44),('developed','maritime'),('J','H'),(False,True)))
    with ProcessPoolExecutor(max_workers=6) as p:rows=list(p.map(run,jobs))
    for name,data in [('contract_raw.csv',rows),('contract_summary.csv',[dict(mode=m,corrected=f,n=sum(1 for r in rows if r['mode']==m and r['corrected']==f),**{k:mean(r[k] for r in rows if r['mode']==m and r['corrected']==f) for k in rows[0] if k not in ('mode','corrected','map','seed')}) for m,f in product(('J','H'),(0,1))])]:
        with open(ROOT/name,'w',newline='') as f:w=csv.DictWriter(f,fieldnames=list(data[0]));w.writeheader();w.writerows(data)
    print(len(rows),'campaigns')
if __name__=='__main__':main()
