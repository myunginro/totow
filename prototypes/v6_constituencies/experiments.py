from networks import *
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

VARIANTS={
 'baseline':dict(interest=False,support_mode='none'),
 'fixed':dict(basis='fixed'),
 'stock':dict(basis='stock'),
 'flow':dict(basis='flow'),
 'hybrid':dict(),
 'hybrid_interest':dict(support_mode='none'),
 'hybrid_nointerest':dict(interest=False),
 'remote':dict(locality=False),
 'compact':dict(support_mode='compact',cooperation='relationship'),
 'compact_public':dict(support_mode='compact',cooperation='relationship',public_bridge=True),
 'relationship':dict(cooperation='relationship'),
 'public':dict(cooperation='relationship',public_bridge=True),
 'incorporated':dict(land_basis='incorporated'),
 'diminishing':dict(service_curve='diminishing'),
 'bottleneck':dict(service_curve='diminishing',bottleneck=True),
 'time':dict(effect='time',service_curve='diminishing'),
 'compact_time':dict(effect='time',service_curve='diminishing',support_mode='compact',cooperation='relationship'),
}
def config(seed,actors,width,topology,**mods):
    kw=dict(actors=actors,width=width,rounds=24,seed=seed,geography='hex',frontier=False,topology=topology,
        posture=('aggressive','defender','greed','mixed','aggressive','defender')[:actors],
        operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
        market_model='hybrid',firm_fraction=.35,claim_mode='conditional',expansion_slots=2,
        combat='footprint',activation='each',formation_posture='line',capture_fraction=.28,routine_discount=.5,
        screen=True,reclaim=True,asset_guard=True,retreat=True,recruiting='regional',commerce='regional',
        expertise='specialized',will_model='contextual',knowledge='diffusion')
    kw.update(mods);return NetworkConfig(**kw)
def campaign(job):
    seed,actors,width,topology,variant,*extra=job
    mods=VARIANTS[variant].copy();mods.update(extra[0] if extra else {})
    c=config(seed,actors,width,topology,**mods)
    w=make_hex_world(c);s=Networks(c,w);h,s=run(c,w,s);a=s.net_stats;x=s.stats
    start=[z for z in s.net_history if z['round']==1];end=[z for z in s.net_history if z['round']==c.rounds]
    changed=sum(z['dominant']!=start[z['actor']]['dominant'] for z in end)
    services=a['services']
    return dict(seed=seed,actors=actors,width=width,topology=topology,variant=variant,
        score=mean(h[-1]['scores']),spread=max(h[-1]['scores'])-min(h[-1]['scores']),output=mean(mean(z['powers']) for z in h),
        food=mean(z['food'] for z in h),trade=mean(z['trade']/actors for z in h),battles=x['battles'],captures=x['captures'],
        settled=x['settled'],arrivals=x['queue_arrived'],gold=mean(h[-1]['gold']),will=mean(z[0] for hist in s.history.values() for z in hist),
        services=services,per_nation_turn=services/(actors*(c.rounds-1)),saved=a['saved'],time_services=a['time_services'],public=a['source_public'],
        compact_changes=a['compact_changed'],withdrawals=a['withdrawals'],restored=a['restored'],partner_switch=a['partner_switch'],dominant_changed=changed/actors,
        **{k+'_start':mean(z[k] for z in start) for k in ESTATES},**{k+'_end':mean(z[k] for z in end) for k in ESTATES},
        **{k+'_base_start':mean(z[k+'_base'] for z in start) for k in ESTATES},**{k+'_base_end':mean(z[k+'_base'] for z in end) for k in ESTATES},
        **{k+'_service':a['service_'+k] for k in ESTATES})
def main():
    jobs=[(seed,a,w,t,k) for seed,(a,w,t),k in product(range(8),[(3,3,'continental'),(4,4,'corridor'),(6,3,'island')],VARIANTS)]
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(campaign,jobs,chunksize=2))
    write('campaign_raw.csv',rows);summarize(rows,['variant'],'campaign_summary.csv');summarize(rows,['variant','actors','topology'],'campaign_by_map.csv')
    print('campaign',len(rows),flush=True)
if __name__=='__main__':main()
