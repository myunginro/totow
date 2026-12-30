from hybrid_lab import *
from concurrent.futures import ProcessPoolExecutor
from itertools import product
import json
def one(j):
    seed,mp,mode,rot,shock=j;n=F.SCENARIOS[mp][0]
    modes=[mode]+['G']*(n-1) if len(mode)==1 else list(mode)
    s=build(seed,mp,modes,rot,shock,rounds=22)
    h,s,_=run_reference(s.c,s.w,s);z=result(s,h)
    return dict(job=j,modes=modes,scores=z['scores'],power=z['power'],readiness=z['readiness'],special=[sum(x['special'] for x in z['decisions'] if x['i']==i) for i in range(n)],cap=z['cap_error'],stock=z['stock_error'])
if __name__=='__main__':
    js=[(s,mp,m,s%4,'none') for s,mp,m in product((581,582),('maritime','eight'),('A','B','C','G'))]
    js += [(s,'developed','ABAB' if turn%2==0 else 'BABA',turn,'none') for s,turn in product((591,592),range(4))]
    with ProcessPoolExecutor(max_workers=5) as p:rows=list(p.map(one,js))
    (ROOT/'holdout.json').write_text(json.dumps(rows,indent=1))
    print(len(rows),[(m,sum(x['special'][0] for x in rows if x['job'][2]==m)) for m in 'ABCG'])
