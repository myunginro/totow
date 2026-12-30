from integrated_model import *
import json
def one(j):
    seed,mp,metric,ending,unified,firm=j;n=F.SCENARIOS[mp][0]
    s=build(seed,mp,['A']*n,seed%4,'none',rounds=26,cls=IntegratedModel,metric=metric,unified=unified,firm=firm)
    s.c=replace(s.c,end_mode='fixed' if ending=='fixed' else 'crisis')
    R.FinalCrisis=Collective if ending=='collective' else BASE_CRISIS
    try:h,s,cr=R.run_reference(s.c,s.w,s)
    finally:R.FinalCrisis=BASE_CRISIS
    z=result(s,h)
    return dict(job=j,scores=z['scores'],length=len(h),winner=winner(z['scores']),crisis=cr.start,declarations=cr.declarations,
                subtypes=s.subtypes,specials=[d for d in z['decisions'] if d['special']],history=h,facts=s.facts,
                stats=dict(s.stats),firm_log=s.firm_log,contracts=[vars(x) for x in s.contracts],
                cap_error=z['cap_error'],stock_error=z['stock_error'])
if __name__=='__main__':
    # Factorial ablation of new integrations on two endgames and two maps.
    js=[(seed,mp,metric,end,u,f) for seed,mp in ((611,'developed'),(612,'island_asym'),(613,'maritime'),(614,'eight')) for metric,end in (('current','declare'),('sustained','collective')) for u,f in ((False,False),(True,False),(False,True),(True,True))]
    pth=Path(__file__).parent
    with (pth/'loop.jsonl').open('w') as out,ProcessPoolExecutor(max_workers=6) as p:
        for k,x in enumerate(p.map(one,js),1):
            out.write(json.dumps(x)+'\n');out.flush();print(k,len(js),x['job'],flush=True)
