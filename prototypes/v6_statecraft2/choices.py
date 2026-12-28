"""Matched decisions and sensitivity on the new statecraft rules."""
from coupled import *

def pressure_case(job):
    strength,front,seed=job
    c=CoupledConfig(actors=4,width=3,rounds=26,seed=seed,geography='hex',frontier=front,
       posture=('aggressive','aggressive','defender','greed'),operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
       market_model='hybrid',claim_mode='conditional',expansion_slots=2,combat='footprint',activation='each',
       formation_posture='line',capture_fraction=.28,routine_discount=.5,screen=True,reclaim=True,asset_guard=True,
       retreat=True,recruiting='regional',expertise='specialized',will_model='contextual',pressure=strength,
       foreign='none',services='old',carrier='legs',assets='cells',objectives='specific',settlements='terms')
    h,s=run_coupled(c);x=s.stats
    return dict(pressure=strength,frontier=front,seed=seed,score=h[-1]['score'],trade=mean(v['trade'] for v in h),
       battles=x['battles'],captures=x['captures'],low_will=mean(z[0]<.48 for hist in s.history.values() for z in hist),
       terms=x['term_peaces'],refusals=x['term_refused'],access_terms=x['access_terms'],return_terms=x['return_terms'],
       arrivals=x['queue_arrived'],low_will_mobilization=x['cooperation_orders'],gold=mean(h[-1]['gold']))

class InstituteChoice(Coupled):
    def __init__(self,c,w,choice):
        super().__init__(c,w);self.choice=choice;self.units=[];self.sync_forces()
    def options(self,i,e,r):
        if i!=0:return []
        if r==1:
            cap=self.w.nations[0].capital
            return [Action(99,2.6,.9,'industry' if self.choice=='factory' else 'academy',cap,'standard' if self.choice=='factory' else 'commercial')]
        if r in (3,4,5,6,7,8):
            return [replace(a,value=99) for a in super().options(i,e,r) if a.kind=='foreign-right']
        return []
def institute_case(job):
    seed,choice,scarce,disrupt,*extra=job
    rule=extra[0] if extra else 'limit'
    c=CoupledConfig(actors=3,width=3,rounds=16,seed=seed,geography='strip',frontier=True,war=False,pact=False,
       expertise='specialized',investment='none',foreign='offtake',carrier='legs',assets='old',services='targeted',activation='each',commercial_rule=rule)
    w=E.make_world(erules(c));caps=[n.capital for n in w.nations]
    w.edges={k:v for k,v in w.edges.items() if w.sites[k[0]].owner==w.sites[k[1]].owner}
    for j in (1,2):
        w.edges[E.pair(caps[0],caps[j])]=('sea',2.5);w.sites[caps[0]].coast=True;w.sites[caps[j]].coast=True
    w.adj=defaultdict(list)
    for a,b in w.edges:w.adj[a].append(b);w.adj[b].append(a)
    for t in w.sites:
        t.stock=E.vec();t.geology['food']=3.;t.geology['ore']=2.6
        t.geology['oil']=(.15 if scarce else 1.8) if t.owner==0 else 3.5 if t.id in caps else .3
        t.extraction={p:.65 for p in GOODS};t.extraction['oil']=.45
        t.factories=0;t.recipes={};t.link=1
    for n in w.nations:n.gold+=8
    w.sites[caps[0]].factories=4;w.sites[caps[0]].recipes={'motor':4}
    for cap in caps[1:]:w.sites[cap].factories=1;w.sites[cap].recipes={'standard':1}
    s=InstituteChoice(c,w,choice)
    tick=s.tick
    def timed(r):
        tick(r);k=E.pair(caps[0],caps[1])
        if disrupt and 6<=r<=10:w.cut.add(k)
        else:w.cut.discard(k)
    s.tick=timed
    h,s=run_coupled(c,w,s)
    return dict(seed=seed,choice=choice,scarce=scarce,disrupt=disrupt,rule=rule,score=h[-1]['scores'][0],output=sum(x['powers'][0] for x in h),
         gold=h[-1]['gold'][0],rights=s.stats['right_delivered'],promised=s.stats['right_entitled'],projects=s.stats['foreign_started'],completion=s.stats['commercial_saved'])
if __name__=='__main__':
    jobs=list(product((0.,.5,1.5,3.),(False,True),range(9700,9708)))
    with ProcessPoolExecutor(max_workers=4) as pool:r=list(pool.map(pressure_case,jobs,chunksize=2))
    write('pressure_raw.csv',r);summarize(r,['pressure','frontier'],'pressure_summary.csv');print('pressure',len(r),flush=True)
    jobs=list(product(range(9800,9808),('factory','academy'),(False,True),(False,True),('limit','friction')))
    with ProcessPoolExecutor(max_workers=4) as pool:r=list(pool.map(institute_case,jobs,chunksize=2))
    write('institute_raw.csv',r);summarize(r,['choice','scarce','disrupt','rule'],'institute_summary.csv');print('institute',len(r),flush=True)
