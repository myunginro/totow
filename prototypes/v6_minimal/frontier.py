"""Neutral land rush: matched opening-frontier simulations, no new currency."""
from experiments import *
LEAN=VARIANTS['lean_fixed']
MODELS={'base':{},'cost_130':{'expansion_cost':1.30},'cost_155':{'expansion_cost':1.55},
        'one_project':{'expansion_slots':1},'staged':{'claim_mode':'staged'},'integration_4':{'integration':4}}
def case(job):
    seed,m,variant=job
    a,w,t,f=MAPS[m];c=config(seed,a,w,t,False,roles_for(seed,a),**(LEAN|MODELS[variant]))
    h,s,cr=run_reference(c);initial=set(i for i,x in enumerate(h[0]['owners']) if x==-1)
    def colonized(r):return sum(h[min(r-1,len(h)-1)]['owners'][j]>=0 for j in initial)/max(1,len(initial))
    full=next((z['round'] for z in h if all(z['owners'][j]>=0 for j in initial)),0)
    return dict(seed=seed,map=m,variant=variant,neutral=len(initial),colonized_7=colonized(7),colonized_12=colonized(12),
         colonized_18=colonized(18),colonized_end=colonized(26),full_at=full,full_by_end=bool(full),
         claims=s.stats['claim_actions'],standoffs=s.stats['claim_standoffs'],contested=s.stats['contested_claim_turns'],
         fast=s.stats['fast_charters'],battles=s.stats['battles'],captures=s.stats['captures'],trade=mean(z['trade']/a for z in h),
         output=mean(mean(z['powers']) for z in h),food=mean(z['food'] for z in h),
         score=mean(h[-1]['scores']),will=mean(h[-1]['will']))
def main():
    jobs=list(product(range(12),('frontier','maritime'),MODELS))
    with ProcessPoolExecutor(max_workers=4) as pool:rows=list(pool.map(case,jobs,chunksize=3))
    write('frontier_raw.csv',rows);summarize(rows,['variant','map'],'frontier_summary.csv')
    print('frontier cases',len(rows),flush=True)
if __name__=='__main__':main()
