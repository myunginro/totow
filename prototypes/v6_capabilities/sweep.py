"""Paired integrated experiments; run from repo root. No external dependencies."""
from capabilities import *
from concurrent.futures import ProcessPoolExecutor
from itertools import product
import csv
MAPS={'duel':(2,3,'continental',True),'frontier':(3,3,'continental',False),'developed':(4,4,'corridor',True),'maritime':(6,3,'island',False)}
def write(name,rows):
    with open(Path(__file__).parent/name,'w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
def summary(rows,keys,name):
    buckets=defaultdict(list)
    for a in rows:buckets[tuple(a[k] for k in keys)].append(a)
    write(name,[dict(zip(keys,k))|dict(runs=len(v))|{q:round(mean(z[q] for z in v),5) for q in v[0] if q not in keys and q!='seed' and isinstance(v[0][q],(float,int))} for k,v in sorted(buckets.items())])
class Lab(CapabilityGame):
    def __init__(self,c,w,rules,shock=False):
        super().__init__(c,w,rules);self.shock=shock;self.original={}
        self.recipe_total=[Counter() for _ in self.known];self.sector_total=[Counter() for _ in self.known];self.phase_power=[]
    def tick(self,r):
        super().tick(r)
        if self.shock and r==9:
            self.original={t.id:t.extraction['oil'] for t in self.w.sites if t.home==0}
            for j in self.original:self.w.sites[j].extraction['oil']=0.
        if self.shock and r==15:
            for j,v in self.original.items():self.w.sites[j].extraction['oil']=max(v,self.w.sites[j].extraction['oil'])
    def observe(self,e,r):
        super().observe(e,r)
        for g in e['groups'].values():
            self.recipe_total[g.key[0]].update(g.recipe_output)
        for i in range(self.c.actors):self.sector_total[i].update(mix(self,i,e,replace(self.rule(i),capacity='science',typed=1.)))
        self.phase_power.append([x['power'] for x in e['by']])
def entropy(c):
    qty=sum(c.values())
    return math.exp(-sum(x/qty*math.log(x/qty) for x in c.values() if x>EPS)) if qty else 0.
def dissimilar(c,d):
    a=sum(c.values());b=sum(d.values())
    if not a or not b:return 0.
    return .5*sum(abs(c[k]/a-d[k]/b) for k in set(c)|set(d))
def record(seed,m,mode,c,s,h,cr):
    n=c.actors;r=len(h);turns=n*(r-1);st=sum(s.stats_by,Counter());scores=h[-1]['scores']
    completed=st['card_completed'];decks=[set(x) for x in s.known]
    pair=[(i,j) for i in range(n) for j in range(i+1,n)]
    main=dict(seed=seed,map=m,mode=mode,actors=n,rounds=r,score=mean(scores),output=mean(mean(z['powers']) for z in h),
      trade=mean(z['trade']/n for z in h),battles=s.stats['battles'],captures=s.stats['captures'],settled=s.stats['settled'],will=mean(h[-1]['will']),food=mean(z['food'] for z in h),
      operational=mean(mean(z['operational']) for z in h),card_starts=st['card_started']/turns,card_complete=completed/max(1,st['card_started']),
      retrofit=st['retrofit']/turns,rd_starts=st['rd_started']/n,rd_completed=st['rd_completed']/n,rd_cost_share=st['rd_spent']/max(EPS,st['gross']),
      acquired=st['acquired']/n,upgraded=st['upgraded']/n,known=mean(len(k) for k in decks),
      proj_starts=st['project_started']/turns,proj_completion=st['project_completed']/max(1,st['project_started']),lost=st['lost']/n,paused=st['paused']/n,
      rd_lost=st['lost_rd']/n,rd_paused=st['paused_rd']/n,commit_share=st['committed']/max(EPS,st['gross']),
      blocked=st['blocked_sector']/turns,typed_idle=st['typed_idle']/max(EPS,st['typed_total']),idle=st['idle']/max(EPS,st['gross']),conversion=st['conversion']/max(EPS,st['gross']),
      options=st['options']/turns,visible=st['visible']/turns,dead=st['dead']/max(1,st['visible']),selected=st['selected']/turns,
      recipe_div=mean(entropy(k) for k in s.recipe_total),recipe_diff=mean(dissimilar(s.recipe_total[i],s.recipe_total[j]) for i,j in pair),
      capability_diff=mean(1-len(decks[i]&decks[j])/max(1,len(decks[i]|decks[j])) for i,j in pair),
      use_div=mean(entropy(k) for k in s.uses),use_diff=mean(dissimilar(s.uses[i],s.uses[j]) for i,j in pair),
      peak_cap=max(x['gross'] for x in s.audit),peak_power=max(max(z['powers']) for z in h),growth=mean(scores)/max(.1,mean(h[len(h)//2-1]['scores'])),
      cap_violation=max(max(0,x['paid']+x['direct']-x['gross']-x['procure']) for x in s.audit),
      outstanding=sum(max(0,j.total-j.paid) for jobs in s.jobs for j in jobs),declared=int(bool(cr.declarations)),
      shock_pre=mean(z['powers'][0] for z in h if z['round']<=8),shock_during=mean(z['powers'][0] for z in h if 9<=z['round']<=14),shock_post=mean(z['powers'][0] for z in h if 15<=z['round']<=r))
    roles=[]
    for i in range(n):
        k=s.stats_by[i];roles.append(dict(seed=seed,map=m,mode=mode,role=c.roles[i],score=scores[i],power=mean(z['powers'][i] for z in h),rd=k['rd_completed'],plays=k['card_started'],retrofit=k['retrofit'],knowledge=len(decks[i]),
            **{'use_'+x:s.uses[i][x] for x in SECTORS},**{'recipe_'+x:s.recipe_total[i][x] for x in ('standard','heavy','motor','agro','precision','modular','bioprocess')}))
    return main,roles
BASE=Rules('none','generic','free',False,retrofit=False)
MODES={'baseline':BASE,'scheduled_baseline':replace(BASE,schedule=True)}
for arch,cap in product(('C2','A2','G'),('generic','soft','hard','elastic','expertise','science','elastic_science')):
    MODES[f'{arch}_{cap}']=Rules(arch,cap)
for arch,method in product(('C2','A2','G'),('free','uncertain','native','cheap','costly','upgrade','no_retrofit','low_rd','high_rd')):
    kw={'free':{'acquisition':'free'},'uncertain':{'acquisition':'uncertain'},'native':{'schedule':False},'cheap':{'rd_cost':1.2},'costly':{'rd_cost':4.8,'rd_time':3},'upgrade':{'upgrade':True},'no_retrofit':{'retrofit':False},'low_rd':{'rd_bias':-.6},'high_rd':{'rd_bias':.6}}[method]
    MODES[f'{arch}_{method}']=replace(Rules(arch,'generic'),**kw)
# Few actual pooled capacity splits to disambiguate severity.
for f in (.2,.4,.6):
    MODES[f'G_typed{int(f*100)}']=Rules('G','soft',typed=f)
def execute(job):
    seed,m,mode,shock,long,crisis=job
    a,w,t,f=MAPS[m];roles=tuple(ROLES[(seed+i)%len(ROLES)] for i in range(a))
    c=minimal_config(seed,a,w,t,f,roles,fixed=not crisis,rounds=50 if long else 26)
    rules=MODES[mode]
    if long and rules.architecture!='none':rules=replace(rules,rd_cost=.6,rd_time=1,rd_period=1,upgrade=True,policy='exploit',rd_bias=.6)
    ww=make_hex_world(c);s=Lab(c,ww,rules,shock);h,s,cr=run_reference(c,ww,s)
    main,roles=record(seed,m,mode,c,s,h,cr);return main|dict(shock=shock,long=long,crisis=crisis),roles
def mixed(job):
    seed,arch,other,swap,developed=job
    m='duel';c=minimal_config(seed,2,3,'continental',developed,('mixed','mixed'),fixed=True)
    modes=(other,arch) if swap else (arch,other);ww=make_hex_world(c);s=Lab(c,ww,[MODES[k] for k in modes]);h,s,cr=run_reference(c,ww,s)
    i=modes.index(arch);j=1-i;scores=h[-1]['scores']
    return dict(seed=seed,mode=arch,other=other,developed=developed,swap=swap,margin=scores[i]-scores[j],win=float(scores[i]>scores[j])+.5*float(abs(scores[i]-scores[j])<EPS),starts=s.stats_by[i]['card_started'],other_starts=s.stats_by[j]['card_started'])
def batch(pool,name,jobs,groups):
    results=list(pool.map(execute,jobs,chunksize=3));rows=[x for x,_ in results];roles=[z for _,rr in results for z in rr]
    write(name+'_raw.csv',rows);summary(rows,groups,name+'_summary.csv');summary(rows,groups+['map'],name+'_map.csv');summary(roles,['mode','role'],name+'_roles.csv')
    print(name,len(rows),flush=True)
def main():
    import argparse
    p=argparse.ArgumentParser();p.add_argument('--stage',choices=('core','acquisition','stress','all'),default='all');args=p.parse_args()
    with ProcessPoolExecutor(max_workers=4) as pool:
        if args.stage in ('core','all'):
            core=['baseline','scheduled_baseline']+[f'{a}_{c}' for a,c in product(('C2','A2','G'),('generic','soft','hard','elastic','expertise','science','elastic_science'))]
            batch(pool,'core',[(s,m,k,False,False,False) for s,m,k in product(range(6),MAPS,core)],['mode'])
        if args.stage in ('acquisition','all'):
            modes=[f'{a}_{c}' for a,c in product(('C2','A2','G'),('generic','free','uncertain','native','cheap','costly','upgrade','no_retrofit','low_rd','high_rd'))]+['G_typed20','G_typed40','G_typed60','G_elastic','G_expertise']
            batch(pool,'acquisition',[(s,m,k,False,False,False) for s,m,k in product(range(5),('frontier','developed'),modes)],['mode'])
        if args.stage in ('stress','all'):
            modes=['baseline','scheduled_baseline','A2_generic','C2_generic','G_generic','G_soft','G_hard','G_elastic','G_expertise','G_science','G_elastic_science','G_free','G_uncertain']
            batch(pool,'shock',[(s,'developed',k,z,False,False) for s,k,z in product(range(6),modes,(False,True))],['mode','shock'])
            batch(pool,'long',[(s,m,k,False,True,False) for s,m,k in product(range(4),('duel','developed'),modes)],['mode'])
            batch(pool,'crisis',[(s,m,k,False,False,True) for s,m,k in product(range(4),('frontier','developed'),('baseline','A2_generic','C2_generic','G_generic','G_elastic','G_expertise'))],['mode'])
            rows=list(pool.map(mixed,product(range(6),('G_generic',),('A2_generic','C2_generic','G_elastic','G_expertise','baseline'),(False,True),(False,True)),chunksize=3))
            write('mixed_raw.csv',rows);summary(rows,['mode','other','developed'],'mixed_summary.csv');print('mixed',len(rows),flush=True)
if __name__=='__main__':main()
