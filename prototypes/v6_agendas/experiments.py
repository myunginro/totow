from agendas import *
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
 'none':dict(politics_model='none'),
 'static':dict(politics_model='static',estates='service'),
 'passive':dict(politics_model='passive'),
 'directional':dict(politics_model='directional'),
 'earned1':dict(),
 'earned2':dict(pledge_slots=2),
 'earned4':dict(pledge_slots=4),
 'upfront1':dict(reward_timing='upfront'),
 'upfront2':dict(reward_timing='upfront',pledge_slots=2),
 'coord1':dict(reward_timing='upfront',service_model='coordination'),
 'coord2':dict(reward_timing='upfront',service_model='coordination',pledge_slots=2),
 'entire':dict(reward_timing='upfront',region_goal='entire'),
 'trigger1':dict(reward_timing='upfront',review_mode='event'),
 'trigger_coord':dict(reward_timing='upfront',service_model='coordination',review_mode='event'),
 'sustained':dict(reward_timing='upfront',trade_mode='sustained'),
 'sustained_coord':dict(reward_timing='upfront',trade_mode='sustained',service_model='coordination'),
 'persistent':dict(reward_timing='upfront',trade_mode='sustained',service_model='coordination',review_mode='event',background_weight=.35),
 'persistent_forecast':dict(reward_timing='upfront',trade_mode='sustained',service_model='coordination',review_mode='event',background_weight=.35,policy_risk=2.),
}

def campaign(job):
    seed,actors,width,topology,variant,*extra=job
    mods=VARIANTS[variant].copy();mods.update(extra[0] if extra else {})
    c=AgendaConfig(actors=actors,width=width,rounds=24,seed=seed,geography='hex',frontier=False,topology=topology,
        posture=('aggressive','defender','greed','mixed','aggressive','defender')[:actors],
        operations='reserve',reserve_selective=True,reserve_duration=99,reserve_lock=True,
        market_model='hybrid',firm_fraction=.35,claim_mode='conditional',expansion_slots=2,
        combat='footprint',activation='each',formation_posture='line',capture_fraction=.28,routine_discount=.5,
        screen=True,reclaim=True,asset_guard=True,retreat=True,recruiting='regional',commerce='regional',
        expertise='specialized',will_model='contextual',knowledge='diffusion',**mods)
    w=make_hex_world(c);s=Agendas(c,w);h,s=run(c,w,s);a=s.agenda_stats;x=s.stats
    return dict(seed=seed,actors=actors,width=width,topology=topology,variant=variant,window=c.window,bias=c.agenda_bias,profile=c.profile,breach_will=c.breach_will,cooldown=c.breach_cooldown,
        score=mean(h[-1]['scores']),spread=max(h[-1]['scores'])-min(h[-1]['scores']),output=mean(mean(z['powers']) for z in h),
        food=mean(z['food'] for z in h),trade=mean(z['trade']/actors for z in h),battles=x['battles'],captures=x['captures'],settled=x['settled'],integrated=x['integrated'],
        arrivals=x['queue_arrived'],gold=mean(h[-1]['gold']),will=mean(z[0] for hist in s.estate_history.values() for z in hist) if s.estate_history else mean(z[0] for hist in s.history.values() for z in hist),
        low_will=mean(z[0]<.48 for hist in (s.estate_history or s.history).values() for z in hist),
        proposed=a['proposed'],accepted=a['accepted'],tracked=a['tracked'],completed=a['completed'],expired=a['expired'],breached=a['breached'],
        service=a['services']+sum(s.estate_used.values()),unused=a['unused'],overlap=a['overlap_token'],unspent=len(s.service_tokens),
        multi_reviews=a['multi_reviews'],divergent=a['divergent_reviews'],opposed_reviews=a['opposed_reviews'],
        aligned_orders=a['aligned_orders'],opposed_orders=a['opposed_orders'],cap_saved=a['capacity_saved'],betrayal=a['commercial_betrayal'],lapse=a['commercial_lapse'],
        **{f'{v}_{k}':a[f'{v}_{k}'] for k in ESTATES for v in ('opened','completed','expired','service')})

def main():
    jobs=[(seed,a,w,t,k) for seed,(a,w,t),k in product(range(10),[(3,3,'continental'),(4,4,'corridor'),(6,3,'island')],VARIANTS)]
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(campaign,jobs,chunksize=2))
    write('campaign_raw.csv',rows);summarize(rows,['variant'],'campaign_summary.csv');summarize(rows,['variant','actors','topology'],'campaign_by_map.csv')
    print('campaigns',len(rows),flush=True)

def sensitivity():
    jobs=[(seed,4,4,'corridor',k,dict(window=w,agenda_bias=b,profile=p,breach_will=f)) for seed,k,w,b,p,f in product(
        range(5),('upfront1','coord1'),(4,8),(.4,1.4),('equal','landed','industrial'),(0.,.08))]
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(campaign,jobs,chunksize=2))
    write('sensitivity_raw.csv',rows);summarize(rows,['variant','window','bias','profile','breach_will'],'sensitivity_summary.csv')
    for key in ['window','bias','profile','breach_will']:
        summarize(rows,['variant',key],f'sensitivity_{key}.csv')
    print('sensitivity',len(rows),flush=True)

def final_variants():
    jobs=[(seed,a,w,t,k) for seed,(a,w,t),k in product(range(10),[(3,3,'continental'),(4,4,'corridor'),(6,3,'island')],('sustained','sustained_coord','persistent'))]
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(campaign,jobs,chunksize=2))
    write('final_raw.csv',rows);summarize(rows,['variant'],'final_summary.csv')
    print('final',len(rows),flush=True)
def exploit():
    jobs=[(seed,4,4,'corridor',k,dict(agenda_bias=b,breach_cooldown=d)) for seed,k,b,d in product(
        range(6),('earned1','upfront1','coord1'),(0.,.85),(0,4,12))]
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(campaign,jobs,chunksize=2))
    write('exploit_raw.csv',rows);summarize(rows,['variant','bias','cooldown'],'exploit_summary.csv')
    print('exploit',len(rows),flush=True)
if __name__=='__main__':
    if 'sensitivity' in sys.argv:sensitivity()
    elif 'exploit' in sys.argv:exploit()
    elif 'final' in sys.argv:final_variants()
    else:main()
