from experiments import *
def run(job):
    seed,m,k,salt=job
    a,w,t,f=MAPS[m];roles=tuple(ROLES[(seed+i)%len(ROLES)] for i in range(a))
    c=minimal_config(seed,a,w,t,f,roles,fixed=True,rounds=26)
    s=LabGame(c,make_hex_world(c),MODES[k],deck_salt=salt)
    h,s,cr=run_reference(c,s.w,s)
    mix=Counter({k:sum(g.recipe_output.get(k,0.) for g in s.last['groups'].values() if g.key[0]==0) for k in ('standard','heavy','motor','agro','precision','modular','bioprocess')})
    actual=Counter({k:v for (i,k),v in s.planned_actor.items() if i==0})
    return dict(seed=seed,map=m,mode=k,salt=salt,score=h[-1]['scores'][0],mix=dict(mix),actual=dict(actual),knowledge=sorted(s.known[0]),territory=h[-1]['sites'][0],offer_uses=dict(s.offer_uses[0]))
def dist(x,y):
    x=Counter(x);y=Counter(y)
    if not sum(x.values()) or not sum(y.values()):return 0.
    return sum(abs(x[k]/sum(x.values())-y[k]/sum(y.values())) for k in x.keys()|y.keys())/2
if __name__=='__main__':
    jobs=list(cart(range(22,24),('frontier','developed','maritime'),('A2_fix','G','J_prune','V_living_keep','V_open_rd'),range(3)))
    with ProcessPoolExecutor(max_workers=6) as p:rs=list(p.map(run,jobs))
    groups=defaultdict(list)
    for r in rs:groups[r['seed'],r['map'],r['mode']].append(r)
    rows=[]
    for (seed,m,k),v in groups.items():
        for i,a in enumerate(v):
            for b in v[i+1:]:
                rows.append(dict(seed=seed,map=m,mode=k,shock='none',rounds=26,crisis=False,salt_a=a['salt'],salt_b=b['salt'],score_diff=abs(a['score']-b['score']),recipe_diff=dist(a['mix'],b['mix']),action_diff=dist(a['actual'],b['actual']),known_diff=1-len(set(a['knowledge'])&set(b['knowledge']))/max(1,len(set(a['knowledge'])|set(b['knowledge']))),territory_diff=abs(a['territory']-b['territory'])))
    write('replayability',rows)
    with gzip.open(Path(__file__).parent/'replayability_campaigns.json.gz','wt') as f:json.dump(rs,f)
    print('replayability',len(rs),'campaigns',len(rows),'pair comparisons',flush=True)
