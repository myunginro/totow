"""Followup: constrained gateway granularity, same openings and bundles."""
from bundles import *
if __name__=='__main__':
    maps=((751,'developed'),(752,'island_asym'),(753,'maritime'),(754,'eight'))
    js=[(seed,mp,m,v,pol,'none','A') for seed,mp in maps for m in 'AB' for v in 'MN' for pol in ('fixed','adaptive')]
    js += [(seed,mp,m,v,'adaptive','cut','A') for seed,mp in maps[1:3] for m in 'AB' for v in 'MN']
    js += [(seed,mp,m,v,'adaptive','none','G') for seed,mp in (maps[0],maps[2]) for m in 'AB' for v in 'MN']
    with (Path(__file__).parent/'selective.jsonl').open('w') as f,ProcessPoolExecutor(max_workers=6) as pool:
        for i,x in enumerate(pool.map(game,js),1):
            f.write(json.dumps(x)+'\n');f.flush();print(i,len(js),x['job'],len(x['restrictions']),len(x['quotes']),flush=True)
