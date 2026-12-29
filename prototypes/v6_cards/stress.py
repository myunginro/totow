"""Head-to-head architecture swaps, long-horizon exploit policies, and actual
midgame oil interruptions. Fictional systems only."""
from experiments import *

def mixed(job):
    seed,mode,swap,developed=job
    roles=('industrial','maneuver') if not swap else ('maneuver','industrial')
    # Swap the two architecture assignments, independently of their roles:
    # paired runs use same roles and map, opposite deck rules.
    c=minimal_config(seed,2,3,'continental',developed,roles=('mixed','mixed'),fixed=True)
    modes=(mode,'control') if not swap else ('control',mode)
    w=make_hex_world(c);s=CardGame(c,w,[MODES[x] for x in modes]);h,s,cr=run_reference(c,w,s)
    scores=h[-1]['scores'];i=modes.index(mode);other=1-i;d=s.decks[i]
    return dict(seed=seed,mode=mode,swap=swap,developed=developed,win=float(scores[i]>scores[other])+0.5*float(abs(scores[i]-scores[other])<EPS),
        score=scores[i],other=scores[other],margin=scores[i]-scores[other],
        power=mean(z['powers'][i] for z in h),other_power=mean(z['powers'][other] for z in h),
        starts=d.stats['started'],completed=d.stats['completed'],battles=s.stats['battles'],captures=s.stats['captures'])
class ShockGame(CardGame):
    def __init__(self,c,w,rules):
        super().__init__(c,w,rules);self.original={t.id:t.extraction['oil'] for t in w.sites if t.home==0}
    def tick(self,r):
        super().tick(r)
        # Physical shock: oil extraction is destroyed at checkpoint 9; rebuilds may occur.
        # Checkpoint 15 restores at least the prior baseline.
        if r==9:
            self.original={t.id:t.extraction['oil'] for t in self.w.sites if t.home==0}
            for j in self.original:self.w.sites[j].extraction['oil']=0.
        if r==15:
            for j,v in self.original.items():self.w.sites[j].extraction['oil']=max(v,self.w.sites[j].extraction['oil'])
def shock(job):
    seed,mode,shock=job
    c=minimal_config(seed,3,3,'continental',True,roles=('industrial','commercial','maneuver'),fixed=True)
    w=make_hex_world(c);s=(ShockGame if shock else CardGame)(c,w,replace(MODES[mode],policy='adaptable'))
    h,s,cr=run_reference(c,w,s);d=s.decks[0]
    phases=[(1,8),(9,14),(15,25)]
    fields={}
    for label,(a,b) in zip(('pre','shock','post'),phases):
        sub=[z for z in h if a<=z['round']<=b]
        starts=[k for r,i,k,_,_,_ in s.play_trace if i==0 and a<=r<=b]
        fields.update({label+'_power':mean(z['powers'][0] for z in sub),
            label+'_starts':len(starts)/len(sub),label+'_resource':sum(TEMPLATES[k].kind=='extract' for k in starts)/len(sub),
            label+'_logistics':sum(TEMPLATES[k].family=='logistics' for k in starts)/len(sub),
            label+'_imported':mean(z['imports'][0] for z in sub)})
    return dict(seed=seed,mode=mode,shock=shock,score=h[-1]['scores'][0],pauses=d.stats['paused'],loss=d.stats['lost']+d.stats['invalidated'],**fields)
def long(job):
    seed,m,mode,policy,extreme=job
    a,w,t,f=MAPS[m];c=minimal_config(seed,a,w,t,f,roles=tuple('industrial' for _ in range(a)),fixed=True,rounds=50)
    ww=make_hex_world(c);rules=replace(MODES[mode],policy=policy)
    if extreme and mode!='control':
        # Deliberately generous discounts and acquisition, plus adversarial
        # repeat builds. Floor, literal costs, hand/slots and one-phase guard remain.
        rules=replace(rules,efficiency=.50,min_cost=.40,upgrade_step=.20,offer_every=1,hand=6,table=12,upgrade=True,org_scale=True)
    s=CardGame(c,ww,rules);h,s,cr=run_reference(c,ww,s)
    z,_=result(h,s,cr,seed,m,mode)
    return z|dict(policy=policy,extreme=extreme,max_orders=max((x['starts']+x['ordinary'] for x in s.card_choices),default=0),
        cap_violation=max((max(0,x['paid']+x['ordinary']-x['gross']-x['procure']) for x in s.audit),default=0),
        outstanding=sum(sum(max(0,p.total-p.paid) for p in d.projects) for d in s.decks))
def main():
    with ProcessPoolExecutor(max_workers=4) as pool:
        jobs=list(product(range(8),('A','B','C','D','E','F','C_plain','C_upgrade'),(False,True),(False,True)))
        rows=list(pool.map(mixed,jobs,chunksize=3))
        write('mixed_raw.csv',rows);summary(rows,['mode','developed'],'mixed_summary.csv');print('mixed',len(rows),flush=True)
        jobs=list(product(range(8),('control','A','B','C','D','E','F','C_living','C_stock','C_cancel'),(False,True)))
        rows=list(pool.map(shock,jobs,chunksize=3))
        write('shock_raw.csv',rows);summary(rows,['mode','shock'],'shock_summary.csv');print('shock',len(rows),flush=True)
        jobs=[(seed,m,mode,policy,extreme) for seed,m,mode,(policy,extreme) in product(range(6),('duel','developed'),('control','A','B','C','D','E','F','C_scale','C_upgrade'),(('ordinary',False),('exploit',False),('exploit',True))) if not (extreme and mode=='control')]
        rows=list(pool.map(long,jobs,chunksize=2))
        write('long_raw.csv',rows);summary(rows,['mode','policy','extreme'],'long_summary.csv');print('long',len(rows),flush=True)
if __name__=='__main__':main()
