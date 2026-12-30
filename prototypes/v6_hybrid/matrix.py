from hybrid_lab import *
from concurrent.futures import ProcessPoolExecutor
from itertools import product
import json,gzip,sys
def one(j):
    seed,mapname,mode,rot,shock,slots,period,hold,uniform,salt,profile=j
    n=F.SCENARIOS[mapname][0];modes=[mode]+['G']*(n-1)
    s=build(seed,mapname,modes,rot,shock,slots=slots,period=period,retain=hold,uniform=uniform,salt=salt,profile=profile)
    h,s,_=run_reference(s.c,s.w,s);z=result(s,h)
    w=[x for x in z['windows'] if x['i']==0];o=[x for x in z['options'] if x['i']==0];d=[x for x in z['decisions'] if x['i']==0]
    return dict(job=j,score=z['scores'][0],rank=1+sum(x>z['scores'][0]+EPS for x in z['scores']),power=z['power'][0],readiness=z['readiness'][0],known=len(z['known'][0]),rd=sum(x['rd'] for x in d),special=sum(x['special'] for x in d),special_kinds=sorted({x['kind'] for x in d if x['special']}),offers=sum(x['offered'] for x in o),legal=sum(x['legal'] for x in o),affordable=sum(x['affordable'] for x in o),offer_rounds=sum(bool(x['offered']) for x in o),used_rounds=len({x['r'] for x in d if x['special']}),distinct=len({k for x in w for k in x['offer']}),carried=sum(x['carried'] is not None for x in w),cap=z['cap_error'],stock=z['stock_error'],decisions=d,windows=w,options=o)
def jobs():
    core=[(seed,mapname,m,seed%4,shock,2,3,True,False,0,'balanced') for seed,mapname,shock,m in product((551,552,553,554),('developed','island_asym'),('none','damage','cut'),('G','C','A','B'))]
    # Separate fresh holdouts: cadence/slots/retention/uniform and policy alternatives, no full factorial.
    stress=[(seed,mapname,m,seed%4,shock,slots,period,hold,uniform,salt,profile) for seed,mapname,shock in ((561,'developed','damage'),(562,'island_asym','cut'),(563,'frontier','none')) for m in ('A','B') for slots,period,hold,uniform,salt,profile in ((2,3,True,False,0,'balanced'),(1,3,True,False,0,'balanced'),(2,2,True,False,0,'balanced'),(2,4,True,False,0,'balanced'),(2,3,False,False,0,'balanced'),(2,3,True,True,0,'balanced'),(2,3,True,False,1,'balanced'),(2,3,True,False,0,'security'),(2,3,True,False,0,'commerce'))]
    return core,stress
if __name__=='__main__':
    core,stress=jobs();js=core+stress
    with (ROOT/'matrix.jsonl').open('w') as f, ProcessPoolExecutor(max_workers=6) as p:
        for n,r in enumerate(p.map(one,js),1):
            f.write(json.dumps(r)+'\n');f.flush()
            if n%12==0:print(n,len(js),flush=True)
    print('complete',len(js))
