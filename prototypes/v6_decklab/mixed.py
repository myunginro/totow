from experiments import *
def match(job):
    seed,topo,pair,swap=job
    x,y=pair;left,right=(y,x) if swap else (x,y)
    c=minimal_config(seed,2,4 if topo=='corridor' else 3,topo,topo=='corridor',roles=('industrial','maneuver'),fixed=False,rounds=26)
    s=LabGame(c,make_hex_world(c),(MODES[left],MODES[right]));h,s,cr=run_reference(c,s.w,s)
    a,b=h[-1]['scores'];diff=(b-a if swap else a-b)
    return dict(seed=seed,map=topo,mode=x+' vs '+y,shock='none',rounds=26,crisis=True,swap=swap,margin=diff,win=1 if diff>EPS else .5 if abs(diff)<EPS else 0,played=len(h),declaration=int(bool(cr.declarations)),captures=s.stats['captures'],battles=s.stats['battles'])
def wider(job):
    seed,m,k=job
    a,w,t,f=MAPS[m];roles=tuple(ROLES[(seed+i)%len(ROLES)] for i in range(a))
    # Switch on the earlier retained commercial rights/institutional services
    # without separately introducing a technology economy.
    c=minimal_config(seed,a,w,t,f,roles,fixed=False,rounds=26,services='targeted',foreign='offtake',expertise='specialized')
    s=LabGame(c,make_hex_world(c),MODES[k]);h,s,cr=run_reference(c,s.w,s)
    st=sum(s.offer_stats,Counter())
    return dict(seed=seed,map=m,mode=k,shock='none',rounds=26,crisis=True,score=mean(h[-1]['scores']),operational=mean(mean(x['operational']) for x in h),output=mean(mean(x['powers']) for x in h),trade=mean(x['trade']/a for x in h),will=mean(h[-1]['will']),battles=s.stats['battles'],captures=s.stats['captures'],services=sum(s.service_use.values()),rights=len(s.licenses),played=len(h),dud=st['dead_phase']/max(1,st['phases']),offers=st['offer_picks']/max(1,st['phases']),cap_violation=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit))
if __name__=='__main__':
    jobs=[(s,m,p,z) for s,m,p,z in cart(range(16,20),('continental','corridor'),(('V_living_keep','A2_fix'),('V_living_keep','G'),('V_living_keep','J_prune'),('J_prune','G')),(False,True))]
    with ProcessPoolExecutor(max_workers=6) as pool:
        rows=list(pool.map(match,jobs))
    write('mixed',rows);print('mixed',len(rows),flush=True)
    jobs=[(s,m,k) for s,m,k in cart(range(17,20),MAPS,('none','G','A2_fix','V_living_keep','J_prune'))]
    with ProcessPoolExecutor(max_workers=6) as pool:
        rows=list(pool.map(wider,jobs))
    write('wider',rows);print('wider',len(rows),flush=True)
