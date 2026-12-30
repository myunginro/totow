"""Exposure-targeted border/sea cut using only public preceding checkpoints."""
from bundles import *
if __name__=='__main__':
    js=[(seed,mp,m,v,'adaptive','targetcut','A') for seed,mp in ((752,'island_asym'),(753,'maritime')) for m in 'AB' for v in 'RLHSMN']
    with (Path(__file__).parent/'stress.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for i,x in enumerate(pool.map(game,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(i,len(js),x['job'],x['cut_target'],x['cut_exposure'],flush=True)
