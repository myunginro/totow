from reference import *
from itertools import product
from concurrent.futures import ProcessPoolExecutor
import csv

MAPS={'duel':(2,3,'continental',True),
      'frontier':(3,3,'continental',False),
      'developed':(4,4,'corridor',True),
      'maritime':(6,3,'island',False)}
# Fixed horizons separate structural effects from varying game length.
VARIANTS={
 'reference':{},
 'fixed':{'end_mode':'fixed'},
 'later_crisis':{'earliest_crisis':15,'crisis_checks':4,'crisis_window':7},
 'legacy_standing':{'standing_mode':'inherited'},
 'lean':{'knowledge':'basic','expertise':'none','investment':'none','services':'old','foreign':'none'},
 'lean_fixed':{'knowledge':'basic','expertise':'none','investment':'none','services':'old','foreign':'none','end_mode':'fixed'},
 'peace':{'war':False,'end_mode':'fixed'},
 'closed':{'diplomacy':'closed','foreign':'none','end_mode':'fixed'},
 'no_retreat':{'retreat':False,'end_mode':'fixed'},
 'no_asset_denial':{'assets':'old','target_assets':False,'end_mode':'fixed'},
 'no_raids':{'raid':False,'end_mode':'fixed'},
 'old_planner':{'minimum_choices':False,'end_mode':'fixed'},
}
# Each 6-seed block rotates all roles through seat positions over the same
# geographical family. More than one actor may tie; record fractional wins.
def roles_for(seed,n):
    return tuple(ROLES[(seed+i)%len(ROLES)] for i in range(n))

