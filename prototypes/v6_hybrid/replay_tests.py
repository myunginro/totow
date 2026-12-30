"""Verify immutable engine answers reproduce actual campaign results."""
from live import *
from concurrent.futures import ProcessPoolExecutor
import json
PAIRS={'pA_A':(542,'developed',2,'damage','A'),'pA_B':(542,'developed',2,'damage','B'),'pB_A':(543,'island_asym',3,'cut','A'),'pB_B':(543,'island_asym',3,'cut','B'),'pC_A':(544,'developed',0,'none','A'),'pC_B':(544,'developed',0,'none','B')}
def one(name):
    original=json.loads((ROOT/'runs'/name/'outcome.json').read_text())
    dst=ROOT/'verified_replays'/name
    for a in original['answers']:
        p=dst/f"r{a['r']}_p{a['i']}";p.mkdir(parents=True,exist_ok=True);(p/'reply.json').write_text(json.dumps({k:v for k,v in a.items() if k not in ('r','i')}))
    if name=='multi_parallel':seed,mp,rot,shock,modes,controlled,cp=571,'developed',0,'none',list('ABAB'),tuple(range(4)),(1,2,5,8,11)
    else:
        seed,mp,rot,shock,mode=PAIRS[name];modes=[mode,'G','G','G'];controlled=(0,);cp=(1,2,5,8,9,11)
    s=build(seed,mp,modes,rot,shock,rounds=14,cls=Live,controlled=controlled,directory=dst,checkpoints=cp)
    h,s,_=run_reference(s.c,s.w,s);z=result(s,h)
    assert z['history']==original['history'],name
    assert z['decisions']==original['decisions'],name
    assert s.realized==original['actual'],name
    assert all((dst/f"r{a['r']}_p{a['i']}"/'executed.json').exists() for a in original['answers'])
    return (name,len(original['answers']),sum(len(q['ordered']) for q in original['confirmed']),sum(len(q['executed']) for q in original['confirmed']))
if __name__=='__main__':
    with ProcessPoolExecutor(max_workers=4) as p:rows=list(p.map(one,[*PAIRS,'multi_parallel']))
    print(rows)
    print('all seven exact replay passed')
