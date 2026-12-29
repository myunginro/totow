from cards import *
from concurrent.futures import ProcessPoolExecutor
from itertools import product
import csv, math
MAPS={'duel':(2,3,'continental',True),'frontier':(3,3,'continental',False),
      'developed':(4,4,'corridor',True),'maritime':(6,3,'island',False)}
def write(name,rows):
    with open(Path(__file__).parent/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def summary(rows,keys,name):
    buckets=defaultdict(list)
    for a in rows:buckets[tuple(a[k] for k in keys)].append(a)
    write(name,[dict(zip(keys,k))|dict(runs=len(v))|{q:round(mean(z[q] for z in v),4) for q in v[0] if q not in keys and q!='seed' and isinstance(v[0][q],(float,int))} for k,v in sorted(buckets.items())])
def role_for(seed,n):return tuple(ROLES[(seed+i)%len(ROLES)] for i in range(n))
def result(h,s,cr,seed,m,mode):
    r=len(h);n=s.c.actors;ds=s.decks;stats=Counter()
    for d in ds:stats.update(d.stats)
    scores=h[-1]['scores'];lead=max(scores);mid=h[len(h)//2-1]['scores'];wins=[float(abs(v-lead)<EPS) for v in scores];wins=[x/sum(wins) for x in wins]
    # Shannon effective families on successful starts, only counted if any.
    def diversity(c):
        num=sum(c.values())
        return math.exp(-sum((x/num)*math.log(x/num) for x in c.values() if x)) if num else 0.
    finish=sum(d.stats['completed'] for d in ds)
    totals=Counter()
    for d in ds:totals.update(d.plays)
    a=dict(seed=seed,map=m,mode=mode,actors=n,rounds=r,
        score=mean(scores),output=mean(mean(z['powers']) for z in h),trade=mean(z['trade']/n for z in h),
        battles=s.stats['battles'],captures=s.stats['captures'],settled=s.stats['settled'],will=mean(h[-1]['will']),
        starts=stats['started']/(n*(r-1)),completed=finish/(n*(r-1)),completion=finish/max(1,stats['started']),
        dead=stats['dead']/max(1,stats['visible']),unaffordable=stats['unaffordable']/max(1,stats['visible']),
        org_block=stats['blocked_org']/max(1,stats['visible']),busy=stats['busy_cards']/max(1,stats['visible']+stats['busy_cards']),
        visible=stats['visible']/(n*(r-1)),options=stats['candidates']/(n*(r-1)),selected=stats['selected']/(n*(r-1)),
        card_share=stats['started']/max(1,stats['selected']),ordinary=stats['ordinary']/(n*(r-1)),
        peak_power=max(max(z['powers']) for z in h),peak_capacity=max(x['gross'] for x in s.audit),
        top_score=lead,spread=lead-min(scores),late_growth=mean(scores)/max(.1,mean(mid)),
        comeback=sum(wins[i] for i in range(n) if mid[i]<max(mid)-2),
        cost_share=stats['paid_capacity']/max(.01,stats['gross_capacity']),reserved_share=stats['reserved_capacity']/max(.01,stats['gross_capacity']),
        paused=stats['paused'],cancelled=stats['cancelled'],lost=stats['lost']+stats['invalidated'],acquired=stats['acquired']/n,
        upgraded=stats['upgraded']/n,retired=stats['retired']/n,declined=stats['declined']/n,
        org_util=stats['org_busy']/max(1,stats['org_possible']),project_time=stats['project_time']/(n*(r-1)),
        material=sum(sum(d.material_spent.values()) for d in ds),stock_block=stats['stock_block'],
        fallback=stats['fallback'],diversity=mean(diversity(d.plays) for d in ds),pool_diversity=diversity(totals),
        deck_size=mean(len(d.cards) for d in ds),declared=int(bool(cr.declarations)))
    roles=[]
    for i,d in enumerate(ds):
        roles.append(dict(seed=seed,map=m,mode=mode,role=s.c.roles[i],win=wins[i],score=scores[i],
            power=mean(z['powers'][i] for z in h),starts=d.stats['started'],diversity=diversity(d.plays),
            **{'play_'+k:d.plays[k] for k in ('industry','agrarian','resource','logistics','commercial','civic','military')}))
    return a,roles
def execute(job):
    seed,m,mode,overrides,policy,world=job
    a,w,t,f=MAPS[m];c=minimal_config(seed,a,w,t,f,role_for(seed,a),fixed=True,**overrides)
    ww=make_hex_world(c);rules=replace(MODES[mode],policy=policy)
    if world=='shock':
        cap=ww.sites[ww.nations[0].capital]
        for s in ww.sites:
            if s.home==0:s.geology['oil']*=.35
        cap.stock['oil']=min(2.,cap.stock['oil']+1.)
    s=CardGame(c,ww,rules);h,s,cr=run_reference(c,ww,s)
    return result(h,s,cr,seed,m,mode)
def main():
    jobs=[(seed,m,v,{},'ordinary','normal') for seed,m,v in product(range(8),MAPS,MODES)]
    with ProcessPoolExecutor(max_workers=4) as pool:out=list(pool.map(execute,jobs,chunksize=3))
    rows=[x for x,_ in out];actors=[z for _,b in out for z in b]
    write('campaign_raw.csv',rows);write('actor_raw.csv',actors);summary(rows,['mode'],'campaign_summary.csv');summary(rows,['mode','map'],'map_summary.csv');summary(actors,['mode','role'],'role_summary.csv')
    print('campaigns',len(rows),flush=True)
if __name__=='__main__':main()
