from development import *
from itertools import product
from concurrent.futures import ProcessPoolExecutor
import csv
def write(name,rows):
    with open(Path(__file__).parent/name,'w',newline='') as f:
        writer=csv.DictWriter(f,fieldnames=list(rows[0]));writer.writeheader();writer.writerows(rows)
def summarize(rows,keys,name):
    buckets=defaultdict(list)
    for x in rows:buckets[tuple(x[k] for k in keys)].append(x)
    write(name,[dict(zip(keys,k))|{'runs':len(v)}|{q:round(mean(x[q] for x in v),4) for q in v[0] if q not in keys and q!='seed' and isinstance(v[0][q],(float,int))} for k,v in sorted(buckets.items())])

def campaign(job):
    seed,actors,width,topology,knowledge,estates=job
    c=DevelopmentConfig(actors=actors,width=width,rounds=24,seed=seed,geography='hex',frontier=False,topology=topology,
        posture=('aggressive','defender','greed','mixed','aggressive','defender')[:actors],
        operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
        market_model='hybrid',firm_fraction=.35,claim_mode='conditional',expansion_slots=2,
        combat='footprint',activation='each',formation_posture='line',capture_fraction=.28,routine_discount=.5,
        screen=True,reclaim=True,asset_guard=True,retreat=True,recruiting='regional',commerce='regional',
        expertise='specialized',will_model='contextual',knowledge=knowledge,estates=estates)
    h,s=run(c);x=s.stats
    return dict(seed=seed,actors=actors,width=width,topology=topology,knowledge=knowledge,estates=estates,
        score=mean(h[-1]['scores']),spread=max(h[-1]['scores'])-min(h[-1]['scores']),output=mean(mean(z['powers']) for z in h),
        food=mean(z['food'] for z in h),trade=mean(z['trade']/actors for z in h),battles=x['battles'],captures=x['captures'],
        arrivals=x['queue_arrived'],learn_practice=x['learn_practice'],learn_research=x['learn_research'],learn_license=x['learn_license'],
        projects=x['project_research'],licenses=x['project_license'],advanced=sum(s.advanced_output.values()),
        estate_funded=sum(s.estate_used.values()),estate_spend=s.estate_out,estate_idle=sum(s.funds.values()),
        estate_industry=sum(v for (k,a),v in s.estate_used.items() if k=='industrial'),
        estate_land=sum(v for (k,a),v in s.estate_used.items() if k=='land'),gold=mean(h[-1]['gold']))

class Pivot(Development):
    def __init__(self,c,w,choice,scarcity,shock):
        super().__init__(c,w);self.choice=choice;self.scarcity=scarcity;self.shock=shock
        self.units=[];self.sync_forces()
    def options(self,i,e,r):
        if i!=0:return []
        cap=self.w.nations[i].capital
        # Equal number of development opportunities, different timing.
        if r==1:
            if self.choice=='build':return [Action(99,2.6,.9,'industry',cap,'heavy')]
            if self.choice=='research':return [Action(99,2.6,.9,'research-tech',cap,'precision')]
            if self.choice=='license':return [Action(99,1.7,1.7,'license-tech',cap,'precision:1')]
        if r==5:
            k='precision' if (0,'precision') in self.know else 'heavy'
            return [Action(99,2.6,.9,'industry',cap,k)]
        return []
    def tick(self,r):
        super().tick(r)
        if self.shock and 7<=r<=10:
            for t in self.w.sites:
                if t.owner==0:t.extraction['oil']=.15
        elif self.shock and r==11:
            for t in self.w.sites:
                if t.owner==0:t.extraction['oil']=.6

def pivot(job):
    seed,choice,scarcity,shock,horizon,background=job
    c=DevelopmentConfig(actors=2,width=3,rounds=horizon,seed=seed,geography='hex',frontier=True,war=False,pact=False,
        knowledge='hybrid' if choice!='license' else 'diffusion',estates='none',foreign='none',assets='old',
        investment='none',expertise='none',services='old',activation='each')
    w=make_hex_world(c)
    for t in w.sites:
        t.geology={'food':3.,'ore':3.,'oil':0.}
        t.extraction={p:.6 for p in GOODS};t.stock=E.vec();t.factories=0;t.recipes={};t.link=1
    cap=w.sites[w.nations[0].capital];cap.factories=1;cap.recipes={background:1};cap.geology['oil']=(.85 if scarcity else 5.) if isinstance(scarcity,bool) else scarcity
    for n in w.nations:n.gold+=10
    s=Pivot(c,w,choice,scarcity,shock)
    if choice=='license':
        # Explicit prior trading relationship and supplier capability.
        s.acquire(1,'precision',0,'fixture');s.market_volume[0,1]=1.
    h,s=run(c,w,s);return dict(seed=seed,choice=choice,scarcity=scarcity,shock=shock,horizon=horizon,background=background,
        output=sum(z['powers'][0] for z in h),score=h[-1]['scores'][0],advanced=sum(s.advanced_output.values()),
        first=s.acquired.get((0,'precision'),(0,''))[0],cash=h[-1]['gold'][0],seller_cash=h[-1]['gold'][1],
        factories=cap.factories,learned=int((0,'precision') in s.know),fee=s.licenses_paid)

def main():
    jobs=[(seed,a,w,t,k,e) for seed,(a,w,t),(k,e) in product(range(8),[(3,3,'continental'),(4,4,'corridor'),(6,3,'island')],
      [(k,'none') for k in ('basic','free','practice','research','hybrid','diffusion')]+[('hybrid','general'),('hybrid','conditional'),('hybrid','service'),('hybrid','general-service')])]
    pivots=list(product(range(8),('build','research','license','wait'),(False,True),(False,True),(10,18),('standard','heavy')))
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(pivot,pivots,chunksize=8));write('pivot_raw.csv',rows);summarize(rows,['choice','scarcity','shock','horizon','background'],'pivot_summary.csv')
        print('pivot',len(rows),flush=True)
        rows=list(pool.map(campaign,jobs,chunksize=2));write('campaign_raw.csv',rows);summarize(rows,['knowledge','estates'],'campaign_summary.csv');summarize(rows,['actors','width','topology','knowledge','estates'],'campaign_by_map.csv')
        print('campaign',len(rows),flush=True)
def sweep():
    jobs=list(product(range(4),('build','research','license','wait'),(.15,.25,.4,.6,.85,1.4,5.),(False,True),(18,30),('standard',)))
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(pivot,jobs,chunksize=8))
    write('sweep_raw.csv',rows);summarize(rows,['choice','scarcity','shock','horizon'],'sweep_summary.csv')
    print('sweep',len(rows),flush=True)
if __name__=='__main__':
    if len(sys.argv)>1 and sys.argv[1]=='sweep':sweep()
    else:main()