def write(name,rows):
    with open(Path(__file__).parent/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def summarize(rows,keys,name):
    buckets=defaultdict(list)
    for z in rows:buckets[tuple(z[k] for k in keys)].append(z)
    write(name,[dict(zip(keys,k))|{'runs':len(v)}|{q:round(mean(z[q] for z in v),4) for q in v[0]
          if q not in keys and q!='seed' and isinstance(v[0][q],(int,float))} for k,v in sorted(buckets.items())])
def execute(job):
    seed,mapname,variant,roles,overrides=job
    a,w,t,f=MAPS[mapname];mods=VARIANTS[variant]|overrides;f=mods.pop('frontier',f)
    c=config(seed,a,w,t,f,roles,**mods)
    h,s,cr=run_reference(c);x=s.stats;n=c.actors;end=h[-1];r=len(h)
    scores=end['scores'];best=max(scores);wins=[float(abs(z-best)<EPS) for z in scores]
    wins=[z/sum(wins) for z in wins];mid=h[(r-1)//2]['scores'];midlead=max(mid)
    crisislead=h[cr.start-1]['scores'] if cr.start else mid
    leadstart=max(crisislead);winner=max(range(n),key=lambda i:scores[i])
    advance=sum(x[k] for k in ('hex_advances','exploitation_cells','rout_cells'))
    # Selected actions, not necessarily accepted: real events separate.
    chosen=sum(s.planned.values())/max(1,n*(r-1))
    parts=[z for z in s.standing_parts if z['round']==r]
    war_events=[z for z in s.events if z['event']=='battle']
    firstwar=min((z['r'] for z in war_events),default=0)
    total_trade=sum(z['trade'] for z in h)
    qualify={k:sum((i,k) in cr.ever for i in range(n))/n for k in ROUTES}
    declared=set(k for _,ks,_ in cr.declarations for k in ks)
    record=dict(seed=seed,map=mapname,variant=variant,actors=n,rounds=r,score=mean(scores),
        output=mean(mean(z['powers']) for z in h),food=mean(z['food'] for z in h),
        trade=total_trade/(r*n),battles=x['battles'],battle_rate=x['battles']/(n*r),
        captures=x['captures'],capture_rate=x['captures']/(n*r),settled=x['settled'],
        arrival_rate=x['queue_arrived']/(r*n),routes=x['transit_agreements'],firstwar=firstwar,war_game=int(bool(firstwar)),
        routs=x['routes'],exploits=x['exploits'],hex_advances=x['hex_advances'],denials=sum(x['denied_'+p] for p in ('oil','ore','food','factory','link','port')),
        term_peaces=x['term_peaces'],access_terms=x['access_terms'],rights=x['foreign_started'],
        will=mean(end['will']),low_will=sum(z<.52 for row in h for z in row['will'])/(r*n),
        institutes=x['academy_projects'],technology=sum(x[k] for k in ('learn_practice','learn_research','learn_license')),
        options=mean(z[0] for z in s.option_counts),action_kinds=mean(z[1] for z in s.option_counts),
        chosen=chosen,war_orders=(sum(s.planned[k] for k in WAR)/(n*(r-1))),
        development_orders=sum(s.planned[k] for k in DEVELOP)/(n*(r-1)),
        crisis=cr.start,declared=int(bool(cr.declarations)),behind=sum(z[2]=='behind' for z in cr.declarations),
        initiator_win=sum(wins[i] for i,_,_ in cr.declarations),changed_leader=sum(wins[i] for i in range(n) if crisislead[i]<leadstart-EPS),
        midpoint_comeback=sum(wins[i] for i in range(n) if mid[i]<midlead-2),
        spread=max(scores)-min(scores),durable_fraction=mean(z['durable']/max(.01,z['operating']) for z in parts),
        **{'qualified_'+k:v for k,v in qualify.items()},**{'declared_'+k:int(k in declared) for k in ROUTES})
    actors=[]
    for i,role in enumerate(roles):
        actors.append(dict(seed=seed,map=mapname,variant=variant,actor=i,role=role,win=wins[i],
             score=scores[i],relative=scores[i]-mean(scores),power=mean(z['powers'][i] for z in h),
             land=end['sites'][i],land_delta=end['sites'][i]-s.opening_sites[i],imported=mean(z['imports'][i] for z in h),
             operational=mean(z['operational'][i] for z in h),cash=end['gold'][i],will=end['will'][i],
             industry=s.planned_actor[i,'industry'],trade_invest=s.planned_actor[i,'office']+s.planned_actor[i,'foreign-right']+s.planned_actor[i,'link'],
             expand=sum(s.planned_actor[i,k] for k in CLAIMS),defend=sum(s.planned_actor[i,k] for k in ('fort','reserve','entrench')),
             attack=sum(s.planned_actor[i,k] for k in ('attack','raid','blockade')),recruit=s.planned_actor[i,'mobilize'],
             mobile=sum(s.planned_actor[i,'recruit_'+k] for k in ('mobile','armor','cavalry')),
             siege=sum(s.planned_actor[i,'recruit_'+k] for k in ('siege','guns'))))
    return record,actors

def main():
    jobs=[(seed,m,v,roles_for(seed,MAPS[m][0]),{}) for seed,m,v in product(range(12),MAPS,VARIANTS)]
    with ProcessPoolExecutor(max_workers=4) as pool:out=list(pool.map(execute,jobs,chunksize=3))
    rows=[a for a,_ in out];actors=[z for _,b in out for z in b]
    write('campaign_raw.csv',rows);write('actor_raw.csv',actors)
    summarize(rows,['variant'],'campaign_summary.csv');summarize(rows,['variant','map'],'map_summary.csv')
    summarize(actors,['variant','role'],'role_summary.csv')
    print('campaigns',len(rows),flush=True)
def duel():
    # Paired seats on each map/seed; the two actors both receive identical
    # underlying game rules. Intended role preferences differ, not stats.
    jobs=[]
    for seed,frontier,pair in product(range(12),(False,True),(('industrial','fortress'),('fortress','maneuver'),('maneuver','industrial'))):
        m='duel';v='fixed'
        for roles in (pair,pair[::-1]):
            # opening frontier varied independently from the matchup.
            jobs.append((seed,m,v,roles,{'frontier':frontier}))
    with ProcessPoolExecutor(max_workers=4) as pool:out=list(pool.map(execute,jobs,chunksize=3))
    rows=[]
    for job,(a,b) in zip(jobs,out):
        seed,m,v,roles,over=job;pair='-'.join(sorted(roles))
        for z in b:rows.append(z|dict(pair=pair,developed=over['frontier'],battles=a['battles'],captures=a['captures']))
    write('duel_raw.csv',rows);summarize(rows,['pair','role','developed'],'duel_summary.csv')
    print('duels',len(jobs),flush=True)
if __name__=='__main__':
    if 'duel' in sys.argv:duel()
    else:main()
