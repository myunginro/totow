from experiments import *

class Transformation(Networks):
    def __init__(self,c,w,policy,shock,target):
        super().__init__(c,w);self.policy=policy;self.shock=shock;self.target=target
        self.original={t.id:(t.extraction['oil'],t.damage) for t in w.sites}
        self.probes=[]
        self.units=[];self.sync_forces()
    def tick(self,r):
        super().tick(r)
        if self.shock=='fuel':
            if 8<=r<=11:
                for t in self.w.sites:t.extraction['oil']=0.
            if r==12:
                for t in self.w.sites:t.extraction['oil']=self.original[t.id][0]
        if self.shock=='factory':
            if r==8:self.w.sites[self.target].damage=.80
            if r==12:self.w.sites[self.target].damage=self.original[self.target][1]
        if self.shock=='isolation':
            if 8<=r<=11:
                for j in self.w.adj[self.target]:self.w.cut.add(E.pair(j,self.target))
            if r==12:
                for j in self.w.adj[self.target]:self.w.cut.discard(E.pair(j,self.target))
    def legal_options(self,i,e,r):
        if i!=0:return []
        cap=self.w.nations[0].capital
        if r not in (1,3,5):return []
        if self.policy=='industrial':
            # Actual paid projects, all recipes standard. Existing fractional
            # capacity and cash constraints still decide if they're executed.
            return [Action(99,2.6,.9,'industry',cap if r!=5 else self.target,'standard')]
        if self.policy=='agrarian':
            return [Action(99,2.1,.6,'extract',cap if r!=5 else self.target,'food')]
        return []
    def observe(self,e,r):
        super().observe(e,r)
        i=0;cap=self.w.nations[i].capital
        a=Action(3.,2.6,.9,'industry',self.target,'standard')
        # Probe on the ACTUAL applied economy: no additional action, no
        # resources or credit awarded. Test whether remote hub can help.
        cand=self.candidates(i,a,r)
        estate=[z for z in cand if z[3]=='estate'];pub=[z for z in cand if z[3]=='public']
        self.probes.append(dict(round=r,power=e['by'][0]['power'],i_base=sum(v for (j,_,k),v in self.potential.items() if j==i and k=='industrial'),
          i_stock=sum(v for (j,_,k),v in self.stock.items() if j==i and k=='industrial'),i_flow=sum(v for (j,_,k),v in self.flow.items() if j==i and k=='industrial'),
          land_base=sum(v for (j,_,k),v in self.potential.items() if j==i and k=='land'),
          industrial=self.strengths[0]['industrial'],land=self.strengths[0]['land'],
          probe=max((z[0] for z in estate),default=0.),public=max((z[0] for z in pub),default=0.),
          remote=int(any(z[2]!=self.target for z in estate)),cash=self.w.nations[0].gold))

def transformation(job):
    seed,basis,policy,shock,locality,public=job
    c=config(seed,2,3,'continental',rounds=16,frontier=False,war=False,pact=False,
        knowledge='basic',expertise='none',investment='none',foreign='none',basis=basis,
        support_mode='automatic',locality=locality,public_bridge=public)
    w=make_hex_world(c);cap=w.nations[0].capital
    target=min(t.id for t in E.owner_sites(w,0) if t.id!=cap)
    for t in w.sites:
        t.geology={'food':3.,'ore':3.,'oil':2.6 if t.owner==0 else 0.}
        t.extraction={p:.65 for p in GOODS};t.factories=0;t.recipes={};t.stock=E.vec();t.warehouse=0;t.link=1
    # Separate capital industrial hub and target local site.
    w.sites[cap].factories=1;w.sites[cap].recipes={'standard':1}
    for n in w.nations:n.gold+=12
    s=Transformation(c,w,policy,shock,target)
    if public:s.institutions[0,'civil']=(target,1) # already existing paid academy, not free construction in experiment
    h,s=run(c,w,s)
    opening=s.probes[0];before=s.probes[6];during=s.probes[9];end=s.probes[-1]
    return dict(seed=seed,basis=basis,policy=policy,shock=shock,locality=locality,public=public,
        output=sum(z['power'] for z in s.probes),factories=sum(t.factories for t in E.owner_sites(w,0)),services=s.net_stats['services'],cash=end['cash'],
        **{f'{label}_{key}':z[key] for label,z in [('opening',opening),('before',before),('during',during),('end',end)]
          for key in ['power','i_base','i_stock','i_flow','land_base','industrial','land','probe','public','remote']})

def main():
    jobs=list(product(range(8),('fixed','stock','flow','hybrid'),('industrial','agrarian','idle'),('none','fuel','factory','isolation'),(True,), (False,)))
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(transformation,jobs,chunksize=4))
    write('transformation_raw.csv',rows);summarize(rows,['basis','policy','shock','locality','public'],'transformation_summary.csv')
    print('transformation',len(rows),flush=True)
def locality():
    jobs=list(product(range(8),('stock','flow','hybrid'),('idle',),('none','isolation','factory'),(True,False),(True,False)))
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(transformation,jobs,chunksize=4))
    write('locality_raw.csv',rows);summarize(rows,['basis','shock','locality','public'],'locality_summary.csv')
    print('locality',len(rows),flush=True)
if __name__=='__main__':
    if 'locality' in sys.argv:locality()
    else:main()
