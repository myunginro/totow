"""Replace existing institutional readiness/coordination, not add a bonus layer."""
from experiments import *

DOMAIN={'military':'land','civil':'civic','commercial':'commercial','logistics':'commercial'}
@dataclass(frozen=True)
class EmbeddedConfig(NetworkConfig):
    authority:str='legacy'

class Embedded(Networks):
    def __init__(self,c,w):
        super().__init__(c,w);self.authority={};self.authority_offers={}
    def availability(self,i,domain,hub):
        k=DOMAIN[domain]
        # Previous applied checkpoint's organization, recheck current
        # ownership, damage and controlled physical connectivity.
        values=[]
        for (j,sid,a),v in self.potential.items():
            if i!=j or a!=k or v<=EPS:continue
            t=self.w.sites[sid]
            if t.owner!=i or not self.usable(t):continue
            if sid!=hub and not owned_path(self.w,i,hub,sid):continue
            values.append(v*self.usable(t))
        return min(1.,max(values,default=0.)/(.55*SCALE[k]))
    def institution_ready(self,i,domain,r):
        if not super().institution_ready(i,domain,r):return False
        if self.c.authority=='legacy':return True
        hub=self.institutions[i,domain][0]
        if self.usable(self.w.sites[hub],'industry')<=.25:return False
        return self.authority.get((i,domain),'delegated')=='public' or self.availability(i,domain,hub)>=.35
    def efficiency(self,i,domain,e,r):
        if self.c.authority=='legacy':return super().efficiency(i,domain,e,r)
        if not self.institution_ready(i,domain,r):return 0.
        hub=self.institutions[i,domain][0]
        a=.65 if self.authority.get((i,domain))=='public' else self.availability(i,domain,hub)
        return (.08+.20*a)*min(1.,.5+.10*self.evidence[i,domain])
    def legal_options(self,i,e,r):
        out=super().legal_options(i,e,r)
        if self.c.authority=='legacy':return out
        result=[]
        for x in out:
            if x.kind=='academy':
                mode=self.c.authority
                if mode=='choice':mode='delegated' if self.availability(i,x.item,x.target)>=.55 else 'public'
                self.authority_offers[i,x.item]=mode
                if mode=='public':x=replace(x,cost=x.cost+.5,cash=x.cash+.4)
            result.append(x)
        return result
    def resolve_orders(self,e,r):
        before=set(self.institutions)
        ret=super().resolve_orders(e,r)
        for k in set(self.institutions)-before:
            mode=self.authority_offers.get(k,'legacy')
            self.authority[k]=mode;self.net_stats['built_'+mode]+=1
        return ret

def campaign_embedded(job):
    seed,a,width,topology,variant=job
    mode,interest=variant
    c=EmbeddedConfig(**vars(config(seed,a,width,topology,interest=interest,support_mode='none')),authority=mode)
    w=make_hex_world(c);s=Embedded(c,w);h,s=run(c,w,s);x=s.stats;n=s.net_stats
    return dict(seed=seed,actors=a,width=width,topology=topology,authority=mode,interest=interest,
        score=mean(h[-1]['scores']),output=mean(mean(z['powers']) for z in h),trade=mean(z['trade']/a for z in h),
        battles=x['battles'],captures=x['captures'],arrivals=x['queue_arrived'],projects=x['academy_projects'],
        training=x['training_days_saved'],admin=x['admin_days_saved'],commercial=x['commercial_saved'],logistics=x['logistics_saved'],
        delegated=n['built_delegated'],public=n['built_public'],legacy=n['built_legacy'])
def main():
    jobs=list(product(range(8),[(3,3,'continental'),(4,4,'corridor'),(6,3,'island')],[(x,i) for x in ('legacy','delegated','public','choice') for i in (False,True)]))
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(campaign_embedded,[(seed,*m,v) for seed,m,v in jobs],chunksize=2))
    write('embedded_raw.csv',rows);summarize(rows,['authority','interest'],'embedded_summary.csv')
    print('embedded',len(rows),flush=True)
if __name__=='__main__':main()
