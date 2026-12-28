"""Materially matched route loss versus a deliberately initiated sanction.
Actual shipments and paid sanction order; no simulated combat details."""
from experiments import *

class Relationship(Networks):
    def __init__(self,c,w,trigger,alternate):
        super().__init__(c,w);self.trigger=trigger;self.alternate=alternate;self.probes=[]
        self.units=[];self.sync_forces()
        caps=[n.capital for n in w.nations];self.first=E.pair(caps[0],caps[1]);self.second=E.pair(caps[0],caps[2])
    def tick(self,r):
        super().tick(r)
        if 6<=r<=10:self.w.cut.add(self.first)
        else:self.w.cut.discard(self.first)
        if r<8 or not self.alternate:self.w.cut.add(self.second)
        else:self.w.cut.discard(self.second)
    def legal_options(self,i,e,r):
        if i==0 and r==5 and self.trigger=='sanction':
            return [Action(99,1.2,.3,'sanction',1)]
        return []
    def observe(self,e,r):
        super().observe(e,r);cap=self.w.nations[0].capital
        a=Action(4.,2.,.8,'link',cap)
        cand=self.candidates(0,a,r)
        self.probes.append(dict(r=r,first=self.trade_with(0,1),second=self.trade_with(0,2),
            output=e['by'][0]['power'],base=sum(v for (i,_,k),v in self.potential.items() if i==0 and k=='commercial'),
            estate=max((z[0] for z in cand if z[3]=='estate'),default=0.),public=max((z[0] for z in cand if z[3]=='public'),default=0.),
            withdrawn=int(0 in self.withdrawn)))

def fixture(job):
    seed,basis,trigger,alternate,public,cooperation=job
    c=config(seed,3,3,'island',rounds=14,frontier=False,war=False,pact=False,knowledge='basic',
        expertise='none',investment='none',foreign='none',basis=basis,public_bridge=public,
        support_mode='automatic',cooperation=cooperation)
    w=make_hex_world(c);caps=[n.capital for n in w.nations]
    w.edges={k:v for k,v in w.edges.items() if not (w.sites[k[0]].owner>=0 and w.sites[k[1]].owner>=0 and w.sites[k[0]].owner!=w.sites[k[1]].owner)}
    for j in (1,2):w.edges[E.pair(caps[0],caps[j])]=('sea',3.)
    w.adj=defaultdict(list)
    for a,b in w.edges:w.adj[a].append(b);w.adj[b].append(a)
    for t in w.sites:
        t.geology={'food':3.,'ore':3.,'oil':0.}
        t.extraction={p:.8 for p in GOODS};t.stock=E.vec();t.factories=0;t.recipes={};t.warehouse=0;t.link=1
    for j in (1,2):w.sites[caps[j]].geology['oil']=6.
    for cap in caps:w.sites[cap].coast=True;w.sites[cap].link=2
    w.sites[caps[0]].factories=4;w.sites[caps[0]].recipes={'motor':4}
    for n in w.nations:n.gold+=22
    s=Relationship(c,w,trigger,alternate)
    if public:s.institutions[0,'commercial']=(caps[0],1)
    h,s=run(c,w,s)
    return dict(seed=seed,basis=basis,trigger=trigger,alternate=alternate,public=public,cooperation=cooperation,
        actual_sanctions=s.stats['sanctions'],withdrawals=s.net_stats['withdrawals'],restored=s.net_stats['restored'],
        withdrawal_duration=sum(z['withdrawn'] for z in s.probes),output=sum(z['output'] for z in s.probes),
        **{f'{label}_{key}':z[key] for label,z in [('before',s.probes[3]),('outage',s.probes[6]),('alternate_period',s.probes[8]),('end',s.probes[-1])]
            for key in ['first','second','output','base','estate','public','withdrawn']})
def main():
    jobs=list(product(range(6),('flow','hybrid'),('external','sanction'),(False,True),(False,True),('activity','relationship')))
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(fixture,jobs,chunksize=4))
    write('relationship_raw.csv',rows);summarize(rows,['basis','trigger','alternate','public','cooperation'],'relationship_summary.csv')
    print('relationship',len(rows),flush=True)
if __name__=='__main__':main()
