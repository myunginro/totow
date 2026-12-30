from hybrid_lab import *
from concurrent.futures import ProcessPoolExecutor
from itertools import product
import json
class Lean(HybridLab):
    def candidates_for_rd(self,i,raw,e,r):
        return [(replace(a,cost=2.0,cash=.95),k) if isinstance(a,Sprint) else (a,k) for a,k in super().candidates_for_rd(i,raw,e,r)]
def one(j):
    seed,mp,shock=j
    s=build(seed,mp,['B','G','G','G'],seed%4,shock,cls=Lean)
    h,s,_=run_reference(s.c,s.w,s);z=result(s,h)
    return dict(job=j,score=z['scores'][0],power=z['power'][0],readiness=z['readiness'][0],special=sum(x['special'] for x in z['decisions'] if x['i']==0),rd=sum(x['rd'] for x in z['decisions'] if x['i']==0),cap=z['cap_error'],stock=z['stock_error'],decisions=[x for x in z['decisions'] if x['i']==0])
if __name__=='__main__':
    jobs=list(product((551,552,553,554),('developed','island_asym'),('none','damage','cut')))
    with ProcessPoolExecutor(max_workers=4) as p:rows=list(p.map(one,jobs))
    (ROOT/'sprint_sensitivity.json').write_text(json.dumps(rows,indent=1));print(len(rows),sum(x['special'] for x in rows),sum(x['special']>0 for x in rows))
