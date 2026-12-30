"""Second loop: storage sold only from physical surplus after domestic reserve draw."""
from network import *
if __name__=='__main__':
    js=[(seed,mp,m,v,stress) for seed,mp in ((742,'island_asym'),(743,'maritime'),(745,'fuel')) for m in 'AB' for v in ('stockfirst','stockmarket','plan') for stress in ('none','cut')]
    # Same seeds and matched previous base/price/automatic reserve controls.
    with (Path(__file__).parent/'followup.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for i,x in enumerate(pool.map(game,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(i,len(js),x['job'],flush=True)
